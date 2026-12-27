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

#' Price Paid Data: individual property sales
#'
#' Every sale of a home in England and Wales recorded in HM Land Registry's Price
#' Paid Data in one year, filtered by council, postcode, type of property and so
#' on. Price Paid Data starts in 1995.
#'
#' The first call for a year downloads the whole of England and Wales for that
#' year: 110 to 240 MB, 0.6 to 1.3 million sales, and about 1 GB of memory while R
#' reads it. Later calls read a saved copy in a few seconds. For one postcode,
#' [ukh_ppd_address()] needs no download.
#'
#' The latest two months are incomplete, because sales reach the data only when
#' they are registered, usually 2 weeks to 2 months later. Late registrations are
#' added to the file for the year of the sale.
#'
#' # Councils and old districts
#'
#' A record keeps the name its district had when the sale was registered.
#' Sales in Somerset registered until 2023 are under Mendip, Sedgemoor and other
#' districts that no longer exist, so looking for "SOMERSET" alone would silently
#' miss them.
#' `la` therefore includes the districts a council replaced, and says so in a
#' message. The `district` column is left as recorded. To get an old district
#' alone, ask for it by name: `la = "Mendip"`.
#'
#' Which old district belongs to which council was worked out from the postcodes
#' sold in both periods (`data-raw/ppd_districts.R` in the GitHub repository) and
#' agrees with the Ministry of Housing's own list for all 375 English districts
#' the two share. Nearly all old districts lie wholly in one council. Five that
#' were split between councils in 1996 to 1998 are given to the one with most of
#' their sales: Boothferry (72 per cent in the East Riding of Yorkshire), Glyndwr
#' (77 per cent in Denbighshire), Leominster (89 per cent in Herefordshire), Lliw
#' Valley (70 per cent in Swansea) and Taff-Ely (95 per cent in Rhondda Cynon
#' Taf).
#'
#' Names cannot show where a boundary moved but the districts stayed. That matters
#' most for York before April 1996: 39 per cent of the sales of 1995 in what is now
#' York were recorded under Ryedale, Selby and Harrogate. For Herefordshire (Malvern
#' Hills) and Gloucester (Stroud) the figure is 13 to 14 per cent.
#'
#' # Using the data
#'
#' Land Registry asks anyone who publishes Price Paid Data to add: "Contains HM Land
#' Registry data © Crown copyright and database right 2021. This data is licensed
#' under the Open Government Licence v3.0."
#'
#' That licence does not cover the address columns, from `postcode` and `paon` to
#' `county`, which rest on Royal Mail and Ordnance Survey data. They may be used for
#' personal or non-commercial purposes, and to show residential property prices. For
#' anything else,
#' [Royal Mail's permission](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads)
#' is needed.
#'
#' @param year Year of the sales, 1995 or later. The current year by default; Land
#'   Registry has no file for it until its first sales are published.
#' @param la Councils: names (`"Westminster"`, `"Somerset"`), GSS codes
#'   (`"E06000066"`) or old district names (`"Mendip"`). See the section on
#'   councils below.
#' @param postcode Postcodes, in full (`"E1 6AN"`) or in part: a sector (`"E1 6"`),
#'   a district (`"E1"`) or an area (`"E"`). A district does not run into its
#'   neighbours: `"E1"` finds E1 and E1W, not E10 to E18.
#' @param property_type `"detached"`, `"semi"`, `"terraced"`, `"flat"` or
#'   `"other"`, or the letters the data use (`"D"`, `"S"`, `"T"`, `"F"`, `"O"`).
#' @param new_build `TRUE` for newly built homes only, `FALSE` for others only.
#' @param tenure `"freehold"` or `"leasehold"`.
#' @param category `"A"` or `"standard"` for single homes sold at full value;
#'   `"B"` or `"additional"` for the rest: repossessions, buy-to-let purchases that
#'   can be identified by a mortgage, sales to companies and other bodies, and
#'   every property of type "other". `NULL`, the default, keeps both. Category B
#'   has been recorded only since October 2013. The House Price Index counts about
#'   the same sales as category A: 755,379 in 2024, against 764,804 in category A
#'   and 932,974 in both.
#' @param from,to First and last day of sale, as a date, month or year.
#' @param refresh `TRUE` to download the year again. Otherwise a saved copy more
#'   than `getOption("ukhousing.cache_max_age", 7)` days old is replaced only when
#'   the size of Land Registry's file has changed.
#'
#' @return A data frame with a row for each sale and the columns of Land
#'   Registry's file: `transaction_id`, `price` (GBP), `date` (of the transfer
#'   deed), `postcode`, `property_type` (D, S, T, F or O), `new_build` (Y or N),
#'   `tenure` (F freehold, L leasehold), `paon` (house name or number), `saon`
#'   (flat), `street`, `locality`, `town`, `district`, `county`, `category` (A or
#'   B) and `record_status`.
#'
#' @source HM Land Registry, Price Paid Data.
#'   \url{https://www.gov.uk/guidance/about-the-price-paid-data}
#'
#' @family price paid data
#' @export
#' @examplesIf interactive()
#' # Flats sold in Westminster in 2024
#' wm <- ukh_ppd(2024, la = "Westminster", property_type = "flat", category = "A")
#' median(wm$price)
ukh_ppd <- function(year = as.integer(format(Sys.Date(), "%Y")),
                   la = NULL, postcode = NULL, property_type = NULL,
                   new_build = NULL, tenure = NULL, category = NULL,
                   from = NULL, to = NULL, refresh = FALSE) {
  # Check every argument before a download of 150 MB.
  year <- .ppd_year(year)
  if (!is.null(la)) la <- .ppd_la(la)
  if (!is.null(postcode)) postcode <- .ppd_postcode(postcode)
  if (!is.null(property_type)) property_type <- .ppd_type_code(property_type)
  if (!is.null(new_build)) new_build <- if (.flag(new_build, "new_build")) "Y" else "N"
  if (!is.null(tenure)) tenure <- .ppd_tenure_code(tenure)
  if (!is.null(category)) category <- .ppd_category_code(category)
  dr <- ukh_date_range(from, to)
  if ((!is.null(dr$from) && dr$from > as.Date(paste0(year, "-12-31"))) ||
      (!is.null(dr$to) && dr$to < as.Date(paste0(year, "-01-01")))) {
    cli_abort("{.arg from} and {.arg to} leave out all of {year}, the year asked for.", call = NULL)
  }

  df <- .ppd_read(ukh_ppd_bulk(year = year, refresh = refresh))

  keep <- rep(TRUE, nrow(df))
  # `%in%` rather than `==`: a blank in the data is not a match.
  if (!is.null(la)) keep <- keep & .ppd_in_la(df$district, la, year)
  if (!is.null(postcode)) keep <- keep & grepl(postcode, df$postcode)
  if (!is.null(property_type)) keep <- keep & df$property_type %in% property_type
  if (!is.null(new_build)) keep <- keep & df$new_build %in% new_build
  if (!is.null(tenure)) keep <- keep & df$tenure %in% tenure
  if (!is.null(category)) keep <- keep & df$category %in% category
  if (!is.null(dr$from)) keep <- keep & !is.na(df$date) & df$date >= dr$from
  if (!is.null(dr$to)) keep <- keep & !is.na(df$date) & df$date <= dr$to

  df <- df[keep, , drop = FALSE]
  rownames(df) <- NULL
  df
}

