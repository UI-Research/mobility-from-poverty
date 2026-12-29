#' Pull variables from the Census API and automatically include population count (B01003_001E)
#'
#' @param year numeric year
#' @param vars character vector of variable names
#' @param geography character Census geography level (e.g., `"tract"`, `"county"`, `"place"`, `"state"`, `"us"`)
#' @param source character Census API dataset name (e.g., `"acs/acs5/profile"`)
#'
#' @return A tibble of census data by time and geography
#' 
get_vars <- function(year, vars, geography, source) {
  
  # 50 states and DC (the excluded FIPS codes are unassigned)
  state_fips <- paste0("state:", sprintf("%02d", setdiff(1:56, c(3, 7, 14, 43, 52))))
  
  # state and national totals are requested directly, without a state filter
  if (geography %in% c("state", "us")) {
    
    region <- paste0(geography, ":*")
    
    population <- getCensus(name = "acs/acs5", vars = "B01003_001E", region = region, vintage = year)
    acs_profile <- getCensus(name = source, vars = vars, region = region, vintage = year)
    combined_data <- left_join(population, acs_profile, by = geography)
    
    # drop Puerto Rico
    if (geography == "state") {
      combined_data <- filter(combined_data, state != "72")
    }
    
    return(as_tibble(combined_data))
    
  }
  
  # pull the total population for tracts and counties
  population <- map_df(state_fips, ~getCensus(name = "acs/acs5",
                                              vars = "B01003_001E", # TOTAL POPULATION 
                                              region = paste0(geography, ":*"),
                                              regionin = .x,
                                              vintage = year))
  
  acs_profile <- map_df(state_fips, ~getCensus(name = source,
                                               vars = vars, 
                                               region = paste0(geography, ":*"),
                                               regionin = .x,
                                               vintage = year))
  
  if (geography == "tract") {
    
    combined_data <- left_join(population, acs_profile, by = c("state", "county", "tract"))
    
  } else if (geography == "county") {
    
    combined_data <- left_join(population, acs_profile, by = c("state", "county"))
    
  } else if (geography == "place") {
    
    combined_data <- left_join(population, acs_profile, by = c("state", "place"))
    
  }
    
  return(as_tibble(combined_data))
  
}