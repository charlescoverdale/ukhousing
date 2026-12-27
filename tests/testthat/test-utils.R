test_that("dates may be days, months or years", {
  d <- function(from = NULL, to = NULL) ukh_date_range(from, to)
  expect_equal(d(2024, 2024), list(from = as.Date("2024-01-01"), to = as.Date("2024-12-31")))
  expect_equal(d("2024-02", "2024-02"), list(from = as.Date("2024-02-01"), to = as.Date("2024-02-29")))
  expect_equal(d("2024-03-31")$from, as.Date("2024-03-31"))
  expect_equal(d(as.Date("2024-03-31"))$from, as.Date("2024-03-31"))
  expect_equal(d(as.POSIXct("2024-03-31 23:30", tz = "America/New_York"))$from, as.Date("2024-03-31"))
  # as.Date() would take these for other days, or for days in the year 1.
  for (x in list("01/02/2024", "2024-13", "2024-02-30", "March 2024", "24-03-01", "", NA, 20240301,
                 c("2024-01", "2024-02"), TRUE, list(2024))) {
    expect_error(d(x), "from")
  }
  expect_error(d("2024-05", "2024-04"), "is after")
})

test_that("month ends are right in every month", {
  first <- seq(as.Date("1999-12-01"), as.Date("2028-03-01"), by = "month")
  expect_equal(.month_end(first[-length(first)]), first[-1] - 1)
})

test_that("areas are found by slug, code, name and address", {
  expect_equal(ukh_region_slug("City of Westminster"), "city-of-westminster")
  expect_equal(ukh_region_slug("E09000033"), "city-of-westminster")
  expect_equal(ukh_region_slug("Westminster"), "city-of-westminster")
  expect_equal(ukh_region_slug("london"), "london")
  expect_equal(ukh_region_slug("City of London"), "city-of-london")
  expect_equal(ukh_region_slug("http://landregistry.data.gov.uk/id/region/leeds/month/2020-01"), "leeds")
  for (i in seq_len(nrow(hpi_regions))) {
    expect_equal(ukh_region_slug(hpi_regions$gss_code[i]), hpi_regions$slug[i])
  }
  expect_error(ukh_region_slug(""), "empty")
  expect_error(ukh_region_slug(1), "string")
})

test_that("a request is spaced out, retried only when that helps, and named", {
  req <- ukh_request("https://www.gov.uk/x")
  expect_match(req$options$useragent, "ukhousing")
  retry <- req$policies$retry_is_transient
  wait <- function(status, after = NULL) {
    retry(httr2::response(status, headers = if (is.null(after)) list() else list("retry-after" = after)))
  }
  expect_true(wait(503L))
  expect_true(wait(429L, "5"))
  # httr2 would sleep for as long as it is told to.
  expect_false(wait(429L, "3600"))
  expect_false(wait(404L))
})

test_that("a download that is not a file is refused and leaves the old copy alone", {
  dest <- withr::local_tempfile(fileext = ".ods")
  writeLines("old", dest)
  bad <- list(raw(), charToRaw("  <html><body>Down</body></html>"), charToRaw("PK\003\004 cut short"))
  for (b in bad) {
    serve_fixtures(function(req) .answer(b))
    expect_error(ukh_download("https://x.gov.uk/a.ods", dest), class = "ukhousing_error")
  }
  expect_equal(readLines(dest), "old")
  expect_length(list.files(dirname(dest), pattern = "^ukh_dl_"), 0L)
})

test_that("records with different fields make one table", {
  x <- list(list(a = 1, b = "x"), list(b = NULL, c = list("p", "q")))
  expect_equal(ukh_list_to_df(x),
               data.frame(a = c("1", NA), b = c("x", NA), c = c(NA, "p;q")))
  expect_equal(nrow(ukh_list_to_df(list())), 0L)
})

test_that("format_bytes reads well", {
  expect_equal(format_bytes(500), "500 B")
  expect_equal(format_bytes(1536), "1.5 KB")
  expect_equal(format_bytes(5.6 * 1024^3), "5.6 GB")
})