.ppd_year <- function(year) {
  this <- as.integer(format(Sys.Date(), "%Y"))
  if (!is.numeric(year) || length(year) != 1L || is.na(year) || year != floor(year) ||
      year < 1995 || year > this) {
    cli_abort("{.arg year} must be one year from 1995 to {this}.", call = NULL)
  }
  as.integer(year)
}

# --- Councils -----------------------------------------------------------------

# The district names in the data for each council asked for: a data frame of
# `asked`, `district` (as recorded) and `current`. A name the package does not know
# is kept, as its matching key, in case a council formed after this release is in
# the data.
.ppd_la <- function(la) {
  if (!is.character(la) || !length(la) || anyNA(la) || !all(nzchar(trimws(la)))) {
    cli_abort("{.arg la} must be names or GSS codes of councils in England or Wales.", call = NULL)
  }
  tab <- ppd_districts
  keys <- .region_key(tab$district)
  out <- lapply(la, function(x) {
    code <- toupper(trimws(x))
    if (grepl("^[A-Z][0-9]{8}$", code)) {
      hit <- tab$gss_code == .gss_current(code)
      if (!any(hit)) {
        cli_abort(c("No council in England or Wales has the GSS code {.val {code}}.",
                    "i" = "Price Paid Data covers England and Wales only."), call = NULL)
      }
    } else {
      key <- .region_key(x)
      # A council's present name, as the ONS or Land Registry has it, stands for
      # the council with everything it replaced. An old name stands for itself.
      now <- tab$gss_code[.region_key(tab$la_name) == key | (tab$current & keys == key)]
      hit <- if (length(now)) tab$gss_code %in% now else keys == key
    }
    if (!any(hit)) return(data.frame(asked = x, district = NA_character_, current = NA))
    data.frame(asked = x, district = tab$district[hit], current = tab$current[hit])
  })
  do.call(rbind, out)
}

