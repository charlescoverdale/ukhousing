# Expected values were read from the XML of the ONS workbook with Python.

ons <- function(req) {
  if (grepl("statistics/data$", req$url)) return(reply_json(list(datasets = list(list(uri = "/x/dec"), list(uri = "/x/nov")))))
  if (grepl("/x/dec/data$", req$url)) return(reply_json(list(downloads = list(list(file = "rents.xlsx")))))
  reply_file("pipr.xlsx")
}

test_that("rents and their index are read, with the ONS's marks for gaps as missing", {
  asked <- serve(ons)
  d <- quietly(ukh_pipr())
  expect_match(utils::URLdecode(asked()[3]), "uri=/x/dec/rents.xlsx", fixed = TRUE)
  at <- function(d, place, month) d[d$region == place & d$date == as.Date(month), ]
  x <- at(d, "Leeds", "2026-08-01")
  expect_equal(x$gss_code, "E08000035")
  expect_equal(x$parent_region, "Yorkshire and The Humber")
  expect_equal(unlist(x[5:8], use.names = FALSE), c(115.654784, 0.460088, 4.2298, 1145))
  expect_true(is.na(at(d, "Leeds", "2015-01-01")$annual_change_pct))
  # The rental market areas of Northern Ireland have no code, and stop earlier.
  expect_true(all(is.na(d$gss_code[d$region == "Belfast BRMA"])))
  expect_true(is.na(at(d, "Belfast BRMA", "2026-11-01")$index))
  # The bedroom and property series are other columns of the same file.
  expect_equal(at(quietly(ukh_pipr("one bed")), "Leeds", "2026-08-01")$rental_price_gbp, 782)
  expect_equal(at(quietly(ukh_pipr("four or more bed")), "United Kingdom", "2026-11-01")$index, 122.35132)
  expect_equal(at(quietly(ukh_pipr("semidetached")), "Leeds", "2026-08-01")$rental_price_gbp, 1226)
  expect_length(asked(), 3)
  expect_error(ukh_pipr("five bed"), "`property` must be one of")
})

test_that("a page or a workbook that has changed is an error", {
  serve(function(req) reply_json(list(datasets = list())))
  expect_error(quietly(ukh_pipr()), "no longer lists it")
  serve(function(req) if (grepl("/data$", req$url)) ons(req) else reply("PK but not a workbook"))
  expect_error(suppressWarnings(quietly(ukh_pipr())), "Could not read the ONS workbook")
})
