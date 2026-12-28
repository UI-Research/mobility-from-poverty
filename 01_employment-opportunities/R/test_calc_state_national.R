library(tidyverse)

qmd_lines <- readLines(here::here(
  "01_employment-opportunities", "employment_metrics_state_national.qmd"
))
run_qmd_chunk <- function(label) {
  start <- which(
    qmd_lines == paste0("```{r ", label, "}") |
      startsWith(qmd_lines, paste0("```{r ", label, ","))
  )
  stopifnot(length(start) == 1)
  end <- which(qmd_lines == "```" & seq_along(qmd_lines) > start)[1]
  stopifnot(!is.na(end), end > start + 1)
  eval(parse(text = qmd_lines[(start + 1):(end - 1)]), envir = .GlobalEnv)
}
run_qmd_chunk("state-national-calculation-functions")
run_qmd_chunk("state-national-output-functions")
source(here::here("functions", "testing", "evaluate_final_data.R"))

for (update_mode in c("Yes", "No")) {
  params <- list(year = "2024", single_year_update = update_mode)
  run_qmd_chunk("state-national-configuration")
  stopifnot(identical(single_year_update, update_mode))
}

single_year_update <- "Yes"
run_qmd_chunk("state-national-longitudinal-workflow")
single_year_update <- "No"
intermediate_dir <- tempfile("employment_test_intermediate_")
dir.create(intermediate_dir)
existing_years <- c("2014", "2024")
missing_intermediates <- tryCatch(
  {
    run_qmd_chunk("state-national-longitudinal-workflow")
    NULL
  },
  error = conditionMessage
)
stopifnot(
  !is.null(missing_intermediates),
  grepl("employment_state_national_2014.rds", missing_intermediates, fixed = TRUE),
  grepl("employment_state_national_2024.rds", missing_intermediates, fixed = TRUE)
)
unlink(intermediate_dir, recursive = TRUE)

n <- 120L
acs <- tibble(
  year = 2024L,
  statefip = rep(c("01", "02"), each = 60),
  age = 40L,
  gq = "Households under 1970 definition",
  empstat = rep(c(1L, 1L, 2L), 40),
  race = case_when(
    seq_len(n) <= 30 ~ "Black/African American",
    seq_len(n) == 31 ~ "American Indian or Alaska Native",
    TRUE ~ "White"
  ),
  hispan = c(rep("Not Hispanic", 91), rep("Hispanic", 29)),
  sex = rep(c("Male", "Female"), 60),
  diffcare = if_else(seq_len(n) <= 20, "Yes", "No"),
  diffsens = "No vision or hearing difficulty",
  diffmob = "No independent living difficulty",
  diffphys = "No ambulatory difficulty",
  diffrem = "No cognitive difficulty",
  perwt = rep(c(1, 2, 3, 4), 30)
)
for (i in 1:80) {
  acs[[paste0("repwtp", i)]] <- acs$perwt *
    if_else((seq_len(n) + i) %% 3 == 0, 1.1, 0.95)
}

excluded <- acs[1:3, ]
excluded$age[1] <- 24L
excluded$gq[2] <- "Group quarters"
excluded$statefip[3] <- "72"
acs_combined <- bind_rows(acs, excluded)
for (label in c(
  "state-national-population", "state-national-race",
  "state-national-gender", "state-national-disability"
)) {
  run_qmd_chunk(label)
}
clean <- acs_clean
stopifnot(nrow(clean) == n)

results <- calc_state_national(clean)
stopifnot(
  nrow(results$state) == 2,
  nrow(results$national) == 1,
  isTRUE(all.equal(
    results$national$share_employed,
    weighted.mean(acs$empstat == 1, acs$perwt)
  ))
)
state_black <- filter(
  results$state_subgroups,
  statefip == "01", subgroup_type == "race-ethnicity",
  subgroup == "Black, Non-Hispanic"
)
state_empty_hispanic <- filter(
  results$state_subgroups,
  statefip == "01", subgroup_type == "race-ethnicity", subgroup == "Hispanic"
)
stopifnot(
  state_black$sample_count == 30,
  isTRUE(all.equal(
    state_black$share_employed,
    weighted.mean(acs$empstat[1:30] == 1, acs$perwt[1:30])
  )),
  state_empty_hispanic$sample_count == 0,
  is.na(state_empty_hispanic$share_employed),
  is.na(state_empty_hispanic$share_employed_lb),
  is.na(state_empty_hispanic$share_employed_ub)
)
for (state in unique(acs$statefip)) {
  in_state <- acs$statefip == state
  stopifnot(isTRUE(all.equal(
    results$state$share_employed[results$state$statefip == state],
    weighted.mean(acs$empstat[in_state] == 1, acs$perwt[in_state])
  )))
}

