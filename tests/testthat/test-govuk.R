test_that("each file is found by its title among the others on the page", {
  serve_fixtures()
  file <- function(page, title) basename(.govuk_attachment_url(page, title))
  expect_equal(file(.ahs_page, .ahs_title), "AHS_199192_to_202526_open_data.csv")
  expect_equal(file(.shs_page, .shs_title), "SHSD_Open_Data_1980_2025.csv")
  expect_equal(file(.shs_page, .rtb_sales_title), "Right_to_Buy_sales_open_data.csv")
  expect_equal(file(.shs_page, .rtb_repl_title), "Right_to_Buy_replacements_open_data.csv")
  expect_equal(file(.stock_page, .stock_title), "LiveTable100.ods")
  expect_equal(file(.waiting_page, .waiting_title), "Live_Table_600.ods")
  expect_error(.govuk_attachment_url(.stock_page, "^Table 999"), "found 0", class = "ukhousing_layout")
  expect_error(.govuk_attachment_url(.stock_page, "^Table"), "found", class = "ukhousing_layout")
})

test_that("a saved result is used until GOV.UK lists a new file", {
  asked <- serve_fixtures()
  a <- quietly(ukh_social_sales())
  expect_length(asked(), 2L)
  expect_equal(quietly(ukh_social_sales()), a)
  expect_length(asked(), 2L)
  withr::local_options(ukhousing.cache_max_age = 0)
  # The page is looked at again, and the file, which is the same, is not.
  expect_equal(quietly(ukh_social_sales()), a)
  expect_length(asked(), 3L)
  quietly(ukh_social_sales(refresh = TRUE))
  expect_length(asked(), 5L)
})

test_that("a result saved by an earlier version of the package is made again", {
  asked <- serve_fixtures()
  a <- quietly(ukh_social_sales())
  rds <- file.path(getOption("ukhousing.cache_dir"), "social_sales.rds")
  expect_setequal(names(attributes(a)), c("names", "row.names", "class"))
  old <- structure(a[1:3, ], source_url = attr(readRDS(rds), "source_url"))
  saveRDS(old, rds)
  expect_equal(quietly(ukh_social_sales()), a)
  expect_length(asked(), 4L)
})

test_that("without a connection the saved copy is used, with its date", {
  serve_fixtures()
  a <- quietly(ukh_social_sales())
  withr::local_options(ukhousing.cache_max_age = 0)
  httr2::local_mocked_responses(function(req) stop("Could not resolve host"))
  expect_warning(b <- quietly(ukh_social_sales()), format(Sys.Date()))
  expect_equal(b, a)
  # But not when a new copy was asked for, or when there is none.
  expect_error(quietly(ukh_social_sales(refresh = TRUE)), class = "ukhousing_connection")
  expect_error(quietly(ukh_affordable_supply()), class = "ukhousing_connection")
})

test_that("a file with a column missing is an error", {
  x <- readLines(fixture("social_sales.csv"), encoding = "UTF-8")
  f <- withr::local_tempfile(lines = c(sub("Units", "Homes", x[1]), x[-1]), fileext = ".csv")
  expect_error(.shs_tidy(f), "Units", class = "ukhousing_layout")
  f <- withr::local_tempfile(lines = c(sub("LAD24CD", "LA_CD", x[1]), x[-1]), fileext = ".csv")
  expect_error(.shs_tidy(f), "LAD", class = "ukhousing_layout")
})

test_that("a council is found by name, code, old code and near miss", {
  expect_equal(.match_area("St Albans", NULL), "E07000240")
  expect_equal(.match_area(c("Leeds", "leeds", "E08000035"), NULL), "E08000035")
  expect_equal(.match_area("e08000016", NULL), "E08000038")
  expect_equal(.match_area("London", NULL), "E12000007")
  expect_null(.match_area(NULL, NULL))
  for (i in seq_len(nrow(lad_regions))) {
    expect_equal(.match_area(lad_regions$la_name[i], NULL), lad_regions$gss_code[i])
  }
  err <- function(x, by = "la") tryCatch(.match_area(x, NULL, by), error = conditionMessage)
  expect_match(err("Manchster"), "Did you mean .*Manchester")
  expect_match(err("Harrogate"), "now part of North Yorkshire")
  expect_match(err("Glasgow"), "England only")
  expect_match(err("Leeds", "region"), "not a region")
  for (x in list(1, character(0), NA_character_)) expect_match(err(x), "character vector")
  # A council newer than the package's table is taken from the data.
  new <- data.frame(gss_code = "E06000099", la_name = "Newshire", region_code = "E12000001",
                    region_name = "North East")
  expect_equal(.match_area("Newshire", new), "E06000099")
})
