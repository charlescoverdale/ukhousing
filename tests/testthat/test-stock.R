# Expected values read from MHCLG's Tables 100 and 600 with Python.

test_that("the dwelling stock is read from sheets with different layouts", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  d <- quietly(ukh_dwelling_stock())
  # The 2009 sheet has no GSS codes.
  expect_equal(sort(unique(d$year)), c(2010L, 2013L, 2025L))
  expect_setequal(d$tenure, .stock_tenures)
  m <- d[d$la_name == "Manchester", ]
  expect_equal(m$dwellings[m$year == 2010], c(18107, 51856, 463, 142224.3))
  expect_equal(m$dwellings[m$year == 2025], c(15086, 52114, 175, 176661))
  cumb <- d[d$gss_code == "E06000063", ]
  # Allerdale, Carlisle and Copeland; then Cumberland itself.
  expect_equal(cumb$dwellings[cumb$year == 2010][1:2], c(3 + 24 + 0, 8585 + 7402 + 6277))
  expect_equal(cumb$dwellings[cumb$year == 2025], c(29, 22747, 36, 117190))
  expect_equal(unique(d$la_name[d$gss_code == "E08000038"]), "Barnsley")
  expect_false(any(grepl("^E(92|12)", d$gss_code)))
})

test_that("waiting lists follow councils through reorganisation", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  s <- quietly(ukh_waiting_list("Somerset"))
  at <- function(y) s$households[s$year == y]
  # Mendip, Sedgemoor, Somerset West and Taunton, South Somerset; then Somerset.
  expect_equal(at(2023), 2243 + 2801 + 3859 + 3000)
  # Mendip, Sedgemoor, South Somerset, Taunton Deane and West Somerset.
  expect_equal(at(2013), 3500 + 4807 + 4150 + 3633 + 1173)
  expect_equal(c(at(2024), at(2026)), c(9884, 13116))
  t <- quietly(ukh_waiting_list("Telford and Wrekin", from = 2023))
  # Zeros as published, and a year that is not available.
  expect_equal(t$households, c(0, NA, 0, 0))
})

test_that("tenure, years and area can be chosen", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  n <- function(...) nrow(quietly(ukh_dwelling_stock(...)))
  expect_equal(unique(quietly(ukh_dwelling_stock(tenure = "LOCAL authority"))$tenure), "Local authority")
  # 2024-25 ends on 31 March 2025.
  expect_equal(unique(quietly(ukh_dwelling_stock(from = "2024-25"))$year), 2025L)
  expect_equal(unique(quietly(ukh_dwelling_stock(to = "2009-10"))$year), 2010L)
  expect_equal(n("Manchester"), 12L)
  expect_equal(n("E07000028", from = 2025), 4L)
  expect_error(quietly(ukh_dwelling_stock(tenure = "Council")), "Unknown tenure")
  expect_error(quietly(ukh_dwelling_stock(from = "2015/16")), "year")
  expect_error(quietly(ukh_dwelling_stock(from = 2020, to = 2010)), "after")
  expect_error(quietly(ukh_waiting_list("Cardiff")), "England only", class = "ukhousing_unknown_area")
})

test_that("a renamed column is an error", {
  skip_if_not_installed("readODS")
  x <- .read_ods_text(fixture("table_100.ods"), "2025")
  x[] <- lapply(x, function(v) sub("^Private sector", "Private homes", v))
  f <- withr::local_tempfile(fileext = ".ods")
  readODS::write_ods(x, f, sheet = "2025", col_names = FALSE)
  expect_error(.t100_tidy(f), "Table 100", class = "ukhousing_layout")
})
