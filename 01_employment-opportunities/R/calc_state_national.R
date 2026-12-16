prepare_state_national <- function(acs) {
  acs %>%
    filter(
      age >= 25, age <= 54,
      gq %in% c(
        "Households under 1970 definition",
        "Additional households under 1990 definition",
        "Additional households under 2000 definition"
      ),
      statefip != "72"
    ) %>%
    mutate(
      employed = if_else(empstat == 0, NA, empstat == 1),
      subgroup_race = case_when(
        hispan != "Not Hispanic" ~ "Hispanic",
        race == "White" ~ "White, Non-Hispanic",
        race == "Black/African American" ~ "Black, Non-Hispanic",
        !race %in% c("Black/African American", "White") ~ "Other Races and Ethnicities"
      ),
      subgroup_gender = case_when(
        sex == "Male" ~ "Male",
        sex == "Female" ~ "Female"
      ),
      subgroup_disability = case_when(
        diffrem == "Has cognitive difficulty" |
          diffphys == "Has ambulatory difficulty" |
          diffmob == "Has independent living difficulty" |
          diffsens == "Has vision or hearing difficulty" |
          diffcare == "Yes" ~ "With Disability",
        TRUE ~ "Without Disability"
      )
    )
}

calc_state_national <- function(acs) {
  repweight_names <- paste0("repwtp", 1:80)
  stopifnot(
    nrow(acs) > 0,
    all(repweight_names %in% names(acs)),
    dplyr::n_distinct(acs$year) == 1,
    !anyNA(acs[c("year", "statefip", "employed", "perwt", repweight_names)])
  )

  subgroup_columns <- c(
    "race-ethnicity" = "subgroup_race",
    "gender" = "subgroup_gender",
    "disability" = "subgroup_disability"
  )
  for (type in names(subgroup_columns)) {
    column <- subgroup_columns[[type]]
    missing_count <- sum(is.na(acs[[column]]))
    if (missing_count > 0) {
      warning(type, ": excluding ", missing_count, " records with missing subgroup values")
    }
  }

  groups <- c(
    list(state = as.character(acs$statefip), national = rep("All", nrow(acs))),
    lapply(acs[unname(subgroup_columns)], as.character),
    lapply(acs[unname(subgroup_columns)], function(subgroup) {
      paste(acs$statefip, subgroup, sep = "\r")
    })
  )
  names(groups) <- c(
    "state", "national", names(subgroup_columns),
    paste0("state_", names(subgroup_columns))
  )
  levels <- lapply(groups, function(x) sort(unique(x[!is.na(x)])))
  group_ids <- Map(match, groups, levels)
  totals <- lapply(levels, function(x) matrix(0, nrow = length(x), ncol = 81))
  employed_totals <- lapply(totals, function(x) x)
  counts <- lapply(levels, function(x) integer(length(x)))

  # Compact QR updates preserve the rank used by survey::degf() without
  # constructing a full person-by-replicate survey design in memory.
  qr_rows <- NULL
  chunk_size <- 10000L
  for (start in seq.int(1L, nrow(acs), by = chunk_size)) {
    rows <- start:min(start + chunk_size - 1L, nrow(acs))
    replicate_weights <- as.matrix(acs[rows, repweight_names])
    qr_input <- rbind(qr_rows, replicate_weights)
    qr_update <- qr(qr_input, LAPACK = TRUE)
    qr_rows <- qr.R(qr_update)[, order(qr_update$pivot), drop = FALSE]
    weights <- cbind(acs$perwt[rows], replicate_weights)
    employed <- acs$employed[rows]

    for (name in names(groups)) {
      ids <- group_ids[[name]][rows]
      included <- !is.na(ids)
      sums <- rowsum(weights[included, , drop = FALSE], ids[included])
      indexes <- as.integer(rownames(sums))
      totals[[name]][indexes, ] <- totals[[name]][indexes, , drop = FALSE] + sums
      counts[[name]] <- counts[[name]] + tabulate(ids[included], nbins = length(levels[[name]]))
      employed_rows <- included & employed
      if (any(employed_rows)) {
        sums <- rowsum(weights[employed_rows, , drop = FALSE], ids[employed_rows])
        indexes <- as.integer(rownames(sums))
        employed_totals[[name]][indexes, ] <-
          employed_totals[[name]][indexes, , drop = FALSE] + sums
      }
    }
  }

  df <- qr(qr_rows, tol = 1e-5)$rank - 1
  stopifnot(df > 0)
  calculate <- function(name) {
    denominator <- totals[[name]]
    numerator <- employed_totals[[name]]
    eligible <- counts[[name]] >= 30
    stopifnot(all(denominator[eligible, , drop = FALSE] > 0))
    estimates <- rep(NA_real_, nrow(denominator))
    lower <- upper <- estimates
    if (any(eligible)) {
      estimates[eligible] <- numerator[eligible, 1] / denominator[eligible, 1]
      replicate_estimates <- numerator[eligible, -1, drop = FALSE] /
        denominator[eligible, -1, drop = FALSE]
      variance <- (4 / 80) * rowSums((replicate_estimates - estimates[eligible])^2)
      margin <- qt(0.975, df = df) * sqrt(variance)
      lower[eligible] <- pmax(estimates[eligible] - margin, 0)
      upper[eligible] <- pmin(estimates[eligible] + margin, 1)
    }
    tibble(
      year = acs$year[1],
      group = levels[[name]],
      share_employed = estimates,
      sample_count = counts[[name]],
      weighted_employed = numerator[, 1],
      weighted_population = denominator[, 1],
      share_employed_lb = lower,
      share_employed_ub = upper
    )
  }

  state <- calculate("state") %>% rename(statefip = group)
  national <- calculate("national") %>% select(-group)
  national_subgroups <- purrr::map_dfr(names(subgroup_columns), function(type) {
    calculate(type) %>%
      rename(subgroup = group) %>%
      mutate(subgroup_type = type, .before = subgroup)
  })

  states <- sort(unique(as.character(acs$statefip)))
  subgroup_levels <- list(
    `race-ethnicity` = c(
      "Black, Non-Hispanic", "Hispanic", "Other Races and Ethnicities",
      "White, Non-Hispanic"
    ),
    gender = c("Female", "Male"),
    disability = c("With Disability", "Without Disability")
  )
  state_subgroups <- purrr::imap_dfr(subgroup_columns, function(column, type) {
    name <- paste0("state_", type)
    calculate(name) %>%
      tidyr::separate(
        group,
        into = c("statefip", "subgroup"),
        sep = "\r",
        remove = TRUE
      ) %>%
      mutate(subgroup_type = type, .before = subgroup) %>%
      right_join(
        tidyr::expand_grid(
          year = acs$year[1],
          statefip = states,
          subgroup_type = type,
          subgroup = subgroup_levels[[type]]
        ),
        by = c("year", "statefip", "subgroup_type", "subgroup")
      ) %>%
      mutate(sample_count = tidyr::replace_na(sample_count, 0L))
  })

  list(
    state = state,
    national = national,
    state_subgroups = state_subgroups,
    national_subgroups = national_subgroups
  )
}
