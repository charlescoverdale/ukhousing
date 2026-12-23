# Price Paid Data (PPD) field names, in fixed order. The bulk CSV has
# no header row.
.ppd_cols <- c(
  "transaction_id", "price", "date", "postcode", "property_type",
  "new_build", "tenure", "paon", "saon", "street", "locality",
  "town", "district", "county", "category", "record_status"
)

.ppd_property_types <- c(
  "detached"    = "D",
  "semi"        = "S",
  "terraced"    = "T",
  "flat"        = "F",
  "other"       = "O"
)

#' Price Paid Data
#'
#' Fetches individual property transaction records from the HM Land
#' Registry Price Paid Data, filtered by local authority, postcode,
#' property type, and other criteria.
#'
#' The full yearly CSV is ~150 MB (about 900,000 transactions). This
#' function downloads the yearly file, caches it, and then filters in
#' memory. Memory footprint during the call is roughly 1 GB because R
#' data frames are considerably larger than the source CSV; on
#' memory-constrained machines, prefer [ukh_ppd_address()] for
#' postcode lookups or [ukh_ppd_summary()] for aggregated stats.
#' Subsequent queries against the same year use the cache. For
#' multi-year queries, call the function once per year or use
#' [ukh_ppd_years()].
#'
#' @param year Integer. Year of transactions to fetch. Defaults to the
#'   current calendar year.
#' @param la Optional character. Local authority name, matched against
#'   the `district` field ignoring case, spacing and a leading "City of"
#'   or "The", so `"Westminster"` finds "CITY OF WESTMINSTER" and
#'   `"Vale of Glamorgan"` finds "THE VALE OF GLAMORGAN". The City of
#'   London keeps its prefix, so `"London"` does not match it.
#' @param postcode Optional character. Postcode or postcode prefix.
#' @param property_type Optional character. One of `"detached"`,
#'   `"semi"`, `"terraced"`, `"flat"`, or `"other"`. Also accepts the
#'   single-letter codes `"D"`, `"S"`, `"T"`, `"F"`, `"O"`.
#' @param new_build Optional logical. If `TRUE`, only newly built
#'   properties. If `FALSE`, only established properties.
#' @param tenure Optional character. `"freehold"` or `"leasehold"`.
#' @param category Optional character. `"A"` (standard price paid: a
#'   sale at full market value to a private individual) or `"B"`
#'   (additional price paid: repossessions, buy-to-let and other sales
#'   to companies, transfers under a power of sale, and every "other"
#'   property type). `"standard"` and `"additional"` also work. Default
#'   `NULL` keeps both. Land Registry's House Price Index uses category A
#'   only; category B was about 17% of 2025 sales.
#' @param from,to Optional character or Date. Date range within the
#'   year (YYYY-MM-DD).
#' @param refresh Logical. Re-download the yearly file even if cached?
#'   Default `FALSE`. Land Registry republishes every yearly file each
#'   month as late registrations arrive; a cached copy more than
#'   `getOption("ukhousing.cache_max_age", 7)` days old is re-downloaded
#'   when the published file has changed.
#'
#' @return A data frame of individual transactions with columns
#'   `transaction_id`, `price`, `date`, `postcode`, `property_type`,
#'   `new_build`, `tenure`, `paon`, `saon`, `street`, `locality`,
#'   `town`, `district`, `county`, `category`, `record_status`. Codes are
#'   as published: `property_type` D, S, T, F or O; `new_build` Y or N;
#'   `tenure` F or L; `category` A or B.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # Westminster flats sold in 2024
#'   wm <- ukh_ppd(2024, la = "Westminster", property_type = "flat")
#'   head(wm)
#' })
#' options(op)
#' }
ukh_ppd <- function(year = as.integer(format(Sys.Date(), "%Y")),
                   la = NULL, postcode = NULL, property_type = NULL,
                   new_build = NULL, tenure = NULL, category = NULL,
                   from = NULL, to = NULL, refresh = FALSE) {
  if (!is.numeric(year) || length(year) != 1L || year < 1995L ||
      year > as.integer(format(Sys.Date(), "%Y"))) {
    cli_abort("{.arg year} must be a single integer between 1995 and the current year.")
  }
  year <- as.integer(year)

  path <- ukh_ppd_bulk(year = year, refresh = refresh)
  df <- .ppd_read(path)

  # Apply filters
  if (!is.null(la)) {
    districts <- unique(df$district)
    wanted <- districts[.ppd_district_key(districts) %in% .ppd_district_key(la)]
    hit <- df$district %in% wanted
    if (!any(hit)) {
      near <- unique(df$district[agrepl(toupper(trimws(la[1L])), df$district,
                                         max.distance = 0.2)])
      cli_warn(c(
        "No {year} Price Paid records for local authority {.val {la}}.",
        "i" = if (length(near)) "Did you mean {.val {head(near, 5)}}?" else
          "Land Registry names districts as on the register, e.g. {.val City of Westminster}."
      ))
    }
    df <- df[hit, , drop = FALSE]
  }
  if (!is.null(postcode)) {
    pc <- toupper(gsub("[[:space:]]+", " ", trimws(postcode)))
    df <- df[!is.na(df$postcode) & startsWith(df$postcode, pc), , drop = FALSE]
  }
  if (!is.null(property_type)) {
    pt <- .ppd_type_code(property_type)
    df <- df[df$property_type == pt, , drop = FALSE]
  }
  if (!is.null(new_build)) {
    if (!is.logical(new_build) || length(new_build) != 1L) {
      cli_abort("{.arg new_build} must be a single logical value.")
    }
    code <- if (new_build) "Y" else "N"
    df <- df[df$new_build == code, , drop = FALSE]
  }
  if (!is.null(tenure)) {
    tenure <- match.arg(tenure, c("freehold", "leasehold"))
    code <- if (tenure == "freehold") "F" else "L"
    df <- df[df$tenure == code, , drop = FALSE]
  }
  if (!is.null(category)) {
    df <- df[df$category == .ppd_category_code(category), , drop = FALSE]
  }
  dr <- ukh_date_range(from, to)
  if (!is.null(dr$from)) df <- df[df$date >= as.Date(dr$from), , drop = FALSE]
  if (!is.null(dr$to))   df <- df[df$date <= as.Date(dr$to), , drop = FALSE]

  rownames(df) <- NULL
  df
}

