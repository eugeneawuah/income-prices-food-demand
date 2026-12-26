# Frozen cleaned data and analysis snapshot

These files are copied unchanged from the successful 21 November 2026 results folder of the author's archive. The cleaned components allow the supplied Stata workflow to begin before the merge without requiring the missing original Excel files. The final files are retained as reference snapshots.

## Contents

| File | Rows | Role |
| --- | ---: | --- |
| ICP_2017_Clean.dta | 195 | Food/household expenditure and price-level data; merge master |
| WDI_2017_Clean.dta | 215 | GDP per capita, population, urbanization and age dependency |
| Income_Groups_FY2018.dta | 218 | Historical FY2018 classification and grouped income category |
| Food_Demand_2017_Merged.dta | 195 | Merged data, relative food price and sample indicators |
| Food_Demand_2017_Final.dta | 195 | Final data: four logs and centred log GDP per capita, plus all original records |
| Food_Demand_2017_Final.csv | 195 | Original CSV export of the final dataset |

The estimation sample includes 171 economies: 26 low-, 87 middle- and 58 high-income economies. All 24 excluded observations are retained in the full dataset. The `main_sample` flag identifies complete, positive observations where required; `group_sample` additionally requires a valid historical income group.

### Variable dictionary

| Variable | Meaning |
| --- | --- |
| country_code, country_name, year | Economy ID, name and reference year (2017) |
| food_exp_pc, household_exp_pc | Food and household/NPISH PPP-based annual expenditure per capita |
| food_pli, household_pli | Price-level indices, World = 100 |
| gdp_pc_ppp | GDP per capita, PPP, constant 2021 international dollars |
| population, urban_pct, dependency_ratio | Total population; urban population share and dependency ratio, in percent |
| merge_wdi, merge_income | Stata merge status |
| income_class_fy18, income_group | FY2018 classification L/LM/UM/H; 1 = low, 2 = middle, 3 = high |
| relative_food_price | Food price index divided by household/NPISH consumption price index |
| main_sample, group_sample | Estimation and income-group sample flags |
| ln_food_exp_pc, ln_gdp_pc_ppp, ln_relative_food_price, ln_population | Natural logarithms |
| log_income_c | Log GDP per capita minus its mean in the main estimation sample |

### Provenance and reuse

Source: The World Bank, ICP 2021 (2017 revised), WDI and historical income classifications, with the underlying data providers credited in [06_References](../06_References/). Changes relative to the original source workbooks: reshaped four ICP and four WDI measures, retained the FY2018 classification, merged by country code, constructed ratios/logs and sample flags. The copied analysis snapshots are not altered during packaging. These are country-level data, not household or individual microdata. Source data retain their own attribution and terms.

### SHA-256 checksums

| File | SHA-256 |
| --- | --- |
| `ICP_2017_Clean.dta` | `3e7d6eec5ec311d41dc3467a7bfb1c6aba80b0c5c80c763f60713c819c69cc03` |
| `WDI_2017_Clean.dta` | `ba548ded3860766d7b7e77e5b35024156acdc8bb92bc58918cbb6a4c5e438d2b` |
| `Income_Groups_FY2018.dta` | `1a4c81716aa90697836837e6c1923295e2dbf1f1be371560517573a0aca09f0b` |
| `Food_Demand_2017_Merged.dta` | `eb49f98fa6a56e5ba5e1b5946e3b164719b296712023766c942e10453504b5f1` |
| `Food_Demand_2017_Final.dta` | `c3c47da2cea73cdfe267527e9b2ffd80085685bf2a956a49185f3927fd9f8c61` |
| `Food_Demand_2017_Final.csv` | `6fdf6a6cc65f8bf2b8f2f22f38ea4a43f772701b728861441a3463ae5bce5210` |
