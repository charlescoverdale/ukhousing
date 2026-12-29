# What happens when a site is down or has changed. ukh_hpi() stands for every
# function that saves a file: they share .fetch().

down <- function(req) stop("Could not resolve host")
page <- function(req) reply("<!DOCTYPE html><html>We have moved</html>")

test_that("with no saved copy, a failure is one clear error and nothing is saved", {
  fails <- function(answer, message) {
    serve(answer)
    expect_error(quietly(ukh_hpi("Leeds")), message)
    expect_length(list.files(getOption("ukhousing.cache_dir")), 0)
  }
  fails(down, "No answer from landregistry.data.gov.uk: Could not resolve host")
  fails(function(req) reply(status = 500), "HTTP error 500")
  fails(page, "a web page")
  fails(function(req) reply(), "an empty reply")
  serve(down)
  expect_error(quietly(ukh_ppd(2024)), "No answer from price-paid-data")
  expect_error(quietly(ukh_ppd_address("E1 6AN")), "No answer from")
  expect_error(quietly(ukh_pipr()), "No answer from www.ons.gov.uk")
  expect_error(quietly(ukh_planning("tree", la = "Leeds")), "No answer from www.planning.data.gov.uk")
})

test_that("an old copy is checked, and used with a warning when there is no new one", {
  asked <- serve()
  a <- quietly(ukh_hpi("Leeds"))
  path <- list.files(getOption("ukhousing.cache_dir"), full.names = TRUE)
  expect_equal(basename(path), "hpi_all_leeds.csv")
  quietly(ukh_hpi("Leeds"))
  expect_length(asked(), 1)

  old <- as.POSIXct("2026-12-06 09:05:00", tz = "UTC")
  since <- NULL
  Sys.setFileTime(path, old)
  httr2::local_mocked_responses(function(req) {
    since <<- req$headers[["If-Modified-Since"]]
    reply(status = 304)
  })
  expect_equal(quietly(ukh_hpi("Leeds")), a)
  expect_equal(as.character(since), "Sun, 06 Dec 2026 09:05:00 GMT")
  expect_true(difftime(Sys.time(), file.mtime(path), units = "mins") < 5)  # checked today

  for (answer in list(down, page)) {
    Sys.setFileTime(path, old)
    httr2::local_mocked_responses(answer)
    expect_warning(b <- quietly(ukh_hpi("Leeds")), "saved on 2026-12-06")
    expect_equal(b, a)
    expect_error(quietly(ukh_hpi("Leeds", refresh = TRUE)), "Leave out `refresh`")
  }
  expect_error(ukh_hpi("Leeds", refresh = NA), "`refresh` must be")
  withr::local_options(ukhousing.cache_max_age = "a week")
  expect_error(ukh_hpi("Leeds"), "cache_max_age")
})

test_that("clearing the saved files leaves the user's own alone", {
  dir <- withr::local_tempdir()
  withr::local_options(ukhousing.cache_dir = dir)
  saved <- c("hpi_all_king's-lynn-and-west-norfolk.csv", "pp-2024.csv", "pipr.xlsx", "planning_organisations.json")
  own <- c("thesis.docx", "hpi_notes.csv", "pp-notes.csv", "results")
  dir.create(file.path(dir, "results"))
  file.create(file.path(dir, c(saved, own[1:3])))
  expect_message(ukh_clear_cache(), "Deleted 4 saved files")
  expect_setequal(list.files(dir), own)
  # The package's own folder is emptied, files from older versions included.
  withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir())
  withr::local_options(ukhousing.cache_dir = NULL)
  dir <- tools::R_user_dir("ukhousing", "cache")
  dir.create(dir, recursive = TRUE)
  file.create(file.path(dir, "file_from_an_old_version.rds"))
  quietly(ukh_clear_cache())
  expect_length(list.files(dir), 0)
})
