library(tidyverse)
library(quarto)

source(here::here("01_employment-opportunities", "R", "assemble_state_national_outputs.R"))
source(here::here("functions", "testing", "evaluate_final_data.R"))

run_state_national_years <- function() {
  years <- c(2014:2019, 2021:2024)
  output_dir <- here::here("01_employment-opportunities", "data", "intermediate")
  stopifnot(dir.exists(output_dir))

  work_dir <- tempfile("employment_state_national_")
  dir.create(work_dir)
  on.exit(unlink(work_dir, recursive = TRUE), add = TRUE)

  report <- file.path(work_dir, "employment_metrics_state_national.qmd")
  stopifnot(file.copy(
    here::here("01_employment-opportunities", "employment_metrics_state_national.qmd"),
    report
  ))

  for (year in years) {
    extract_date <- if (year == 2024) "01-20-26" else "01-13-25"
    message("Calculating ", year)
    quarto::quarto_render(
      input = report,
      execute_dir = here::here(),
      execute_params = list(
        year = as.character(year),
        ipums_extract_date = extract_date,
        ipums_repwt_extract_date = extract_date,
        intermediate_dir = work_dir
      )
    )
  }

  annual_paths <- file.path(work_dir, paste0("employment_", years, ".rds"))
  stopifnot(all(file.exists(annual_paths)))
  annual_results <- map(annual_paths, readRDS)
  outputs <- assemble_state_national_outputs(annual_results)

  stopifnot(
    nrow(outputs$state_all) == 51 * length(years),
    nrow(outputs$national_all) == length(years),
    nrow(outputs$`state_race-ethnicity`) == 5 * 51 * length(years),
    nrow(outputs$state_gender) == 3 * 51 * length(years),
    nrow(outputs$state_disability) == 3 * 51 * length(years),
    nrow(outputs$`national_race-ethnicity`) == 5 * length(years),
    nrow(outputs$national_gender) == 3 * length(years),
    nrow(outputs$national_disability) == 3 * length(years),
    all(map_lgl(outputs, ~setequal(.x$year, years)))
  )

  final_outputs <- finalize_state_national_outputs(outputs)
  forms <- c(
    state_all = "evaluation_form_employment_state_overall.csv",
    `state_race-ethnicity` = "evaluation_form_employment_state_race_eth.csv",
    state_gender = "evaluation_form_employment_state_gender.csv",
    state_disability = "evaluation_form_employment_state_disability.csv",
    national_all = "evaluation_form_employment_national_overall.csv",
    `national_race-ethnicity` = "evaluation_form_employment_national_race_eth.csv",
    national_gender = "evaluation_form_employment_national_gender.csv",
    national_disability = "evaluation_form_employment_national_disability.csv"
  )
  geographies <- c(
    state_all = "state",
    `state_race-ethnicity` = "state",
    state_gender = "state",
    state_disability = "state",
    national_all = "national",
    `national_race-ethnicity` = "national",
    national_gender = "national",
    national_disability = "national"
  )
  subgroup_flags <- c(
    state_all = FALSE,
    `state_race-ethnicity` = TRUE,
    state_gender = TRUE,
    state_disability = TRUE,
    national_all = FALSE,
    `national_race-ethnicity` = TRUE,
    national_gender = TRUE,
    national_disability = TRUE
  )

  for (name in names(final_outputs)) {
    evaluate_final_data(
      data = final_outputs[[name]],
      exp_form_path = here::here("99a_final-evaluation", forms[[name]]),
      geography = geographies[[name]],
      subgroups = subgroup_flags[[name]],
      confidence_intervals = TRUE
    )
  }

  final_dir <- here::here("01_employment-opportunities", "data", "final")
  for (name in names(final_outputs)) {
    path <- file.path(
      final_dir,
      paste0("metrics_employment_", name, "_longitudinal.csv")
    )
    write_csv(final_outputs[[name]], path)
    message("Wrote ", path)
  }

  report_path <- here::here(
    "01_employment-opportunities",
    "employment_state_national_quality_checks.html"
  )
  report_source <- file.path(work_dir, "employment_state_national_quality_checks.qmd")
  stopifnot(file.copy(
    here::here(
      "01_employment-opportunities",
      "employment_state_national_quality_checks.qmd"
    ),
    report_source
  ))
  quarto::quarto_render(input = report_source, execute_dir = here::here())
  report_html <- file.path(work_dir, "employment_state_national_quality_checks.html")
  stopifnot(
    file.exists(report_html),
    file.copy(report_html, report_path, overwrite = TRUE)
  )

  provisional_paths <- file.path(
    output_dir,
    paste0("metrics_employment_", names(outputs), "_1year_provisional_longitudinal.csv")
  )
  unlink(provisional_paths[file.exists(provisional_paths)])
}

run_state_national_years()
