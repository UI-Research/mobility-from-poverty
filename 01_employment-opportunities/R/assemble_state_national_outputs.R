assemble_state_national_outputs <- function(annual_results) {
  state <- purrr::map_dfr(annual_results, "state") %>%
    rename(state = statefip) %>%
    select(year, state, share_employed, share_employed_lb, share_employed_ub, sample_count) %>%
    arrange(year, state)
  national <- purrr::map_dfr(annual_results, "national") %>%
    select(year, share_employed, share_employed_lb, share_employed_ub, sample_count) %>%
    arrange(year)
  state_subgroups <- purrr::map_dfr(annual_results, "state_subgroups") %>%
    rename(state = statefip) %>%
    select(year, state, subgroup_type, subgroup, share_employed,
           share_employed_lb, share_employed_ub, sample_count) %>%
    arrange(year, state, subgroup_type, subgroup)
  national_subgroups <- purrr::map_dfr(annual_results, "national_subgroups")
  state_all_subgroups <- state %>%
    mutate(subgroup_type = "all", subgroup = "All")
  national_all_subgroups <- national %>%
    mutate(subgroup_type = "all", subgroup = "All")

  subgroup_output <- function(type, overall, subgroups, state_level = FALSE) {
    output <- bind_rows(overall, filter(subgroups, subgroup_type == type))
    if (state_level) {
      output <- output %>%
        select(year, state, subgroup_type, subgroup, share_employed,
               share_employed_lb, share_employed_ub, sample_count) %>%
        arrange(year, state, subgroup_type, subgroup)
    } else {
      output <- output %>%
        select(year, subgroup_type, subgroup, share_employed,
               share_employed_lb, share_employed_ub, sample_count) %>%
        arrange(year, subgroup_type, subgroup)
    }
    output
  }

  list(
    state_all = state,
    national_all = national,
    `state_race-ethnicity` = subgroup_output(
      "race-ethnicity", state_all_subgroups, state_subgroups, state_level = TRUE
    ),
    state_gender = subgroup_output(
      "gender", state_all_subgroups, state_subgroups, state_level = TRUE
    ),
    state_disability = subgroup_output(
      "disability", state_all_subgroups, state_subgroups, state_level = TRUE
    ),
    `national_race-ethnicity` = subgroup_output(
      "race-ethnicity", national_all_subgroups, national_subgroups
    ),
    national_gender = subgroup_output(
      "gender", national_all_subgroups, national_subgroups
    ),
    national_disability = subgroup_output(
      "disability", national_all_subgroups, national_subgroups
    )
  )
}

finalize_state_national_outputs <- function(outputs) {
  add_quality <- function(data) {
    data %>%
      mutate(
        share_employed_quality = if_else(
          is.na(share_employed), NA_integer_, 1L
        )
      ) %>%
      select(-any_of(c("sample_count", "weighted_employed", "weighted_population")))
  }

  outputs <- purrr::map(outputs, add_quality)
  outputs$state_all <- outputs$state_all %>%
    select(year, state, share_employed, share_employed_lb,
           share_employed_ub, share_employed_quality)
  outputs$national_all <- outputs$national_all %>%
    select(year, share_employed, share_employed_lb,
           share_employed_ub, share_employed_quality)
  outputs$`state_race-ethnicity` <- outputs$`state_race-ethnicity` %>%
    select(all_of(c("year", "state", "subgroup_type", "subgroup", "share_employed",
                    "share_employed_lb", "share_employed_ub", "share_employed_quality")))
  outputs$state_gender <- outputs$state_gender %>%
    select(all_of(c("year", "state", "subgroup_type", "subgroup", "share_employed",
                    "share_employed_lb", "share_employed_ub", "share_employed_quality")))
  outputs$state_disability <- outputs$state_disability %>%
    select(all_of(c("year", "state", "subgroup_type", "subgroup", "share_employed",
                    "share_employed_lb", "share_employed_ub", "share_employed_quality")))
  outputs$`national_race-ethnicity` <- outputs$`national_race-ethnicity` %>%
    select(year, subgroup_type, subgroup, share_employed,
           share_employed_lb, share_employed_ub, share_employed_quality)
  outputs$national_gender <- outputs$national_gender %>%
    select(year, subgroup_type, subgroup, share_employed,
           share_employed_lb, share_employed_ub, share_employed_quality)
  outputs$national_disability <- outputs$national_disability %>%
    select(year, subgroup_type, subgroup, share_employed,
           share_employed_lb, share_employed_ub, share_employed_quality)
  outputs
}
