# One call to each source, run once a week by .github/workflows/live-data.yaml and never
# by CRAN. Each checks an old figure that will not be revised much, and that the
# latest figures are as recent as they should be.

live <- function() skip_if(Sys.getenv("LIVE_CHECKS") != "true")
recent <- function(date, days) expect_lt(as.numeric(Sys.Date() - max(date)), days)
near <- function(x, y) expect_lt(abs(x / y - 1), 0.02)

# Land Registry's linked data service sometimes refuses GitHub's machines, which says
# nothing about the package.
land_registry <- function(x) {
  tryCatch(quietly(x), error = function(e) {
    skip_if(Sys.getenv("CI") == "true" && grepl("HTTP error 403", conditionMessage(e)), "Refused by Land Registry")
    stop(e)
  })
}

test_that("House Price Index", {
  live()
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir())
  uk <- land_registry(ukh_hpi("United Kingdom"))
  near(uk$avg_price[uk$date == as.Date("2005-01-01")], 138759)
  recent(uk$date, 120)
})

test_that("the list of areas is complete", {
  live()
  # If this fails, run data-raw/hpi_regions.R and then data-raw/ppd_districts.R.
  query <- "SELECT (COUNT(DISTINCT ?r) AS ?n) WHERE { ?r a <http://landregistry.data.gov.uk/def/ukhpi/Region> }"
  answer <- land_registry(.get_json("https://landregistry.data.gov.uk/landregistry/query", "the areas",
                                    form = list(query = query, output = "json")))
  expect_equal(as.integer(answer$results$bindings[[1]]$n$value), nrow(ukh_regions()))
})

test_that("Price Paid Data: one postcode", {
  live()
  d <- land_registry(ukh_ppd_address("E1 6AN"))
  expect_equal(d$date[d$price == 1850000][1], as.Date("2020-12-04"))
})

test_that("Price Paid Data: a year", {
  live()
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir())
  d <- quietly(ukh_ppd(as.integer(format(Sys.Date() - 90, "%Y"))))
  recent(d$date, 100)
  # If this fails, councils have been reorganised: run the scripts named above.
  sales <- table(d$district)
  expect_setequal(setdiff(names(sales)[sales > 20], ppd_districts$district), character(0))
})

test_that("private rents", {
  live()
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir())
  d <- quietly(ukh_pipr())
  near(d$rental_price_gbp[d$region == "Leeds" & d$date == as.Date("2023-01-01")], 990)
  recent(d$date, 100)
})

test_that("planning records", {
  live()
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir())
  d <- quietly(ukh_planning("conservation-area", la = "Westminster"))
  expect_gt(nrow(d), 40)
  expect_true("Regent's Park" %in% d$name)
})
