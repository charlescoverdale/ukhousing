test_that("ukh_hpi fetches data for united-kingdom", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")

  df <- ukh_hpi("united-kingdom", from = "2020-01-01", to = "2020-12-01")
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
  expect_true(all(c("date", "region", "hpi", "avg_price") %in% names(df)))
  expect_true(all(df$region == "united-kingdom"))
})

test_that("ukh_hpi accepts different case", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")

  d1 <- ukh_hpi("England", from = "2020-01-01", to = "2020-06-01")
  d2 <- ukh_hpi("england", from = "2020-01-01", to = "2020-06-01")
  expect_equal(d1$region[1], "england")
  expect_equal(d2$region[1], "england")
})

test_that("ukh_hpi caches results", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")

  d1 <- ukh_hpi("england", from = "2020-01-01", to = "2020-03-01")
  d2 <- ukh_hpi("england", from = "2020-01-01", to = "2020-03-01")
  expect_identical(d1, d2)
})

test_that("ukh_hpi_compare merges multiple regions", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")

  df <- ukh_hpi_compare(
    c("england", "wales"),
    measure = "avg_price",
    from = "2020-01-01", to = "2020-03-01"
  )
  expect_s3_class(df, "data.frame")
  expect_true(all(c("date", "england", "wales") %in% names(df)))
})

test_that("ukh_hpi_compare validates measure", {
  expect_error(ukh_hpi_compare(c("england"), measure = "invalid"))
})

test_that("ukh_hpi_compare validates regions arg", {
  expect_error(ukh_hpi_compare(character(0)))
  expect_error(ukh_hpi_compare(NULL))
})

test_that("ukh_hpi maps the current percentage-change and buyer columns", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")
  x <- ukh_hpi("england", from = "2025-01-01")
  # Land Registry relabelled these "Percentage change (monthly/yearly) All
  # property types"; the old patterns left both columns entirely NA.
  expect_false(all(is.na(x$pct_change_monthly)))
  expect_false(all(is.na(x$pct_change_annual)))
  expect_false(all(is.na(x$avg_price_first_time_buyer)))
})

test_that("the HPI download URL pins the English layout", {
  u <- .hpi_csv_url("england", "2025-01-01", NULL)
  expect_match(u, "lang=en", fixed = TRUE)
})

test_that("Welsh HPI headers are read as their English equivalents", {
  # Land Registry intermittently serves the download with Welsh headers;
  # these values are from the England file of 2026-12-02 (September 2026).
  raw <- data.frame(
    "Name" = "Lloegr",
    "Period" = "2026-09",
    "Sales volume" = NA,
    "Pris cyfartalog Pob math o eiddo" = 292998,
    "Newid canrannol (blynyddol) Pob math o eiddo" = 0.8,
    "Newid canrannol (misol) Pob math o eiddo" = -0.4,
    "Mynegai prisiau tai Pob math o eiddo" = 100.5,
    "Pris cyfartalog Tai ar wahân" = 470000,
    "Pris cyfartalog Prynwyr am y tro cyntaf" = 245052,
    check.names = FALSE
  )
  x <- .hpi_tidy(raw, "england")
  expect_equal(x$avg_price, 292998)
  expect_equal(x$pct_change_annual, 0.8)
  expect_equal(x$pct_change_monthly, -0.4)
  expect_equal(x$hpi, 100.5)
  expect_equal(x$avg_price_detached, 470000)
  expect_equal(x$avg_price_first_time_buyer, 245052)
})

test_that("English HPI headers pass through unchanged", {
  n <- c("Average price All property types", "Percentage change (yearly) Detached houses")
  expect_identical(.hpi_english_names(n), n)
})

test_that("ukh_hpi accepts a GSS code and an area name", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")
  by_code <- ukh_hpi("E09000033", from = "2025-01-01", to = "2025-03-01")
  by_name <- ukh_hpi("Westminster", from = "2025-01-01", to = "2025-03-01")
  expect_equal(unique(by_code$region), "city-of-westminster")
  expect_equal(by_code$avg_price, by_name$avg_price)
  expect_false(anyNA(by_code$avg_price))
})

test_that("ukh_hpi suggests a region when Land Registry rejects one", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("hpi")
  expect_error(ukh_hpi("Westminister"), "City of Westminster")
})
