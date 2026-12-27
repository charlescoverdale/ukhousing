# Counts in fixtures/pp-2024.csv and pp-2021.csv were made with Python's csv module.

test_that("a year is read with the right types", {
  serve_fixtures()
  d <- quietly(ukh_ppd(2024))
  expect_named(d, .ppd_cols)
  expect_equal(nrow(d), 241L)
  expect_s3_class(d$date, "Date")
  expect_type(d$price, "double")
  expect_equal(sum(is.na(d$postcode)), 3L)
  # The second call reads the saved copy.
  expect_equal(ukh_ppd(2024), d)
})

test_that("filters agree with a count of the file", {
  serve_fixtures()
  n <- function(...) nrow(quietly(ukh_ppd(2024, ...)))
  expect_equal(n(category = "A"), 128L)
  expect_equal(n(category = "additional"), 241L - 128L)
  expect_equal(n(new_build = TRUE), 4L)
  expect_equal(n(new_build = FALSE), 237L)
  expect_equal(n(tenure = "leasehold"), 88L)
  expect_equal(n(tenure = "L"), 88L)
  expect_equal(n(property_type = "detached"), 44L)
  expect_equal(n(to = "2024-06"), 87L)
  expect_equal(n(from = "2024-03", to = "2024-03"), 12L)
  expect_equal(sort(quietly(ukh_ppd(2024, la = "Westminster", category = "A"))$price),
               c(6e5, 12e5, 27e5, 315e4, 375e4, 41e5, 525e4, 12e6))
})

test_that("a postcode district does not run into its neighbours", {
  serve_fixtures()
  pc <- function(x) quietly(ukh_ppd(2024, postcode = x))$postcode
  # E1 and E1W, which is part of it, but not E10 to E18.
  expect_setequal(pc("E1"), c("E1 4AA", "E1 3AA", "E1 1AA", "E1 5AA",
                              grep("^E1W ", pc("E"), value = TRUE)))
  expect_length(pc("E1"), 10L)
  expect_length(pc("E1W"), 5L)
  expect_length(pc("E"), 40L)
  expect_equal(pc("E1 4"), "E1 4AA")
  expect_equal(pc("E1 4AA"), "E1 4AA")
  expect_equal(pc("e14aa"), "E1 4AA")
  expect_setequal(pc(c("E1 4AA", "E1 3AA")), c("E1 4AA", "E1 3AA"))
  # "E14" is a district of its own, not sector 4 of E1.
  expect_true(all(startsWith(pc("E14"), "E14 ")))
  for (x in list("E1*", "", "London", "1AA", NA_character_, 1, character(0))) {
    expect_error(ukh_ppd(2024, postcode = x), "postcode")
  }
})

test_that("a council is found by its official name, code and Land Registry's name", {
  serve_fixtures()
  n <- function(x) nrow(quietly(ukh_ppd(2024, la = x)))
  expect_equal(n("Bristol, City of"), 18L)
  expect_equal(n("Bristol"), 18L)
  expect_equal(n("E06000023"), 18L)
  expect_equal(n("Kingston upon Hull, City of"), 18L)
  expect_equal(n("Herefordshire, County of"), 18L)
  expect_equal(n("St. Helens"), 18L)
  expect_equal(n("Telford and Wrekin"), 18L)
  expect_equal(n("Rhondda Cynon Taf"), 18L)
  expect_equal(n("Bournemouth, Christchurch and Poole"), 18L)
  expect_equal(n("County Durham"), 19L)
  expect_equal(n("Durham"), 19L)
  expect_equal(n(c("Bristol", "Westminster")), 36L)
})

test_that("a council includes the districts it replaced, and says so", {
  serve_fixtures()
  expect_message(som <- ukh_ppd(2021, la = "Somerset"), "MENDIP")
  expect_equal(c(table(som$district)),
               c(MENDIP = 6L, SEDGEMOOR = 5L, "SOMERSET WEST AND TAUNTON" = 2L, "SOUTH SOMERSET" = 6L))
  expect_equal(nrow(quietly(ukh_ppd(2021, la = "E06000066"))), 19L)
  # An old name is that district alone; North Somerset is another council.
  expect_equal(unique(quietly(ukh_ppd(2021, la = "Mendip"))$district), "MENDIP")
  expect_equal(unique(quietly(ukh_ppd(2021, la = "North Somerset"))$district), "NORTH SOMERSET")
  # The old code of a district that was merged finds the whole council.
  expect_equal(nrow(quietly(ukh_ppd(2021, la = "E07000187"))), 19L)
})

test_that("a council with no sales gives a warning that helps", {
  serve_fixtures()
  expect_warning(none <- quietly(ukh_ppd(2024, la = "Mendip")), "now part of Somerset")
  expect_equal(nrow(none), 0L)
  expect_named(none, .ppd_cols)
  expect_warning(quietly(ukh_ppd(2024, la = "Westminister")), "Did you mean .*Westminster")
  expect_error(ukh_ppd(2024, la = "S12000036"), "England and Wales only")
  expect_error(ukh_ppd(2024, la = ""), "la")
})

test_that("every council is found by name and by code", {
  for (i in seq_len(nrow(lad_regions))) {
    by_name <- .ppd_la(lad_regions$la_name[i])
    by_code <- .ppd_la(lad_regions$gss_code[i])
    expect_equal(by_name$district, by_code$district)
    expect_equal(sum(by_code$current), 1L)
  }
  wales <- unique(ppd_districts[grepl("^W", ppd_districts$gss_code), c("gss_code", "la_name")])
  expect_equal(nrow(wales), 22L)
  expect_setequal(wales$gss_code, hpi_regions$gss_code[grepl("^W06", hpi_regions$gss_code)])
})

