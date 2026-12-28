# Every request goes through .get(), and every file that is saved through .fetch().

# The folder for saved files.
.cache_dir <- function() {
  dir <- getOption("ukhousing.cache_dir", tools::R_user_dir("ukhousing", "cache"))
  if (!is.character(dir) || length(dir) != 1 || is.na(dir)) {
    cli_abort("The option {.code ukhousing.cache_dir} must be the path of one folder.", call = NULL)
  }
  if (!dir.exists(dir) && !dir.create(dir, recursive = TRUE, showWarnings = FALSE)) {
    cli_abort("Could not create the folder {.path {dir}} for saved files.", call = NULL)
  }
  dir
}

# Ask for `url` and return the response. `what` names the thing asked for in a
# user's words. Gives up when a server is silent for a minute, and tries three times
# when it is busy or cannot be reached. Answers with a status in `pass` are returned
# for the caller to read; any other failure is an error, with `hint` if the server
# says that it has no such file.
.get <- function(url, what, query = list(), form = NULL, since = NULL, pass = 304, hint = NULL) {
  req <- httr2::request(url)
  req <- httr2::req_url_query(req, !!!query)
  req <- httr2::req_user_agent(req, "ukhousing R package (https://github.com/charlescoverdale/ukhousing)")
  req <- httr2::req_options(req, connecttimeout = 30, low_speed_limit = 1, low_speed_time = 60)
  req <- httr2::req_throttle(req, capacity = 2, fill_time_s = 1)
  req <- httr2::req_retry(
    req, max_tries = 3, max_seconds = 120, retry_on_failure = TRUE, backoff = function(i) 2,
    # httr2 would sleep for as long as a server asks, so a long wait is not a retry.
    is_transient = function(resp) {
      httr2::resp_status(resp) %in% c(429, 500, 502, 503, 504) &&
        !isTRUE(httr2::resp_retry_after(resp) > 20)
    }
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  if (!is.null(form)) req <- httr2::req_body_form(req, !!!form)
  if (!is.null(since)) req <- httr2::req_headers(req, `If-Modified-Since` = .http_date(since))

  resp <- tryCatch(httr2::req_perform(req), error = function(e) e)
  host <- sub("^https?://([^/]+).*$", "\\1", url)
  if (inherits(resp, "error")) {
    cause <- strsplit(conditionMessage(resp$parent %||% resp), "\n")[[1]][1]
    cli_abort(c("Could not download {what}.", "x" = "No answer from {host}: {cause}",
                "i" = "Check your internet connection, or try again later."), call = NULL)
  }
  status <- httr2::resp_status(resp)
  if (status >= 400 && !status %in% pass) {
    cli_abort(c("Could not download {what}.", "x" = "{host} answered with HTTP error {status}.",
                "i" = if (status %in% c(403, 404)) hint else "Try again later.",
                "i" = "Address: {.url {url}}"), call = NULL)
  }
  resp
}

# In English whatever the language of the session.
.http_date <- function(time) {
  t <- as.POSIXlt(time, tz = "GMT")
  day <- c("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")[t$wday + 1]
  sprintf("%s, %02d %s %d %s GMT", day, t$mday, month.abb[t$mon + 1], t$year + 1900, format(t, "%H:%M:%S"))
}

.body <- function(resp) if (httr2::resp_has_body(resp)) httr2::resp_body_raw(resp) else raw(0)

.get_json <- function(url, what, ...) {
  body <- .body(.get(url, what, ...))
  tryCatch({
    text <- rawToChar(body)
    Encoding(text) <- "UTF-8"
    jsonlite::fromJSON(text, simplifyVector = FALSE)
  }, error = function(e) .changed(what, "The answer was empty or was not data."))
}

# The path of a saved file, downloaded first when there is none, when it is more than
# a week old or when `refresh` is TRUE. The new file replaces the old one only when it
# is complete and begins as `starts`, a regular expression, says it should. If that
# fails the old one is used, with a warning.
.fetch <- function(name, url, what, starts, refresh = FALSE, hint = NULL) {
  if (!isTRUE(refresh) && !isFALSE(refresh)) {
    cli_abort("{.arg refresh} must be {.code TRUE} or {.code FALSE}.", call = NULL)
  }
  max_age <- getOption("ukhousing.cache_max_age", 7)
  if (!is.numeric(max_age) || length(max_age) != 1 || is.na(max_age)) {
    cli_abort("The option {.code ukhousing.cache_max_age} must be a number of days.", call = NULL)
  }
  path <- file.path(.cache_dir(), name)
  saved <- file.mtime(path)
  if (!is.na(saved) && !refresh && difftime(Sys.time(), saved, units = "days") < max_age) return(path)

  cli_inform(c("i" = "Downloading {what}."))
  tryCatch({
    # `url` may be a call that looks the address up. It is evaluated only here.
    resp <- .get(url, what, since = if (!is.na(saved) && !refresh) saved, hint = hint)
    if (httr2::resp_status(resp) == 304) {
      Sys.setFileTime(path, Sys.time())
    } else {
      body <- .body(resp)
      top <- body[seq_len(min(200, length(body)))]
      if (!grepl(starts, rawToChar(top[top != 0]), useBytes = TRUE)) {
        .changed(what, "The server sent something else: an empty reply, a web page or a new kind of file.")
      }
      new <- tempfile("ukh_dl_", dirname(path))
      on.exit(unlink(new))
      writeBin(body, new)
      if (!file.rename(new, path)) cli_abort("Could not write to {.path {path}}.", call = NULL)
    }
  }, error = function(e) {
    if (is.na(saved)) stop(e)
    date <- format(saved, "%Y-%m-%d")
    if (refresh) {
      cli_abort(c("There is no new copy.", "i" = "Leave out {.arg refresh} to use the one saved on {date}."),
                parent = e, call = NULL)
    }
    cli_warn(c("Using the copy of {what} saved on {date}, because there is no new one.",
               "x" = "{strsplit(conditionMessage(e), '\n')[[1]]}"))
  })
  path
}

# Stop because a source is not laid out as this version of the package expects.
.changed <- function(what, detail) {
  cli_abort(c(
    "Could not read {what}.",
    "x" = "{detail}",
    "i" = "Try again later, with {.code refresh = TRUE} if the function has it. If it still fails, please
           report it at {.url https://github.com/charlescoverdale/ukhousing/issues}."
  ), call = NULL)
}

#' Delete the saved files
#'
#' Deletes the files that ukhousing has downloaded and saved. The next call to a
#' function downloads its data again.
#'
#' Files are saved in `tools::R_user_dir("ukhousing", "cache")`, or in the folder
#' given by `options(ukhousing.cache_dir = )`. In a folder of your own, only files
#' with the names that ukhousing gives them are deleted.
#'
#' @return Nothing. A message says how many files were deleted.
#'
#' @export
#' @examples
#' op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
#' ukh_clear_cache()
#' options(op)
ukh_clear_cache <- function() {
  dir <- .cache_dir()
  files <- list.files(dir, full.names = TRUE)
  own <- normalizePath(dir) == normalizePath(tools::R_user_dir("ukhousing", "cache"), mustWork = FALSE)
  if (!own) {
    names <- "^(hpi_all_[a-z'-]+\\.csv|pp-[0-9]{4}\\.(csv|rds)|pipr\\.xlsx|planning_organisations\\.json|ukh_dl_[0-9a-f]+)$"
    files <- files[grepl(names, basename(files))]
  }
  unlink(files, recursive = own)
  n <- sum(!file.exists(files))
  cli_inform("Deleted {n} saved file{?s} from {.path {dir}}.")
  invisible(NULL)
}
