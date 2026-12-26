* INCOME, PRICES AND FOOD DEMAND: MAIN REPLICATION
* Adapted from the author's original master do-file and successful 21 Nov 2026 log.
* Econometric commands unchanged. Adaptations: relative paths, frozen-input option,
* sample guards, and final formatting loop from the successful log.
* Run from the root of the repository; do not run selected lines.
clear all
set more off
set linesize 120
args input_mode
if "`input_mode'" == "" local input_mode "clean"
if !inlist("`input_mode'", "clean", "raw") {
    display as error "Input mode must be clean or raw."
    exit 198
}
local data_dir "01_Raw_Data"
local prepared_dir "02_Cleaned_Data"
local out_dir "Replication_Output"
capture mkdir "`out_dir'"
capture log close master_results
log using "`out_dir'/Full_Replication_Log.txt", text replace name(master_results)

* One-time package dependency: estout/esttab. No Java is used.
capture which esttab
if _rc {
    ssc install estout
}
* Close output RTF documents in Word before running this do-file.
* Remove only the generated combined report so reruns do not duplicate tables.
capture erase "`out_dir'/Food_Demand_2017_All_Tables.rtf"
if _rc != 0 & _rc != 601 {
    display as error "Close Food_Demand_2017_All_Tables.rtf in Word and rerun."
    exit 603
}

