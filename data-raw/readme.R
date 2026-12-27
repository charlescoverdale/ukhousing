# Make README.md from README.Rmd. It downloads data, including the Price Paid files
# for 2022 and 2024 (about 400 MB, once). Run from the package root:
#
#   Rscript data-raw/readme.R
#
# Then read the result: words about the numbers may need changing too.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)
rmarkdown::render("README.Rmd", quiet = TRUE)
