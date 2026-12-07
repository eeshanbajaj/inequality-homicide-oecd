# Data sources and provenance

## World Bank World Development Indicators (WDI)

- https://databank.worldbank.org/source/world-development-indicators
- Source terms: https://www.worldbank.org/ext/en/legal/terms-conditions/datasets
- `processed/panel_with_both_gdp_series_569.csv`: archived cleaned World Bank panel, 2000–2019. Earlier cleaned core export: `homicide_gini_oecd_2000_2019.csv`. Original raw extracts and dates for every series are not available. Do not replace the panel with a fresh download for exact replication.
- `raw/API_SI.POV.GINI_DS2_en_csv_v2_4589.zip`: original WDI Gini export used for missingness diagnosis.
- `frozen/09_WDI_new_data.csv`: WDI demographic and diagnostic snapshot downloaded on **2026-11-29**; date recorded in the adjacent text file. It is not used to replace original homicide or GDP values.

| Variable | WDI indicator / construction |
|---|---|
| homicide_rate | VC.IHR.PSRC.P5, intentional homicides per 100,000 |
| gini | SI.POV.GINI, scale 0–100; income or consumption distribution, not uniformly market/disposable |
| gdp_pc_ppp | NY.GDP.PCAP.PP.KD, constant PPP international dollars |
| gdp_per_capita | NY.GDP.PCAP.KD, constant US dollars (sensitivity comparison) |
| unemployment_rate | SL.UEM.TOTL.ZS |
| urbanization_rate | SP.URB.TOTL.IN.ZS |
| working_age_share | SP.POP.1564.TO.ZS (ages 15–64) |
| young_male_share | (SP.POP.1519.MA.5Y + SP.POP.2024.MA.5Y) × SP.POP.TOTL.MA.ZS / 100 |
| pop_total | SP.POP.TOTL, missingness diagnostic only |
| log_homicide | Natural log of homicide rate + 0.01 |
| log_gdp_pc_ppp, log_gdp_per_capita | Natural log of the corresponding GDP measure |

## OECD Income Distribution Database (IDD)

- https://www.oecd.org/en/data/datasets/income-and-wealth-distribution-database.html
- Source terms: https://www.oecd.org/en/about/terms-conditions.html
- `raw/oecd_idd_2026-09-16.csv` is the supplied export originally named `OECD.WISE.INE,DSD_WISE_IDD@DF_IDD,,filtered,2026-09-16 01-27-52.csv`.
- Filter 2000–2019, total population (`AGE=_T`), current definition (`DEFINITION=D_CUR`), `METH2012`, scale `0_TO_1`; measures `INC_MRKT_GINI` and `INC_DISP_GINI`. Multiply by 100, require both measures, merge with the original panel by ISO3 and year. This yields 359 matched observations; the minimum five matched years per country yields 351. `code/check_inputs.py` reconstructs the matching and checks both archived files.
- `redistribution_abs = gini_market - gini_disposable`; `redistribution_rel = 100 * redistribution_abs / gini_market`. Country averages of annual values are used.

## Coverage and source-vintage caveats

37 × 20 = 740 potential panel country-years; 569 included, 98 missing original Gini, 73 other exclusions. In the later WDI vintage all 73 lack homicide data; the original exclusion reasons cannot be definitively established. Data availability is not assumed to be random.

These are source-data copies and derived datasets. Attribution is required and provider-specific reuse terms apply. Confirm permissions before public redistribution. The exact constant-price base year of the archived GDP series has not been recovered from the original download metadata; do not assert it without checking that metadata.
