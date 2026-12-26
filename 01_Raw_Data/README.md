# Source data

The three original Excel downloads used in this study were not supplied in the project archive. The exact cleaned components from the successful run are available in [02_Cleaned_Data](../02_Cleaned_Data/); they are the default replication inputs.

For a raw-to-results run, obtain the following workbooks and save them in this folder with the exact filenames listed. Revised downloads can differ from the original vintage. Do not force a result to match by dropping economies or changing model specifications.

| Expected filename | Source and extraction details |
| --- | --- |
| `P_Data_Extract_From_ICP_2021 (1).xlsx` | [World Bank International Comparison Program 2021](https://datacatalog.worldbank.org/search/dataset/0066092/international-comparison-program-2021), revised 2017 results; sheet Data; columns CountryName, CountryCode, ClassificationCode, SeriesCode, YR2017. Use the 2017 economy-level data, including the full source coverage retained in the supplied cleaned ICP file. |
| `P_Data_Extract_From_World_Development_Indicators (2).xlsx` | [World Development Indicators (DataBank)](https://databank.worldbank.org/source/world-development-indicators), 2017; sheet Data; columns CountryName, CountryCode, SeriesCode, YR2017. Use all four series below, with countries/economies as identified by country code. |
| `OGHIST_2026_10_08.xlsx` | [World Bank Country and Lending Groups: historical income classification](https://datahelpdesk.worldbank.org/knowledgebase/articles/906519-world-bank-country-and-lending-groups), worksheet Country Analytical History. Columns A, B, AF in the original workbook; the code verifies that AF is FY18. |

### ICP extraction (four measures)

| Classification code | Series code | Meaning |
| --- | --- | --- |
| PCAP.PP | 1101000 | Food and non-alcoholic beverages expenditure per capita, PPP-based US dollars |
| PCAP.PP | 9100000 | Household and NPISH final consumption expenditure per capita, PPP-based US dollars |
| PX.WL | 1101000 | Food and non-alcoholic beverages price level index, World = 100 |
| PX.WL | 9100000 | Household and NPISH final consumption price level index, World = 100 |

Use the 2021 ICP cycle's revised 2017 results, not the original unrevised 2017 benchmark. The ICP dataset retains 195 economies in the supplied vintage.

### WDI extraction

| Indicator | Code |
| --- | --- |
| GDP per capita, PPP (constant 2021 international dollars) | [NY.GDP.PCAP.PP.KD](https://data.worldbank.org/indicator/NY.GDP.PCAP.PP.KD) |
| Total population | [SP.POP.TOTL](https://data.worldbank.org/indicator/SP.POP.TOTL) |
| Urban population (% of total) | [SP.URB.TOTL.IN.ZS](https://data.worldbank.org/indicator/SP.URB.TOTL.IN.ZS) |
| Age dependency ratio (% of working-age population) | [SP.POP.DPND](https://data.worldbank.org/indicator/SP.POP.DPND) |

The WDI source and historical classification are matched to the ICP country codes. The scripts do not manually reconcile unmatched identifiers or impute missing data.

### Attribution and terms

The World Bank: International Comparison Program 2021 (revised 2017 results), World Development Indicators (listed series), and World Bank historical income classifications (FY2018). See the [data sources and terms](../06_References/README.md). The original raw spreadsheets remain local inputs and are not distributed in this repository.
