# Income Inequality and Homicide Rates: Evidence from OECD Countries

Eeshan Bajaj | MA Economics | Simon Fraser University | 2026

This repository contains the data and code for my research paper on income inequality, redistribution and homicide across OECD countries (2000–2019).

## Files

- `code/`: analysis and replication scripts.
- `data/`: archived datasets and source documentation (`data/SOURCES.md`).
- `results/reference/`: reference results.
  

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



## Data and validation

Data are from the World Bank World Development Indicators and OECD Income Distribution Database. Replication uses archived inputs, including the cleaned World Bank panel, rather than downloading new data. 

