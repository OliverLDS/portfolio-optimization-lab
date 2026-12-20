source("scripts/load_core.R")
files <- sort(list.files("tests", pattern = "^test_.*[.]R$", full.names = TRUE))
stopifnot(length(files) > 0)
for (file in files) {
  cat("Testing", file, "\n")
  source(file, local = new.env(parent = globalenv()))
}
cat("All", length(files), "test files passed.\n")
