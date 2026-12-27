# GOV.UK attachments
#
# MHCLG publishes its open data as attachments on GOV.UK collection pages.
# Every release uploads a new file under a new /media/<id>/ URL, so a URL
# written into the package would go stale at the next release. The GOV.UK
# Content API lists a page's current attachments, so the package looks the
# file up by its title instead.

.govuk_content_api <- "https://www.gov.uk/api/content"

# All attachments on a GOV.UK page, as a data frame of `title` and `url`.
.govuk_attachments <- function(path) {
  what <- paste0("the list of files on https://www.gov.uk", path)
  body <- ukh_json(ukh_perform(ukh_request(paste0(.govuk_content_api, path)), what), what)
  attachments <- body$details$attachments %||% list()
  data.frame(
    title = vapply(attachments, function(a) a$title %||% "", character(1L)),
    url = vapply(attachments, function(a) a$url %||% NA_character_, character(1L)),
    stringsAsFactors = FALSE
  )
}

# Return the URL of the one attachment on a GOV.UK page whose title matches
# `pattern` (a regular expression, case-insensitive).
.govuk_attachment_url <- function(path, pattern) {
  att <- .govuk_attachments(path)
  hit <- which(grepl(pattern, att$title, ignore.case = TRUE))
  if (length(hit) != 1L) {
    cli_abort(c(
      "Expected one attachment matching {.val {pattern}} on {.url {paste0('https://www.gov.uk', path)}}, found {length(hit)}.",
      "i" = "MHCLG may have renamed the file. Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
    ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  att$url[hit]
}

# The version of the code that tidies the files. Saved results carry it, so that
# results saved by an earlier version are made again. Raise it whenever a `tidy`
# function would give a different answer for the same file.
.tidy_version <- 2L

# A saved result, or NULL when there is none, it cannot be read or an earlier
# version of the package made it.
.read_saved <- function(rds) {
  if (!file.exists(rds)) return(NULL)
  x <- tryCatch(readRDS(rds), error = function(e) NULL, warning = function(w) NULL)
  if (!identical(attr(x, "tidy_version"), .tidy_version)) return(NULL)
  x
}

.save_tidy <- function(x, rds, url = NULL) {
  attr(x, "tidy_version") <- .tidy_version
  attr(x, "source_url") <- url
  .save_rds(x, rds)
  x
}

.saved_day <- function(path) format(file.mtime(path), "%Y-%m-%d")

# GOV.UK could not be reached. Use the saved copy, with a warning that gives its
# date, unless there is none or the user asked for a new one.
.use_saved <- function(saved, rds, refresh, e) {
  if (is.null(saved) || refresh) stop(e)
  cli_warn(c(
    "Could not check GOV.UK for a newer release. Using the copy saved on {(.saved_day(rds))}.",
    "x" = "{(.first_line(conditionMessage(e)))}"
  ))
  saved
}

# The attachment list of a GOV.UK page, saved like the files themselves (for pages
# with one file per period).
.govuk_index <- function(key, path, refresh = FALSE) {
  rds <- file.path(ukh_cache_dir(), paste0(key, ".rds"))
  saved <- .read_saved(rds)
  if (!is.null(saved) && !ukh_cache_stale(rds, refresh)) return(saved)
  att <- tryCatch(.govuk_attachments(path), ukhousing_error = function(e) e)
  if (inherits(att, "error")) return(.use_saved(saved, rds, refresh, att))
  .save_tidy(att, rds)
}

# Fetch a GOV.UK attachment, tidy it with `tidy` (which gets the downloaded file's
# path) and save the result. Once the saved result is older than
# ukhousing.cache_max_age, look the attachment up again: when its address is
# unchanged the result is still current and only its timestamp is renewed, so a
# yearly release is downloaded once a year rather than once a week. `url`, when
# given, is the address already looked up (from .govuk_index()); `ext` defaults to
# the address's extension.
.govuk_cached <- function(key, path, pattern, tidy, refresh = FALSE, ext = NULL,
                          url = NULL) {
  rds <- file.path(ukh_cache_dir(), paste0(key, ".rds"))
  saved <- .read_saved(rds)
  if (!is.null(saved) && !ukh_cache_stale(rds, refresh)) return(.plain(saved))

  if (is.null(url)) {
    url <- tryCatch(.govuk_attachment_url(path, pattern), ukhousing_error = function(e) e)
    if (inherits(url, "error")) return(.plain(.use_saved(saved, rds, refresh, url)))
  }
  if (!is.null(saved) && !refresh && identical(attr(saved, "source_url"), url)) {
    Sys.setFileTime(rds, Sys.time())
    return(.plain(saved))
  }

  cli_inform(c("i" = "Downloading {.file {basename(url)}} from GOV.UK."))
  if (is.null(ext)) ext <- paste0(".", tools::file_ext(url))
  file <- tempfile(pattern = "ukh_dl_", tmpdir = ukh_cache_dir(), fileext = ext)
  on.exit(unlink(file), add = TRUE)
  got <- tryCatch(ukh_download(url, file, what = basename(url)), ukhousing_error = function(e) e)
  if (inherits(got, "error")) return(.plain(.use_saved(saved, rds, refresh, got)))
  .plain(.save_tidy(tidy(file), rds, url))
}

# Without the marks that saved results carry, which are of no use to the user.
.plain <- function(x) {
  attr(x, "tidy_version") <- attr(x, "source_url") <- NULL
  x
}

# Map local authority codes on any past boundary to the district that
# covers the area now (see data-raw/lad_successors.R).
.lad_current <- function(code) {
  hit <- match(code, lad_successors$old_code)
  ifelse(is.na(hit), code, lad_successors$gss_code[hit])
}

# Resolve `area` (councils or English regions, as names or GSS codes) to GSS codes.
# `d` is the data, for areas created since this release. A code that has been
# replaced finds its successor. An old name does not: it is an error that says which
# council took over, since figures for "Mendip" would really be Somerset's. With
# `by = "region"` only regions are accepted: a council's figures must never come
# out under the name of its region.
.match_area <- function(area, d, by = "la") {
  if (is.null(area)) return(NULL)
  if (!is.character(area) || anyNA(area) || length(area) == 0L) {
    cli_abort("{.arg area} must be a character vector of names or GSS codes.", call = NULL)
  }
  known <- .areas(d, by)
  regions <- .areas(d, "region")
  names(known) <- names(regions) <- c("code", "name")
  if (by != "region") known <- rbind(known, regions)
  keys <- .region_key(known$name)
  out <- lapply(area, function(a) {
    code <- .lad_current(toupper(trimws(a)))
    if (code %in% known$code) return(code)
    hit <- known$code[keys == .region_key(a)]
    if (length(hit)) return(hit)
    if (by == "region" && !is.null(tryCatch(.match_area(a, d), error = function(e) NULL))) {
      cli_abort(c("{.val {a}} is not a region.",
                  "i" = "For a council, use {.code by = \"la\"}. The regions are {.val {regions$name}}."),
                class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
    }
    now <- .replaced_by(a)
    near <- .suggest(a, known$name)
    cli_abort(c(
      "No English council or region is called {.val {a}}.",
      "i" = if (!is.null(now)) "That district is now part of {now}. These statistics are for present-day councils." else
        if (length(near)) "Did you mean {.val {near}}?",
      "i" = "These statistics cover England only."
    ), class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
  })
  unique(unlist(out))
}

# Every council or region: the package's table and any others in the data.
.areas <- function(d, by) {
  cols <- .by_cols(by)
  out <- rbind(lad_regions[cols], if (!is.null(d) && all(cols %in% names(d))) d[cols])
  out <- out[!is.na(out[[1]]) & !duplicated(out[[1]]), , drop = FALSE]
  out <- out[order(out[[1]]), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# Area columns for `by`.
.by_cols <- function(by) {
  switch(by,
    la = c("gss_code", "la_name"),
    region = c("region_code", "region_name"),
    england = character(0L)
  )
}

# Rows of `d` in the areas asked for.
.area_filter <- function(d, area) {
  if (is.null(area)) return(d)
  codes <- .match_area(area, d)
  d[d$gss_code %in% codes | d$region_code %in% codes, , drop = FALSE]
}

.no_area_for_england <- function(area, by) {
  if (!is.null(area) && by == "england") {
    cli_abort("Leave {.arg area} empty when {.code by = \"england\"}.", call = NULL)
  }
}

# "2024-25" -> 2024; accepts the same form or a single year.
.fy_start <- function(x) as.integer(substr(x, 1L, 4L))

.fy_filter <- function(years, from, to) {
  start <- .fy_start(years)
  lo <- if (is.null(from)) -Inf else .fy_arg(from, "from")
  hi <- if (is.null(to)) Inf else .fy_arg(to, "to")
  if (lo > hi) cli_abort("{.arg from} is after {.arg to}.", call = NULL)
  start >= lo & start <= hi
}

.fy_arg <- function(x, name) {
  if (length(x) == 1L && !is.na(x) && .is_fy(as.character(x))) return(.fy_start(as.character(x)))
  cli_abort(
    "{.arg {name}} must be a financial year such as {.val 2024-25} or its first calendar year, {.val 2024}.",
    call = NULL
  )
}

# "2024", or "2024-25" with the right second year ("2024-06" is a month).
.is_fy <- function(x) {
  if (grepl("^[0-9]{4}$", x)) return(TRUE)
  grepl("^[0-9]{4}-[0-9]{2}$", x) &&
    (as.integer(substr(x, 1L, 4L)) + 1L) %% 100L == as.integer(substr(x, 6L, 7L))
}
