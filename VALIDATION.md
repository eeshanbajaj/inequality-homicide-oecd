# Validation record

## Completed during assembly

- `python code/01_check_inputs.py`: PASS — OECD original export reconstructs 359 and 351 matched observations; original Gini coverage and frozen demographic merge match.
- `python code/09_check_main.py`: PASS — 44 Table 2/3 focal entries, maximum absolute difference 2.4e-14 for coefficients, SEs and p-values against the archived audit.
- `python code/08_build_exhibits.py --reference`: PASS — five main exhibits and nine appendix tables generated from saved R results; independently estimated source comparisons, including nine cross-sectional comparisons against saved R results, and A9 levels regressions. Table 1 uses 569/37, Figure 1 uses 37 country averages of homicide in levels. Archived RCR results are reused, not independently estimated in this check.
- Appendix A4 country selection: the archived country means confirm Iceland and Switzerland have the two lowest average homicide rates; Lithuania and Costa Rica have the two highest in the matched 30-country sample. The exclusions were determined by outcome rank in script 10.

## Full replication on the author's computer — 6 December 2026

- Environment: macOS Apple Silicon, R 4.5.2, Python 3.12 (dedicated Conda environment `ma-replication`). The author supplied the console log and screenshot confirming successful completion.
- Input checks passed: 359 and 351 matched OECD observations; 740 candidate country-years, 569 included, 98 missing original Gini, 73 other exclusions; frozen demographic merge matched.
- All five active R scripts executed successfully. Appendix A2, A8 and A9 independently verified in R; A2 maximum absolute discrepancy 4.858614e-14.
- All 15 archived output comparisons passed, including 15 RCR restriction rows and 24 RCR GDP/demographic bridge rows.
- Final runner message: `PASS: R outputs validated and exhibits rebuilt.`
- Exhibit counts confirmed: 12 LaTeX tables (3 main + 9 appendix) and 2 PNG figures.

## Remaining release checks

- Preserve `results/generated/R_session_info.txt` and `results/generated/comparison_report.csv` in a separate tracked validation folder if desired; the generated folder is ignored by Git. Record the installed RCR package revision and dependencies. A clean installation on a second machine has not yet been tested.
- Check data redistribution permissions at the indicator and dataset level; general World Bank and OECD reuse policies allow many uses subject to attribution, exceptions and third-party restrictions. See `data/SOURCES.md`. Choose a code license separately if desired.
- Replication starts from the archived cleaned World Bank panel, not a fresh reconstruction from every original WDI raw extract. Exact historical raw data and dependency revisions are not fully recovered.

## Packaging update

Scripts were renumbered and a root-level master script and setup program were added after the successful run documented above. The regression scripts are unchanged apart from filenames. The reorganized master and setup require a fresh local test. Exact historical raw WDI recovery and a fresh installation on another machine remain outstanding.
