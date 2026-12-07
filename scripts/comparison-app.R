# Load dependencies -------------------------------------------------------

library(ez)
library(dplyr)
library(tidyr)
library(ggplot2)
library(shiny)

# Read-in -----------------------------------------------------------------

# note: when path is NULL, the app uses synthetic dummy data generated in scripts/comparison-app-dummy-data.R
# to demonstrate shiny functionality. The dummy code names which can be used are foo, bar, foobar. 

path_to_data <- NULL

if(!is.null(path_to_data)) {
  app_title <- "Independent Review"
# list csvs in folder

file_c <- list.files(path_to_data, pattern = "*.csv")

# remove files without rater ids

blank_files <- sapply(file_c, function(x) nchar(strsplit(x, "_")[[1]][1]) == 0)

file_c <- file_c[!blank_files]

# select files greater than 10kB 

file_c <- file_c[file.info(paste0(path_to_data, "/", file_c))$size > 9999]

file_l <- lapply(paste0(path_to_data, "/", file_c), read.csv)

# bind files into data frame

df <- do.call(rbind, file_l)
# remove test rater id
df <- df |> filter(rater != "test")
# filter out instructional prompts
df <- df |> dplyr::filter(!prompt_number %in% c(1:6, 55:57))

# for each rater's annotations:
# if multiple responses,
# take latest timestamp & last rating for a prompt
df <- df |> 
  group_by(rater, dataset, prompt_number) |> 
  filter(timestamp == max(timestamp)) |>
  mutate(rating = last(rating)) |>
  distinct()

# visualize response count by rater and dataset

# ezDesign(df, dataset, rater)
} else {
  app_title <- "DEMO"
  # run as demo if no file path present
  source("scripts/comparison-app-dummy-data.R")
  df <- df_demo
}

# convert to wide format

df_wide <- df |>
  select(-c(session_id, timestamp)) |>
  tidyr::pivot_wider(
    names_from = rater,
    values_from = c(rating, response)
  )

# arrange presentation of questions by by rating standard deviations

df_wide <- df_wide |>
  rowwise() |>
  mutate(
    q_sd = sd(c_across(starts_with("rating_")), na.rm = TRUE)
  ) |>
  ungroup() |>
  arrange(desc(q_sd))

server <- function(input, output) {
  
  
  rv_data <- reactiveVal(NULL)
  
  showModal(modalDialog(
    title = "Welcome",
    textInput("user_name", "Enter your codename:"),
    selectInput(
      "dataset",
      "Dataset:",
      choices = c("Select a dataset..." = "", unique(as.character(df_wide$dataset)))
    ),
    footer = actionButton("submit_btn", "Continue"),
    easyClose = FALSE
  ))
  
  observeEvent(input$submit_btn, {
    req(trimws(input$user_name) != "", input$dataset != "")
    removeModal()
  })
  output$selection_box <- renderText({
    req(input$submit_btn)
    paste("Codename:", input$user_name, "| Dataset:", input$dataset, "| ", app_title)
  })
  
  
  submitted_name <- eventReactive(input$submit_btn, {
    req(trimws(input$user_name) != "")
    return(input$user_name)
  })
  
  # Filter data based on selections
  output$table <- DT::renderDT({
    req(input$submit_btn)
    isolate({
      data <- as.data.frame(df_wide)
      if (!is.null(input$user_name) && nzchar(input$user_name)) {
        names(data) <- stringr::str_replace(
          names(data),
          pattern = stringr::fixed(input$user_name),
          replacement = "You"
        )
      }
      others <- na.omit(unique(stringr::str_extract(names(data), "(?<=_)(?!You$).+")))
      others <- others[others != "number"]
      data <- data[data$dataset == input$dataset,] |>
        select("prompt", starts_with("rating"), starts_with("response")) |>
        select("prompt", contains("You"), everything()) |>
        janitor::remove_empty(which = "cols")
      
      names(data) <- stringr::str_remove_all(names(data), "response_")
      names(data) <- stringr::str_remove_all(names(data), "rating_")
      
      for (i in seq_along(sample(others))) {
        names(data) <- stringr::str_replace(names(data), others[i], paste("Rater", as.character(i)))
      }
      
      uneditable <- seq(colnames(data)) -1
      if("You" %in% colnames(data)) uneditable <- uneditable[-c(2,3)]
      
      rv_data(data)
      
      DT::datatable(
        data, 
        editable = list(
          target = "all",
          disable = list(
            columns = uneditable
          )
        ),
        rownames = FALSE
      )
    })
  }, server = FALSE)
  
  observeEvent(input$table_cell_edit, {
    info <- input$table_cell_edit
    data <- rv_data()
    data[info$row, info$col + 1] <- DT::coerceValue(info$value, data[info$row, info$col + 1])
    rv_data(data)
  })
  
  output$download_data <- downloadHandler(
    filename = function() {
      paste0(input$user_name, "-", input$dataset, "-REV-", Sys.time(), ".csv")
    },
    content = function(file) {
      write.csv(rv_data(), file, row.names = FALSE)
    }
  )
  
}

ui <- bslib::page_fluid(
  title = "Independent review",
  verbatimTextOutput("selection_box"),
  theme = bslib::bs_theme(preset = "journal"),
  bslib::input_dark_mode(),
  downloadButton("download_data", "Download CSV"),
  DT::dataTableOutput("table")
)


shinyApp(ui = ui, server = server)
