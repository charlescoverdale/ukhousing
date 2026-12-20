# Internal helpers (not exported)

`%||%` <- function(a, b) if (is.null(a)) b else a

# Package-level env for runtime state (API keys, etc.)
ukh_env <- new.env(parent = emptyenv())

# Cache directory (configurable via options(), fallback to R_user_dir)
ukh_cache_dir <- function() {
  d <- getOption("ukhousing.cache_dir", default = tools::R_user_dir("ukhousing", "cache"))
  if (!dir.exists(d)) dir.create(d, recursive = TRUE)
  d
}

# TRUE when a cached copy of a monthly series should be fetched again:
# it is missing, a refresh was asked for, or it is older than the
# ukhousing.cache_max_age option (days, default 7). Monthly releases would
# otherwise never reach a user who had called the function once.
ukh_cache_stale <- function(path, refresh = FALSE) {
  if (refresh || !file.exists(path)) return(TRUE)
  max_age <- getOption("ukhousing.cache_max_age", default = 7)
  if (!is.numeric(max_age) || length(max_age) != 1L || is.na(max_age) || max_age < 0) {
    cli_abort("Option {.code ukhousing.cache_max_age} must be a single non-negative number of days.")
  }
  age <- difftime(Sys.time(), file.info(path)$mtime, units = "days")
  as.numeric(age) >= max_age
}

# Resolve a region given as a UK HPI slug, GSS code, area name or Land
# Registry region URI to the slug the HPI download expects. Input that
# matches nothing in the shipped table is passed through in slug form, so a
# region Land Registry adds after this release still works; ukh_hpi() turns
# a rejection of it into a "did you mean" error.
ukh_region_slug <- function(region) {
  if (!is.character(region) || length(region) != 1L || is.na(region)) {
    cli_abort("{.arg region} must be a single character string.")
  }
  s <- trimws(region)
  s <- sub("^.*/region/", "", s)
  s <- sub("/.*$", "", s)
  if (!nzchar(s)) {
    cli_abort("{.arg region} is empty after normalisation.")
  }

  low <- tolower(s)
  if (low %in% hpi_regions$slug) return(low)

  up <- toupper(s)
  if (up %in% hpi_regions$gss_code) {
    return(hpi_regions$slug[match(up, hpi_regions$gss_code)])
  }
  if (up %in% names(hpi_gss_aliases)) return(unname(hpi_gss_aliases[[up]]))

  hit <- match(.region_key(s), .region_key(hpi_regions$name))
  if (!is.na(hit)) return(hpi_regions$slug[hit])

  slug <- gsub("[[:space:]]+", "-", low)
  slug <- gsub("[^a-z0-9'-]", "", slug)
  if (!nzchar(slug)) {
    cli_abort("{.arg region} is empty after normalisation.")
  }
  slug
}

# Matching key for area names: case, punctuation and a leading "City of",
# "The" or "County" are ignored, so "Westminster" finds "City of
# Westminster" and "Kings Lynn" finds "King's Lynn". The City of London keeps
# its prefix so that "London" stays the region.
.region_key <- function(x) {
  k <- tolower(trimws(x))
  k <- gsub("&", " and ", k, fixed = TRUE)
  k <- gsub("['\u2019]", "", k)
  k <- gsub("[^a-z0-9]+", " ", k)
  k <- trimws(k)
  keep <- k == "city of london"
  k[!keep] <- sub("^(city of|the|county) ", "", k[!keep])
  k[!keep] <- sub(" (city of|city)$", "", k[!keep])
  k
}

# Area names close to `x`, for error messages.
.region_suggest <- function(x) {
  near <- agrepl(x, hpi_regions$name, ignore.case = TRUE, max.distance = 0.2)
  utils::head(hpi_regions$name[near], 5L)
}

# Normalise and validate a date range; returns ISO date strings or NULL
ukh_date_range <- function(from = NULL, to = NULL) {
  parse_one <- function(x, name) {
    if (is.null(x)) return(NULL)
    d <- tryCatch(as.Date(x), error = function(e) NA)
    if (is.na(d)) {
      cli_abort("{.arg {name}} must be a date or a character string in ISO format (YYYY-MM-DD).")
    }
    format(d, "%Y-%m-%d")
  }
  list(from = parse_one(from, "from"), to = parse_one(to, "to"))
}

# Build a standard httr2 request with user agent and retry behaviour
ukh_request <- function(url) {
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, "ukhousing R package (https://github.com/charlescoverdale/ukhousing)")
  req <- httr2::req_retry(
    req,
    max_tries = 3L,
    is_transient = function(resp) httr2::resp_status(resp) %in% c(429L, 503L),
    backoff = ~ min(60, 2 ^ .x)
  )
  req <- httr2::req_throttle(req, rate = 2)
  req
}

# Download a URL to a file (streaming, with retry).
#
# httr2 writes the response body to `path` even when the request fails, so
# downloading straight into the cache would leave an error page (HTML or
# empty) at `dest` that later calls read as fresh data. Download to a
# temporary file beside `dest` and only move it into place on success.
ukh_download <- function(url, dest, progress = TRUE) {
  tmp <- tempfile(pattern = "ukh_dl_", tmpdir = dirname(dest))
  on.exit(unlink(tmp), add = TRUE)

  req <- ukh_request(url)
  resp <- tryCatch(
    httr2::req_perform(req, path = tmp),
    error = function(e) {
      cli_abort(c(
        "Failed to download {.url {url}}.",
        "x" = conditionMessage(e)
      ), call = NULL)
    }
  )
  status <- httr2::resp_status(resp)
  if (status >= 400L) {
    cli_abort("Download failed with HTTP {status}: {.url {url}}")
  }

  # Mocked or in-memory responses carry the body rather than a file path.
  if (!file.exists(tmp)) {
    writeBin(httr2::resp_body_raw(resp), tmp)
  }

  if (!file.rename(tmp, dest)) {
    if (!file.copy(tmp, dest, overwrite = TRUE)) {
      cli_abort("Could not write downloaded file to {.path {dest}}.")
    }
  }
  dest
}

# Format bytes as human-readable string
format_bytes <- function(x) {
  if (is.na(x) || x < 1024) return(paste0(x, " B"))
  units <- c("KB", "MB", "GB", "TB")
  for (i in seq_along(units)) {
    x <- x / 1024
    if (x < 1024 || i == length(units)) {
      return(sprintf("%.1f %s", x, units[i]))
    }
  }
}

# Convert a list of parsed JSON records to a data.frame. Coerces all
# values to character to avoid rbind class-mismatch errors when
# different records have different types for the same field.
ukh_list_to_df <- function(items) {
  if (length(items) == 0L) return(data.frame())
  cols <- unique(unlist(lapply(items, names)))
  cols_data <- lapply(cols, function(col) {
    vals <- lapply(items, function(item) {
      v <- item[[col]]
      if (is.null(v) || length(v) == 0L) return(NA_character_)
      if (is.list(v)) return(paste(unlist(v), collapse = ";"))
      if (length(v) > 1L) return(paste(as.character(v), collapse = ";"))
      as.character(v)
    })
    unlist(vals, use.names = FALSE)
  })
  names(cols_data) <- cols
  as.data.frame(cols_data, stringsAsFactors = FALSE)
}
