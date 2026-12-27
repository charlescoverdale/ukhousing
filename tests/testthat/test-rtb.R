test_that("sales and replacements for a council add up", {
  serve_fixtures()
  d <- quietly(ukh_rtb_ratio("Manchester", from = 2020, to = 2024))
  expect_equal(d$year, c("2020-21", "2021-22", "2022-23", "2023-24", "2024-25"))
  # Acquisitions of 18, 4, 16, 10 and 19 homes, and 18 completions in the first year.
  expect_equal(d$replacements, c(18, 4, 16, 10, 19))
  expect_equal(d$completions, c(18, 0, 0, 0, 0))
  expect_equal(d$eligible_sales[4:5], c(138, 136))
  expect_equal(d$replacements_per_sale[5], 19 / 136)
  r <- quietly(ukh_rtb_replacements("Manchester", from = 2020, to = 2020))
  expect_setequal(r$type, c("acquisition", "completion"))
  expect_equal(unique(quietly(ukh_rtb_replacements(provider = "he/gla"))$provider), "HE/GLA")
  expect_error(quietly(ukh_rtb_replacements(provider = "PRP")), "HE/GLA")
})

test_that("a council with no sales has no ratio, not an infinite one", {
  serve_fixtures()
  d <- quietly(ukh_rtb_ratio("Isles of Scilly"))
  none <- d$eligible_sales == 0
  expect_true(any(none))
  expect_true(all(is.na(d$replacements_per_sale[none])))
  expect_error(quietly(ukh_rtb_ratio(to = 2005)), "The series starts in")
})

test_that("a new kind of replacement is kept and reported, not counted", {
  x <- readLines(fixture("rtb_replacements.csv"), encoding = "UTF-8")
  new <- sub('"(Starts|Acquisitions|Completions)",([0-9]+)$', '"Conversions",\\2', x[4])
  expect_match(new, "Conversions")
  f <- withr::local_tempfile(lines = c(x[1:3], new), fileext = ".csv")
  expect_warning(d <- .rtb_repl_tidy(f), "Conversions")
  expect_true("conversions" %in% d$type)
})