#' Download a Price Paid Data bulk file
#'
#' Downloads and caches a yearly (or the complete) Price Paid Data CSV
#' from HM Land Registry. Returns the path to the cached file. Yearly
#' files are typically 100-200 MB; the complete file (1995-present) is
#' approximately 5.3 GB.
#'
#' @param year Integer. Year to download. Ignored when `full = TRUE`.
#'   Defaults to the current year.
#' @param full Logical. If `TRUE`, download the complete file
#'   (`pp-complete.csv`, ~5.3 GB) instead of a single year. Default
#'   `FALSE`.
#' @param refresh Logical. Re-download even if cached? Default `FALSE`.
#'   A cached yearly file more than `getOption("ukhousing.cache_max_age",
#'   7)` days old is re-downloaded when Land Registry's copy has changed
#'   size; for the complete file you are warned instead.
#'
#' @return Character. The path to the cached CSV file.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   path <- ukh_ppd_bulk(2025)
#' })
#' options(op)
#' }
ukh_ppd_bulk <- function(year = as.integer(format(Sys.Date(), "%Y")),
                        full = FALSE, refresh = FALSE) {
  if (isTRUE(full)) {
    filename <- "pp-complete.csv"
  } else {
    if (!is.numeric(year) || length(year) != 1L) {
      cli_abort("{.arg year} must be a single integer.")
    }
    filename <- sprintf("pp-%d.csv", as.integer(year))
  }
  cache_path <- file.path(ukh_cache_dir(), filename)
  url <- paste0("https://price-paid-data.publicdata.landregistry.gov.uk/", filename)
  if (file.exists(cache_path) && !refresh) {
    if (!.ppd_cache_outdated(url, cache_path)) {
      cli_inform(c("i" = "Loading {.file {filename}} from cache."))
      return(cache_path)
    }
    if (isTRUE(full)) {
      cli_warn(c(
        "!" = "Land Registry has published a newer complete Price Paid file.",
        "i" = "Using the cached copy. Download the new one (~5.5 GB) with {.code refresh = TRUE}."
      ))
      return(cache_path)
    }
    cli_inform(c("i" = "Land Registry has updated {.file {filename}}; downloading the new version."))
  }

  if (isTRUE(full)) {
    cli_warn(c(
      "!" = "Downloading the complete Price Paid file (~5.3 GB).",
      "i" = "This may take several minutes."
    ))
    ukh_download(url, cache_path)
    return(cache_path)
  }

  cli_inform(c("i" = "Downloading {.file {filename}} from HM Land Registry..."))
  # Try single-file first; some years are split into parts for larger volumes.
  ok <- tryCatch({
    ukh_download(url, cache_path)
    TRUE
  }, error = function(e) FALSE)
  if (ok) return(cache_path)

  # Fallback: split part files pp-YYYY-part1.csv, pp-YYYY-part2.csv, ...
  cli_inform(c("i" = "Single yearly file not available; trying split part files..."))
  yr <- as.integer(year)
  parts <- character(0)
  part_num <- 1L
  repeat {
    part_name <- sprintf("pp-%d-part%d.csv", yr, part_num)
    part_url <- paste0("https://price-paid-data.publicdata.landregistry.gov.uk/", part_name)
    part_path <- file.path(ukh_cache_dir(), part_name)
    got <- tryCatch({
      ukh_download(part_url, part_path)
      TRUE
    }, error = function(e) FALSE)
    if (!got) break
    parts <- c(parts, part_path)
    part_num <- part_num + 1L
    if (part_num > 10L) break  # safety cap
  }
  if (length(parts) == 0L) {
    cli_abort(c(
      "No Price Paid file found for year {.val {yr}}.",
      "i" = "Tried {.url {url}} and part-file fallback."
    ))
  }
  # Concatenate part files into the single yearly cache path
  con <- file(cache_path, "wb")
  on.exit(close(con), add = TRUE)
  for (p in parts) {
    writeBin(readBin(p, what = "raw", n = file.info(p)$size), con)
  }
  cache_path
}

