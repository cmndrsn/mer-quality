# Load dependencies -------------------------------------------------------

library(ez)
library(dplyr)
library(tidyr)

# Read-in -----------------------------------------------------------------

# list csvs in folder

file_c <- list.files(pattern = "*.csv")

# remove files without rater ids

blank_files <- sapply(file_c, function(x) nchar(strsplit(x, "_")[[1]][1]) == 0)

file_c <- file_c[!blank_files]

# select files greater than 10kB 

file_c <- file_c[file.info(file_c)$size > 9999]

file_l <- lapply(file_c, read.csv)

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

ezDesign(df, dataset, rater)

# convert to wide format

df_wide <- df |>
  select(-c(session_id, timestamp)) |>
tidyr::pivot_wider(
  names_from = rater,
  values_from = c(rating, response)
) 
