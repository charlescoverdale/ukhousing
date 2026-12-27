# Expected values read from the ONS workbook of December 2026 with Python.

test_that("rents and their index are read, with markers as missing", {
  skip_if_not_installed("readxl")
  d <- .pipr_tidy(suppressMessages(as.data.frame(readxl::read_excel(
    fixture("pipr.xlsx"), sheet = "Table 1", skip = 2, col_types = "text", .name_repair = "minimal"))))
  expect_named(d, c("date", "gss_code", "region", "parent_region", "index", "monthly_change_pct",
                    "annual_change_pct", "rental_price_gbp"))
  expect_s3_class(d$date, "Date")
  at <- function(r, m) d[d$region == r & d$date == as.Date(m), ]
  expect_equal(at("Leeds", "2023-01-01")$index, 100)
  expect_true(is.na(at("Leeds", "2015-01-01")$annual_change_pct))
  # The rental market areas of Northern Ireland have no code of their own.
  expect_true(all(is.na(d$gss_code[d$region == "Belfast BRMA"])))
  expect_false(any(grepl("[", unlist(d[vapply(d, is.character, NA)]), fixed = TRUE)))
  expect_false(anyDuplicated(d[c("region", "date")]) > 0)
})

test_that("the bedroom and property measures are different columns", {
  skip_if_not_installed("readxl")
  raw <- suppressMessages(as.data.frame(readxl::read_excel(
    fixture("pipr.xlsx"), sheet = "Table 1", skip = 2, col_types = "text", .name_repair = "minimal")))
  leeds <- vapply(.pipr_measures, function(p) {
    d <- .pipr_tidy(raw, p)
    d$rental_price_gbp[d$region == "Leeds" & d$date == as.Date("2026-08-01")]
  }, numeric(1L))
  expect_false(anyDuplicated(leeds) > 0)
  expect_true(leeds[["one bed"]] < leeds[["two bed"]] && leeds[["two bed"]] < leeds[["three bed"]] &&
                leeds[["three bed"]] < leeds[["four or more bed"]])
})

test_that("the workbook is found through the release list", {
  skip_if_not_installed("readxl")
  asked <- serve_fixtures(function(req) {
    if (grepl("statistics/data$", req$url)) {
      return(.answer(charToRaw('{"datasets":[{"uri":"/x/december2026"},{"uri":"/x/november2026"}]}'),
                     type = "application/json"))
    }
    if (grepl("december2026/data$", req$url)) {
      return(.answer(charToRaw('{"downloads":[{"file":"rents.xlsx"}]}'), type = "application/json"))
    }
    .answer_file("pipr.xlsx")
  })
  d <- quietly(ukh_pipr())
  expect_gt(nrow(d), 0L)
  expect_match(asked()[3], "uri=/x/december2026/rents.xlsx", fixed = TRUE)
  ukh_pipr("one bed")
  expect_length(asked(), 3L)
  expect_error(ukh_pipr("five bed"), "property")
  serve_fixtures(sparql <- function(req) .answer(charToRaw('{"datasets":[]}'), type = "application/json"))
  expect_error(quietly(ukh_pipr()), class = "ukhousing_layout")
})

test_that("a workbook with a missing column is an error", {
  expect_error(.pipr_tidy(data.frame("Time period" = "42005", check.names = FALSE)),
               "Area code", class = "ukhousing_layout")
})