#' Price Paid Data summary
#'
#' Returns summary statistics from Price Paid Data for a given year,
#' aggregated by month, property type, or local authority. Useful when
#' the user wants counts and median prices without loading 150 MB of
#' individual transactions.
#'
#' @param year Integer. Year to summarise.
#' @param by Character. Aggregation dimension: `"month"`,
#'   `"property_type"`, or `"la"`. Default `"month"`.
#' @param la Optional character. Restrict to one local authority.
#' @param category Character or `NULL`. Price Paid category to include:
#'   `"A"` (default, standard market sales, as in Land Registry's House
#'   Price Index), `"B"` (additional price paid), or `NULL` for both. See
#'   [ukh_ppd()].
#' @param refresh Logical. Re-download even if cached? Default `FALSE`.
#'
#' @return A data frame with one row per group and columns `n`,
#'   `median_price`, `mean_price`, `total_value`.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # Monthly transaction counts and medians, nationally
#'   s <- ukh_ppd_summary(2025, by = "month")
#'   head(s)
#' })
#' options(op)
#' }
ukh_ppd_summary <- function(year = as.integer(format(Sys.Date(), "%Y")),
                           by = c("month", "property_type", "la"),
                           la = NULL, category = "A", refresh = FALSE) {
  by <- match.arg(by)
  df <- ukh_ppd(year = year, la = la, category = category, refresh = refresh)
  if (nrow(df) == 0L) {
    return(data.frame(group = character(0L), n = integer(0L),
                      median_price = numeric(0L), mean_price = numeric(0L),
                      total_value = numeric(0L), stringsAsFactors = FALSE))
  }

  key <- switch(by,
    month         = format(df$date, "%Y-%m"),
    property_type = .ppd_type_label(df$property_type),
    la            = df$district
  )

  .summarise_by(df$price, key, by)
}

#' @noRd
.ppd_type_code <- function(type) {
  if (!is.character(type) || length(type) != 1L) {
    cli_abort("{.arg property_type} must be a single character string.")
  }
  t <- tolower(trimws(type))
  # Accept letter codes
  if (toupper(t) %in% c("D", "S", "T", "F", "O")) return(toupper(t))
  if (!t %in% names(.ppd_property_types)) {
    cli_abort(c(
      "Unknown {.arg property_type}: {.val {type}}.",
      "i" = "Valid options: {.val {names(.ppd_property_types)}}."
    ))
  }
  unname(.ppd_property_types[t])
}

#' @noRd
.ppd_type_label <- function(codes) {
  lookup <- setNames(names(.ppd_property_types), unname(.ppd_property_types))
  out <- unname(lookup[codes])
  out[is.na(out)] <- "unknown"
  out
}