* Formatting helpers only: the analyses and their exports appear below.
capture program drop fd_data_table
program define fd_data_table
    syntax varlist, NAME(name) TITLE(string) DIR(string) [NOTE(string)]
    quietly ds `varlist', has(type numeric)
    local nums `r(varlist)'
    quietly ds `varlist', has(type string)
    local strs `r(varlist)'
    tempvar rowlabel rowid
    generate str244 `rowlabel' = ""
    foreach v of local strs {
        replace `rowlabel' = `rowlabel' + cond(`rowlabel' == "", "", " | ") + `v'
    }
    generate str20 `rowid' = "row" + string(_n)
    local labels
    forvalues i = 1/`=_N' {
        local label = `rowlabel'[`i']
        if "`label'" == "" local label "Row `i'"
        local labels `"`labels' row`i' "`label'""'
    }
    local headings
    local formats
    foreach v of local nums {
        local heading : variable label `v'
        if "`heading'" == "" local heading "`v'"
        local headings `"`headings' "`heading'""'
        local fmt "3"
        if inlist("`v'","N","df_num","df_den","percentile","count") local fmt "0"
        * Four decimals reduce rounding of small p-values and influence measures.
        if inlist("`v'","cooks_d","leverage") local fmt "4"
        if "`v'" == "p_value" local fmt "%9.3g"
        local formats "`formats' `fmt'"
    }
    tempname tab
    mkmat `nums', matrix(`tab') rownames(`rowid')
    local destination "`dir'/Food_Demand_2017_All_Tables.rtf"
    local report_title "`title'"
    if fileexists("`destination'") local report_title "\page `title'"
    esttab matrix(`tab', fmt(`formats')) using "`dir'/Table_`name'.rtf", ///
        replace rtf nomtitles nonumbers noobs coeflabels(`labels') ///
        collabels(`headings') title("`title'") addnotes("`note'") ///
        varwidth(36) modelwidth(9)
    esttab matrix(`tab', fmt(`formats')) using "`destination'", ///
        append rtf nomtitles nonumbers noobs coeflabels(`labels') ///
        collabels(`headings') title("`report_title'") addnotes("`note'") ///
        varwidth(36) modelwidth(9)
end

capture program drop fd_reg_table
program define fd_reg_table
    syntax, NAME(name) TITLE(string) MODELS(string) DIR(string) [QUADRATIC]
    local stored
    local titles
    local j = 0
    foreach model of local models {
        local ++j
        quietly estimates use "`dir'/`model'.ster"
        estimates store FD_export`j'
        local stored "`stored' FD_export`j'"
        local heading "`model'"
        if "`model'" == "Quadratic" local heading "Quadratic income"
        if "`model'" == "Group1" local heading "Low income"
        if "`model'" == "Group2" local heading "Middle income"
        if "`model'" == "Group3" local heading "High income"
        local titles `"`titles' "`heading'""'
    }
    local coefficient_order "ln_gdp_pc_ppp ln_relative_food_price ln_population urban_pct dependency_ratio _cons"
    if "`quadratic'" != "" {
        local coefficient_order "log_income_c c.log_income_c#c.log_income_c ln_relative_food_price ln_population urban_pct dependency_ratio _cons"
        local model_count : word count `models'
        if `model_count' > 1 local coefficient_order "ln_gdp_pc_ppp `coefficient_order'"
    }
    local notes "Dependent variable: log food expenditure per capita. Robust HC1 standard errors in parentheses."
    if "`quadratic'" != "" {
        local notes "`notes' Centred log income measures elasticity at the centering point; its square determines how elasticity changes with income."
    }
    esttab `stored' using "`dir'/Table_`name'.rtf", ///
        replace rtf title("`title'") mtitles(`titles') ///
        b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
        order(`coefficient_order') ///
        coeflabels(ln_gdp_pc_ppp "Log GDP per capita" ///
              log_income_c "Centred log GDP per capita" ///
              c.log_income_c#c.log_income_c "Centred log GDP per capita squared" ///
              ln_relative_food_price "Log relative food price" ///
              ln_population "Log population" urban_pct "Urban population (%)" ///
              dependency_ratio "Age dependency ratio (%)" _cons "Constant") ///
        stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
        nonumbers addnotes("`notes'") varwidth(36) modelwidth(13)
    esttab `stored' using "`dir'/Food_Demand_2017_All_Tables.rtf", ///
        append rtf title("\page `title'") mtitles(`titles') ///
        b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
        order(`coefficient_order') ///
        coeflabels(ln_gdp_pc_ppp "Log GDP per capita" ///
              log_income_c "Centred log GDP per capita" ///
              c.log_income_c#c.log_income_c "Centred log GDP per capita squared" ///
              ln_relative_food_price "Log relative food price" ///
              ln_population "Log population" urban_pct "Urban population (%)" ///
              dependency_ratio "Age dependency ratio (%)" _cons "Constant") ///
        stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
        nonumbers addnotes("`notes'") varwidth(36) modelwidth(13)
end


* 1. PREPARE AND MERGE THE ORIGINAL DOWNLOADS
if "`input_mode'" == "raw" {
    * Verify the three required original source workbooks before importing.
    foreach source in "P_Data_Extract_From_ICP_2021 (1).xlsx" ///
        "P_Data_Extract_From_World_Development_Indicators (2).xlsx" "OGHIST_2026_10_08.xlsx" {
        capture confirm file "`data_dir'/`source'"
        if _rc {
            display as error "Missing input: `data_dir'/`source'"
            exit 601
        }
    }
    import excel "`data_dir'/P_Data_Extract_From_ICP_2021 (1).xlsx", sheet("Data") firstrow clear
    describe
    list in 1/8, abbreviate(24)
    list in -5/l, abbreviate(24)
    * 1. Remove blank and source-note rows
    drop if strtrim(CountryCode) == ""

    * 2. Rename key variables
    rename CountryName country_name
    rename CountryCode country_code

    * 3. Convert 2017 values from text to numbers
    replace YR2017 = "" if strtrim(YR2017) == ".."
    destring YR2017, replace
    rename YR2017 value

    * 4. Identify each of the four ICP measures
    generate str24 measure = ""

    replace measure = "food_exp_pc" if ///
        ClassificationCode == "PCAP.PP" & SeriesCode == "1101000"

    replace measure = "household_exp_pc" if ///
        ClassificationCode == "PCAP.PP" & SeriesCode == "9100000"

    replace measure = "food_pli" if ///
        ClassificationCode == "PX.WL" & SeriesCode == "1101000"

    replace measure = "household_pli" if ///
        ClassificationCode == "PX.WL" & SeriesCode == "9100000"

    * Check that every row has a recognised measure
    assert measure != ""

    * Check that each country-measure combination is unique
    isid country_code measure

    * 5. Keep the variables needed for reshaping
    keep country_code country_name measure value

    * 6. Create a separate column for each measure
    generate double food_exp_pc = value if measure == "food_exp_pc"
    generate double household_exp_pc = value if measure == "household_exp_pc"
    generate double food_pli = value if measure == "food_pli"
    generate double household_pli = value if measure == "household_pli"

    * 7. Bring the four columns onto one row per country
    collapse (max) food_exp_pc household_exp_pc food_pli household_pli, ///
        by(country_code country_name)

    generate int year = 2017

    order country_code country_name year food_exp_pc ///
        household_exp_pc food_pli household_pli

    * 8. Check the result
    isid country_code
    count

    misstable summarize food_exp_pc household_exp_pc food_pli household_pli

    list if country_code == "ALB", noobs
    save "`out_dir'/ICP_2017_Clean.dta", replace

    * BEGIN WDI PREPARATION
    import excel "`data_dir'/P_Data_Extract_From_World_Development_Indicators (2).xlsx", sheet("Data") firstrow clear
    describe
    list in 1/8, abbreviate(24)
    list in -5/l, abbreviate(24)
    * 1. Remove blank and source-note rows
    drop if strtrim(CountryCode) == ""

    * 2. Rename country identifiers
    rename CountryName country_name
    rename CountryCode country_code

    * 3. Convert 2017 values to numbers
    replace YR2017 = "" if strtrim(YR2017) == ".."
    destring YR2017, replace
    rename YR2017 value

    * 4. Identify the four WDI variables
    generate str24 measure = ""

    replace measure = "gdp_pc_ppp" if SeriesCode == "NY.GDP.PCAP.PP.KD"
    replace measure = "population" if SeriesCode == "SP.POP.TOTL"
    replace measure = "urban_pct" if SeriesCode == "SP.URB.TOTL.IN.ZS"
    replace measure = "dependency_ratio" if SeriesCode == "SP.POP.DPND"

    assert measure != ""
    isid country_code measure

    * 5. Create separate columns
    generate double gdp_pc_ppp = value if measure == "gdp_pc_ppp"
    generate double population = value if measure == "population"
    generate double urban_pct = value if measure == "urban_pct"
    generate double dependency_ratio = value if measure == "dependency_ratio"

    * 6. Bring the variables onto one row per country
    collapse (max) gdp_pc_ppp population urban_pct dependency_ratio, ///
        by(country_code country_name)

    generate int year = 2017

    order country_code country_name year gdp_pc_ppp ///
        population urban_pct dependency_ratio

    * 7. Check the prepared data
    isid country_code
    count
    misstable summarize gdp_pc_ppp population urban_pct dependency_ratio
    list if country_code == "ALB", noobs

    * 8. Save the prepared WDI file
    save "`out_dir'/WDI_2017_Clean.dta", replace
    * BEGIN INCOME CLASSIFICATION PREPARATION
    import excel "`data_dir'/OGHIST_2026_10_08.xlsx", sheet("Country Analytical History") allstring clear

    * Retain country identifiers and the FY18 classification
    keep A B AF
    rename A country_code
    rename B classification_country_name
    rename AF income_class_fy18
    assert strtrim(income_class_fy18[5]) == "FY18"

    * Remove extra spaces
    replace country_code = strtrim(country_code)
    replace income_class_fy18 = strtrim(income_class_fy18)

    * Retain classified economies with three-letter codes
    keep if strlen(country_code) == 3 & ///
        inlist(income_class_fy18, "L", "LM", "UM", "H")

    * Create our three analysis groups
    generate byte income_group = .
    replace income_group = 1 if income_class_fy18 == "L"
    replace income_group = 2 if inlist(income_class_fy18, "LM", "UM")
    replace income_group = 3 if income_class_fy18 == "H"

    label define income_group_labels 1 "Low income" ///
        2 "Middle income" 3 "High income", replace
    label values income_group income_group_labels

    * Check and save
    isid country_code
    tabulate income_group
    list if inlist(country_code, "GHA", "TUR", "USA"), noobs

    save "`out_dir'/Income_Groups_FY2018.dta", replace
}
else {
    * These are the exact cleaned components retained from the successful run.
    foreach source in ICP_2017_Clean WDI_2017_Clean Income_Groups_FY2018 {
        capture confirm file "`prepared_dir'/`source'.dta"
        if _rc {
            display as error "Missing cleaned file: `prepared_dir'/`source'.dta"
            exit 601
        }
        copy "`prepared_dir'/`source'.dta" "`out_dir'/`source'.dta", replace
    }
}

* BEGIN MERGING THE THREE DATASETS

* 1. Open the prepared ICP dataset
use "`out_dir'/ICP_2017_Clean.dta", clear

* 2. Attach WDI variables using country code
merge 1:1 country_code using ///
    "`out_dir'/WDI_2017_Clean.dta", ///
    keepusing(gdp_pc_ppp population urban_pct dependency_ratio) ///
    keep(master match) generate(merge_wdi)

tabulate merge_wdi

* 3. Attach historical income groups
merge 1:1 country_code using ///
    "`out_dir'/Income_Groups_FY2018.dta", ///
    keepusing(income_class_fy18 income_group) ///
    keep(master match) generate(merge_income)

tabulate merge_income

* 4. Construct relative food prices
generate double relative_food_price = food_pli / household_pli ///
    if !missing(food_pli, household_pli) & household_pli > 0

* 5. Identify complete observations for the agreed model
generate byte main_sample = ///
    !missing(food_exp_pc, gdp_pc_ppp, relative_food_price, ///
    population, urban_pct, dependency_ratio) ///
    & food_exp_pc > 0 & gdp_pc_ppp > 0 ///
    & relative_food_price > 0 & population > 0

* 6. Identify observations also usable for group comparisons
generate byte group_sample = main_sample == 1 & !missing(income_group)

* 7. Check the merged dataset
isid country_code
count
count if main_sample == 1
if r(N) != 171 {
    display as error "Estimation sample differs from the verified 171; inspect data versions before proceeding."
    exit 459
}
assert _N == 195
quietly count if group_sample == 1 & income_group == 1
assert r(N) == 26
quietly count if group_sample == 1 & income_group == 2
assert r(N) == 87
quietly count if group_sample == 1 & income_group == 3
assert r(N) == 58
tabulate income_group if group_sample == 1

list country_code country_name food_exp_pc gdp_pc_ppp ///
    relative_food_price income_group if country_code == "ALB", noobs

* 8. Save the merged dataset, retaining missing observations
save "`out_dir'/Food_Demand_2017_Merged.dta", replace
* BEGIN REGRESSION PREPARATION AND ANALYSIS
use "`out_dir'/Food_Demand_2017_Merged.dta", clear

* 1. Construct natural logarithms
generate double ln_food_exp_pc = ln(food_exp_pc) ///
    if food_exp_pc > 0 & !missing(food_exp_pc)

generate double ln_gdp_pc_ppp = ln(gdp_pc_ppp) ///
    if gdp_pc_ppp > 0 & !missing(gdp_pc_ppp)

generate double ln_relative_food_price = ln(relative_food_price) ///
    if relative_food_price > 0 & !missing(relative_food_price)

generate double ln_population = ln(population) ///
    if population > 0 & !missing(population)

* 2. Save the final dataset with regression variables
save "`out_dir'/Food_Demand_2017_Final.dta", replace



* 2. DESCRIPTIVE TABLES: unweighted statistics across economies
tempname desc
postfile `desc' str16 sample str32 variable double N mean sd min median max ///
    using "`out_dir'/Descriptive_Statistics.dta", replace
foreach g in 0 1 2 3 {
    local subset "main_sample == 1"
    local sample_name "All"
    if `g' > 0 {
        local subset "group_sample == 1 & income_group == `g'"
        local sample_name "Group`g'"
    }
    foreach v in food_exp_pc gdp_pc_ppp relative_food_price population urban_pct dependency_ratio {
        quietly summarize `v' if `subset', detail
        post `desc' ("`sample_name'") ("`v'") (r(N)) (r(mean)) (r(sd)) (r(min)) (r(p50)) (r(max))
    }
}
postclose `desc'
preserve
use "`out_dir'/Descriptive_Statistics.dta", clear
export delimited using "`out_dir'/Descriptive_Statistics.csv", replace
list, noobs sepby(sample)
restore
preserve
* Tables 1-2. Descriptive statistics (already computed by the master file).
use "`out_dir'/Descriptive_Statistics.dta", clear
foreach statistic in mean sd min median max {
    replace `statistic' = `statistic'/1000000 if variable == "population"
}
generate str90 variable_name = variable
replace variable_name = "Food expenditure per capita (PPP-based US$)" if variable == "food_exp_pc"
replace variable_name = "GDP per capita (constant 2021 international dollars)" if variable == "gdp_pc_ppp"
replace variable_name = "Relative food price" if variable == "relative_food_price"
replace variable_name = "Population (millions)" if variable == "population"
replace variable_name = "Urban population (%)" if variable == "urban_pct"
replace variable_name = "Age dependency ratio (%)" if variable == "dependency_ratio"
label variable variable_name "Variable"
label variable N "N"
label variable mean "Mean"
label variable sd "Std. deviation"
label variable min "Minimum"
label variable median "Median"
label variable max "Maximum"
tempfile desc_labels
save `desc_labels', replace
keep if sample == "All"
fd_data_table variable_name N mean sd min median max, dir("`out_dir'") name(desc_all) ///
    title("Table 1. Descriptive statistics: full estimation sample") ///
    note("Unweighted statistics across economies. Monetary measures retain their respective source units and price bases; relative food price is food PLI divided by household-consumption PLI.")
use `desc_labels', clear
keep if sample != "All"
generate str16 income_group = sample
replace income_group = "Low income" if sample == "Group1"
replace income_group = "Middle income" if sample == "Group2"
replace income_group = "High income" if sample == "Group3"
label variable income_group "Income group"
fd_data_table income_group variable_name N mean sd, dir("`out_dir'") name(desc_groups) ///
    title("Table 2. Descriptive statistics by income group")
restore

twoway (scatter ln_food_exp_pc ln_gdp_pc_ppp if main_sample == 1) ///
    (lfit ln_food_exp_pc ln_gdp_pc_ppp if main_sample == 1), ///
    xtitle("Log GDP per capita, PPP") ytitle("Log food expenditure per capita, PPP") ///
    legend(order(1 "Economies" 2 "Fitted line")) ///
    note("2017; unweighted, unadjusted association across economies") name(food_income, replace)
graph save food_income "`out_dir'/Food_Income_2017.gph", replace
graph export "`out_dir'/Food_Income_2017.png", name(food_income) width(2400) replace

* 3. MAIN MODELS: same complete-case sample, robust HC1 standard errors
regress ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ///
    ln_population urban_pct dependency_ratio if main_sample == 1, vce(robust)
estimates store Baseline
estimates save "`out_dir'/Baseline.ster", replace
scalar full_base_income = _b[ln_gdp_pc_ppp]
scalar full_base_price = _b[ln_relative_food_price]

* Export the baseline immediately after estimating and saving it.
fd_reg_table, name(Baseline) title("Table 3a. Baseline food-demand regression") ///
    models("Baseline") dir("`out_dir'")


quietly summarize ln_gdp_pc_ppp if main_sample == 1, meanonly
scalar income_center = r(mean)
generate double log_income_c = ln_gdp_pc_ppp - scalar(income_center)
display "Log-income centering constant: " scalar(income_center)

regress ln_food_exp_pc c.log_income_c##c.log_income_c ///
    ln_relative_food_price ln_population urban_pct dependency_ratio ///
    if main_sample == 1, vce(robust)
estimates store Quadratic
estimates save "`out_dir'/Quadratic.ster", replace
scalar full_quad_curve = _b[c.log_income_c#c.log_income_c]
scalar full_quad_price = _b[ln_relative_food_price]

* Export the quadratic model and the comparison table here.
fd_reg_table, name(Quadratic) title("Table 3b. Quadratic income model") ///
    models("Quadratic") dir("`out_dir'") quadratic
fd_reg_table, name(Baseline_Quadratic) title("Table 3c. Baseline and quadratic income models") ///
    models("Baseline Quadratic") dir("`out_dir'") quadratic
estimates restore Quadratic


tempname tests
postfile `tests' str48 test double statistic df_num df_den p_value ///
    using "`out_dir'/Model_Tests.dta", replace
test c.log_income_c#c.log_income_c
post `tests' ("Quadratic income term equals zero") (r(F)) (r(df)) (r(df_r)) (r(p))

* Elasticities are d(log food expenditure)/d(log income).
* Report percentiles, not income-group mean effects.
quietly summarize log_income_c if e(sample), detail
local income25 = r(p25)
local income50 = r(p50)
local income75 = r(p75)
margins, dydx(log_income_c) at(log_income_c=(`income25' `income50' `income75')) ///
    saving("`out_dir'/Income_Elasticities.dta", replace)
matrix elasticities = r(table)
marginsplot, xtitle("Income percentile") ///
    xlabel(`income25' "25th" `income50' "50th" `income75' "75th") ///
    ytitle("Estimated income elasticity") yline(0) ///
    title("Income elasticity at selected income levels") ///
    note("Quadratic model; pointwise 95% confidence intervals") name(income_elasticity, replace)
graph save income_elasticity "`out_dir'/Income_Elasticities.gph", replace
graph export "`out_dir'/Income_Elasticities.png", name(income_elasticity) width(2400) replace
tempname elas
postfile `elas' double percentile centered_log_income gdp_pc_ppp elasticity se p_value ci_low ci_high ///
    using "`out_dir'/Income_Elasticities_Table.dta", replace
local j = 0
foreach q in 25 50 75 {
    local ++j
    local point = `income`q''
    post `elas' (`q') (`point') (exp(`point'+scalar(income_center))) ///
        (elasticities[1,`j']) (elasticities[2,`j']) (elasticities[4,`j']) ///
        (elasticities[5,`j']) (elasticities[6,`j'])
}
postclose `elas'
preserve
* Table 6. Elasticities from the quadratic model.
use "`out_dir'/Income_Elasticities_Table.dta", clear
label variable percentile "Income percentile"
label variable gdp_pc_ppp "GDP per capita, PPP"
label variable elasticity "Income elasticity"
label variable se "Robust SE"
label variable p_value "p-value"
label variable ci_low "95% CI: lower"
label variable ci_high "95% CI: upper"
fd_data_table percentile gdp_pc_ppp elasticity se p_value ci_low ci_high, dir("`out_dir'") name(elasticities) ///
    title("Table 6. Income elasticities at selected income percentiles") ///
    note("Quadratic log-income model. Pointwise delta-method confidence intervals; percentiles refer to the pooled estimation sample, not income-group means.")
restore


foreach g in 1 2 3 {
    regress ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ///
        ln_population urban_pct dependency_ratio ///
        if group_sample == 1 & income_group == `g', vce(robust)
    estimates store Group`g'
    estimates save "`out_dir'/Group`g'.ster", replace
    fd_reg_table, name(Group`g') title("Food demand: income group `g' (1=low, 2=middle, 3=high)") ///
        models("Group`g'") dir("`out_dir'")
}
fd_reg_table, name(Income_Groups) title("Table 4. Food demand by income group") ///
    models("Group1 Group2 Group3") dir("`out_dir'")


label variable urban_pct "Urban population (%)"
label variable dependency_ratio "Age dependency ratio (%)"
label variable ln_gdp_pc_ppp "Log GDP per capita"
label variable ln_relative_food_price "Log relative food price"
label variable ln_population "Log population"
* 4. H3: fully interacted model reproduces separate-group point estimates.
* Pooled HC1 degrees-of-freedom adjustment differs from separate regressions.
regress ln_food_exp_pc ib1.income_group##c.(ln_gdp_pc_ppp ///
    ln_relative_food_price ln_population urban_pct dependency_ratio) ///
    if group_sample == 1, vce(robust)
estimates store GroupComparison
test (2.income_group#c.ln_gdp_pc_ppp = 0) (3.income_group#c.ln_gdp_pc_ppp = 0)
post `tests' ("All three income slopes equal") (r(F)) (r(df)) (r(df_r)) (r(p))
scalar h3_F = r(F)
scalar h3_df = r(df)
scalar h3_dfr = r(df_r)
scalar h3_p = r(p)
tempname joint
postfile `joint' str48 test double statistic df_num df_den p_value ///
    using "`out_dir'/H3_Joint_Test.dta", replace
post `joint' ("All three income slopes equal") (scalar(h3_F)) (scalar(h3_df)) (scalar(h3_dfr)) (scalar(h3_p))
postclose `joint'

estimates save "`out_dir'/GroupComparison.ster", replace
esttab GroupComparison using "`out_dir'/Table_H3_Interaction_Appendix.rtf", ///
    replace rtf b(3) se(3) onecell nogaps nobaselevels noomitted label ///
    star(* 0.10 ** 0.05 *** 0.01) nonumbers ///
    title("Appendix C. Fully interacted income-group regression") ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Low income is the reference group. Interactions measure differences from low-income coefficients. Robust SEs in parentheses.")
esttab GroupComparison using "`out_dir'/Food_Demand_2017_All_Tables.rtf", ///
    append rtf b(3) se(3) onecell nogaps nobaselevels noomitted label ///
    star(* 0.10 ** 0.05 *** 0.01) nonumbers ///
    title("\page Appendix C. Fully interacted income-group regression") ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Low income is the reference group. Interactions measure differences from low-income coefficients. Robust SEs in parentheses.")


tempname contrasts
postfile `contrasts' str24 comparison double difference se p_value ci_low ci_high ///
    using "`out_dir'/H3_Pairwise_Comparisons.dta", replace
lincom 2.income_group#c.ln_gdp_pc_ppp
post `contrasts' ("Middle minus low") (r(estimate)) (r(se)) (r(p)) (r(lb)) (r(ub))
lincom 3.income_group#c.ln_gdp_pc_ppp
post `contrasts' ("High minus low") (r(estimate)) (r(se)) (r(p)) (r(lb)) (r(ub))
lincom 3.income_group#c.ln_gdp_pc_ppp - 2.income_group#c.ln_gdp_pc_ppp
post `contrasts' ("High minus middle") (r(estimate)) (r(se)) (r(p)) (r(lb)) (r(ub))
postclose `contrasts'
preserve
* Table 5. H3 joint and pairwise tests.
use "`out_dir'/H3_Joint_Test.dta", clear
keep if test == "All three income slopes equal"
label variable test "Null hypothesis"
label variable statistic "F statistic"
label variable df_num "Numerator df"
label variable df_den "Denominator df"
label variable p_value "p-value"
fd_data_table test statistic df_num df_den p_value, dir("`out_dir'") name(h3_joint) ///
    title("Table 5a. Joint test of equal income elasticities")
use "`out_dir'/H3_Pairwise_Comparisons.dta", clear
label variable comparison "Comparison"
label variable difference "Difference"
label variable se "Robust SE"
label variable p_value "p-value"
label variable ci_low "95% CI: lower"
label variable ci_high "95% CI: upper"
fd_data_table comparison difference se p_value ci_low ci_high, dir("`out_dir'") name(h3_pairs) ///
    title("Table 5b. Pairwise differences in income elasticities") ///
    note("Two-sided p-values are unadjusted for multiple comparisons. Fully interacted pooled model; its HC1 degrees-of-freedom adjustment differs from the separate regressions. The joint equality test is not an ordered-alternative test.")
restore
* These are unadjusted, two-sided pairwise p-values; no ordered joint test.

* 5. DIAGNOSTICS: ordinary OLS is needed for Cook's D and leverage.
regress ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ///
    ln_population urban_pct dependency_ratio if main_sample == 1
estat vif
estimates store Baseline_Diagnostic_OLS
preserve
* Table 8. Recalculate baseline VIFs for a clean, labelled table.
use "`out_dir'/Food_Demand_2017_Final.dta", clear
local regressors "ln_gdp_pc_ppp ln_relative_food_price ln_population urban_pct dependency_ratio"
tempfile vif_table
tempname vf
postfile `vf' str32 variable double vif tolerance using `vif_table', replace
foreach v of local regressors {
    local other : list regressors - v
    quietly regress `v' `other' if main_sample == 1
    post `vf' ("`v'") (1/(1-e(r2))) (1-e(r2))
}
postclose `vf'
use `vif_table', clear
label variable variable "Regressor"
label variable vif "VIF"
label variable tolerance "Tolerance"
replace variable = "Log GDP per capita" if variable == "ln_gdp_pc_ppp"
replace variable = "Log relative food price" if variable == "ln_relative_food_price"
replace variable = "Log population" if variable == "ln_population"
replace variable = "Urban population (%)" if variable == "urban_pct"
replace variable = "Age dependency ratio (%)" if variable == "dependency_ratio"
fd_data_table variable vif tolerance, dir("`out_dir'") name(vifs) title("Table 8. Baseline variance inflation factors")
restore
estimates restore Baseline_Diagnostic_OLS
estat hettest, rhs iid
post `tests' ("Baseline constant error variance") (r(chi2)) (r(df)) (.) (r(p))
generate byte diagnostic_sample = e(sample)
local sample_n = e(N)
local parameters = e(rank)
predict double cooks_d if diagnostic_sample == 1, cooksd
predict double leverage if diagnostic_sample == 1, hat
generate byte influence_flag = ///
    (cooks_d > 4/`sample_n' | leverage > 2*`parameters'/`sample_n') if diagnostic_sample == 1
list country_code country_name cooks_d leverage if influence_flag == 1, noobs
preserve
keep if diagnostic_sample == 1
keep country_code country_name cooks_d leverage influence_flag
export delimited using "`out_dir'/Influence_Screening.csv", replace
restore
preserve
* Table 9. Influence screening: retain flagged observations in the main analysis.
import delimited "`out_dir'/Influence_Screening.csv", varnames(1) clear
keep if influence_flag == 1
label variable country_code "Code"
label variable country_name "Economy"
label variable cooks_d "Cook's D"
label variable leverage "Leverage"
fd_data_table country_code country_name cooks_d leverage, dir("`out_dir'") name(influence) ///
    title("Table 9. Economies flagged for influence screening") ///
    note("Baseline OLS. Screening thresholds: Cook's D > 4/171 or leverage > 2(6)/171. A flag is not evidence of a data error and does not trigger exclusion.")
restore

* Centre fitted values for numerical stability. Same polynomial span as uncentred powers.
predict double baseline_fitted if diagnostic_sample == 1, xb
quietly summarize baseline_fitted if diagnostic_sample == 1, meanonly
generate double baseline_fc = baseline_fitted - r(mean)
generate double baseline_fit2 = baseline_fc^2
generate double baseline_fit3 = baseline_fc^3
regress ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ///
    ln_population urban_pct dependency_ratio baseline_fit2 baseline_fit3 ///
    if diagnostic_sample == 1, vce(robust)
test baseline_fit2 baseline_fit3
post `tests' ("Baseline fitted powers jointly zero") (r(F)) (r(df)) (r(df_r)) (r(p))
estimates store Baseline_RESET_Auxiliary
esttab Baseline_RESET_Auxiliary using "`out_dir'/Table_Baseline_RESET_Auxiliary.rtf", ///
    replace rtf b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
    title("Appendix A. Baseline functional-form auxiliary regression") nonumbers ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Auxiliary diagnostic regression, not a preferred demand equation. Robust SEs in parentheses.")
esttab Baseline_RESET_Auxiliary using "`out_dir'/Food_Demand_2017_All_Tables.rtf", ///
    append rtf b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
    title("\page Appendix A. Baseline functional-form auxiliary regression") nonumbers ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Auxiliary diagnostic regression, not a preferred demand equation. Robust SEs in parentheses.")


estimates restore Quadratic
predict double quad_fitted if e(sample), xb
quietly summarize quad_fitted if e(sample), meanonly
generate double quad_fc = quad_fitted - r(mean)
generate double quad_fit2 = quad_fc^2
generate double quad_fit3 = quad_fc^3
regress ln_food_exp_pc c.log_income_c##c.log_income_c ///
    ln_relative_food_price ln_population urban_pct dependency_ratio quad_fit2 quad_fit3 ///
    if main_sample == 1, vce(robust)
test quad_fit2 quad_fit3
post `tests' ("Quadratic fitted powers jointly zero") (r(F)) (r(df)) (r(df_r)) (r(p))
estimates store Quadratic_RESET_Auxiliary
esttab Quadratic_RESET_Auxiliary using "`out_dir'/Table_Quadratic_RESET_Auxiliary.rtf", ///
    replace rtf b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
    title("Appendix B. Quadratic functional-form auxiliary regression") nonumbers ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Auxiliary diagnostic regression, not a preferred demand equation. Robust SEs in parentheses.")
esttab Quadratic_RESET_Auxiliary using "`out_dir'/Food_Demand_2017_All_Tables.rtf", ///
    append rtf b(3) se(3) onecell nogaps nobaselevels noomitted star(* 0.10 ** 0.05 *** 0.01) ///
    title("\page Appendix B. Quadratic functional-form auxiliary regression") nonumbers ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    addnotes("Auxiliary diagnostic regression, not a preferred demand equation. Robust SEs in parentheses.")

postclose `tests'
preserve
* Table 7. Diagnostics and the curvature test.
use "`out_dir'/Model_Tests.dta", clear
drop if test == "All three income slopes equal"
generate str8 distribution = "F"
replace distribution = "Chi2" if test == "Baseline constant error variance"
label variable test "Null hypothesis"
label variable distribution "Statistic type"
label variable statistic "Statistic"
label variable df_num "df 1"
label variable df_den "df 2"
label variable p_value "p-value"
fd_data_table test distribution statistic df_num df_den p_value, dir("`out_dir'") name(diagnostics) ///
    title("Table 7. Heteroskedasticity, curvature and functional-form checks") ///
    note("Constant-variance check uses estat hettest, rhs iid. Functional-form checks jointly test squared and cubed fitted values using robust standard errors. Failing to reject does not establish correct specification.")
restore

* 6. LEAVE-ONE-ECONOMY-OUT COEFFICIENT SENSITIVITY
* Keep the full-sample income centering constant fixed across omissions.
tempname loo
postfile `loo' str3 omitted double base_income base_price quad_curve quad_price ///
    using "`out_dir'/Food_Demand_2017_LOO.dta", replace
quietly levelsof country_code if main_sample == 1, local(countries)
foreach country of local countries {
    quietly regress ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ///
        ln_population urban_pct dependency_ratio ///
        if main_sample == 1 & country_code != "`country'", vce(robust)
    local b_income = _b[ln_gdp_pc_ppp]
    local b_price = _b[ln_relative_food_price]
    quietly regress ln_food_exp_pc c.log_income_c##c.log_income_c ///
        ln_relative_food_price ln_population urban_pct dependency_ratio ///
        if main_sample == 1 & country_code != "`country'", vce(robust)
    post `loo' ("`country'") (`b_income') (`b_price') ///
        (_b[c.log_income_c#c.log_income_c]) (_b[ln_relative_food_price])
}
postclose `loo'
preserve
use "`out_dir'/Food_Demand_2017_LOO.dta", clear
summarize base_income base_price quad_curve quad_price
export delimited using "`out_dir'/Food_Demand_2017_LOO.csv", replace
tempname ls
postfile `ls' str24 coefficient double full_sample N mean sd min max ///
    using "`out_dir'/LOO_Summary.dta", replace
foreach v in base_income base_price quad_curve quad_price {
    quietly summarize `v'
    post `ls' ("`v'") (scalar(full_`v')) (r(N)) (r(mean)) (r(sd)) (r(min)) (r(max))
}
postclose `ls'
restore
preserve
* Table 10. Leave-one-economy-out coefficient ranges.
use "`out_dir'/LOO_Summary.dta", clear
generate str55 parameter = coefficient
replace parameter = "Baseline: income coefficient" if coefficient == "base_income"
replace parameter = "Baseline: relative-price coefficient" if coefficient == "base_price"
replace parameter = "Quadratic: squared-income coefficient" if coefficient == "quad_curve"
replace parameter = "Quadratic: relative-price coefficient" if coefficient == "quad_price"
label variable parameter "Coefficient"
label variable full_sample "Full sample"
label variable N "Omissions"
label variable mean "Mean"
label variable sd "SD across omissions"
label variable min "Minimum"
label variable max "Maximum"
fd_data_table parameter full_sample N mean sd min max, dir("`out_dir'") name(loo) ///
    title("Table 10. Leave-one-economy-out sensitivity") ///
    note("Each of 171 runs omits one economy (N=170). The SD describes coefficient variation across omissions, not a regression standard error. Income centering is fixed at its full-sample value. This check assesses coefficient stability, not stability of every p-value.")
restore

* 7. MACHINE-READABLE REGRESSION TABLES: robust SEs and unadjusted p-values
tempname coef
postfile `coef' str16 model str80 term double b se p_value ci_low ci_high N r2 ///
    using "`out_dir'/Regression_Coefficients.dta", replace
foreach model in Baseline Quadratic Group1 Group2 Group3 {
    estimates restore `model'
    local terms : colnames e(b)
    foreach term of local terms {
        local b = _b[`term']
        local se = _se[`term']
        local p = 2*ttail(e(df_r),abs(`b'/`se'))
        local critical = invttail(e(df_r),0.025)
        post `coef' ("`model'") ("`term'") (`b') (`se') (`p') ///
            (`b'-`critical'*`se') (`b'+`critical'*`se') (e(N)) (e(r2))
    }
}
postclose `coef'
estimates table Baseline Quadratic, b(%9.4f) se(%9.4f) stats(N r2)
estimates table Group1 Group2 Group3, b(%9.4f) se(%9.4f) stats(N r2)

foreach table in Regression_Coefficients H3_Joint_Test Model_Tests H3_Pairwise_Comparisons Income_Elasticities_Table LOO_Summary {
    preserve
    use "`out_dir'/`table'.dta", clear
    export delimited using "`out_dir'/`table'.csv", replace
    restore
}

* Save the final analysis data separately from diagnostics and auxiliary regressions.
keep country_code country_name year food_exp_pc household_exp_pc food_pli household_pli ///
    gdp_pc_ppp population urban_pct dependency_ratio income_class_fy18 income_group ///
    relative_food_price main_sample group_sample merge_wdi merge_income ///
    ln_food_exp_pc ln_gdp_pc_ppp ln_relative_food_price ln_population log_income_c
sort country_code
save "`out_dir'/Food_Demand_2017_Final.dta", replace
export delimited using "`out_dir'/Food_Demand_2017_Final.csv", replace
preserve
keep if main_sample == 0
export delimited using "`out_dir'/Excluded_From_Estimation.csv", replace
restore
estimates restore Baseline

* Make wide tables fit on landscape A4 pages. filefilter uses \BS for a literal backslash.
* Format generated tables only
local table_files : dir "`out_dir'" files "Table_*.rtf"
local combined_file : dir "`out_dir'" files "Food_Demand_2017_All_Tables.rtf"
local reports `"`table_files' `combined_file'"'

foreach report of local reports {

    capture confirm file "`out_dir'/`report'"
    if _rc {
        display as text "Skipping unavailable table: `report'"
        continue
    }

    tempfile page_layout
    filefilter "`out_dir'/`report'" "`page_layout'", ///
        from("\BSdeflang1033") ///
        to("\BSpaperw16838\BSpaperh11906\BSlandscape\BSmargl720\BSmargr720\BSmargt720\BSmargb720\BSdeflang1033") replace

    tempfile font_layout
    filefilter "`page_layout'" "`font_layout'", ///
        from("\BSfs24") to("\BSfs20") replace

    copy "`font_layout'" "`out_dir'/`report'", replace
}
display "Finished. All analyses, clean tables and graphs are in: `out_dir'"
display "Open Food_Demand_2017_All_Tables.rtf in Word; individual tables start with Table_."
log close master_results
