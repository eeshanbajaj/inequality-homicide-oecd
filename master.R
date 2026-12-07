# Run from the project root: Rscript master.R
# In RStudio: source("master.R"). Requires Python for validation/exhibits.
if (!file.exists("data/frozen/09_WDI_new_data.csv")) stop("Open the repository root first.")
skip <- identical(Sys.getenv("MA_SKIP_RCR"), "1")
if (!skip && !requireNamespace("rcrbounds", quietly=TRUE)) stop("Install rcrbounds first (README), or explicitly set MA_SKIP_RCR=1 for partial replication.")
py <- Sys.getenv("MA_PYTHON", unset=if (.Platform$OS.type=="windows") "python" else "python3")
run <- function(args) {status <- system2(py,args); if(status!=0) stop("Python step failed: ",paste(args,collapse=" "))}
run("code/01_check_inputs.py")
# Never delete archived reference results. Clear ONLY generated output.
unlink("results/generated", recursive=TRUE)
dir.create("results/generated", recursive=TRUE)
for (script in c("02_panel_models.R", "03_demographics_missingness.R", "04_redistribution_robustness.R", "05_panel_robustness_RCR.R", "06_verify_appendix.R")) {
 message("Running ",script)
 sys.source(file.path("code",script), envir=new.env(parent=globalenv()))
}
if (!skip) {
 stopifnot(!file.exists("results/generated/10_RCR_errors.csv"), !file.exists("results/generated/11_RCR_errors.csv"))
 stopifnot(nrow(read.csv("results/generated/10_RCR_bounds.csv"))==15, nrow(read.csv("results/generated/11_RCR_GDP_bridge.csv"))==24)
}
writeLines(capture.output(sessionInfo()),"results/generated/R_session_info.txt")
run(c("code/07_compare_outputs.py", if(skip) "--skip-rcr"))
if (!skip) run("code/08_build_exhibits.py")
run("code/09_check_main.py")
message(if(skip) "PARTIAL PASS: non-RCR R outputs validated; no full exhibit build." else "PASS: R outputs validated and exhibits rebuilt.")
