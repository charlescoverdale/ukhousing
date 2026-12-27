# Expected values read from MHCLG's files with Python.

test_that("the latest quarter is read by council, region and England", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  d <- quietly(ukh_homelessness())
  expect_equal(unique(d$quarter_end), as.Date("2026-06-30"))
  n <- d[d$la_name == "Newham", ]
  expect_equal(unlist(n[names(.hclic_measures)]), c(
    assessments = 1048, owed_prevention = 453, owed_relief = 475, ta_households = 7774,
    ta_with_children = 5620, ta_children = 11248, ta_bed_and_breakfast = 107, area_households = 126480
  ))
  r <- quietly(ukh_homelessness("London", by = "region"))
  expect_equal(nrow(r), 1L)
  expect_equal(c(r$assessments, r$ta_households, r$ta_children), c(18160, 76280, 102070))
  e <- quietly(ukh_homelessness(by = "england"))
  expect_equal(c(e$assessments, e$owed_prevention, e$owed_relief, e$ta_households, e$ta_children),
               c(89260, 38750, 41850, 136280, 178690))
  expect_equal(quietly(ukh_homelessness(by = "region"))$region_code, sprintf("E1200000%d", 1:9))
})

test_that("England goes back to 1998, for temporary accommodation only", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  e <- quietly(ukh_homelessness(by = "england", from = 1998, to = 2018))
  expect_equal(e$quarter_end, as.Date(c("1998-03-31", "2018-06-30")))
  expect_equal(e$ta_households, c(47520, 82390))
  expect_equal(e$ta_bed_and_breakfast, c(4820, 6890))
  expect_equal(e$assessments, c(NA, 69010))
})

test_that("older workbooks with other headings are read", {
  skip_if_not_installed("readODS")
  skip_if_not_installed("readxl")
  serve_fixtures()
  # The page lists 29 quarters; only June 2019 is asked for.
  d <- quietly(ukh_homelessness(to = "2019-06"))
  expect_equal(unique(d$quarter_end), as.Date("2019-06-30"))
  expect_false(all(is.na(d$owed_prevention)) || all(is.na(d$ta_children)))
  expect_gt(d$area_households[d$la_name == "Manchester"], 2e5)
})

test_that("households in the area are right in the quarter with a scrambled sheet", {
  skip_if_not_installed("readODS")
  # On sheet A1 Coventry has 27 thousand households and Crawley 154. TA1 is right.
  d <- .hclic_la_tidy(fixture("homelessness_202106.ods"), "2021-06")
  at <- function(d, code) d$area_households[d$gss_code == code]
  expect_equal(at(d, "E08000026"), 151161)
  expect_equal(at(d, "E07000226"), 45489)
  expect_equal(at(d, "E08000003"), 217381)
  # In June 2020 it is TA1 that is wrong: no households in Coventry or Westminster.
  old <- .hclic_la_tidy(fixture("homelessness_202006.ods"), "2020-06") |> suppressWarnings()
  expect_equal(at(old, "E08000026"), 149178)
  expect_equal(at(old, "E09000033"), 121823)
})

test_that("a new scrambled file would be reported", {
  skip_if_not_installed("readODS")
  expect_warning(.hclic_la_tidy(fixture("homelessness_202106.ods"), "2027-06"), "very different counts")
  expect_no_warning(.hclic_la_tidy(fixture("homelessness_202606.ods"), "2026-06"))
})

test_that("a suppressed count in a merged district is not counted as zero", {
  skip_if_not_installed("readODS")
  skip_if_not_installed("readxl")
  serve_fixtures()
  whole <- .hclic_la_tidy(fixture("homelessness_201906.xlsx"), "2019-06")
  parts <- whole[whole$gss_code %in% c("E07000026", "E07000028", "E07000029"), ]
  c1 <- quietly(ukh_homelessness("Cumberland", to = "2019-06"))
  for (m in names(.hclic_measures)) expect_equal(c1[[m]], sum(parts[[m]]))
})

test_that("a period with no tables is an error that says when they start", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  expect_error(quietly(ukh_homelessness(to = 2018)), "April to June 2019")
  expect_error(ukh_homelessness(from = "Q2 2025"), "from")
  expect_error(ukh_homelessness("London", by = "england"), "Leave")
  expect_error(quietly(ukh_homelessness("Newham", by = "region")), "not a region")
  expect_error(quietly(ukh_homelessness("Carlisle")), "now part of Cumberland")
})

test_that("the list of quarters skips yearly, older and duplicate files", {
  pages <- jsonlite::fromJSON(fixture("govuk_pages.json"))
  q <- .hclic_quarters(pages[[.hclic_page]])
  expect_equal(nrow(q), 29L)
  expect_equal(range(q$quarter_end), as.Date(c("2019-06-30", "2026-06-30")))
  # Every quarter in between, once.
  expect_true(all(diff(as.numeric(q$quarter_end)) %in% 90:92))
})