test_that("the district table agrees with MHCLG's list of what replaced what", {
  # lad_successors is built from MHCLG's Table 600, ppd_districts from postcodes.
  old <- lad_successors[!duplicated(lad_successors$old_code), ]
  expect_true(all(ppd_districts$gss_code[grepl("^E", ppd_districts$gss_code)] %in% lad_regions$gss_code))
  pick <- function(x) ppd_districts$la_name[ppd_districts$district == x]
  expect_equal(pick("CARLISLE"), "Cumberland")
  expect_equal(pick("TAUNTON DEANE"), "Somerset")
  expect_equal(pick("THE WREKIN"), "Telford and Wrekin")
  expect_equal(pick("GLYNDWR"), "Denbighshire")
  expect_equal(pick("BRIGHTON"), "Brighton and Hove")
  expect_false(anyDuplicated(ppd_districts$district) > 0)
  expect_true(all(ppd_districts$share > 0.69, na.rm = TRUE))
  expect_true(all(old$gss_code %in% lad_regions$gss_code))
})

test_that("arguments are checked before anything is downloaded", {
  asked <- serve_fixtures()
  expect_error(ukh_ppd(1994), "1995")
  expect_error(ukh_ppd(2024.5), "1995")
  expect_error(ukh_ppd("2024"), "1995")
  expect_error(ukh_ppd(c(2020, 2021)), "one year")
  expect_error(ukh_ppd(2024, property_type = "bungalow"), "detached")
  expect_error(ukh_ppd(2024, tenure = "rented"), "freehold")
  expect_error(ukh_ppd(2024, category = "C"), "standard")
  expect_error(ukh_ppd(2024, new_build = "yes"), "TRUE")
  expect_error(ukh_ppd(2024, from = "01/02/2024"), "2024-03-31")
  expect_error(ukh_ppd(2024, from = 2020, to = 2021), "leave out all of 2024")
  expect_error(ukh_ppd(2024, from = "2024-06", to = "2024-01"), "is after")
  expect_length(asked(), 0L)
})

test_that("a summary agrees with the file, by month, type and district", {
  serve_fixtures()
  s <- quietly(ukh_ppd_summary(2024, by = "property_type"))
  expect_named(s, c("property_type", "n", "median_price", "mean_price", "total_value"))
  flat <- s[s$property_type == "flat", ]
  expect_equal(c(flat$n, flat$median_price, flat$total_value), c(49, 330000, 16229760))
  expect_equal(s$n[s$property_type == "semi"], 26L)
  m <- quietly(ukh_ppd_summary(2024, category = NULL))
  expect_equal(sum(m$n), 241L)
  expect_equal(m$n[m$month == "2024-03"], 12L)
  expect_true("CITY OF BRISTOL" %in% quietly(ukh_ppd_summary(2024, by = "la"))$la)
  expect_warning(none <- quietly(ukh_ppd_summary(2024, by = "la", la = "Mendip")))
  expect_named(none, c("la", "n", "median_price", "mean_price", "total_value"))
})

test_that("several years are joined, and years outside the dates are not fetched", {
  asked <- serve_fixtures()
  both <- quietly(ukh_ppd_years(c(2021, 2024, 2024), la = "Somerset"))
  expect_equal(c(table(format(both$date, "%Y"))), c("2021" = 19L, "2024" = 18L))
  asked <- serve_fixtures()
  one <- quietly(ukh_ppd_years(2019:2021, la = "Swale", from = 2021))
  expect_equal(nrow(one), 6L)
  expect_match(asked(), "pp-2021.csv")
  expect_error(ukh_ppd_years(2019:2020, from = 2021), "leave out all")
  expect_error(ukh_ppd_years(integer(0)), "years")
  expect_error(ukh_ppd_years("2020"), "years")
})

test_that("a year not published yet is explained, and other failures are not hidden", {
  this <- as.integer(format(Sys.Date(), "%Y"))
  asked <- serve_fixtures()
  expect_error(quietly(ukh_ppd_bulk(this)), "may not be published yet", class = "ukhousing_not_found")
  expect_length(asked(), 1L)
  serve_fixtures(function(req) stop("Timeout was reached"))
  expect_error(quietly(ukh_ppd_bulk(2024)), "Timeout was reached", class = "ukhousing_connection")
  expect_length(list.files(getOption("ukhousing.cache_dir")), 0L)
})

test_that("an old copy is replaced only when Land Registry's file has changed", {
  asked <- serve_fixtures()
  path <- quietly(ukh_ppd_bulk(2024))
  expect_length(asked(), 1L)
  ukh_ppd_bulk(2024)
  expect_length(asked(), 1L)
  withr::local_options(ukhousing.cache_max_age = 0)
  ukh_ppd_bulk(2024)  # asks for the size only
  expect_length(asked(), 2L)
  cat("\n", file = path, append = TRUE)
  expect_message(ukh_ppd_bulk(2024), "has updated")
  expect_length(asked(), 4L)
  # If the size cannot be checked, the saved copy will do.
  httr2::local_mocked_responses(function(req) stop("offline"))
  expect_equal(ukh_ppd_bulk(2024), path)
})

test_that("a damaged parsed copy is made again", {
  serve_fixtures()
  d <- quietly(ukh_ppd(2024))
  rds <- file.path(getOption("ukhousing.cache_dir"), "pp-2024.rds")
  writeLines("not an rds file", rds)
  expect_equal(suppressWarnings(quietly(ukh_ppd(2024))), d)
})
