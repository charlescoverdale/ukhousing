test_that("ukh_region_slug resolves slugs, names and GSS codes", {
  expect_equal(ukh_region_slug("Westminster"), "city-of-westminster")
  expect_equal(ukh_region_slug("City of Westminster"), "city-of-westminster")
  expect_equal(ukh_region_slug("E09000033"), "city-of-westminster")
  expect_equal(ukh_region_slug("e09000033"), "city-of-westminster")
  expect_equal(ukh_region_slug("City of London"), "city-of-london")
  expect_equal(ukh_region_slug("  LONDON  "), "london")
  expect_equal(ukh_region_slug("newcastle-upon-tyne"), "newcastle-upon-tyne")
  expect_equal(ukh_region_slug("Bristol"), "city-of-bristol")
  expect_equal(ukh_region_slug("Glasgow City"), "city-of-glasgow")
  expect_equal(ukh_region_slug("Kings Lynn and West Norfolk"),
               "king's-lynn-and-west-norfolk")
  expect_equal(ukh_region_slug("Folkestone and Hythe"), "shepway")
  expect_equal(ukh_region_slug("Durham"), "county-durham")
})

test_that("ukh_region_slug keeps the region and the metropolitan county apart", {
  expect_equal(ukh_region_slug("West Midlands"), "west-midlands")
  expect_equal(ukh_region_slug("E11000005"), "west-midlands")
  expect_equal(ukh_region_slug("West Midlands Region"), "west-midlands-region")
  expect_equal(ukh_region_slug("E12000005"), "west-midlands-region")
})

test_that("ukh_region_slug accepts GSS codes retired in boundary changes", {
  expect_equal(ukh_region_slug("E08000019"), "sheffield")
  expect_equal(ukh_region_slug("E08000039"), "sheffield")
})

test_that("ukh_region_slug passes unknown input through as a slug", {
  expect_equal(ukh_region_slug("Somewhere New"), "somewhere-new")
})

test_that("ukh_region_slug strips URL wrapping", {
  expect_equal(
    ukh_region_slug("http://landregistry.data.gov.uk/id/region/westminster"),
    "city-of-westminster"
  )
  expect_equal(
    ukh_region_slug("http://landregistry.data.gov.uk/id/region/camden/"),
    "camden"
  )
})

test_that("ukh_region_slug rejects invalid input", {
  expect_error(ukh_region_slug(""))
  expect_error(ukh_region_slug(NA_character_))
  expect_error(ukh_region_slug(123))
  expect_error(ukh_region_slug(c("london", "manchester")))
})
test_that("ukh_date_range parses dates", {
  dr <- ukh_date_range("2020-01-01", "2020-12-31")
  expect_equal(dr$from, "2020-01-01")
  expect_equal(dr$to, "2020-12-31")

  dr <- ukh_date_range(as.Date("2020-01-01"), as.Date("2020-12-31"))
  expect_equal(dr$from, "2020-01-01")
})

test_that("ukh_date_range accepts NULL", {
  dr <- ukh_date_range(NULL, NULL)
  expect_null(dr$from)
  expect_null(dr$to)
})

test_that("ukh_date_range rejects invalid dates", {
  expect_error(ukh_date_range("not-a-date"))
})

test_that("format_bytes handles common sizes", {
  expect_equal(format_bytes(500), "500 B")
  expect_equal(format_bytes(1500), "1.5 KB")
  expect_equal(format_bytes(1.5e6), "1.4 MB")
  expect_equal(format_bytes(1.5e9), "1.4 GB")
})

test_that("ukh_list_to_df handles empty input", {
  expect_equal(nrow(ukh_list_to_df(list())), 0)
})

test_that("ukh_list_to_df handles heterogeneous records", {
  items <- list(
    list(a = 1, b = "x"),
    list(a = 2, c = "y")
  )
  df <- ukh_list_to_df(items)
  expect_equal(nrow(df), 2L)
  expect_true(all(c("a", "b", "c") %in% names(df)))
})

test_that("ukh_cache_dir creates directory", {
  op <- options(ukhousing.cache_dir = tempfile("ukh_cache_"))
  on.exit(options(op))
  d <- ukh_cache_dir()
  expect_true(dir.exists(d))
})

test_that("ukh_download leaves no cache file behind when the request fails", {
  dest <- tempfile(fileext = ".csv")
  on.exit(unlink(dest), add = TRUE)
  httr2::local_mocked_responses(function(req) {
    httr2::response(
      403,
      headers = list("content-type" = "text/html"),
      body = charToRaw("<html>Forbidden</html>")
    )
  })
  expect_error(ukh_download("https://example.test/data.csv", dest))
  expect_false(file.exists(dest))
  expect_length(list.files(dirname(dest), pattern = "^ukh_dl_"), 0L)
})

test_that("ukh_download moves a successful download into place", {
  dest <- tempfile(fileext = ".csv")
  on.exit(unlink(dest), add = TRUE)
  httr2::local_mocked_responses(function(req) {
    httr2::response(
      200,
      headers = list("content-type" = "text/csv"),
      body = charToRaw("Date,Value\n2020-01-01,1\n")
    )
  })
  expect_equal(ukh_download("https://example.test/data.csv", dest), dest)
  expect_true(file.exists(dest))
})
