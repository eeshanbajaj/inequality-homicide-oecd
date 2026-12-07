# One-time setup. Install Python 3.12 (or a compatible environment) first.
# Run from the repository root. MA_PYTHON optionally specifies its executable.
stopifnot(file.exists("requirements.txt"))
py <- Sys.getenv("MA_PYTHON", unset = if (.Platform$OS.type == "windows") "python" else "python3")
status <- system2(py, c("-c", shQuote("import sys; assert sys.version_info[:2] == (3,12), 'Use Python 3.12'")))
if (status != 0) stop("Set MA_PYTHON to a Python 3.12 executable before setup.")
status <- system2(py, c("-m", "pip", "install", "-r", "requirements.txt"))
if (status != 0) stop("Python package installation failed.")
# Use the already tested RCR environment if present; do not replace it.
if (!requireNamespace("rcrbounds", quietly = TRUE)) {
  if (!requireNamespace("remotes", quietly = TRUE))
    install.packages("remotes", repos = "https://cloud.r-project.org")
  sha_file <- "validation/rcr_github_sha.txt"
  sha <- if (file.exists(sha_file)) trimws(readLines(sha_file, warn=FALSE)[1]) else ""
  ref <- if (!is.na(sha) && grepl("^[0-9a-fA-F]{40}$", sha)) sha else "HEAD"
  if (ref == "HEAD") warning("Exact RCR revision unavailable; installation uses current repository revision. Validate results.")
  remotes::install_github("bvkrauth/rcr", ref=ref, subdir="r/rcrbounds", upgrade="never")
  if ("install_rcrpy" %in% getNamespaceExports("rcrbounds")) {
    rcrbounds::install_rcrpy()
  } else {
    # New versions may manage Python dependencies through reticulate.
    message("Follow the installed rcrbounds package documentation if Python setup is needed.")
  }
}
stopifnot(requireNamespace("rcrbounds", quietly=TRUE))
message("Setup complete; run master.R to validate the full environment.")
