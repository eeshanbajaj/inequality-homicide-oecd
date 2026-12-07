# Validation record

## Completed during assembly

- `python code/check_inputs.py`: PASS — OECD original export reconstructs 359 and 351 matched observations; original Gini coverage and frozen demographic merge match.
- `python code/check_main.py`: PASS — 44 Table 2/3 focal entries, maximum absolute difference 2.4e-14 for coefficients, SEs and p-values against the archived audit.
- `python code/build_exhibits.py --reference`: PASS — five main exhibits and nine appendix tables generated from saved R results; independently estimated source comparisons, including nine cross-sectional comparisons against saved R results, and A9 levels regressions. Table 1 uses 569/37, Figure 1 uses 37 country averages of homicide in levels. Archived RCR results are reused, not independently estimated in this check.
- Appendix A4 country selection: the archived country means confirm Iceland and Switzerland have the two lowest average homicide rates; Lithuania and Costa Rica have the two highest in the matched 30-country sample. The exclusions were determined by outcome rank in script 10.

## Pending before public release

- Execute `source("code/run_all.R")` in the researcher's RStudio project with the original working RCR environment. The assembly environment did not provide R or Rscript; the rewritten runner and R package inference are not yet execution-verified.
- Confirm all generated results pass comparison with the archived references, including the 15 RCR ranges and 24 RCR GDP/demographic scenarios. Retain `R_session_info.txt` and the comparison report with the release if desired. Record the exact RCR package revision if available.
- Add the final submitted PDF (the most recent uploaded manuscript predates final edits).
- Verify data redistribution terms and choose a code license if desired; do not claim a full raw-source replication beyond the documented available snapshots.
