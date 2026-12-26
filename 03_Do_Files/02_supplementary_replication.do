* INCOME, PRICES AND FOOD DEMAND: SUPPLEMENTARY REPLICATION
* Recovered from the commands in the successful Additional_Analysis_Log.txt.
* The original standalone supplementary do-file was not in the supplied archive.
* Original estimation, test and export commands retained; portable setup and
* sample guard supplied. Run after 01_main_replication.do from the repo root.
clear all
set more off
set linesize 120
local results_dir "Replication_Output"
local out_dir "`results_dir'/Additional_Analysis"
capture confirm file "`results_dir'/Food_Demand_2017_Final.dta"
if _rc {
    display as error "Run 01_main_replication.do first."
    exit 601
}
capture mkdir "`out_dir'"
capture log close supplementary
log using "`out_dir'/Additional_Analysis_Log.txt", text replace name(supplementary)

capture which esttab
if _rc {
    ssc install estout
}

* Helper to export a numerical results dataset as a labelled RTF table.
capture program drop fdextra_table
program define fdextra_table
    syntax varlist(numeric), ROWLABEL(varname) USING(string) TITLE(string) NOTE(string)
    tempvar rowid
    generate str16 `rowid' = "r" + string(_n)
    local labs
    forvalues i = 1/`=_N' {
        local lbl = `rowlabel'[`i']
        local labs `"`labs' r`i' "`lbl'""'
    }
    local heads
    foreach v of local varlist {
        local lbl : variable label `v'
        if "`lbl'" == "" local lbl "`v'"
        local heads `"`heads' "`lbl'""'
    }
    tempname tab
    mkmat `varlist', matrix(`tab') rownames(`rowid')
    esttab matrix(`tab', fmt(%9.4g)) using "`using'", replace rtf ///
        nomtitles nonumbers noobs nogaps coeflabels(`labs') collabels(`heads') ///
        title("`title'") addnotes("`note'") varwidth(30) modelwidth(11)
end

use "`results_dir'/Food_Demand_2017_Final.dta", clear
isid country_code
assert year == 2017
assert !missing(ln_food_exp_pc, ln_gdp_pc_ppp, ln_relative_food_price, ///
    ln_population, urban_pct, dependency_ratio) if main_sample == 1
count if main_sample == 1
if r(N) != 171 {
    display as error "Sample differs from the previously verified 171. Inspect data versions."
    exit 459
}
tabulate income_group if group_sample == 1

local controls "ln_population urban_pct dependency_ratio"
local linear "ln_gdp_pc_ppp ln_relative_food_price `controls'"
local quad "c.log_income_c##c.log_income_c ln_relative_food_price `controls'"

capture drop log_income_c
quietly summarize ln_gdp_pc_ppp if main_sample == 1, meanonly
scalar fdextra_center = r(mean)
generate double log_income_c = ln_gdp_pc_ppp - scalar(fdextra_center)
label variable ln_gdp_pc_ppp "Log GDP per capita"
label variable log_income_c "Centred log GDP per capita"
label variable ln_relative_food_price "Log relative food price"
label variable ln_population "Log population"
label variable urban_pct "Urban population (%)"
label variable dependency_ratio "Age dependency ratio (%)"
local coeflabels ln_gdp_pc_ppp "Log GDP per capita" ///
    log_income_c "Centred log GDP per capita" ///
    c.log_income_c#c.log_income_c "Centred log GDP per capita squared" ///
    ln_relative_food_price "Log relative food price" ln_population "Log population" ///
    urban_pct "Urban population (%)" dependency_ratio "Age dependency ratio (%)" ///
    _cons "Constant"

* 1. FIT BASELINE AND QUADRATIC MODELS WITH THE ORIGINAL HC1 STANDARD ERRORS.
regress ln_food_exp_pc `linear' if main_sample == 1, vce(robust)
estimates store Extra_Base_HC1
regress ln_food_exp_pc `quad' if main_sample == 1, vce(robust)
estimates store Extra_Quad_HC1

* 2. INCOME ELASTICITY OVER THE ENTIRE OBSERVED INCOME RANGE.
* Each lincom is b1 + 2*b2*centred_log_income.
* Intervals are pointwise 95% CIs, not a simultaneous confidence band.
quietly summarize log_income_c if main_sample == 1, detail
local xmin = r(min)
local xmax = r(max)
local income25 = r(p25)
local income50 = r(p50)
local income75 = r(p75)
tempname curve
postfile `curve' double gdp_pc_ppp elasticity ci_low ci_high ///
    using "`out_dir'/Elasticity_Full_Range.dta", replace
forvalues j = 0/60 {
    local x = `xmin' + (`xmax'-`xmin')*`j'/60
    quietly lincom log_income_c + (2*`x')*c.log_income_c#c.log_income_c
    post `curve' (exp(`x'+scalar(fdextra_center))) ///
        (r(estimate)) (r(lb)) (r(ub))
}
postclose `curve'

* Check predictions at actual observations, not just a plotting grid.
generate double predicted_income_elasticity = _b[log_income_c] + ///
    2*_b[c.log_income_c#c.log_income_c]*log_income_c if main_sample == 1
count if main_sample == 1 & predicted_income_elasticity < 0
list country_code country_name gdp_pc_ppp predicted_income_elasticity ///
    if main_sample == 1 & predicted_income_elasticity < 0, noobs
if _b[c.log_income_c#c.log_income_c] < 0 {
    scalar zero_elasticity_gdp = exp(scalar(fdextra_center) - ///
        _b[log_income_c]/(2*_b[c.log_income_c#c.log_income_c]))
    display "Fitted elasticity crosses zero at GDP per capita: " scalar(zero_elasticity_gdp)
    display "This is a quadratic-model feature, not an established economic satiation threshold."
}
preserve
keep if main_sample == 1
keep country_code country_name gdp_pc_ppp predicted_income_elasticity
export delimited using "`out_dir'/Elasticity_By_Economy.csv", replace
restore

preserve
use "`out_dir'/Elasticity_Full_Range.dta", clear
export delimited using "`out_dir'/Elasticity_Full_Range.csv", replace
twoway (rarea ci_low ci_high gdp_pc_ppp, color(gs13)) ///
    (line elasticity gdp_pc_ppp, lcolor(navy) lwidth(medthick)), ///
    xscale(log) xlabel(1000 2500 5000 10000 25000 50000 100000, format(%9.0fc)) ///
    yline(0 1, lpattern(dash) lcolor(gs8)) ///
    xtitle("GDP per capita, PPP (log scale)") ytitle("Estimated income elasticity") ///
    title("Income responsiveness across the observed income range") ///
    legend(order(2 "Estimated elasticity" 1 "Pointwise 95% CI")) ///
    note("Quadratic model; HC1 robust standard errors. No extrapolation beyond sample range.") ///
    name(extra_elasticity, replace)
graph save extra_elasticity "`out_dir'/Elasticity_Full_Range.gph", replace
graph export "`out_dir'/Elasticity_Full_Range.png", width(2400) replace
restore

histogram gdp_pc_ppp if main_sample == 1, percent ///
    xtitle("GDP per capita, PPP") ytitle("Percent of economies") ///
    title("Distribution of income in the estimation sample") ///
    name(extra_income_distribution, replace)
graph save extra_income_distribution "`out_dir'/Income_Distribution.gph", replace
graph export "`out_dir'/Income_Distribution.png", width(2400) replace

* 3. FORMAL NECESSITY TESTS.
* Positive elasticity alone does not show that food is a necessity.
* H0 for p_positive: elasticity <= 0; H1: elasticity > 0.
* H0 for p_below_one: elasticity >= 1; H1: elasticity < 1.
* The intersection-union p-value for 0 < elasticity < 1 is the larger p-value.
* Tests are pointwise; no multiple-comparison adjustment across income percentiles.
tempname necessity
postfile `necessity' str24 evaluation double gdp_pc_ppp elasticity se ci_low ci_high ///
    p_positive p_below_one p_necessity using "`out_dir'/Necessity_Tests.dta", replace

estimates restore Extra_Base_HC1
lincom ln_gdp_pc_ppp
local b = r(estimate)
local s = r(se)
local lo = r(lb)
local hi = r(ub)
local ppos = ttail(e(df_r), `b'/`s')
local pone = ttail(e(df_r), (1-`b')/`s')
post `necessity' ("Baseline (constant)") (.) (`b') (`s') (`lo') (`hi') ///
    (`ppos') (`pone') (max(`ppos',`pone'))
test ln_gdp_pc_ppp = 1

estimates restore Extra_Quad_HC1
foreach q in 25 50 75 {
    local x = `income`q''
    lincom log_income_c + (2*`x')*c.log_income_c#c.log_income_c
    local b = r(estimate)
    local s = r(se)
    local lo = r(lb)
    local hi = r(ub)
    local ppos = ttail(e(df_r), `b'/`s')
    local pone = ttail(e(df_r), (1-`b')/`s')
    post `necessity' ("Quadratic: percentile `q'") ///
        (exp(`x'+scalar(fdextra_center))) (`b') (`s') (`lo') (`hi') ///
        (`ppos') (`pone') (max(`ppos',`pone'))
}
postclose `necessity'
preserve
use "`out_dir'/Necessity_Tests.dta", clear
export delimited using "`out_dir'/Necessity_Tests.csv", replace
label variable elasticity "Elasticity"
label variable se "Robust SE"
label variable ci_low "95% CI lower"
label variable ci_high "95% CI upper"
label variable p_positive "p: eta > 0"
label variable p_below_one "p: eta < 1"
label variable p_necessity "p: 0 < eta < 1"
fdextra_table elasticity se ci_low ci_high p_positive p_below_one p_necessity, ///
    rowlabel(evaluation) using("`out_dir'/Table_Necessity_Tests.rtf") ///
    title("Supplementary table 1. Tests that food is a necessity") ///
    note("HC1 robust inference. Directional tests and intersection-union necessity test; pointwise, unadjusted across evaluation points. GDP levels are in the accompanying CSV.")
restore

* 4. HC3 INFERENCE SENSITIVITY: SAME EQUATIONS AND SAMPLES, DIFFERENT VCE.
regress ln_food_exp_pc `linear' if main_sample == 1, vce(hc3)
estimates store Extra_Base_HC3
regress ln_food_exp_pc `quad' if main_sample == 1, vce(hc3)
estimates store Extra_Quad_HC3
esttab Extra_Base_HC1 Extra_Base_HC3 Extra_Quad_HC1 Extra_Quad_HC3 ///
    using "`out_dir'/Table_HC1_HC3_Main.rtf", replace rtf ///
    mtitles("Baseline HC1" "Baseline HC3" "Quadratic HC1" "Quadratic HC3") ///
    b(3) se(3) onecell nogaps nonumbers coeflabels(`coeflabels') ///
    star(* 0.10 ** 0.05 *** 0.01) stats(N r2, fmt(0 3)) ///
    title("Supplementary table 2. Sensitivity to HC3 inference") ///
    addnotes("Dependent variable: log food expenditure per capita. Standard errors in parentheses. Point estimates are unchanged by the VCE choice.") ///
    varwidth(30) modelwidth(12)

foreach g in 1 2 3 {
    regress ln_food_exp_pc `linear' if group_sample == 1 & income_group == `g', vce(robust)
    estimates store Extra_G`g'_HC1
    regress ln_food_exp_pc `linear' if group_sample == 1 & income_group == `g', vce(hc3)
    estimates store Extra_G`g'_HC3
    esttab Extra_G`g'_HC1 Extra_G`g'_HC3 ///
        using "`out_dir'/Table_Group`g'_HC1_HC3.rtf", replace rtf ///
        mtitles("HC1 robust" "HC3") b(3) se(3) onecell nogaps nonumbers ///
        coeflabels(`coeflabels') star(* 0.10 ** 0.05 *** 0.01) ///
        stats(N r2, fmt(0 3)) title("Income group `g': HC1 versus HC3 (1=low; 2=middle; 3=high)") ///
        addnotes("Dependent variable: log food expenditure per capita. Standard errors in parentheses.") ///
        varwidth(30) modelwidth(12)
}

* Repeat H3 equality and pairwise tests using both variance estimators.
tempname h3
postfile `h3' str8 vce str28 comparison double difference se ci_low ci_high ///
    F_stat df_num df_den p_value using "`out_dir'/H3_Inference_Sensitivity.dta", replace
foreach v in robust hc3 {
    regress ln_food_exp_pc ib1.income_group##c.(ln_gdp_pc_ppp ///
        ln_relative_food_price ln_population urban_pct dependency_ratio) ///
        if group_sample == 1, vce(`v')
    estimates store Extra_H3_`v'
    test (2.income_group#c.ln_gdp_pc_ppp = 0) (3.income_group#c.ln_gdp_pc_ppp = 0)
    post `h3' ("`v'") ("Joint equality") (.) (.) (.) (.) (r(F)) (r(df)) (r(df_r)) (r(p))
    lincom 2.income_group#c.ln_gdp_pc_ppp
    post `h3' ("`v'") ("Middle minus low") (r(estimate)) (r(se)) (r(lb)) (r(ub)) (.) (.) (e(df_r)) (r(p))
    lincom 3.income_group#c.ln_gdp_pc_ppp
    post `h3' ("`v'") ("High minus low") (r(estimate)) (r(se)) (r(lb)) (r(ub)) (.) (.) (e(df_r)) (r(p))
    lincom 3.income_group#c.ln_gdp_pc_ppp - 2.income_group#c.ln_gdp_pc_ppp
    post `h3' ("`v'") ("High minus middle") (r(estimate)) (r(se)) (r(lb)) (r(ub)) (.) (.) (e(df_r)) (r(p))
}
postclose `h3'
preserve
use "`out_dir'/H3_Inference_Sensitivity.dta", clear
replace vce = "HC1" if vce == "robust"
replace vce = "HC3" if vce == "hc3"
generate str44 result = vce + ": " + comparison
export delimited using "`out_dir'/H3_Inference_Sensitivity.csv", replace
label variable difference "Difference"
label variable se "SE"
label variable F_stat "Joint F"
label variable df_den "Residual df"
label variable p_value "p-value"
fdextra_table difference se F_stat df_den p_value, rowlabel(result) ///
    using("`out_dir'/Table_H3_HC1_HC3.rtf") ///
    title("Supplementary table 3. H3 inference sensitivity") ///
    note("Pairwise tests are two-sided and unadjusted. Joint equality tests do not test an ordered alternative. Missing entries are inapplicable.")
restore

* 5. ALTERNATIVE BUDGET PROXY: TOTAL HOUSEHOLD AND NPISH CONSUMPTION.
* This changes the economic interpretation: expenditure elasticity, not GDP elasticity.
* Food is a component of the total; part-whole dependence prevents a causal reading.
* PPP adjustment is also shared. This is a supplementary measurement check.
generate byte budget_sample = main_sample == 1 & ///
    household_exp_pc > 0 & !missing(household_exp_pc)
count if budget_sample == 1
generate double ln_household_budget = ln(household_exp_pc) if budget_sample == 1
quietly summarize ln_household_budget if budget_sample == 1, meanonly
generate double log_budget_c = ln_household_budget - r(mean) if budget_sample == 1
label variable ln_household_budget "Log household consumption per capita"
label variable log_budget_c "Centred log household consumption"

* Refit GDP models on EXACTLY the same sample for a fair comparison.
regress ln_food_exp_pc `linear' if budget_sample == 1, vce(robust)
estimates store Extra_GDP_Common
regress ln_food_exp_pc `quad' if budget_sample == 1, vce(robust)
estimates store Extra_GDPQ_Common
regress ln_food_exp_pc ln_household_budget ln_relative_food_price `controls' ///
    if budget_sample == 1, vce(robust)
estimates store Extra_Budget_Linear
regress ln_food_exp_pc c.log_budget_c##c.log_budget_c ///
    ln_relative_food_price `controls' if budget_sample == 1, vce(robust)
estimates store Extra_Budget_Quad
esttab Extra_GDP_Common Extra_GDPQ_Common Extra_Budget_Linear Extra_Budget_Quad ///
    using "`out_dir'/Table_Alternative_Budget_Proxy.rtf", replace rtf ///
    mtitles("GDP linear" "GDP quadratic" "Consumption linear" "Consumption quadratic") ///
    b(3) se(3) onecell nogaps nonumbers star(* 0.10 ** 0.05 *** 0.01) ///
    coeflabels(`coeflabels' ln_household_budget "Log household consumption per capita" ///
        log_budget_c "Centred log household consumption" ///
        c.log_budget_c#c.log_budget_c "Centred log household consumption squared") ///
    stats(N r2, fmt(0 3)) title("Supplementary table 4. Alternative budget proxy on a common sample") ///
    addnotes("HC1 robust standard errors in parentheses. Food is part of total household consumption; this comparison is descriptive, with shared PPP construction. GDP centering is fixed at the original mean; household consumption is centred at its common-sample log mean.") ///
    varwidth(30) modelwidth(12)

* 6. RESIDUAL PLOTS AND OPTIONAL NORMALITY CHECKS FOR BOTH MAIN MODELS.
* The original JB formula is computed explicitly; sktest is NOT labelled JB.
* JB reference p-values assume iid normal errors under the null; use cautiously
* with regression residuals and possible heteroskedasticity. Not an OLS pass/fail gate.
tempname norm
postfile `norm' str16 model double N skewness kurtosis JB p_JB ///
    using "`out_dir'/Residual_Normality.dta", replace
foreach m in Base Quad {
    estimates restore Extra_`m'_HC1
    predict double resid_`m' if e(sample), residuals
    predict double fitted_`m' if e(sample), xb
    quietly summarize resid_`m' if e(sample), detail
    local n = r(N)
    local sk = r(skewness)
    local ku = r(kurtosis)
    local jb = (`n'/6)*((`sk')^2 + ((`ku'-3)^2)/4)
    local pj = chi2tail(2,`jb')
    post `norm' ("`m'") (`n') (`sk') (`ku') (`jb') (`pj')
    display "Original-formula JB for `m': " `jb' " ; reference p-value: " `pj'
    sktest resid_`m' if e(sample)

    histogram resid_`m' if e(sample), normal density ///
        xtitle("OLS residual in log food expenditure") ///
        title("`m' model: residual distribution") ///
        name(extra_hist_`m', replace)
    graph save extra_hist_`m' "`out_dir'/Residual_Histogram_`m'.gph", replace
    graph export "`out_dir'/Residual_Histogram_`m'.png", width(2400) replace

    qnorm resid_`m' if e(sample), title("`m' model: normal Q-Q plot") ///
        name(extra_qq_`m', replace)
    graph save extra_qq_`m' "`out_dir'/Residual_QQ_`m'.gph", replace
    graph export "`out_dir'/Residual_QQ_`m'.png", width(2400) replace

    twoway (scatter resid_`m' fitted_`m' if main_sample == 1, msize(small)) ///
        (lowess resid_`m' fitted_`m' if main_sample == 1), ///
        yline(0) xtitle("Fitted log food expenditure") ytitle("Residual") ///
        title("`m' model: residuals against fitted values") ///
        legend(order(1 "Economies" 2 "LOWESS smoother")) name(extra_rvf_`m', replace)
    graph save extra_rvf_`m' "`out_dir'/Residual_Fitted_`m'.gph", replace
    graph export "`out_dir'/Residual_Fitted_`m'.png", width(2400) replace
}
postclose `norm'
preserve
use "`out_dir'/Residual_Normality.dta", clear
replace model = "Baseline" if model == "Base"
replace model = "Quadratic" if model == "Quad"
label variable N "Economies"
label variable skewness "Skewness"
label variable kurtosis "Kurtosis"
label variable JB "JB statistic"
label variable p_JB "Reference p-value"
export delimited using "`out_dir'/Residual_Normality.csv", replace
fdextra_table N skewness kurtosis JB p_JB, rowlabel(model) ///
    using("`out_dir'/Table_Residual_Normality.rtf") ///
    title("Supplementary table 5. Descriptive residual normality checks") ///
    note("JB=N/6 times [skewness squared + (kurtosis-3) squared/4]. Chi-squared(2) reference is approximate and assumes iid normal errors; heteroskedasticity complicates interpretation. Stata sktest is a different test and is recorded in the log.")
restore

* Save estimates and a separate supplementary working dataset.
foreach m in Extra_Base_HC1 Extra_Base_HC3 Extra_Quad_HC1 Extra_Quad_HC3 ///
    Extra_G1_HC1 Extra_G1_HC3 Extra_G2_HC1 Extra_G2_HC3 Extra_G3_HC1 Extra_G3_HC3 ///
    Extra_H3_robust Extra_H3_hc3 Extra_GDP_Common Extra_GDPQ_Common ///
    Extra_Budget_Linear Extra_Budget_Quad {
    estimates restore `m'
    estimates save "`out_dir'/`m'.ster", replace
}
save "`out_dir'/Food_Demand_2017_Supplementary.dta", replace

* Fit wide RTF tables on landscape A4 pages; Java is not needed.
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
estimates restore Extra_Quad_HC1
display "Finished. Supplementary tables, graphs and log are in: `out_dir'"
log close supplementary
