# The files in fixtures/ are rows of the published files (data-raw/test_fixtures.R).
# serve_fixtures() stands in for the web: it answers the package's own requests with
# them, so the tests run the same code as a user's call, from address to result.

fixture <- function(name) test_path("fixtures", name)

.fixture_for <- c(
  "AHS_199192_to_202526_open_data.csv" = "affordable_supply.csv",
  "SHSD_Open_Data_1980_2025.csv" = "social_sales.csv",
  "Right_to_Buy_sales_open_data.csv" = "rtb_sales.csv",
  "Right_to_Buy_replacements_open_data.csv" = "rtb_replacements.csv",
  "Live_Table_1012.ods" = "table_1012.ods",
  "AH_Q1_2026-27_MI.ods" = "table_1012_mi.ods",
  "LiveTable100.ods" = "table_100.ods",
  "Live_Table_600.ods" = "table_600.ods",
  "DetailedLA_201906_revised.xlsx" = "homelessness_201906.xlsx",
  "Detailed_LA_202006_Revised_Fixed.ods" = "homelessness_202006.ods",
  "DetailedLA_202106_revised_corrected.ods" = "homelessness_202106.ods",
  "StatutoryHomelessness_Apr-Jun2026_DetailedLocalAuthorityData_202606.ods" = "homelessness_202606.ods",
  "StatutoryHomelessness_EnglandTimeSeries_Apr-Jun2026_202606.ods" = "homelessness_england.ods",
  "pp-2024.csv" = "pp-2024.csv",
  "pp-2021.csv" = "pp-2021.csv",
  "organisation.json" = "planning_organisations.json"
)

.answer <- function(body = raw(), status = 200L, type = "application/octet-stream", headers = list()) {
  httr2::response(status, headers = c(list("content-type" = type), headers), body = body)
}

.answer_file <- function(name) {
  path <- fixture(name)
  size <- file.info(path)$size
  .answer(readBin(path, "raw", size), headers = list("content-length" = as.character(size)))
}

.web <- function(req) {
  url <- utils::URLdecode(req$url)
  if (grepl("/app/ukhpi/download/", url)) {
    slug <- sub("^.*/region/([^&]+)&.*$", "\\1", url)
    file <- paste0("hpi_", slug, ".csv")
    # What Land Registry does with an area it does not know.
    if (!file.exists(fixture(file))) return(.answer(status = 400L))
    return(.answer_file(file))
  }
  if (startsWith(url, "https://www.gov.uk/api/content")) {
    pages <- jsonlite::fromJSON(fixture("govuk_pages.json"), simplifyVector = FALSE)
    page <- pages[[sub("https://www.gov.uk/api/content", "", url, fixed = TRUE)]]
    body <- jsonlite::toJSON(list(details = list(attachments = page)), auto_unbox = TRUE)
    return(.answer(charToRaw(enc2utf8(as.character(body))), type = "application/json"))
  }
  file <- .fixture_for[basename(url)]
  if (is.na(file)) return(.answer(status = if (grepl("pp-", url)) 403L else 404L))
  .answer_file(file)
}

# An empty cache, and the web answered by `answer` until the calling test ends.
# Returns a function that gives the addresses asked for so far.
serve_fixtures <- function(answer = .web, env = parent.frame()) {
  withr::local_options(
    ukhousing.cache_dir = withr::local_tempdir("ukh_", .local_envir = env),
    .local_envir = env
  )
  asked <- character(0)
  httr2::local_mocked_responses(function(req) {
    asked <<- c(asked, req$url)
    answer(req)
  }, env = env)
  invisible(function() asked)
}

quietly <- function(x) suppressMessages(x)
