# Final data evaluation - test function
# Prior to running this function users should fill out the final data expectation CSV form located in the functions/testing folder 
# Users should create an expectation form for each final data file being created in their program 
# Every final data file created in a program should be put through this test function 
#
# Function call: evaluate_final_data
# Inputs:
#   exp_form_path (str): the file path (including csv name) to the expectation form for this data file
#   data (str): the data that is staged to be read out as the final file
#   geography (str): one of "county", "place", "state", or "national" depending on the level of data being tested
#   subgroups (logical): a true or false value indicating if the final file has subgroups
#   confidence_intervals  (logical): a true or false value indicating if the final file has confidence intervals
# Returns:
#   a series of test results that will throw an error if failed 

library(here)
library(tidyverse)

evaluate_final_data <- function(exp_form_path, data, 
                            geography, subgroups = FALSE, confidence_intervals = TRUE) {

  geography <- match.arg(geography, c("county", "place", "state", "national"))

  # look up the geographic columns based on the geography level
  geo_cols <- switch(
    geography,
    county = c("state", "county"),
    place = c("state", "place"),
    state = "state",
    national = character(0)
  )

#Read in the data expectation form
exp_form <- read_csv(here::here(exp_form_path),
                     skip = 2, locale=locale(encoding="latin1"),
                     show_col_types = FALSE) %>% 
  janitor::clean_names() %>% 
  filter(!is.na(metric_name_as_written_in_final_data_file), !str_detect(user_input, "Example")) 

#Pull information for variable check from expectation form
exp_form_variables <- exp_form %>% 
  select(user_input:quality_variables_available_yes_or_no) %>% 
  mutate(quality_title = ifelse(quality_variables_available_yes_or_no == "Yes", paste0(metric_name_as_written_in_final_data_file, "_", "quality"), NA_character_),
         ci_low_title = ifelse(confidence_intervals_yes_or_no == "Yes", paste0(metric_name_as_written_in_final_data_file, "_", "lb"), NA_character_),
         ci_high_title = ifelse(confidence_intervals_yes_or_no == "Yes", paste0(metric_name_as_written_in_final_data_file, "_", "ub"), NA_character_),
         year = "year",
         subgroup = "subgroup",
         subgroup_type = "subgroup_type"
  )

#For final data with multiple values expand the form results 
if(exp_form_variables %>% nrow() > 1) {
  exp_form_variables <- exp_form_variables %>% 
    pivot_wider(names_from = user_input, values_from = c("metric_name_as_written_in_final_data_file", "quality_title", "ci_low_title", "ci_high_title"))
} else{
  exp_form_variables <- exp_form_variables %>% 
    select(-user_input)
}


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

# check that the file has the necessary leading columns in order
data_names <- names(data)

expected_leading <- c(
  "year",
  geo_cols,
  if (isTRUE(subgroups)) c("subgroup_type", "subgroup")
)

stopifnot(
  length(data_names) >= length(expected_leading),
  identical(data_names[seq_along(expected_leading)], expected_leading)
)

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
if (geography %in% c("county", "place", "state")) {
  stopifnot(all(!is.na(data$state)), all(stringr::str_length(data$state) == 2))
}

if (geography == "county") {
  stopifnot(all(!is.na(data$county)), all(stringr::str_length(data$county) == 3))
}

if (geography == "place") {
  stopifnot(all(!is.na(data$place)), all(stringr::str_length(data$place) == 5))
}

#Compare final data and exp_form variable titles

##Variable names
if (isTRUE(subgroups)) {
  exp_form_variables <- exp_form_variables %>%
    select(-all_years_use_no_space,
           -confidence_intervals_yes_or_no,
           -quality_variables_available_yes_or_no) %>%
    pivot_longer(cols = everything()) %>%
    pull(value) %>%
    c(geo_cols) %>%
    na.omit() %>%
    unique() %>%
    sort()
} else {
  exp_form_variables <- exp_form_variables %>%
    select(-all_years_use_no_space,
           -confidence_intervals_yes_or_no,
           -quality_variables_available_yes_or_no,
           -subgroup_type, -subgroup) %>%
    pivot_longer(cols = everything()) %>%
    pull(value) %>%
    c(geo_cols) %>%
    na.omit() %>%
    unique() %>%
    sort()
}

stopifnot(identical(exp_form_variables, sort(colnames(data))))

##subgroup values
if (isTRUE(subgroups)) {
  
  created_subgroups <- sort(unique(dplyr::pull(data, subgroup)))
  
  stopifnot(all(created_subgroups == sort(expected_subgroups)))
  
}

##Years

stopifnot(all(sort(expected_years) == sort(unique(dplyr::pull(data, year)))))

print("This data passes all tests!")

}

