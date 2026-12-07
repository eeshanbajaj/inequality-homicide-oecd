# Income Inequality and Homicide Rates: Evidence from OECD Countries

Eeshan Bajaj | MA Economics | Simon Fraser University

## Replication

**[Master replication script — master.R](master.R)**

This replication package uses R and Python 3.12. 
To get started, download the repository and open 
`inequality-homicide-oecd.Rproj` in RStudio.

If R cannot locate the correct version of Python, 
set `MA_PYTHON` to the path of your Python 3.12 
installation. You can find this path by running 
the following command in your terminal:

`python -c "import sys; print(sys.executable)"`
## Files

- `code/`: numbered analysis scripts and dependency setup.
- `data/`: archived data, [source information and download instructions](data/SOURCES.md).
- `results/reference/`: archived outputs used for validation.
- `validation/`: saved verification records; see [VALIDATION.md](VALIDATION.md).

## Data

Sources: World Bank World Development Indicators and OECD Income Distribution Database. Exact replication starts from archived analytical inputs because not all historical raw World Bank extracts are available. Instructions for obtaining current raw data are in `data/SOURCES.md`; updated source vintages may yield different results. The original pipeline passed on macOS (R 4.5.2, Python 3.12); the reorganized entry point should be retested before release.