# Today's code for a district code that has been replaced.
.gss_current <- function(code) {
  if (code %in% names(hpi_gss_aliases)) {
    code <- hpi_regions$gss_code[match(hpi_gss_aliases[[code]], hpi_regions$slug)]
  }
  .lad_current(code)
}

# Which records are in the councils chosen by .ppd_la(). Says which old districts
# were used, and warns about a council with no sales in the file.
.ppd_in_la <- function(district, la, year) {
  present <- unique(district[!is.na(district)])
  unknown <- is.na(la$district)
  if (any(unknown)) {
    # Not in the table: look for the name itself.
    found <- lapply(la$asked[unknown], function(x) present[.region_key(present) == .region_key(x)])
    la <- rbind(la[!unknown, ], do.call(rbind, Map(function(x, d) {
      if (length(d)) data.frame(asked = x, district = d, current = TRUE) else
        data.frame(asked = x, district = NA_character_, current = NA)
    }, la$asked[unknown], found)))
  }
  la$used <- la$district %in% present

  for (x in unique(la$asked)) {
    rows <- la[la$asked == x, , drop = FALSE]
    old <- rows$district[rows$used & !rows$current]
    if (length(old) && any(rows$current)) {
      cli_inform(c("i" = "{year} sales in {.val {x}} include {length(old)} district{?s} it replaced: {.val {old}}."))
    }
    if (any(rows$used)) next
    now <- .replaced_by(x)
    near <- .suggest(x, c(ppd_districts$la_name, present))
    cli_warn(c(
      "There are no {year} Price Paid records for {.val {x}}.",
      "i" = if (!anyNA(rows$current) && !any(rows$current)) "That district is now part of {now}." else
        if (anyNA(rows$current) && length(near)) "Did you mean {.val {near}}?"
    ))
  }
  district %in% la$district[la$used]
}

# --- Postcodes ----------------------------------------------------------------

# A pattern for the postcodes asked for.
.ppd_postcode <- function(postcode) {
  if (!is.character(postcode) || !length(postcode) || anyNA(postcode)) {
    cli_abort("{.arg postcode} must be a postcode or part of one, as text.", call = NULL)
  }
  pc <- toupper(gsub("[[:space:]]+", " ", trimws(postcode)))
  out <- "[A-Z]{1,2}[0-9][A-Z0-9]?"
  one <- function(x) {
    if (grepl(paste0("^", out, " ?[0-9][A-Z]{2}$"), x)) {
      return(sub("^(.*[^ ]) ?([0-9][A-Z]{2})$", "\\1 \\2$", x))          # E1 6AN
    }
    if (grepl(paste0("^", out, " [0-9][A-Z]?$"), x)) return(x)           # E1 6
    if (grepl("^[A-Z]{1,2}$", x)) return(paste0(x, "[0-9]"))             # E
    if (grepl("^[A-Z]{1,2}[0-9]+$", x) && grepl(paste0("^", out, "$"), x)) {
      return(paste0(x, "[A-Z]? "))                                       # E1, not E10
    }
    if (grepl(paste0("^", out, "$"), x)) return(paste0(x, " "))          # E1W
    cli_abort(c(
      "{.val {x}} is not a UK postcode or the start of one.",
      "i" = "Use, for example, {.val E1 6AN}, {.val E1 6}, {.val E1} or {.val E}."
    ), call = NULL)
  }
  paste0("^(", paste(vapply(pc, one, character(1L)), collapse = "|"), ")")
}

