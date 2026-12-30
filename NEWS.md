## v2026.03

- Regenerate the PUMA-to-county and PUMA-to-place crosswalks, fixing issues with the 2014 5-year crosswalk, Alaska geographies, and Doña Ana County naming, and re-render the employment and mobility metrics affected by these fixes (#612, #615).
- Add predictor-notes.md documentation for all 24 predictors and combine them into a single reference file (#614).
- Update school economic diversity to MEPS 2.0 data and adjust the quality measure for large district shifts (#646).
- Update air toxicity metric with 2020 data and a methodology change to use cancer risk only (#513).
- Add 2025 data for jobs paying a living wage (#640).
- Add 2023 data for the population per primary care physician (#643).
- Update debt in collections with new 2026 data (#641).
- Update the homeless student metric with 2023 school year data and restructure the underlying data files (#642).
- Add four new data quality checks and place-level technical specification rows (#597).

## v2026.02

- Update the repository structure to use numbered predictors instead of numbered domains (#595).
- Create new tests to improve data quality (#605), create functions to better validate metrics (#593), and validate geographic crosswalks (#519).
- Limit precision of combined data (#545). 
- Add 2019 data for annual improvement in English language arts (#501).
- Add 2024 data for share of infants with low birth weights (#512).
- Add 2024 data for deaths caused by injury per 100,000 people (#514).
- Add 2024 data for numbers of reported property crimes and reported violent crimes per 100,000 people (#517). 
- Add 2024 data for the number of juvenile arrests per 100,000 people (#518).

## v2026.01

- Continue migrating metrics into predictor-specific folders.
- Update share of adults ages 25 to 54 who are employed (#496).
- Update household income at 20th, 50th, and 80th percentiles (#494).
- Update number of affordable and available housing units per 100 households with low, very low, and extremely low incomes; and affordable housing units per 100 households w/ low, very low, and extremely low incomes (#505).
- Update number and share of public-school children who are ever homeless during the school year (#506).
- Update ratio of the share of total home values owned by a racial or ethnic group to the share of households of the same group (#499).
- Update share of the voting-age population who turns out to vote (#515).
- Remove medical debt metric because of changes in debt reporting (#560).
- Add tests against previous data on the Data Catalog (#557).

## v2025.02

- Begin migrating metrics into predictor-specific folders. 
- Add 2022 data for access to health services and improve the code for acquiring and processing the data (#528).
- Add 2023 data for number of membership associations per 10,000 people (#509).
- Migrate school economic diversity from Stata to R. Add data for 2022. (#414)
- Migrate jobs paying a living wage from Stata to R. Add data for 2015, 2016, 2017, 2019, 2020, and 2024. (#497) 
- Make minor programmatic improvements to descriptive representation (#272).
- Migrate debt in collections from Stata to R. Add county-level 2025 data and consolidate multi-year datasets. Add city-level data for 2019 and 2023. (#498)

