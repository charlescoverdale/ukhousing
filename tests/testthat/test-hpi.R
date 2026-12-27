# Expected values are from Land Registry's "UK HPI full file" for October 2026, a
# different file from the one the package reads.

test_that("the whole series comes back when no dates are given", {
  asked <- serve_fixtures()
  uk <- quietly(ukh_hpi("United Kingdom"))
  # Without dates the service sends the latest 12 months, so they are always sent.
  expect_match(asked()[1], "from=1968-01-01&to=20[0-9]{2}-[0-9]{2}-[0-9]{2}$")
  expect_equal(range(uk$date), as.Date(c("1968-04-01", "2026-10-01")))
  expect_equal(uk$avg_price[1], 3311)
  expect_equal(uk$hpi[1], 1.3)
  expect_false(is.unsorted(uk$date))
})

test_that("every column is the one it says it is", {
  serve_fixtures()
  leeds <- quietly(ukh_hpi("Leeds"))
  x <- leeds[leeds$date == as.Date("2026-08-01"), ]
  expect_equal(unlist(x[.hpi_measures]), c(
    hpi = 107.8, avg_price = 246848, pct_change_monthly = 0.3, pct_change_annual = 2.6,
    sales_volume = 616, avg_price_detached = 455289, avg_price_semi = 270057,
    avg_price_terraced = 204804, avg_price_flat = 151202, avg_price_cash = 235479,
    avg_price_mortgage = 250651, avg_price_new_build = 377645, avg_price_existing = 243343,
    avg_price_first_time_buyer = 215052, avg_price_former_owner = 299115
  ))
  expect_equal(leeds$hpi[leeds$date == as.Date("2023-01-01")], 100)
  # Volumes and new-build prices are held back for the latest two months.
  last <- utils::tail(leeds, 1)
  expect_equal(last$avg_price, 247978)
  expect_true(is.na(last$sales_volume) && is.na(last$avg_price_new_build))
})

test_that("frequency tells quarterly prices from monthly ones", {
  serve_fixtures()
  uk <- quietly(ukh_hpi("united-kingdom"))
  on <- function(d) uk$frequency[uk$date == as.Date(d)]
  expect_equal(c(on("2001-12-01"), on("2002-01-01")), c("quarterly", "monthly"))
  ni <- quietly(ukh_hpi("Northern Ireland", from = "2025-10", to = "2025-12"))
  expect_equal(ni$frequency, rep("quarterly", 3))
  expect_equal(ni$avg_price, rep(195347, 3))
  expect_equal(ni$sales_volume, rep(2291, 3))
})

test_that("from and to work alone and together", {
  asked <- serve_fixtures()
  whole <- quietly(ukh_hpi("Leeds"))
  expect_equal(quietly(ukh_hpi("Leeds", to = 1995))$date, as.Date(c("1995-01-01", "1995-02-01")))
  expect_equal(min(quietly(ukh_hpi("Leeds", from = "2026-09"))$date), as.Date("2026-09-01"))
  # A day within a month means that month.
  expect_equal(
    quietly(ukh_hpi("Leeds", from = "2026-08-15", to = "2026-09-10"))$date,
    as.Date(c("2026-08-01", "2026-09-01"))
  )
  expect_equal(quietly(ukh_hpi("Leeds", from = 1900)), whole)
  # One download serves them all.
  expect_length(asked(), 1L)
})

test_that("a period with no data keeps the columns and warns", {
  serve_fixtures()
  expect_warning(none <- quietly(ukh_hpi("Leeds", from = 1970, to = 1975)), "nothing for")
  expect_equal(nrow(none), 0L)
  expect_named(none, c("date", "region", .hpi_measures, "frequency"))
  expect_warning(tx <- quietly(ukh_transactions("Leeds", to = 1975)), "nothing for")
  expect_named(tx, c("date", "region", "sales_volume"))
})