#' Download a Price Paid Data file
#'
#' Downloads HM Land Registry's Price Paid Data for one year, or for every year
#' since 1995, as a CSV file, and returns its path. The file has no header; the
#' columns are those of [ukh_ppd()].
#'
#' @param year Year of the file. Ignored when `full = TRUE`.
#' @param full `TRUE` for the complete file, 1995 to now: 5.6 GB in November 2026.
#'   It is too large to read into most computers' memory. A year is 110 to 240 MB.
#' @param refresh `TRUE` to download again. Otherwise a saved file more than
#'   `getOption("ukhousing.cache_max_age", 7)` days old is replaced when the size of
#'   Land Registry's file has changed. The complete file is never replaced without
#'   `refresh = TRUE`; a warning says when there is a newer one.
#'
#' @return The path of the file in the cache folder.
#'
#' @family price paid data
#' @export
#' @examplesIf interactive()
#' path <- ukh_ppd_bulk(2025)
#' file.size(path)
ukh_ppd_bulk <- function(year = as.integer(format(Sys.Date(), "%Y")),
                        full = FALSE, refresh = FALSE) {
  .flag(full, "full")
  .flag(refresh, "refresh")
  filename <- if (full) "pp-complete.csv" else sprintf("pp-%d.csv", .ppd_year(year))
  path <- file.path(ukh_cache_dir(), filename)
  url <- paste0("https://price-paid-data.publicdata.landregistry.gov.uk/", filename)

  if (file.exists(path) && !refresh) {
    if (!.ppd_cache_outdated(url, path)) return(path)
    if (full) {
      cli_warn(c(
        "Land Registry has a newer version of the complete Price Paid file.",
        "i" = "Using the saved copy. To download the new one (5.6 GB), use {.code refresh = TRUE}."
      ))
      return(path)
    }
    cli_inform(c("i" = "Land Registry has updated {.file {filename}}."))
  }
  cli_inform(c("i" = if (full) {
    "Downloading the complete Price Paid file. It is about 5.6 GB."
  } else {
    "Downloading {.file {filename}} from HM Land Registry."
  }))
  missing <- function(e) {
    # The file store answers 403, not 404, for a file it does not have.
    this <- as.integer(format(Sys.Date(), "%Y"))
    cli_abort(c(
      "Land Registry has no Price Paid file called {.file {filename}}.",
      "i" = if (!full && year == this) {
        "The first sales of {year} may not be published yet. Try {.code year = {year - 1}}."
      }
    ), class = c("ukhousing_not_found", "ukhousing_error"), call = NULL)
  }
  tryCatch(ukh_download(url, path),
           ukhousing_not_found = missing, ukhousing_refused = missing)
}

#' Price Paid Data by month, type of property or district
#'
#' Number of sales, median and mean price, and total value for one year. It reads
#' the same file as [ukh_ppd()], which is downloaded on the first call.
#'
#' Medians and means are of the prices paid. They depend on which homes happened to
#' sell, so they move differently from the average price in [ukh_hpi()], which
#' allows for that.
#'
#' @param by `"month"` (default), `"property_type"` or `"la"`. `"la"` groups by the
#'   district name on the record, so sales in a council formed since are under the
#'   districts it replaced.
#' @param category `"A"` (default), `"B"`, or `NULL` for both. See [ukh_ppd()].
#' @inheritParams ukh_ppd
#'
#' @return A data frame with a row for each group: the group (`month` as
#'   `"2024-01"`, `property_type`, or `la`), `n`, `median_price`, `mean_price` and
#'   `total_value` (GBP).
#'
#' @family price paid data
#' @export
#' @examplesIf interactive()
#' s <- ukh_ppd_summary(2025)
#' head(s)
ukh_ppd_summary <- function(year = as.integer(format(Sys.Date(), "%Y")),
                           by = c("month", "property_type", "la"),
                           la = NULL, category = "A", refresh = FALSE) {
  by <- match.arg(by)
  df <- ukh_ppd(year = year, la = la, category = category, refresh = refresh)
  key <- switch(by,
    month         = format(df$date, "%Y-%m"),
    property_type = .ppd_type_label(df$property_type),
    la            = df$district
  )
  .summarise_by(df$price, key, by)
}

