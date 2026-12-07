# Data sources

The analysis uses annual data for 37 OECD countries from 2000 to 2019.

## World Bank

[World Development Indicators (WDI)](https://databank.worldbank.org/source/world-development-indicators)

| Variable | Indicator code |
|---|---|
| Intentional homicides per 100,000 | VC.IHR.PSRC.P5 |
| Gini index | SI.POV.GINI |
| Real GDP per capita (PPP) | NY.GDP.PCAP.PP.KD |
| Real GDP per capita (constant USD) | NY.GDP.PCAP.KD |
| Unemployment rate | SL.UEM.TOTL.ZS |
| Urban population share | SP.URB.TOTL.IN.ZS |
| Working-age population share | SP.POP.1564.TO.ZS |
| Male population aged 15–19 and 20–24 (% of males) | SP.POP.1519.MA.5Y; SP.POP.2024.MA.5Y |
| Male population share | SP.POP.TOTL.MA.ZS |
| Total population (coverage checks) | SP.POP.TOTL |

The original Gini export is in `raw/`. The archived cleaned panel is `processed/panel_with_both_gdp_series_569.csv` (569 observations). The additional demographic and coverage data in `frozen/09_WDI_new_data.csv` were downloaded on 29 November 2026.

To obtain current WDI data, select the indicators above, the country codes in the archived panel, and 2000–2019. Export as CSV and merge by country code and year, retaining complete observations for the original panel variables. Young male share is the sum of the two male age shares multiplied by the male population share and divided by 100. The analysis uses log(homicide rate + 0.01) and log GDP per capita.

## OECD

[Income Distribution Database (IDD)](https://www.oecd.org/en/data/datasets/income-and-wealth-distribution-database.html)

The original export dated 16 September 2026 is saved as `raw/oecd_idd_2026-09-16.csv`. Select market- and disposable-income Gini (`INC_MRKT_GINI`, `INC_DISP_GINI`), 2000–2019, total population (`AGE=_T`), current definition (`DEFINITION=D_CUR`), `METH2012` and scale `0_TO_1`. Multiply by 100 and match both measures to WDI by country and year. Require five matched years per country for the main redistribution sample (30 countries, 351 observations).

Redistribution is market minus disposable Gini; proportional redistribution is this difference divided by market Gini, multiplied by 100. Country averages use matched annual observations.

## Replication

The master script uses the archived inputs for exact numerical replication. Fresh downloads may differ because of data revisions; the original WDI panel cannot be fully reconstructed from the available raw files.

Data reuse is subject to the [World Bank](https://www.worldbank.org/ext/en/legal/terms-conditions/datasets) and [OECD](https://www.oecd.org/en/about/terms-conditions.html) terms.
sources. The archived cleaned panel is the input to the exact replication pipeline. No fresh-download script is run by the master program, to avoid silently changing the results.
