# Income, Prices and Food Demand

## A Cross-Sectional Analysis of 171 Economies in 2017

**Author:** Eugene Kwesi Awuah  
**Year:** 2026  
**Status:** Independent working paper (not peer-reviewed)  
**Software:** Stata (Stata 18 recommended)

[Read the working paper (PDF)](07_Manuscript/Eugene_Awuah_Income_Prices_and_Food_Demand_2026.pdf)

## Overview

This study examines how real income and relative food prices are associated with PPP-adjusted food expenditure per capita across economies. It tests the predictions of consumer choice theory and Engel's law using cross-sectional ordinary least squares (OLS), a centred quadratic log-income specification, and comparisons across historical income groups. The repository contains the working paper, frozen cleaned inputs, Stata scripts, original table and figure exports, and execution logs.

The dependent variable is the natural logarithm of food and non-alcoholic beverages expenditure per capita (ICP, PPP-based US dollars). GDP per capita at PPP (constant 2021 international dollars) proxies income. Relative food prices are the food price-level index divided by the household and NPISH final consumption price-level index. Controls are log population, urban population share and the age dependency ratio. All main estimates are unweighted and use HC1 robust standard errors; supplementary checks include HC3.

| Sample | Economies |
| --- | ---: |
| Merged source records | 195 |
| Main/group estimation sample | 171 |
| Low income (FY2018) | 26 |
| Middle income (FY2018) | 87 |
| High income (FY2018) | 58 |
| Outside the estimation sample | 24 |

## Main findings

- Baseline income elasticity is **0.462** (robust SE = 0.060; 95% CI approximately 0.344 to 0.580). The result is consistent with food being a necessity at the aggregate level.
- The centred quadratic income term is negative (−0.122, p < 0.001). Estimated income elasticities at the 25th, 50th and 75th income percentiles are **0.639, 0.399 and 0.193**. The implied elasticity is not positive and below one everywhere in the observed range; tail predictions should not be interpreted as an identified satiation threshold.
- The relative-price coefficient is −0.338 in the baseline (p = 0.1023) and −0.679 in the quadratic model (p = 0.00075). Statistical inference is sensitive to functional form, and these estimates are not identified structural price elasticities.
- Separate income slopes are 0.718 (low), 0.556 (middle) and 0.134 (high). Joint equality is rejected using HC1 (p = 0.0174) and narrowly using HC3 (p = 0.0477); the high-versus-low contrast is sensitive to inference (HC1 p = 0.0212; HC3 p = 0.0602).

![Income elasticity across the observed income range](05_Figures/Supplementary/Elasticity_Full_Range.png)

*Original Stata figure. Shading represents pointwise 95% confidence intervals, not a simultaneous confidence band.*

## Repository structure

| Directory | Contents |
| --- | --- |
| [01_Raw_Data](01_Raw_Data/) | Raw data acquisition instructions and original filenames. Original Excel workbooks were not supplied. |
| [02_Cleaned_Data](02_Cleaned_Data/) | Frozen cleaned ICP, WDI and FY2018 inputs; 195-row merged and final Stata datasets; final CSV and codebook. |
| [03_Do_Files](03_Do_Files/) | Master entry point, main Stata analysis and recovered supplementary script. |
| [04_Tables](04_Tables/) | Original final Stata table and numerical-result exports, including supplementary results. |
| [05_Figures](05_Figures/) | Original PNG figures and diagnostic plots. |
| [06_References](06_References/) | Data-source links, attribution and source terms. The complete bibliography is in the manuscript. |
| [07_Manuscript](07_Manuscript/) | Working-paper PDF, unchanged from the author's supplied final writing sample. |
| [08_Logs](08_Logs/) | Original successful execution logs with local-machine paths redacted. |
| [CITATION.cff](CITATION.cff) | Working-paper citation metadata. |

## Replication

### Requirements

Stata 18 is recommended with the user-written `estout` package (includes `esttab`). The do-files use standard Stata commands and install `estout` from SSC if it is missing. No Java-based export workflow is needed. Close any generated RTF output files before rerunning.

### Run from the frozen cleaned inputs (recommended)

1. Download or clone the repository and extract it if downloaded as a ZIP.
2. In Stata, change the working directory to the **repository root**, using your actual local path, for example:

```stata
cd "C:/path/to/income-prices-food-demand"
do "03_Do_Files/00_master.do"
```

The master runs the main and supplementary scripts in order. It copies the three frozen cleaned inputs into a separate generated-output directory, then redoes the recorded merges, transformations, estimation and exports. Outputs are written to `Replication_Output/` and `Replication_Output/Additional_Analysis/`; the archived results are not overwritten.

### Optional raw-workbook route

Follow [01_Raw_Data/README.md](01_Raw_Data/README.md) to save the three original Excel files under their expected filenames, then use:

```stata
do "03_Do_Files/00_master.do" raw
```

The exact original Excel downloads are not present. Revised source vintages may differ; do not alter the analysis or sample indicators just to force the stored estimates to match. The frozen cleaned inputs were statically checked against the archived final data: 195 merged records, 189 WDI matches, 191 income-classification matches and 171 estimation economies.

### Verification and limitations

The [original logs](08_Logs/) record successful main and supplementary Stata runs on 21 November 2026. The archived original exports were copied unchanged and selected key estimates were checked against the 21 December manuscript. The two source master scripts in the archive were byte-identical; their final empirical commands match the main log. The supplementary standalone script was missing, so it was recovered from the logged commands with a portable initialization. Replication paths were made relative and sample guards were added. No regression was rerun during repository preparation, and the adapted scripts have not been runtime-tested in Stata.

The analysis is descriptive and cross-sectional. National expenditure data do not identify household causal demand responses, food quantities or numerical welfare effects. Missing-data selection, measurement overlap between PPP outcomes and price indices, and polynomial tail behavior constrain interpretation. See the working paper for details.

## Citation

Awuah, E. K. (2026). *Income, prices and food demand: A cross-sectional analysis of 171 economies in 2017* [Independent working paper].

Please also attribute the World Bank ICP, WDI and historical income classifications and their underlying providers. See [source notes and terms](06_References/README.md). No separate open-source license was assigned to the author's manuscript and scripts; the underlying datasets retain their source-specific terms.