test_that("areas can be compared on any measure", {
  serve_fixtures()
  x <- quietly(ukh_hpi_compare(c("Leeds", "United Kingdom", "E08000035"), from = "2026-08"))
  expect_named(x, c("date", "leeds", "united-kingdom"))
  expect_equal(x$leeds[1], 246848)
  expect_equal(x[["united-kingdom"]][1], 274460)
  # Leeds starts in 1995 and the UK in 1968.
  v <- quietly(ukh_hpi_compare(c("Leeds", "United Kingdom"), "sales_volume"))
  expect_true(is.na(v$leeds[1]))
  expect_equal(v[["united-kingdom"]][v$date == as.Date("2005-01-01")], 65834)
  expect_equal(quietly(ukh_hpi_compare("Leeds", "pct_change_annual", from = "2026-10"))$leeds, 2.7)
  expect_error(ukh_hpi_compare("Leeds", "price"), "avg_price")
  expect_error(ukh_hpi_compare(character(0)), "regions")
})

test_that("an area that does not exist is an error with a hint", {
  serve_fixtures()
  expect_error(quietly(ukh_hpi("Westminister")), "City of Westminster", class = "ukhousing_unknown_area")
  expect_error(quietly(ukh_hpi("Mendip")), "now part of Somerset", class = "ukhousing_unknown_area")
})

test_that("a failed or wrong answer is reported and not kept", {
  serve_fixtures(function(req) stop("Could not resolve host: landregistry.data.gov.uk"))
  expect_error(quietly(ukh_hpi("Leeds")), "Could not resolve host", class = "ukhousing_connection")
  serve_fixtures(function(req) .answer(status = 403L))
  expect_error(quietly(ukh_hpi("Leeds")), "HTTP 403", class = "ukhousing_refused")
  serve_fixtures(function(req) .answer(charToRaw("<!DOCTYPE html><html>Sorry</html>")))
  expect_error(quietly(ukh_hpi("Leeds")), "web page", class = "ukhousing_http")
  serve_fixtures(function(req) .answer())
  expect_error(quietly(ukh_hpi("Leeds")), "empty reply", class = "ukhousing_http")
  expect_length(list.files(getOption("ukhousing.cache_dir")), 0L)
})

test_that("a download with new columns or months is an error, not missing values", {
  x <- utils::read.csv(fixture("hpi_leeds.csv"), check.names = FALSE)
  gone <- x[names(x) != "Average price Terraced houses"]
  expect_error(.hpi_tidy(gone, "leeds"), "Terraced", class = "ukhousing_layout")
  x$Period[2] <- "01/02/1995"
  expect_error(.hpi_tidy(x, "leeds"), "01/02/1995", class = "ukhousing_layout")
})

test_that("Welsh headers are read as their English equivalents", {
  # Headers of the Welsh download on 27 December 2026.
  x <- utils::read.csv(fixture("hpi_leeds.csv"), check.names = FALSE)
  cy <- c("Average price" = "Pris cyfartalog", "Percentage change (yearly)" = "Newid canrannol (blynyddol)",
          "Percentage change (monthly)" = "Newid canrannol (misol)", "House price index" = "Mynegai prisiau tai",
          "All property types" = "Pob math o eiddo", "Detached houses" = "Tai ar wah\u00e2n",
          "Semi-detached houses" = "Tai p\u00e2r", "Terraced houses" = "Tai teras",
          "Flats and maisonettes" = "Fflatiau a fflatiau deulawr",
          "First-time buyers" = "Prynwyr am y tro cyntaf", "Former owner-occupiers" = "Cyn berchen-feddianwyr",
          "Cash purchases" = "Pryniannau arian parod", "Mortgage purchases" = "Pryniannau morgais",
          "New build" = "Adeilad newydd", "Existing properties" = "Eiddo presennol")
  welsh <- names(x)
  welsh <- sub("^Sales volume (.*)$", "Nifer y gwerthiannau \\1", welsh)
  for (en in names(cy)[order(-nchar(names(cy)))]) welsh <- sub(en, cy[[en]], welsh, fixed = TRUE)
  expect_true(sum(welsh != names(x)) > 40L)
  y <- stats::setNames(x, welsh)
  expect_equal(.hpi_tidy(y, "leeds"), .hpi_tidy(x, "leeds"))
})
