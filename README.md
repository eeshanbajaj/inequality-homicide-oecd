# Income Inequality and Homicide Rates: Evidence from OECD Countries

Eeshan Bajaj | MA Economics | Simon Fraser University | 2026

This repository contains the data and code for my research paper on income inequality, redistribution and homicide across OECD countries (2000–2019).

## Replication Instructions

**[Master Replication Script](code/run_all.R)**

After installing the required dependencies, open the 
RStudio project and run:

`source("code/run_all.R")`

This script reproduces all regression results, robustness
checks, tables and figures from the archived analytical inputs.

## Files

- `code/`: analysis and replication scripts.
- `data/`: archived datasets and source documentation (`data/SOURCES.md`).
- `results/reference/`: reference results.
- `paper/`: research paper.

## Replication

Use R and Python 3.12. The full pipeline was tested with R 4.5.2 on macOS.

1. Open `inequality-homicide-oecd.Rproj` in RStudio. In a terminal using Python 3.12, install the Python dependencies:

   ```bash
   python -m pip install -r requirements.txt
   ```

2. Install the RCR package in the R console if it is not already installed:

   ```r
   install.packages("remotes")
   remotes::install_github("bvkrauth/rcr", subdir = "r/rcrbounds")
   rcrbounds::install_rcrpy()
   ```

3. If necessary, set `MA_PYTHON` in R to the absolute path of the Python 3.12 executable (obtain it with `python -c "import sys; print(sys.executable)"` in the terminal). Run in the R console:

   ```r
   source("code/run_all.R")
   ```

A successful run ends with `PASS: R outputs validated and exhibits rebuilt.` All 12 tables and two figures are generated in `results/generated/exhibits/`.

## Data and validation

Data are from the World Bank World Development Indicators and OECD Income Distribution Database. Replication uses archived inputs, including the cleaned World Bank panel, rather than downloading new data. See `data/SOURCES.md` for provenance and applicable reuse terms.

The full pipeline passed on the author's computer on 6 December 2026. See `VALIDATION.md` for the validation record and remaining limitations; a clean installation on a second machine has not yet been tested.