#' @noRd
.summarise_by <- function(price, key, by_label) {
  groups <- split(price, key)
  out <- data.frame(
    group = names(groups),
    n = vapply(groups, length, integer(1L), USE.NAMES = FALSE),
    median_price = vapply(groups, stats::median, numeric(1L), na.rm = TRUE, USE.NAMES = FALSE),
    mean_price = vapply(groups, mean, numeric(1L), na.rm = TRUE, USE.NAMES = FALSE),
    total_value = vapply(groups, sum, numeric(1L), na.rm = TRUE, USE.NAMES = FALSE),
    stringsAsFactors = FALSE
  )
  names(out)[1L] <- by_label
  out
}

#' Look up a single Price Paid transaction by ID
#'
#' Fetches one transaction from Land Registry's SPARQL service by its
#' transaction unique identifier, as found in the `transaction_id`
#' column of [ukh_ppd()].
#'
#' @param id Character. A transaction unique identifier (GUID,
#'   with or without curly braces).
#'
#' @return A one-row data frame with the same columns as [ukh_ppd()], or
#'   a zero-row data frame if the transaction is not found.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   tx <- ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
#'   tx
#' })
#' options(op)
#' }
ukh_ppd_transaction <- function(id) {
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
    cli_abort("{.arg id} must be a non-empty character string.")
  }
  clean <- toupper(gsub("[{}[:space:]]", "", id))
  if (!grepl("^[0-9A-F]+(-[0-9A-F]+)*$", clean)) {
    cli_abort(c(
      "{.val {id}} is not a Price Paid transaction ID.",
      "i" = "IDs are GUIDs such as {.val 42C129E4-C259-60A9-E063-4804A8C0C25D}."
    ))
  }
  .ppd_sparql_records(sprintf(
    '?tx ppi:transactionId "%s"^^ppi:TransactionIdDatatype .', clean
  ))
}

