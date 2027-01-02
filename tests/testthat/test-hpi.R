# Expected values are from Land Registry's "UK HPI full file" for October 2026, a
# different file from the one the package reads.

test_that("the whole series comes back, and each column is the one it says it is", {
  asked <- serve()
  leeds <- quietly(ukh_hpi("Leeds"))
  expect_equal(unlist(leeds[leeds$date == as.Date("2026-08-01"), 3:17]), c(
    hpi = 107.8, avg_price = 246848, pct_change_monthly = 0.3, pct_change_annual = 2.6,
    sales_volume = 616, avg_price_detached = 455289, avg_price_semi = 270057,
    avg_price_terraced = 204804, avg_price_flat = 151202, avg_price_cash = 235479,
    avg_price_mortgage = 250651, avg_price_new_build = 377645, avg_price_existing = 243343,
    avg_price_first_time_buyer = 215052, avg_price_former_owner = 299115
  ))
  uk <- quietly(ukh_hpi("K02000001"))
  expect_equal(range(uk$date), as.Date(c("1968-04-01", "2026-10-01")))
  expect_equal(uk$avg_price[1], 3311)
  expect_equal(uk$frequency[uk$date %in% as.Date(c("2001-12-01", "2002-01-01"))], c("quarterly", "monthly"))
  # Without both dates the service sends the latest 12 months only.
  expect_match(asked()[1], "from=1968-01-01&to=20")
})

test_that("a quarter that is not out yet is not the one before under later dates", {
  # Land Registry's summary for October 2026 has GBP 207,272 as "Quarter 3 - 2026",
  # and its file has it for October too.
  file <- utils::read.csv(fixture("hpi_northern-ireland.csv"), check.names = FALSE)
  expect_equal(tail(file[["Period"]], 1), "2026-10")
  expect_equal(tail(file[["Average price All property types"]], 4), rep(207272, 4))
  serve()
  ni <- quietly(ukh_hpi("Northern Ireland"))
  expect_equal(tail(ni[c("date", "avg_price")], 1), data.frame(date = as.Date("2026-09-01"), avg_price = 207272), ignore_attr = TRUE)
  expect_equal(nrow(ni), nrow(file) - 1L)
  both <- quietly(ukh_hpi_compare(c("United Kingdom", "Northern Ireland"), from = "2026-09"))
  expect_equal(is.na(both[["northern-ireland"]]), c(FALSE, TRUE))
})

test_that("from and to are dates, months or years, and one download serves them all", {
  asked <- serve()
  dates <- function(...) format(quietly(ukh_hpi("Leeds", ...))$date, "%Y-%m")
  expect_equal(dates(to = 1995), c("1995-01", "1995-02"))
  expect_equal(dates(from = "2026-08-15", to = "2026-09-10"), c("2026-08", "2026-09"))
  expect_equal(dates(from = as.Date("2026-09-30")), c("2026-09", "2026-10"))
  expect_length(asked(), 1)
  # as.Date() would take some of these for days in the year 1.
  for (x in list("01/02/2024", "2024-13", "2024-02-30", "March 2024", "", NA, 20240301, c(2020, 2021), TRUE)) {
    expect_error(ukh_hpi("Leeds", from = x), "`from` must be a date")
  }
  expect_error(ukh_hpi("Leeds", from = 2025, to = 2024), "after")
  expect_warning(none <- quietly(ukh_hpi("Leeds", to = 1980)), "nothing for")
  expect_equal(none, quietly(ukh_hpi("Leeds"))[0, ])
})

test_that("areas are compared on any measure", {
  serve()
  x <- quietly(ukh_hpi_compare(c("Leeds", "United Kingdom", "E08000035"), from = "2026-08"))
  expect_named(x, c("date", "leeds", "united-kingdom"))
  expect_equal(c(x$leeds[1], x[["united-kingdom"]][1]), c(246848, 274460))
  v <- quietly(ukh_hpi_compare(c("Leeds", "United Kingdom"), "sales_volume"))
  expect_true(is.na(v$leeds[1]))
  expect_equal(v[["united-kingdom"]][v$date == as.Date("2005-01-01")], 65834)
  expect_error(ukh_hpi_compare("Leeds", "price"), "`measure` must be one of")
  expect_error(ukh_hpi_compare(character(0)), "`regions` must be")
  expect_error(ukh_hpi_compare(c("Leeds", "Nowhere")), "`regions`: there is nothing called")
})

test_that("every area is found by name, code and short name, and a wrong one gets a hint", {
  r <- ukh_regions()
  expect_equal(nrow(r), 405)
  # Four short names are not the name. Any other pair must be the same place.
  differ <- r$slug[.area_key(r$slug) != .area_key(r$name)]
  expect_length(differ, 4)
  for (x in differ) {
    expect_equal(.hpi_slug(x, "region"), x)
    expect_equal(.hpi_slug(r$name[r$slug == x], "region"), x)
  }
  expect_equal(anyDuplicated(.area_key(r$name)), 0)
  expect_equal(anyDuplicated(c(r$gss_code, stats::na.omit(hpi_regions$old_code))), 0)
  slug <- function(x) .hpi_slug(x, "region")
  expect_equal(slug("Westminster"), "city-of-westminster")
  expect_equal(slug("e09000033"), "city-of-westminster")
  expect_equal(slug("Bristol, City of"), "city-of-bristol")
  expect_equal(slug("London"), "london")
  for (x in c("City of London", "London, City of", "London City", "City of London Corporation")) {
    expect_equal(slug(x), "city-of-london")
  }
  expect_equal(slug("E08000019"), "sheffield")  # its code until 2025
  expect_equal(nrow(ukh_regions("region")), 9)
  expect_error(ukh_regions("ward"), "`tier` must be one of")
  asked <- serve()
  expect_error(ukh_hpi("Westminister"), "City of Westminster")
  expect_error(ukh_hpi("Mendip"), "now part of Somerset")
  # Everyday names
  expect_error(ukh_hpi("UK"), 'Did you mean "United Kingdom"', fixed = TRUE)
  expect_error(ukh_hpi("GB"), 'Did you mean "Great Britain"', fixed = TRUE)
  expect_error(ukh_hpi("Greater London"), 'Did you mean "London"', fixed = TRUE)
  expect_error(ukh_hpi("Hull"), 'Did you mean "City of Kingston upon Hull"', fixed = TRUE)
  for (x in list(1, "", NA_character_, c("Leeds", "York"))) expect_error(ukh_hpi(x), "`region` must be")
  expect_length(asked(), 0)
})

test_that("a file laid out in a new way is an error, not missing values", {
  file <- readLines(fixture("hpi_leeds.csv"))
  serve(function(req) reply(paste(sub("Terraced", "Terrace", file), collapse = "\n")))
  expect_error(quietly(ukh_hpi("Leeds")), "no longer has the column Average price Terraced houses")
  serve(function(req) reply(paste(sub(",1995-02,", ",02/1995,", file), collapse = "\n")))
  expect_error(quietly(ukh_hpi("Leeds")), "no months")
  serve(function(req) reply(paste0(file[1], "\n")))
  expect_error(quietly(ukh_hpi("Leeds")), "no months")
})
