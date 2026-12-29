# The files in fixtures/ are rows of the published files (data-raw/test_fixtures.R).
# serve() stands in for the internet: it answers the package's own requests, so the
# tests run the same code as a user's call.

fixture <- function(name) test_path("fixtures", name)

reply <- function(body = raw(0), status = 200) {
  if (is.character(body)) body <- charToRaw(enc2utf8(body))
  httr2::response(status, body = body)
}
reply_file <- function(name) reply(readBin(fixture(name), "raw", 1e6))
reply_json <- function(x) reply(as.character(jsonlite::toJSON(x, auto_unbox = TRUE)))

web <- function(req) {
  url <- utils::URLdecode(req$url)
  file <- if (grepl("ukhpi", url)) paste0("hpi_", sub("^.*/id/region/([^&]+)&.*$", "\\1", url), ".csv") else
    if (grepl("organisation.json", url)) "planning_organisations.json" else basename(url)
  # Land Registry's file store says 403, not 404, for a file it does not have.
  if (file.exists(fixture(file))) reply_file(file) else reply(status = 403)
}

# An empty folder for saved files, and `answer` in place of the internet, until the
# calling test ends. Returns a function that gives the addresses asked for so far.
serve <- function(answer = web, env = parent.frame()) {
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir("ukh", .local_envir = env), .local_envir = env)
  asked <- character(0)
  httr2::local_mocked_responses(function(req) {
    asked <<- c(asked, req$url)
    answer(req)
  }, env = env)
  invisible(function() asked)
}

# The call without its messages.
quietly <- function(x) suppressMessages(x)

# Nothing is saved in the user's own folder, whatever a test does.
options(ukhousing.cache_dir = tempfile("ukhousing"))