#' Look up Price Paid transactions by postcode
#'
#' Fetches every Price Paid transaction recorded at a postcode from Land
#' Registry's SPARQL service, back to 1995. Faster than downloading the
#' yearly bulk file when you only want one postcode.
#'
#' @param postcode Character. Full UK postcode (e.g. `"SW1A 1AA"`); the
#'   space is optional.
#'
#' @return A data frame with the same columns as [ukh_ppd()], one row
#'   per transaction, oldest first. Zero rows if none are recorded.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   tx <- ukh_ppd_address("E1 6AN")
#'   tx[, c("date", "price", "paon", "street", "category")]
#' })
#' options(op)
#' }
ukh_ppd_address <- function(postcode) {
  if (!is.character(postcode) || length(postcode) != 1L || is.na(postcode) ||
      !nzchar(trimws(postcode))) {
    cli_abort("{.arg postcode} must be a non-empty character string.")
  }
  pc <- toupper(gsub("[[:space:]]+", "", postcode))
  if (!grepl("^[A-Z]{1,2}[0-9][A-Z0-9]?[0-9][A-Z]{2}$", pc)) {
    cli_abort(c(
      "{.val {postcode}} is not a full UK postcode.",
      "i" = "For a postcode district or sector, use {.code ukh_ppd(postcode = )}."
    ))
  }
  pc <- sub("([0-9][A-Z]{2})$", " \\1", pc)
  out <- .ppd_sparql_records(sprintf('?addr lrc:postcode "%s" .', pc))
  out <- out[order(out$date), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# Query Land Registry's SPARQL service for Price Paid transaction records
# and return rows shaped like the bulk file. `pattern` is a triple pattern
# that binds ?tx (the record) or ?addr (its address). Pages through the
# results `page_size` at a time.
#
# These lookups used the transaction-record API under /data/ppi/, which
# began refusing every client with HTTP 403 in December 2026. The SPARQL
# service serves the same records.
.ppd_sparql_records <- function(pattern, page_size = 1000L) {
  pages <- list()
  offset <- 0L
  repeat {
    query <- .ppd_sparql_query(pattern, limit = page_size, offset = offset)
    batch <- tryCatch(ukh_sparql(query), error = function(e) {
      cli_abort(c("Failed to query the Land Registry SPARQL service.",
                  "x" = conditionMessage(e)), call = NULL)
    })
    pages[[length(pages) + 1L]] <- batch
    if (nrow(batch) < page_size) break
    offset <- offset + page_size
  }
  .ppd_from_sparql(do.call(rbind, pages))
}

.ppd_sparql_query <- function(pattern, limit, offset) {
  paste0(
    "PREFIX ppi: <http://landregistry.data.gov.uk/def/ppi/>\n",
    "PREFIX lrc: <http://landregistry.data.gov.uk/def/common/>\n",
    "SELECT ?tx ?id ?price ?date ?ptype ?newbuild ?estate ?cat ?status\n",
    "       ?paon ?saon ?street ?locality ?town ?district ?county ?postcode\n",
    "WHERE {\n",
    "  ", pattern, "\n",
    "  ?tx a ppi:TransactionRecord ;\n",
    "      ppi:propertyAddress ?addr .\n",
    "  OPTIONAL { ?tx ppi:transactionId ?id }\n",
    "  OPTIONAL { ?tx ppi:pricePaid ?price }\n",
    "  OPTIONAL { ?tx ppi:transactionDate ?date }\n",
    "  OPTIONAL { ?tx ppi:propertyType ?ptype }\n",
    "  OPTIONAL { ?tx ppi:newBuild ?newbuild }\n",
    "  OPTIONAL { ?tx ppi:estateType ?estate }\n",
    "  OPTIONAL { ?tx ppi:transactionCategory ?cat }\n",
    "  OPTIONAL { ?tx ppi:recordStatus ?status }\n",
    "  OPTIONAL { ?addr lrc:paon ?paon }\n",
    "  OPTIONAL { ?addr lrc:saon ?saon }\n",
    "  OPTIONAL { ?addr lrc:street ?street }\n",
    "  OPTIONAL { ?addr lrc:locality ?locality }\n",
    "  OPTIONAL { ?addr lrc:town ?town }\n",
    "  OPTIONAL { ?addr lrc:district ?district }\n",
    "  OPTIONAL { ?addr lrc:county ?county }\n",
    "  OPTIONAL { ?addr lrc:postcode ?postcode }\n",
    "}\n",
    "ORDER BY ?tx\n",
    "LIMIT ", as.integer(limit), " OFFSET ", as.integer(offset)
  )
}

# Convert SPARQL bindings (as returned by ukh_sparql(), one column per
# variable) to the bulk file's columns and codes. A record with two values
# for an optional field comes back as two rows; keep the first.
.ppd_from_sparql <- function(df) {
  if (is.null(df) || nrow(df) == 0L) return(.ppd_empty())
  if ("tx" %in% names(df)) df <- df[!duplicated(df$tx), , drop = FALSE]
  col <- function(name) {
    if (name %in% names(df)) as.character(df[[name]]) else rep(NA_character_, nrow(df))
  }
  codes <- function(x, map) {
    vapply(x, .ppd_uri_code, character(1L), map = map, USE.NAMES = FALSE)
  }
  id <- col("id")
  new_build <- col("newbuild")
  out <- data.frame(
    transaction_id = ifelse(is.na(id), NA_character_, paste0("{", id, "}")),
    price = as.numeric(col("price")),
    date = as.Date(col("date")),
    postcode = col("postcode"),
    property_type = codes(col("ptype"), c(
      detached = "D", semi = "S", terraced = "T", flat = "F", other = "O")),
    new_build = ifelse(new_build == "true", "Y",
                       ifelse(new_build == "false", "N", NA_character_)),
    tenure = codes(col("estate"), c(freehold = "F", leasehold = "L")),
    paon = col("paon"),
    saon = col("saon"),
    street = col("street"),
    locality = col("locality"),
    town = col("town"),
    district = col("district"),
    county = col("county"),
    category = codes(col("cat"), c(standard = "A", additional = "B")),
    record_status = codes(col("status"), c(add = "A", change = "C", delete = "D")),
    stringsAsFactors = FALSE
  )
  rownames(out) <- NULL
  out
}

# Map a linked-data term (a URI such as ".../def/common/semi-detached", or
# a list with an `_about` URI) to a bulk-file code by the start of its last
# path segment.
.ppd_uri_code <- function(term, map) {
  about <- if (is.list(term)) term[["_about"]] else term
  if (is.null(about) || length(about) == 0L || is.na(about[[1L]])) {
    return(NA_character_)
  }
  last <- tolower(sub(".*/", "", about[[1L]]))
  hit <- names(map)[startsWith(last, names(map))]
  if (length(hit)) unname(map[[hit[1L]]]) else NA_character_
}

.ppd_empty <- function() {
  out <- as.data.frame(stats::setNames(
    replicate(length(.ppd_cols), character(0L), simplify = FALSE), .ppd_cols),
    stringsAsFactors = FALSE)
  out$price <- numeric(0L)
  out$date <- as.Date(character(0L))
  out
}

#' Price Paid Data across multiple years
#'
#' Convenience wrapper that calls [ukh_ppd()] for each year in a
#' vector and row-binds the results. Caches each year independently.
#'
#' @param years Integer vector. Years to fetch.
#' @param ... Additional arguments passed to [ukh_ppd()] (e.g. `la`,
#'   `postcode`, `property_type`).
#'
#' @return A single data frame combining transactions from all
#'   requested years.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   five_year <- ukh_ppd_years(2020:2024, la = "Westminster",
#'                              property_type = "flat")
#'   nrow(five_year)
#' })
#' options(op)
#' }
ukh_ppd_years <- function(years, ...) {
  if (!is.numeric(years) || length(years) == 0L) {
    cli_abort("{.arg years} must be a non-empty numeric vector.")
  }
  dfs <- lapply(as.integer(years), function(y) ukh_ppd(year = y, ...))
  # Align columns (they should all match since they come from the same
  # bulk schema)
  cols <- unique(unlist(lapply(dfs, names)))
  dfs <- lapply(dfs, function(df) {
    missing <- setdiff(cols, names(df))
    for (m in missing) df[[m]] <- NA
    df[, cols, drop = FALSE]
  })
  out <- do.call(rbind, dfs)
  rownames(out) <- NULL
  out
}

# Normalised local-authority key for matching user input against the Price
# Paid `district` field. Land Registry prefixes some districts ("CITY OF
# WESTMINSTER", "THE VALE OF GLAMORGAN") that users usually omit. The City
# of London is left alone: stripping it would make "London" match the
# Square Mile only, which is never what someone asking for London means.
#' @noRd
.ppd_district_key <- function(x) {
  k <- toupper(gsub("[[:space:]]+", " ", trimws(x)))
  strip <- k != "CITY OF LONDON"
  k[strip] <- sub("^(CITY OF|THE) ", "", k[strip])
  k
}

#' @noRd
.ppd_category_code <- function(category) {
  if (!is.character(category) || length(category) != 1L || is.na(category)) {
    cli_abort("{.arg category} must be {.val A} or {.val B}.")
  }
  code <- switch(tolower(trimws(category)),
    a = , standard = "A",
    b = , additional = "B",
    NA_character_
  )
  if (is.na(code)) {
    cli_abort("{.arg category} must be {.val A} (standard) or {.val B} (additional), not {.val {category}}.")
  }
  code
}

# Read a Price Paid CSV, keeping a parsed copy (gzip level 1, about a fifth
# of the CSV's size) beside it. Reading that copy takes about 2.5 s for a
# yearly file against about 5.5 s for the CSV. The copy is rebuilt
# whenever the CSV is newer.
#' @noRd
.ppd_read <- function(path) {
  rds <- sub("\\.csv$", ".rds", path)
  if (file.exists(rds) && file.mtime(rds) >= file.mtime(path)) {
    df <- tryCatch(readRDS(rds), error = function(e) NULL)
    if (is.data.frame(df) && identical(names(df), .ppd_cols)) return(df)
  }
  df <- utils::read.csv(path, header = FALSE, stringsAsFactors = FALSE,
                        col.names = .ppd_cols,
                        colClasses = rep("character", length(.ppd_cols)),
                        quote = "\"", na.strings = "", comment.char = "")
  # About 365 distinct dates a year: parse each once.
  d <- substr(df$date, 1L, 10L)
  u <- unique(d)
  df$date <- as.Date(u)[match(d, u)]
  df$price <- as.numeric(df$price)
  ok <- tryCatch({
    .ppd_save_parsed(df, rds)
    TRUE
  }, error = function(e) FALSE)
  if (!ok) unlink(rds)
  df
}

#' @noRd
.ppd_save_parsed <- function(df, rds) {
  con <- gzfile(rds, "wb", compression = 1L)
  on.exit(close(con))
  saveRDS(df, con)
}

# TRUE when a cached Price Paid file is older than the cache age limit and
# Land Registry's copy has a different size. Land Registry regenerates
# every yearly file monthly, so its Last-Modified date changes even when the
# contents do not; the size changes when registrations are added. Any
# failure to reach the server keeps the cached copy.
#' @noRd
.ppd_cache_outdated <- function(url, path) {
  if (!ukh_cache_stale(path)) return(FALSE)
  req <- httr2::req_method(ukh_request(url), "HEAD")
  resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
  if (is.null(resp)) return(FALSE)
  len <- suppressWarnings(as.numeric(httr2::resp_header(resp, "content-length")))
  if (length(len) != 1L || is.na(len)) return(FALSE)
  len != file.size(path)
}