subgroups <- results$national_subgroups
below_cutoff <- filter(subgroups, subgroup == "Hispanic")
at_cutoff <- filter(subgroups, subgroup == "Black, Non-Hispanic")
stopifnot(
  below_cutoff$sample_count == 29,
  is.na(below_cutoff$share_employed),
  is.na(below_cutoff$share_employed_lb),
  is.na(below_cutoff$share_employed_ub),
  at_cutoff$sample_count == 30,
  isTRUE(all.equal(
    at_cutoff$share_employed,
    weighted.mean(acs$empstat[1:30] == 1, acs$perwt[1:30])
  )),
  setequal(unique(subgroups$subgroup_type), c("race-ethnicity", "gender", "disability"))
)

reference <- survey::svrepdesign(
  data = clean,
  weights = ~perwt,
  repweights = as.matrix(clean[paste0("repwtp", 1:80)]),
  type = "JK1",
  scale = 4 / 80,
  rscales = rep(1, 80),
  mse = TRUE,
  combined.weights = TRUE
)
reference_ci <- confint(
  survey::svymean(~employed, reference), df = survey::degf(reference)
)[2, ]
stopifnot(isTRUE(all.equal(
  unname(reference_ci),
  unname(c(results$national$share_employed_lb, results$national$share_employed_ub))
)))
state_black_data <- filter(
  clean, statefip == "01", subgroup_race == "Black, Non-Hispanic"
)
state_black_design <- survey::svrepdesign(
  data = state_black_data,
  weights = ~perwt,
  repweights = as.matrix(state_black_data[paste0("repwtp", 1:80)]),
  type = "JK1",
  scale = 4 / 80,
  rscales = rep(1, 80),
  mse = TRUE,
  combined.weights = TRUE
)
state_black_reference_ci <- confint(
  survey::svymean(~employed, state_black_design),
  df = survey::degf(reference)
)[2, ]
stopifnot(isTRUE(all.equal(
  unname(state_black_reference_ci),
  unname(c(state_black$share_employed_lb, state_black$share_employed_ub))
)))

set.seed(2024)
large <- clean[rep(seq_len(nrow(clean)), length.out = 10060), ]
for (i in 1:80) {
  large[[paste0("repwtp", i)]] <- large$perwt * runif(nrow(large), 0.5, 1.5)
}
large_results <- calc_state_national(large)
large_reference <- survey::svrepdesign(
  data = large,
  weights = ~perwt,
  repweights = as.matrix(large[paste0("repwtp", 1:80)]),
  type = "JK1",
  scale = 4 / 80,
  rscales = rep(1, 80),
  mse = TRUE,
  combined.weights = TRUE
)
check_reference <- function(design, result) {
  reference_ci <- confint(
    survey::svymean(~employed, design), df = survey::degf(large_reference)
  )[2, ]
  stopifnot(isTRUE(all.equal(
    unname(reference_ci),
    unname(c(result$share_employed_lb, result$share_employed_ub))
  )))
}
check_reference(large_reference, large_results$national)
check_reference(
  subset(large_reference, statefip == "01"),
  filter(large_results$state, statefip == "01")
)
check_reference(
  subset(large_reference, subgroup_gender == "Female"),
  filter(large_results$national_subgroups, subgroup_type == "gender", subgroup == "Female")
)

missing_weight <- select(clean, -repwtp80)
stopifnot(inherits(try(calc_state_national(missing_weight), silent = TRUE), "try-error"))

outputs <- assemble_state_national_outputs(list(results))
stopifnot(
  nrow(outputs$state_all) == 2,
  identical(outputs$state_all$state, c("01", "02")),
  nrow(outputs$national_all) == 1,
  nrow(outputs$`state_race-ethnicity`) == 10,
  nrow(outputs$state_gender) == 6,
  nrow(outputs$state_disability) == 6,
  nrow(outputs$`national_race-ethnicity`) == 5,
  nrow(outputs$national_gender) == 3,
  nrow(outputs$national_disability) == 3,
  all(map_lgl(
    outputs[c(
      "state_race-ethnicity", "state_gender", "state_disability",
      "national_race-ethnicity", "national_gender", "national_disability"
    )],
    ~sum(.x$subgroup_type == "all" & .x$subgroup == "All") ==
      if ("state" %in% names(.x)) 2 else 1
  ))
)

years <- c(2014:2019, 2021:2024)
annual_results <- map2(
  rep(list(results), length(years)),
  years,
  ~map(.x, mutate, year = .y)
)
longitudinal <- assemble_state_national_outputs(annual_results)
final_outputs <- finalize_state_national_outputs(longitudinal)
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
cat("State and national employment calculation tests passed.\n")