.ppd_type_code <- function(type) {
  if (!is.character(type) || length(type) != 1L || is.na(type)) {
    cli_abort("{.arg property_type} must be one of {.val {names(.ppd_property_types)}}.", call = NULL)
  }
  t <- tolower(trimws(type))
  if (toupper(t) %in% .ppd_property_types) return(toupper(t))
  if (!t %in% names(.ppd_property_types)) {
    cli_abort("{.arg property_type} must be one of {.val {names(.ppd_property_types)}}, not {.val {type}}.",
              call = NULL)
  }
  unname(.ppd_property_types[t])
}

.ppd_tenure_code <- function(tenure) {
  codes <- c(freehold = "F", leasehold = "L")
  t <- if (is.character(tenure) && length(tenure) == 1L) tolower(trimws(tenure)) else ""
  if (toupper(t) %in% codes) return(toupper(t))
  if (!t %in% names(codes)) {
    cli_abort("{.arg tenure} must be {.val freehold} or {.val leasehold}.", call = NULL)
  }
  unname(codes[t])
}

.ppd_type_label <- function(codes) {
  out <- names(.ppd_property_types)[match(codes, .ppd_property_types)]
  out[is.na(out)] <- "unknown"
  out
}

.summarise_by <- function(price, key, by_label) {
  groups <- split(price, key)
  stat <- function(f) vapply(groups, function(x) as.numeric(f(x)), numeric(1L), USE.NAMES = FALSE)
  out <- data.frame(
    group = as.character(names(groups)),
    n = lengths(groups, use.names = FALSE),
    median_price = stat(stats::median),
    mean_price = stat(mean),
    total_value = stat(sum),
    stringsAsFactors = FALSE
  )
  names(out)[1L] <- by_label
  out
}

#' Look up one Price Paid transaction
#'
#' Asks Land Registry's SPARQL service for one sale, without a download.
#'
#' @param id The sale's `transaction_id` from [ukh_ppd()], with or without the
#'   curly brackets.
#'
#' @return A data frame with the columns of [ukh_ppd()] and one row, or none if
#'   there is no such sale.
#'
#' @family price paid data
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
#' })
#' options(op)
#' }
ukh_ppd_transaction <- function(id) {
  clean <- if (is.character(id) && length(id) == 1L) toupper(gsub("[{}[:space:]]", "", id)) else ""
  if (!grepl("^[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}$", clean)) {
    cli_abort(c(
      "{.arg id} must be one Price Paid transaction ID.",
      "i" = "They look like {.val 42C129E4-C259-60A9-E063-4804A8C0C25D}."
    ), call = NULL)
  }
  .ppd_sparql_records(sprintf(
    '?tx ppi:transactionId "%s"^^ppi:TransactionIdDatatype .', clean
  ))
}

#' Look up the sales at a postcode
#'
#' Asks Land Registry's SPARQL service for every sale recorded at one postcode
#' since 1995, without a download.
#'
#' @param postcode A full postcode, such as `"SW1A 1AA"`, with or without the space.
#'   For part of a postcode use [ukh_ppd()].
#'
#' @return A data frame with the columns of [ukh_ppd()], oldest sale first. It has
#'   no rows if nothing is recorded there.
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
  pc <- if (is.character(postcode) && length(postcode) == 1L) {
    toupper(gsub("[[:space:]]+", "", postcode))
  } else {
    ""
  }
  if (!grepl("^[A-Z]{1,2}[0-9][A-Z0-9]?[0-9][A-Z]{2}$", pc)) {
    cli_abort(c(
      "{.arg postcode} must be one full UK postcode, such as {.val E1 6AN}.",
      "i" = "For part of a postcode, use {.code ukh_ppd(postcode = )}."
    ), call = NULL)
  }
  pc <- sub("([0-9][A-Z]{2})$", " \\1", pc)
  out <- .ppd_sparql_records(sprintf('?addr lrc:postcode "%s" .', pc))
  out <- out[order(out$date, out$transaction_id), , drop = FALSE]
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
    batch <- ukh_sparql(query)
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

