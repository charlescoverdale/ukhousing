# Internal helpers (not exported)

`%||%` <- function(a, b) if (is.null(a)) b else a

# Cache directory (configurable via options(), fallback to R_user_dir)
ukh_cache_dir <- function() {
  d <- getOption("ukhousing.cache_dir", default = tools::R_user_dir("ukhousing", "cache"))
  if (!is.character(d) || length(d) != 1L || is.na(d) || !nzchar(d)) {
    cli_abort("Option {.code ukhousing.cache_dir} must be the path of one folder.", call = NULL)
  }
  if (!dir.exists(d) && !dir.create(d, recursive = TRUE, showWarnings = FALSE)) {
    cli_abort("Could not create the cache folder {.path {d}}.", call = NULL)
  }
  d
}

# TRUE when a cached copy of a monthly series should be fetched again:
# it is missing, a refresh was asked for, or it is older than the
# ukhousing.cache_max_age option (days, default 7). Monthly releases would
# otherwise never reach a user who had called the function once.
ukh_cache_stale <- function(path, refresh = FALSE) {
  if (.flag(refresh, "refresh") || !file.exists(path)) return(TRUE)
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

# Matching key for area names: case, punctuation, a leading "City of", "The" or
# "County" and a trailing ", City of" or ", County of" are ignored, so
# "Westminster" finds "City of Westminster", "Herefordshire" finds "Herefordshire,
# County of" and "Kings Lynn" finds "King's Lynn". The City of London keeps
# its prefix so that "London" stays the region.
.region_key <- function(x) {
  k <- tolower(trimws(x))
  k <- gsub("&", " and ", k, fixed = TRUE)
  k <- gsub("['\u2019]", "", k)
  k <- gsub("[^a-z0-9]+", " ", k)
  k <- trimws(k)
  keep <- k == "city of london"
  k[!keep] <- sub("^(city of|the|county) ", "", k[!keep])
  k[!keep] <- sub(" (city of|county of|city)$", "", k[!keep])
  k
}

# Area names close to `x`, for error messages.
.region_suggest <- function(x) .suggest(x, hpi_regions$name)

# Up to five of `names` that are spelt like `x`, for error messages. Close matches
# of the whole name come before names that only contain something like it.
.suggest <- function(x, names) {
  names <- unique(names[!is.na(names)])
  key <- .region_key(x)
  if (!nzchar(key) || !length(names)) return(character(0))
  keys <- .region_key(names)
  far <- as.numeric(utils::adist(key, keys)) / pmax(nchar(key), nchar(keys))
  part <- agrepl(key, keys, max.distance = 0.15)
  near <- which(far <= 0.34 | part)
  utils::head(names[near[order(far[near])]], 5L)
}

# Districts abolished since 1995, and the council that covers the area now, for
# error messages: "Mendip is now part of Somerset."
.replaced_by <- function(x) {
  old <- ppd_districts[!ppd_districts$current, , drop = FALSE]
  hit <- match(.region_key(x), .region_key(old$district))
  if (is.na(hit)) NULL else old$la_name[hit]
}

# Validate a date range. Each end may be a Date, a day ("2024-03-31"), a month
# ("2024-03") or a year (2024). A month or year means its first day in `from` and
# its last in `to`. Anything else is an error: as.Date() would read "01/02/2020"
# as a day in the year 1 and 2020 as a day in 1975.
ukh_date_range <- function(from = NULL, to = NULL) {
  out <- list(from = .day_arg(from, "from", end = FALSE), to = .day_arg(to, "to", end = TRUE))
  if (!is.null(out$from) && !is.null(out$to) && out$from > out$to) {
    cli_abort("{.arg from} ({out$from}) is after {.arg to} ({out$to}).", call = NULL)
  }
  out
}

.day_arg <- function(x, name, end) {
  if (is.null(x)) return(NULL)
  bad <- function() cli_abort(
    "{.arg {name}} must be a date, such as {.val 2024-03-31}, a month, {.val 2024-03}, or a year, {.val 2024}.",
    call = NULL
  )
  if (length(x) != 1L || is.na(x)) bad()
  if (inherits(x, "Date")) return(as.Date(format(x)))
  if (inherits(x, "POSIXt")) return(as.Date(format(x, "%Y-%m-%d")))
  if (!is.character(x) && !is.numeric(x)) bad()
  x <- trimws(as.character(x))
  if (grepl("^[0-9]{4}$", x)) x <- paste0(x, if (end) "-12" else "-01")
  if (grepl("^[0-9]{4}-[0-9]{2}$", x)) {
    first <- as.Date(paste0(x, "-01"), format = "%Y-%m-%d")
    if (is.na(first)) bad()
    return(if (end) .month_end(first) else first)
  }
  if (!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)) bad()
  d <- as.Date(x, format = "%Y-%m-%d")
  if (is.na(d)) bad()
  d
}

# Last day of the month that each date falls in.
.month_end <- function(d) {
  y <- as.integer(format(d, "%Y"))
  m <- as.integer(format(d, "%m"))
  as.Date(sprintf("%04d-%02d-01", y + m %/% 12L, m %% 12L + 1L)) - 1L
}

# One whole number of at least `min`.
.whole <- function(x, name, min = 1) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < min || x != floor(x)) {
    cli_abort("{.arg {name}} must be a whole number, {min} or more.", call = NULL)
  }
  x
}

.flag <- function(x, name) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    cli_abort("{.arg {name}} must be {.code TRUE} or {.code FALSE}.", call = NULL)
  }
  x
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
