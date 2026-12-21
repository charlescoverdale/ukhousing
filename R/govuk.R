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
  url <- paste0(.govuk_content_api, path)
  resp <- tryCatch(
    httr2::req_perform(ukh_request(url)),
    error = function(e) {
      cli_abort(c(
        "Could not read the GOV.UK page {.url {paste0('https://www.gov.uk', path)}}.",
        "x" = conditionMessage(e)
      ), call = NULL)
    }
  )
  body <- httr2::resp_body_json(resp, simplifyVector = FALSE)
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
    ), call = NULL)
  }
  att$url[hit]
}

# The attachment list of a GOV.UK page, cached like the files themselves
# (for pages with one file per period). When GOV.UK cannot be reached, an
# existing list is used with a warning.
.govuk_index <- function(key, path, refresh = FALSE) {
  rds <- file.path(ukh_cache_dir(), paste0(key, ".rds"))
  have <- file.exists(rds)
  if (have && !ukh_cache_stale(rds, refresh)) {
    return(readRDS(rds))
  }
  att <- tryCatch(.govuk_attachments(path), error = function(e) e)
  if (inherits(att, "error")) {
    if (have && !refresh) {
      cli_warn(c(
        "Could not check GOV.UK for a newer release; using the cached list of files.",
        "x" = conditionMessage(att)
      ))
      return(readRDS(rds))
    }
    stop(att)
  }
  saveRDS(att, rds)
  att
}

# Fetch a GOV.UK attachment, tidy it with `tidy` (which gets the downloaded
# file's path) and cache the result as .rds. Once the cache is older than ukhousing.cache_max_age, look the
# attachment up again: when its URL is unchanged the cache is still current
# and only its timestamp is renewed, so an annual release is downloaded
# once a year rather than once a week. When GOV.UK cannot be reached, an
# existing cache is used with a warning.
# `url`, when given, is the attachment's URL already looked up (from
# .govuk_index()); `ext` defaults to the URL's extension.
.govuk_cached <- function(key, path, pattern, tidy, refresh = FALSE, ext = NULL,
                          url = NULL) {
  rds <- file.path(ukh_cache_dir(), paste0(key, ".rds"))
  have <- file.exists(rds)
  if (have && !ukh_cache_stale(rds, refresh)) {
    return(readRDS(rds))
  }

  if (is.null(url)) {
    url <- tryCatch(.govuk_attachment_url(path, pattern), error = function(e) e)
  }
  if (inherits(url, "error")) {
    if (have && !refresh) {
      cli_warn(c(
        "Could not check GOV.UK for a newer release; using the cached copy.",
        "x" = conditionMessage(url)
      ))
      return(readRDS(rds))
    }
    stop(url)
  }

  if (have && !refresh) {
    cached <- readRDS(rds)
    if (identical(attr(cached, "source_url"), url)) {
      Sys.setFileTime(rds, Sys.time())
      return(cached)
    }
  }

  cli_inform(c("i" = "Downloading {.file {basename(url)}} from GOV.UK..."))
  if (is.null(ext)) ext <- paste0(".", tools::file_ext(url))
  file <- tempfile(pattern = paste0(key, "_"), tmpdir = ukh_cache_dir(), fileext = ext)
  on.exit(unlink(file), add = TRUE)
  ukh_download(url, file)
  out <- tidy(file)
  attr(out, "source_url") <- url
  saveRDS(out, rds)
  out
}

# Map local authority codes on any past boundary to the district that
# covers the area now (see data-raw/lad_successors.R).
.lad_current <- function(code) {
  hit <- match(code, lad_successors$old_code)
  ifelse(is.na(hit), code, lad_successors$gss_code[hit])
}

# Resolve `area` (local authority or English region, as names or GSS codes)
# to the GSS codes present in `codes` / `names`. Matches current codes,
# codes of abolished districts (to their successor) and names.
.match_area <- function(area, codes, names, what = "area") {
  if (is.null(area)) return(NULL)
  if (!is.character(area) || anyNA(area) || length(area) == 0L) {
    cli_abort("{.arg {what}} must be a character vector of names or GSS codes.", call = NULL)
  }
  lookup <- unique(data.frame(code = codes, name = names, stringsAsFactors = FALSE))
  lookup <- lookup[!is.na(lookup$code), , drop = FALSE]
  keys <- .region_key(lookup$name)
  out <- character(0L)
  for (a in area) {
    a_code <- .lad_current(toupper(trimws(a)))
    if (a_code %in% lookup$code) {
      out <- c(out, a_code)
      next
    }
    hit <- lookup$code[keys == .region_key(a)]
    if (length(hit) == 0L) {
      near <- utils::head(unique(lookup$name[agrepl(.region_key(a), keys, max.distance = 0.15)]), 3)
      cli_abort(c(
        "No English local authority or region matches {.val {a}}.",
        "i" = if (length(near)) "Did you mean {.val {near}}?",
        "i" = "These statistics cover England only."
      ), call = NULL)
    }
    out <- c(out, hit)
  }
  unique(out)
}

# "2024-25" -> 2024; accepts the same form or a single year.
.fy_start <- function(x) as.integer(substr(x, 1L, 4L))

.fy_filter <- function(years, from, to) {
  start <- .fy_start(years)
  keep <- rep(TRUE, length(years))
  if (!is.null(from)) keep <- keep & start >= .fy_arg(from, "from")
  if (!is.null(to)) keep <- keep & start <= .fy_arg(to, "to")
  keep
}

.fy_arg <- function(x, name) {
  x <- as.character(x)
  if (length(x) != 1L || !grepl("^[0-9]{4}(-[0-9]{2})?$", x)) {
    cli_abort(
      "{.arg {name}} must be a financial year such as {.val 2024-25} or its first calendar year, {.val 2024}.",
      call = NULL
    )
  }
  .fy_start(x)
}
