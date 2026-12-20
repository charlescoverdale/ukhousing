test_that("ukh_regions returns a data.frame", {
  r <- ukh_regions()
  expect_s3_class(r, "data.frame")
  expect_equal(nrow(r), 405L)
  expect_false(anyDuplicated(r$slug) > 0)
  expect_false(anyDuplicated(r$gss_code) > 0)
  expect_true(all(grepl("^[EWSNK][0-9]{8}$", r$gss_code)))
  expect_named(r, c("slug", "name", "gss_code", "tier"))
})

test_that("ukh_regions includes the big three countries", {
  r <- ukh_regions(tier = "country")
  expect_true("united-kingdom" %in% r$slug)
  expect_true("england" %in% r$slug)
  expect_true("scotland" %in% r$slug)
  expect_true("wales" %in% r$slug)
})

test_that("ukh_regions filters by tier", {
  regions <- ukh_regions(tier = "region")
  expect_equal(nrow(regions), 9L)  # 9 English ITL1 regions
  expect_true(all(regions$tier == "region"))

  la <- ukh_regions(tier = "la")
  expect_true(nrow(la) > 0)
  expect_true(all(la$tier == "la"))
})

test_that("ukh_regions rejects invalid tier", {
  expect_error(ukh_regions(tier = "invalid"))
})

test_that("the region table has the slugs the 0.2.1 table got wrong", {
  r <- ukh_regions()
  expect_true(all(c("city-of-bristol", "city-of-nottingham", "city-of-plymouth",
                    "city-of-edinburgh", "city-of-glasgow") %in% r$slug))
  expect_equal(r$gss_code[r$slug == "west-midlands-region"], "E12000005")
})

# 405 requests in a row: fine from a home connection now and then, but on a
# shared CI address every week it looks like scraping, and Land Registry
# already refuses some runners. Run it locally only.
test_that("every region in the table returns UK HPI data", {
  skip_on_cran()
  skip_on_ci()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("UKHOUSING_LIVE_TESTS")),
              "Set UKHOUSING_LIVE_TESTS=1 to check all 405 regions.")
  failed <- character(0)
  for (s in ukh_regions()$slug) {
    d <- tryCatch(suppressMessages(ukh_hpi(s, from = "2025-01-01", to = "2025-03-01")),
                  error = function(e) data.frame())
    if (nrow(d) == 0L || all(is.na(d$avg_price))) failed <- c(failed, s)
  }
  expect_equal(failed, character(0))
})
