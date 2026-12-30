---
metric: Jobs paying a living wage
predictor: 02_jobs-paying-living-wages
pillar: Rewarding Work
metric_lead: [Kevin Werner, Kassandra Martincheck, Aaron R. Williams]
variables: [ratio_living_wage, ratio_living_wage_quality]
geographies:
  county: 2014-2025
  place: none
  state: 2014-2025
  national: 2014-2025
subgroups: [industry]
confidence_intervals: false
code:
  - jobs-paying-living-wages.qmd
  - jobs-paying-living-wages_industry.qmd
final_files:
  - data/final/living_wage_county_all_longitudinal.csv
  - data/final/living_wage_county_industry_longitudinal.csv
  - data/final/living_wage_state_all_longitudinal.csv
  - data/final/living_wage_state_industry_longitudinal.csv
  - data/final/living_wage_national_all_longitudinal.csv
  - data/final/living_wage_national_industry_longitudinal.csv
sources:
  - name: Quarterly Census of Employment and Wages (QCEW), county high-level files (they also have the state and national rows)
    provider: Bureau of Labor Statistics (BLS)
    vintage: 2014-2025 annual averages
    access: downloaded in code
    url: https://www.bls.gov/cew/downloadable-data-files.htm
  - name: Living Wage Calculator
    provider: Living Wage Institute (LWI, MIT)
    vintage: 2018 file, 2022 file, 2023 file, and Benchmark Series (delivered 2025-10-10)
    access: Box only, not publicly shareable
    url: https://livingwage.mit.edu/
  - name: Consumer Price Index for All Urban Consumers (CPI-U), annual averages
    provider: Bureau of Labor Statistics (BLS)
    vintage: 2014-2025
    access: hardcoded in the .qmd files
    url: https://www.bls.gov/regions/mid-atlantic/data/consumerpriceindexannualandsemiannual_table.htm
crosswalks: [geographic-crosswalks/data/county-populations.csv]
last_updated:
  date: 2026-12-30
  by: Manuel Alcalá Kovalski
---

## Summary
Average weekly wage of jobs in the county, from the Quarterly Census of Employment and Wages (QCEW), divided by the weekly living wage for one adult with two children, from the Living Wage Institute (LWI). A value above 1 means average pay covers the living wage. The industry file repeats the calculation for seven industry groups.

## Methodology
- **Numerator**: Quarterly Census of Employment and Wages (QCEW) annual average weekly wage for all jobs covered by unemployment insurance in the county, across private and government employers. QCEW counts jobs where they are located, and counts full- and part-time jobs alike ([BLS Handbook of Methods](https://www.bls.gov/opub/hom/cew/concepts.htm)). Zero wages and establishment counts are treated as missing.
- **Denominator**: the Living Wage Institute (LWI) hourly living wage for a household of one adult and two children, multiplied by 40 hours to get a weekly living wage.
- **Living wage years**: values are in nominal dollars of each year, to match QCEW wages. Years without their own LWI file are filled with the Consumer Price Index for All Urban Consumers (CPI-U):
  - 2014–2018: the 2018 file, adjusted to each year with the CPI-U
  - 2019–2022: the 2022 file, treated as 2022 dollars and adjusted to each earlier year by the CPI-U relative to 2022
  - 2023: the 2023 file, unadjusted
  - 2024: the LWI Benchmark Series file, unadjusted
  - 2025: the 2024 file, adjusted to 2025 with the CPI-U, because there is no 2025 LWI file
- **Geography**: QCEW and LWI values are matched by county Federal Information Processing Standards (FIPS) code. County-years present in only one source have no value. QCEW's "unknown or undefined" county (`999`) is dropped.
- **Industry groups**: the industry file uses QCEW supersector codes.
  - Goods Producing: `101`
  - Trade, Transit, Utilities: `1021`
  - Information Services: `1022`
  - Professional Services: `1023` (financial activities) and `1024` (professional and business services)
  - Education and Health: `1025`
  - Leisure and Other: `1026` (leisure and hospitality) and `1027` (other services)
  - Public Administration: all jobs at federal, state, and local government employers (QCEW [ownership codes](https://www.bls.gov/cew/classifications/ownerships/ownership-titles.htm) 1–3), not the QCEW public administration supersector
- **Combined groups**: for groups built from more than one code, the weekly wage is the simple average of the codes' weekly wages, and establishment counts are summed.
- **State and national pay**: comes from the state and national rows of the QCEW files, not from adding up counties, so it includes jobs in counties where BLS withholds wages. The combined groups use the same simple average as the counties. If BLS withholds one of the codes, the group is missing.
- **State and national living wage**: LWI only delivers county values. The state value is the average of its counties, weighted by population, and the national value is the average of the states, weighted by population. Connecticut's old counties keep their 2021 population as weights from 2022 on.

## Data quality flag
- `1`: annual average establishment count is 30 or more
- `3`: fewer than 30
- `2` is never assigned.
- Missing when the ratio is missing
- All file: 37,509 rows are `1` and 146 are `3`. Industry file: 228,776 are `1` and 49,121 are `3` (18 percent).
- State and national files: same rule. Every state has far more than 30 establishments in every group, so every value is `1`.

## Missing values
Most missing industry values are counties where BLS withholds wages to protect confidentiality.

All file (the `All` rows of the industry file are the same):
- Kalawao County, HI (15005): every year
- All nine Connecticut planning regions (09110–09190): 2022–2025, so there are no Connecticut values in those years
- Chugach and Copper River, AK (02063, 02066): 2020–2022
- 02270 and 46113 (2014, FIPS codes later replaced)
- Adams County, IA (19003): 2015 and 2018
- Eureka County, NV (32011): 2023

Industry file, counties missing per year:
- Information Services: 690–777 a year through 2023, 874 in 2024, 1,544 in 2025
- Leisure and Other: 341–396 a year through 2023, 510 in 2024, 901 in 2025
- Public Administration: 271–332 a year through 2021, 126–181 from 2022 on
- Professional Services: 248–339 a year through 2024, 682 in 2025
- Education and Health: 107–169 a year through 2024, 219 in 2025
- Goods Producing: 24–36 a year through 2024, 95 in 2025
- Trade, Transit, Utilities: 8–24 a year through 2024, 41 in 2025

State and national files: only the state industry file has missing values, because BLS withholds the wages. There are 38 of 4,896 rows: 5 in 2024 (all Information Services) and 33 in 2025 (21 of them Information Services). Connecticut has an overall state value in every year.

## Comparability across years
- The 2024 living wage comes from a different LWI product (the Benchmark Series) than 2023.
- The 2025 living wage is the 2024 file adjusted for inflation, so changes from 2024 to 2025 reflect wage growth and the CPI-U only.
- Within 2014–2018 and within 2019–2022, the living wage comes from one file, so changes within those blocks reflect wage growth and the CPI-U only.
- Public Administration has far fewer missing counties from 2022 on.
- Every industry has more missing counties in 2025 than in 2024.
