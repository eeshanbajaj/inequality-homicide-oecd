# Income Inequality and Homicide Rates: Evidence from OECD Countries

Eeshan Bajaj | MA Economics | Simon Fraser University | ECON 899


## Replication

**[Master replication script — master.R](master.R)**

This replication package requires R and Python 3.12.

1. Download and extract the repository.
2. Open `inequality-homicide-oecd.Rproj` in RStudio.
3. If needed, locate your Python 3.12 installation by 
   running the following command in your terminal:

   ```bash
   python3 -c "import sys; print(sys.executable)"
   ```

   Specify the returned path in the R console:

   ```r
   Sys.setenv(MA_PYTHON = "path/to/python")
   ```

4. Install the required packages by running:

   ```r
   source("code/00_setup.R")
   ```

5. Run the master script:

   ```r
   source("master.R")
   ```

The master script runs the complete empirical analysis 
and generates all tables and figures. Successful 
replication returns the following message:

`PASS: R outputs validated and exhibits rebuilt.`

All tables and figures are saved in 
`results/generated/exhibits/`.

## Files

- `code/`: numbered analysis scripts and dependency setup.
- `data/`: archived data, [source information and download instructions](data/SOURCES.md).
- `results/reference/`: archived outputs used for validation.
- `validation/`: saved verification records; see [VALIDATION.md](VALIDATION.md).

