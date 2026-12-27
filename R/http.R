# Requests and downloads.
#
# Three rules hold throughout:
#   - "there is no such file" and "the server did not answer" are different
#     things and are reported as such, through the class of the error.
#   - a download replaces the saved copy only once it is complete and is the kind
#     of file expected.
#   - a request is never repeated for longer than a user would wait.

.ukh_agent <- "ukhousing R package (https://github.com/charlescoverdale/ukhousing)"

ukh_request <- function(url, stall = 60) {
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, .ukh_agent)
  # No overall time limit, since the complete Price Paid file is 5.6 GB. Give up
  # when nothing has arrived for `stall` seconds.
  req <- httr2::req_options(req, connecttimeout = 30, low_speed_limit = 1,
                            low_speed_time = stall)
  req <- httr2::req_throttle(req, capacity = 2, fill_time_s = 1)
  httr2::req_retry(
    req, max_tries = 3L, max_seconds = 60,
    # httr2 sleeps for as long as the server asks, whatever `max_seconds` says.
    # Report a long wait and let the user choose.
    is_transient = function(resp) {
      wait <- httr2::resp_retry_after(resp)
      httr2::resp_status(resp) %in% c(429L, 502L, 503L, 504L) &&
        (is.na(wait) || wait <= 20)
    },
    backoff = function(i) 2 ^ i
  )
}

# Perform a request. `what` names the thing asked for, in the words of a user:
# "the UK House Price Index for \"leeds\"". Errors have class "ukhousing_error"
# and one of
#   ukhousing_not_found   the server has nothing at this address (404, 410)
#   ukhousing_refused     it will not serve this address (403)
#   ukhousing_http        any other error status, or an answer that is not data
#   ukhousing_connection  no answer
# with the status, if any, in `status`. With `ok_status`, answers with those
# codes are returned for the caller to read.
ukh_perform <- function(req, what, path = NULL, ok_status = integer(0)) {
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- tryCatch(httr2::req_perform(req, path = path), error = function(e) e)
  if (inherits(resp, "error")) {
    cause <- .first_line(conditionMessage(resp$parent %||% resp))
    cli_abort(c("Could not download {what}.",
                "x" = "The connection to {.url {(.host(req$url))}} failed: {cause}"),
              class = c("ukhousing_connection", "ukhousing_error"), call = NULL)
  }
  status <- httr2::resp_status(resp)
  if (status >= 400L && !status %in% ok_status) {
    kind <- if (status %in% c(404L, 410L)) "ukhousing_not_found" else
      if (status == 403L) "ukhousing_refused" else "ukhousing_http"
    wait <- httr2::resp_retry_after(resp)
    cli_abort(c(
      "Could not download {what}.",
      "x" = "{(.host(req$url))} answered with HTTP {status} for {.url {req$url}}.",
      "i" = if (!is.na(wait)) "It asks for a wait of {ceiling(wait)} seconds before the next try."
    ), class = c(kind, "ukhousing_error"), status = status, call = NULL)
  }
  resp
}

.host <- function(url) sub("^https?://([^/]+).*$", "\\1", url)

.first_line <- function(x) strsplit(paste(x, collapse = " "), "\n", fixed = TRUE)[[1L]][1L]

# The body of a response as parsed JSON.
ukh_json <- function(resp, what) {
  out <- if (httr2::resp_has_body(resp)) {
    tryCatch(jsonlite::fromJSON(httr2::resp_body_string(resp), simplifyVector = FALSE),
             error = function(e) NULL)
  }
  if (is.null(out)) {
    cli_abort(c("Could not read {what}.",
                "x" = "The answer was empty or was not JSON."),
              class = c("ukhousing_http", "ukhousing_error"), call = NULL)
  }
  out
}

# Download to a file. The body goes to a temporary file beside `dest`, which
# takes its place only when the download is complete and looks like the kind of
# file `dest` is named for.
ukh_download <- function(url, dest, what = basename(dest)) {
  tmp <- tempfile(pattern = "ukh_dl_", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)
  resp <- ukh_perform(ukh_request(url), what, path = tmp)

  # Mocked responses carry the body rather than a file path.
  if (!file.exists(tmp) && httr2::resp_has_body(resp)) {
    writeBin(httr2::resp_body_raw(resp), tmp)
  }
  problem <- .bad_file(tmp, tools::file_ext(dest))
  if (!is.null(problem)) {
    cli_abort(c("Could not download {what}.", "x" = "{problem}", "i" = "Address: {.url {url}}"),
              class = c("ukhousing_http", "ukhousing_error"), call = NULL)
  }
  .move_file(tmp, dest)
  dest
}

.move_file <- function(from, to) {
  if (suppressWarnings(file.rename(from, to))) return(invisible(to))
  ok <- file.copy(from, to, overwrite = TRUE)
  unlink(from)
  if (!ok) cli_abort("Could not write to {.path {to}}.", call = NULL)
  invisible(to)
}

# Why a downloaded file is not what its name says, or NULL when it is fine.
.bad_file <- function(path, ext) {
  if (!file.exists(path) || file.size(path) == 0) return("The server sent an empty reply.")
  start <- readBin(path, "raw", 512L)
  zip <- length(start) >= 2L && identical(start[1:2], charToRaw("PK"))
  if (tolower(ext) %in% c("ods", "xlsx")) {
    # A spreadsheet is a zip archive with its index at the end, so one that was
    # cut short cannot be listed.
    whole <- zip && tryCatch(nrow(utils::unzip(path, list = TRUE)) > 0L,
                             error = function(e) FALSE, warning = function(w) FALSE)
    if (!whole) return("The server sent something that is not a complete spreadsheet.")
    return(NULL)
  }
  text <- rawToChar(start[start > as.raw(0) & start < as.raw(128)])
  if (zip || grepl("^[[:space:]]*<(!doctype|html|head|\\?xml)", text, ignore.case = TRUE)) {
    return("The server sent a web page or another kind of file, not the data.")
  }
  NULL
}

# Save an R object so that an interrupted write never leaves half a file.
.save_rds <- function(x, path) {
  tmp <- tempfile(pattern = "ukh_dl_", tmpdir = dirname(path))
  on.exit(unlink(tmp), add = TRUE)
  saveRDS(x, tmp)
  .move_file(tmp, path)
}
