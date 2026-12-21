# Final data evaluation - test function
# Prior to running this function users should fill out the final data expectation CSV form located in the functions/testing folder 
# Users should create an expectation form for each final data file being created in their program 
# Every final data file created in a program should be put through this test function 
#
# Function call: evaluate_final_data
# Inputs:
#   exp_form_path (str): the file path (including csv name) to the expectation form for this data file
#   data (str): the data that is staged to be read out as the final file
#   geography (str): either "place" or "county" depending on the level of data being tested
#   subgroups (logical): a true or false value indicating if the final file has subgroups
#   confidence_intervals  (logical): a true or false value indicating if the final file has confidence intervals
# Returns:
#   a series of test results that will throw an error if failed 

library(here)
library(tidyverse)

evaluate_final_data <- function(exp_form_path, data, 
                            geography, subgroups = FALSE, confidence_intervals = TRUE) {

if (!geography %in% c("county", "place", "state", "national")) {
  stop("geography must be one of: county, place, state, national")
}

#Read in the data expectation form
exp_form <- read_csv(here::here(exp_form_path),
                     skip = 2, locale=locale(encoding="latin1"),
                     show_col_types = FALSE) %>% 
  janitor::clean_names() %>% 
  filter(!is.na(metric_name_as_written_in_final_data_file), !str_detect(user_input, "Example")) 

#Pull subgroup list from expectation form 

if (isTRUE(subgroups)) {
  
expected_subgroups <- exp_form %>% 
  pull(subgroup_values_include_all_and_use_no_space) %>% 
  strsplit(split = ";") %>% 
  .[[1]]
  
}

  # Pull year list from expectation form
  expected_years <- exp_form %>%
    pull(all_years_use_no_space) %>%
    strsplit(split = ";") %>%
    .[[1]] %>%
    as.numeric()

# check that the file has the necessary columns
# check geography-specific key columns
data_names <- names(data)
stopifnot(data_names[1] == "year")
key_columns <- switch(
  geography,
  county = c("year", "state", "county"),
  place = c("year", "state", "place"),
  state = c("year", "state"),
  national = "year"
)
if (isTRUE(subgroups)) {
  key_columns <- c(key_columns, "subgroup_type", "subgroup")
}
stopifnot(identical(data_names[seq_along(key_columns)], key_columns))

#Check if confidence intervals and data quality NA values align
if (isTRUE(confidence_intervals)) {

  # Get variables that have confidence intervals from the form
  ci_vars <- exp_form %>%
    filter(confidence_intervals_yes_or_no == "Yes") %>%
    pull(metric_name_as_written_in_final_data_file)

  # For each variable with CIs, check that _lb, _ub, and _quality NAs align
  for (var in ci_vars) {
    lb_col <- paste0(var, "_lb")
    ub_col <- paste0(var, "_ub")
    quality_col <- paste0(var, "_quality")

    if (all(c(lb_col, ub_col, quality_col) %in% names(data))) {
      stopifnot(sum(is.na(data[[lb_col]])) == sum(is.na(data[[quality_col]])))
      stopifnot(sum(is.na(data[[ub_col]])) == sum(is.na(data[[quality_col]])))
      stopifnot(sum(is.na(data[[ub_col]])) == sum(is.na(data[[lb_col]])))
    }
  }

}

# check fips
if (geography == "county") {
  
  data_geoid <- data |>
    dplyr::mutate(state = str_pad(state, width = 2, side = "left", pad = "0"),
                  county = str_pad(county, width = 3, side = "left", pad = "0"),
                  geoid = paste0(state, county),
                  geoid_length = stringr::str_length(geoid)) 
  
}

if (geography == "place") {
  
  data_geoid <- data |>
    dplyr::mutate(state = str_pad(state, width = 2, side = "left", pad = "0"),
                  place = str_pad(place, width = 5, side = "left", pad = "0"),
                  geoid = paste0(state, place),
                  geoid_length = stringr::str_length(geoid))
  
}

if (geography == "state") {
  state_length <- stringr::str_length(as.character(data$state))
  stopifnot(all(state_length == 2), !anyNA(state_length))
}

if (geography %in% c("county", "place")) {
  stopifnot(length(unique(dplyr::pull(data_geoid, geoid_length))) == 1)
}

#Compare final data and exp_form variable titles

metric_columns <- exp_form %>%
  filter(!is.na(metric_name_as_written_in_final_data_file)) %>%
  transmute(
    metric = metric_name_as_written_in_final_data_file,
    lower = if_else(confidence_intervals_yes_or_no == "Yes", paste0(metric, "_lb"), NA_character_),
    upper = if_else(confidence_intervals_yes_or_no == "Yes", paste0(metric, "_ub"), NA_character_),
    quality = if_else(quality_variables_available_yes_or_no == "Yes", paste0(metric, "_quality"), NA_character_)
  ) %>%
  pivot_longer(cols = everything(), values_to = "column") %>%
  filter(!is.na(column)) %>%
  pull(column) %>%
  unique() %>%
  sort()
expected_columns <- sort(c(key_columns, metric_columns))
stopifnot(identical(sort(data_names), expected_columns))

##subgroup values
if (isTRUE(subgroups)) {
  
  created_subgroups <- sort(unique(dplyr::pull(data, subgroup)))
  
  stopifnot(all(created_subgroups == sort(expected_subgroups)))
  
}

##Years

stopifnot(all(sort(expected_years) == sort(unique(dplyr::pull(data, year)))))

print("This data passes all tests!")

}

