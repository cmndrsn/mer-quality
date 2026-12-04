set.seed(123)

var_df <-  rep(sample(c("AMG1608", "CCMED-WCMED", "EMMA")), times = 2)
var_rater <- rep(sample(c("foo", "bar", "baz")), each = 2)
var_prompts <- read.csv("etc/test-df.csv")$prompt
var_session <- replicate(6, paste0(sample(0:9), collapse = ""))
var_timestamp <- sample(seq(as.Date('1999/01/01'), as.Date('2000/01/01'), by="day"), 6)
var_rating <- sample(c(1:5, NA), 6 * length(var_prompts), replace = TRUE)


df_demo <- tibble::tibble(
  session_id = rep(var_session, each = length(var_prompts)),
  dataset = rep(var_df, each = length(var_prompts)),
  rater = rep(var_rater, each = length(var_prompts)),
  prompt_number = rep(1:length(var_prompts), times = length(unique(var_session))),
  prompt = rep(var_prompts, times = 6),
  rating = var_rating,
  response = stringi::stri_rand_lipsum(6*length(var_prompts)) |> 
    stringr::str_extract("^.*?[.!?](?=\\s|$)"),
  timestamp = rep(var_timestamp, each = length(var_prompts))
)

remove(var_df, var_rater, var_prompts, var_session, var_timestamp, var_rating)