#' Price Paid Data for several years
#'
#' Calls [ukh_ppd()] for each year and joins the results.
#'
#' @param years Years, from 1995.
#' @param from,to First and last day of sale. Years outside them are not
#'   downloaded.
#' @param ... Other arguments of [ukh_ppd()], such as `la`, `postcode` and
#'   `property_type`.
#'
#' @return A data frame as from [ukh_ppd()].
#'
#' @family price paid data
#' @export
#' @examplesIf interactive()
#' # Both years' sales in what is now Somerset, under old and new names
#' som <- ukh_ppd_years(2021:2022, la = "Somerset", category = "A")
#' table(som$district, format(som$date, "%Y"))
ukh_ppd_years <- function(years, ..., from = NULL, to = NULL) {
  if (!is.numeric(years) || length(years) == 0L) {
    cli_abort("{.arg years} must be a vector of years, such as {.code 2020:2024}.", call = NULL)
  }
  years <- unique(vapply(years, .ppd_year, integer(1L)))
  dr <- ukh_date_range(from, to)
  if (!is.null(dr$from)) years <- years[years >= as.integer(format(dr$from, "%Y"))]
  if (!is.null(dr$to)) years <- years[years <= as.integer(format(dr$to, "%Y"))]
  if (!length(years)) {
    cli_abort("{.arg from} and {.arg to} leave out all of {.arg years}.", call = NULL)
  }
  out <- do.call(rbind, lapply(years, function(y) ukh_ppd(year = y, ..., from = from, to = to)))
  rownames(out) <- NULL
  out
}

.ppd_category_code <- function(category) {
  if (!is.character(category) || length(category) != 1L || is.na(category)) {
    cli_abort("{.arg category} must be {.val A}, {.val B} or {.code NULL}.", call = NULL)
  }
  code <- switch(tolower(trimws(category)),
    a = , standard = "A",
    b = , additional = "B",
    NA_character_
  )
  if (is.na(code)) {
    cli_abort("{.arg category} must be {.val A} (standard) or {.val B} (additional), not {.val {category}}.", call = NULL)
  }
  code
}

# Read a Price Paid CSV, keeping a parsed copy (gzip level 1, about a fifth
# of the CSV's size) beside it. Reading that copy takes about 2.5 s for a
# yearly file against about 5.5 s for the CSV. The copy is rebuilt
# whenever the CSV is newer.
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
  # Without the copy the next call is slower, no worse.
  tryCatch(.ppd_save_parsed(df, rds), error = function(e) NULL)
  df
}

.ppd_save_parsed <- function(df, rds) {
  tmp <- tempfile(pattern = "ukh_dl_", tmpdir = dirname(rds))
  on.exit(unlink(tmp), add = TRUE)
  con <- gzfile(tmp, "wb", compression = 1L)
  tryCatch(saveRDS(df, con), finally = close(con))
  .move_file(tmp, rds)
}

# TRUE when a cached Price Paid file is older than the cache age limit and
# Land Registry's copy has a different size. Land Registry regenerates
# every yearly file monthly, so its Last-Modified date changes even when the
# contents do not; the size changes when registrations are added. Any
# failure to reach the server keeps the cached copy.
.ppd_cache_outdated <- function(url, path) {
  if (!ukh_cache_stale(path)) return(FALSE)
  resp <- tryCatch(
    ukh_perform(httr2::req_method(ukh_request(url), "HEAD"), basename(path)),
    ukhousing_error = function(e) NULL
  )
  if (is.null(resp)) return(FALSE)
  len <- suppressWarnings(as.numeric(httr2::resp_header(resp, "content-length")))
  if (length(len) != 1L || is.na(len)) return(FALSE)
  len != file.size(path)
}
