# Income Inequality and Homicide Rates: Evidence from OECD Countries

Eeshan Bajaj | MA Economics | Simon Fraser University

## Replication

**[Master replication script — master.R](master.R)**

Use R and Python 3.12. Open `inequality-homicide-oecd.Rproj` in RStudio from the repository root. If needed, set `MA_PYTHON` to the absolute path of your Python 3.12 executable (obtain it by running `python -c "import sys; print(sys.executable)"` in that Python environment).

Run the setup once, then the master script in the R console:

```r
source("code/00_setup.R")
source("master.R")
```

The master script executes the data checks, regressions, robustness and sensitivity analyses, and exhibit generation. Successful full replication prints `PASS: R outputs validated and exhibits rebuilt.` The 12 tables and two figures are saved to `results/generated/exhibits/`.

## Files

- `code/`: numbered analysis scripts and dependency setup.
- `data/`: archived data, [source information and download instructions](data/SOURCES.md).
- `results/reference/`: archived outputs used for validation.
- `validation/`: saved verification records; see [VALIDATION.md](VALIDATION.md).

## Data

Sources: World Bank World Development Indicators and OECD Income Distribution Database. Exact replication starts from archived analytical inputs because not all historical raw World Bank extracts are available. Instructions for obtaining current raw data are in `data/SOURCES.md`; updated source vintages may yield different results. The original pipeline passed on macOS (R 4.5.2, Python 3.12); the reorganized entry point should be retested before release.
