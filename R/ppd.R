#' Price Paid Data: sales in a year
#'
#' The property sales of one year in England and Wales, from HM Land Registry's Price
#' Paid Data. Choose a council, a postcode or a type of property, or leave these out
#' for every sale. The data start in 1995.
#'
#' Most sales are of homes. Land, shops and other property have the type `"other"`.
#' The data leave out Right to Buy sales at a discount, gifts, compulsory purchases
#' and leases of seven years or less.
#'
#' The first call for a year downloads the whole of England and Wales for that
#' year: 110 to 240 MB, 0.6 to 1.4 million sales, and up to about 1 GB of memory while
#' R reads it. Later calls read the saved copy, which takes about 10 seconds. For one
#' postcode, [ukh_ppd_address()] needs no download.
#'
#' # Recent sales are missing
#'
#' A sale reaches the data only when it is registered, and that can take a year or
#' more. On 30 December 2026 the file had 52,022 sales for August 2026, against 86,343 for
#' August 2025. Most of that gap is sales that were not registered yet, not a fall in
#' the market. New homes take longest: 2,597 for February 2026, against 5,087 a year
#' earlier. Both grow with each monthly file. So do not compare numbers of sales in
#' the last year or so with earlier ones. Late sales are added to the file for the
#' year of the sale. A message reminds you when you ask for this year or the last.
#'
#' # Councils and old districts
#'
#' A sale keeps the name its district had when it was registered. Sales in Somerset
#' registered until 2023 are under Mendip, Sedgemoor and other districts that no
#' longer exist, so looking for "SOMERSET" alone would silently miss them.
#' `la` therefore includes the districts a council replaced, and says so in a
#' message. The `district` column is left as recorded. For an old district alone,
#' ask for it by name: `la = "Mendip"`.
#'
#' Which old district belongs to which council was worked out from the postcodes
#' sold in both periods (`data-raw/ppd_districts.R` in the GitHub repository).
#' Nearly all old districts lie wholly in one council. Five that were split between
#' councils in 1996 to 1998 are given to the one with most of their sales:
#' Boothferry (72 per cent in the East Riding of Yorkshire), Glyndwr (77 per cent in
#' Denbighshire), Leominster (89 per cent in Herefordshire), Lliw Valley (70 per
#' cent in Swansea) and Taff-Ely (95 per cent in Rhondda Cynon Taf).
#'
#' Names cannot show where a boundary moved but the districts stayed. That matters
#' most for York before April 1996: 39 per cent of the sales of 1995 in what is now
#' York were recorded under Ryedale, Selby and Harrogate. For Herefordshire (Malvern
#' Hills) and Gloucester (Stroud) the figure is 13 to 14 per cent.
#'
#' # Using the data
#'
#' If you use or publish Price Paid Data, Land Registry requires: "Contains HM Land
#' Registry data © Crown copyright and database right 2021. This data is licensed
#' under the Open Government Licence v3.0."
#'
#' That licence does not cover the address columns (`postcode`, and `paon` to
#' `county`), which rest on Royal Mail and Ordnance Survey data. They may be used for
#' personal or non-commercial purposes, and to show residential property prices. For
#' anything else,
#' [Royal Mail's permission](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads)
#' is needed.
#'
#' @param year Year of the sales, from 1995. The current year by default; Land
#'   Registry has no file for it until its first sales are published.
#' @param la Councils: names (`"Westminster"`, `"Somerset"`), GSS codes
#'   (`"E06000066"`) or names of old districts (`"Mendip"`). For a county or for
#'   London, leave it out and use the `county` column.
#' @param postcode Postcodes, in full (`"E1 6AN"`) or in part: a sector (`"E1 6"`),
#'   a district (`"E1"`) or an area (`"E"`). `"E1"` finds E1 and E1W, not E10 to E18.
#' @param property_type `"detached"`, `"semi"`, `"terraced"`, `"flat"` or
#'   `"other"`.
#' @param category `"A"` for a single home sold for value; `"B"` for the rest:
#'   repossessions, buy-to-let purchases that can be identified by a mortgage, sales
#'   to companies and other bodies, and every property of type "other". Both by
#'   default. Category B has been recorded only since October 2013, so use
#'   `category = "A"` to compare years before and after that. The House Price
#'   Index counts about the same sales as category A: 755,379 in 2024, against
#'   764,804 in category A and 932,974 in both.
#' @inheritParams ukh_hpi
#'
#' @return A data frame with a row for each sale and the columns of Land
#'   Registry's file: `transaction_id`, `price` (GBP), `date` (of the transfer
#'   deed), `postcode`, `property_type` (D, S, T, F or O), `new_build` (Y or N),
#'   `tenure` (F freehold, L leasehold), `paon` (house name or number), `saon`
#'   (flat), `street`, `locality`, `town`, `district`, `county`, `category` (A or
#'   B) and `record_status`. If nothing matches, a warning and no rows.
#'
#' @source HM Land Registry, Price Paid Data.
#'   \url{https://www.gov.uk/guidance/about-the-price-paid-data}
#'
#' @export
#' @examplesIf interactive()
#' # Flats sold in Westminster in 2024
#' flats <- ukh_ppd(2024, la = "Westminster", property_type = "flat", category = "A")
#' median(flats$price)
#'
#' # Several years: join the results
#' somerset <- do.call(rbind, lapply(2021:2022, ukh_ppd, la = "Somerset"))
ukh_ppd <- function(year = as.integer(format(Sys.Date(), "%Y")), la = NULL, postcode = NULL,
                    property_type = NULL, category = NULL, refresh = FALSE) {
  # Every argument is checked before a download of 150 MB.
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  if (!is.numeric(year) || length(year) != 1 || !year %in% 1995:this_year) {
    cli_abort("{.arg year} must be one year, as a number from 1995 to {this_year}.", call = NULL)
  }
  districts <- if (!is.null(la)) .ppd_districts(la)
  postcodes <- if (!is.null(postcode)) .postcode_pattern(postcode)
  types <- c(detached = "D", semi = "S", terraced = "T", flat = "F", other = "O")
  if (!is.null(property_type)) .one_of(property_type, "property_type", names(types))
  if (!is.null(category)) .one_of(category, "category", c("A", "B"))

  d <- .ppd_read(year, refresh)
  keep <- rep(TRUE, nrow(d))
  if (!is.null(la)) keep <- keep & d$district %in% districts
  if (!is.null(postcode)) keep <- keep & grepl(postcodes, d$postcode)
  if (!is.null(property_type)) keep <- keep & d$property_type == types[[property_type]]
  if (!is.null(category)) keep <- keep & d$category == category
  d <- d[keep, ]
  rownames(d) <- NULL

  old <- intersect(ppd_districts$district[!ppd_districts$current], districts)
  if (nrow(d) == 0) {
    cli_warn(c("No sales in {year} match.",
               "i" = if (length(old)) "An old district has sales only from the years before it was replaced."))
  }
  old <- intersect(old, d$district)
  if (length(old)) cli_inform(c("i" = "Includes sales recorded under {length(old)} old district{?s}: {.val {old}}."))
  if (year >= this_year - 1) {
    cli_inform(c("i" = "Many sales of {year} are not in the data yet, above all those of new homes: see {.help ukh_ppd}."))
  }
  d
}

# Land Registry's file has no header row. These are its columns.
.ppd_columns <- c("transaction_id", "price", "date", "postcode", "property_type", "new_build", "tenure",
                  "paon", "saon", "street", "locality", "town", "district", "county", "category",
                  "record_status")

.ppd_read <- function(year, refresh) {
  file <- sprintf("pp-%d.csv", as.integer(year))
  what <- paste("the Price Paid file for", year)
  path <- .fetch(
    file, paste0("https://price-paid-data.publicdata.landregistry.gov.uk/", file), what,
    starts = "^\"\\{[0-9A-F-]+\\}\",\"[0-9]+\"", refresh,
    hint = paste0("The first sales of ", year, " may not be published yet. Try `year = ", year - 1, "`.")
  )
  d <- tryCatch(
    utils::read.csv(path, header = FALSE, col.names = .ppd_columns, colClasses = "character",
                    quote = "\"", na.strings = "", encoding = "UTF-8"),
    error = function(e) .changed(what, conditionMessage(e))
  )
  # There are only 365 dates, so each is read once.
  days <- unique(d$date)
  d$date <- as.Date(substr(days, 1, 10), format = "%Y-%m-%d")[match(d$date, days)]
  d$price <- suppressWarnings(as.numeric(d$price))
  if (anyNA(d$date) || anyNA(d$price) || !all(d$property_type %in% c("D", "S", "T", "F", "O")) ||
      !all(d$category %in% c("A", "B")) || !all(d$record_status %in% c("A", "C", "D"))) {
    .changed(what, "Its columns are not where they were.")
  }
  d
}

# The district names in the data for the councils asked for: a council's own and
# those of the districts it replaced. The name of an old district stands for itself.
.ppd_districts <- function(la) {
  .text(la, "la", "names or GSS codes of councils in England or Wales", many = TRUE)
  unique(unlist(lapply(la, function(x) {
    same <- .area_key(ppd_districts$district) == .area_key(x)
    codes <- c(toupper(trimws(x)), hpi_regions$gss_code[.area_row(x)],
               ppd_districts$gss_code[same & ppd_districts$current])
    council <- ppd_districts$gss_code %in% codes
    hit <- if (any(council)) council else same
    if (!any(hit)) {
      councils <- hpi_regions$name[hpi_regions$gss_code %in% ppd_districts$gss_code]
      .no_match(x, "la", councils, "It takes councils in England and Wales. For a county or for London, leave out
                {.arg la} and use the {.code county} column.")
    }
    ppd_districts$district[hit]
  })))
}

# A regular expression for postcodes given in full or in part.
.postcode_pattern <- function(postcode) {
  .text(postcode, "postcode", "postcodes, in full or in part", many = TRUE)
  x <- toupper(gsub("[[:space:]]+", " ", trimws(postcode)))
  # "E16AN" is "E1 6AN".
  x <- sub("^([A-Z]{1,2}[0-9][A-Z0-9]?)([0-9][A-Z]{2})$", "\\1 \\2", x)
  bad <- !grepl("^[A-Z]{1,2}([0-9][A-Z0-9]?( [0-9]([A-Z]{2})?)?)?$", x)
  if (any(bad)) {
    cli_abort("{.arg postcode}: {.val {postcode[bad][1]}} is not a postcode or the start of one, such as
               {.val E1 6AN}, {.val E1 6}, {.val E1} or {.val E}.", call = NULL)
  }
  end <- ifelse(grepl(" ", x), "",                  # E1 6 or E1 6AN
         ifelse(grepl("^[A-Z]+$", x), "[0-9]",      # E, not EC
         ifelse(grepl("[0-9]$", x), "[A-Z]? ",      # E1 and E1W, not E10
                " ")))                              # E1W
  paste0("^(", paste0(x, end, collapse = "|"), ")")
}

#' Price Paid Data: sales at a postcode
#'
#' Asks Land Registry for every sale recorded at one postcode since 1995, without
#' downloading a file. Your computer keeps no copy.
#'
#' The limits on using addresses are the same as for [ukh_ppd()].
#'
#' @param postcode One full postcode, such as `"SW1A 1AA"`, with or without the
#'   space. For part of a postcode use [ukh_ppd()].
#'
#' @return A data frame with the columns of [ukh_ppd()], oldest sale first. It has
#'   no rows if nothing is recorded there.
#'
#' @inherit ukh_ppd source
#'
#' @export
#' @examples
#' \donttest{
#' try({
#'   sales <- ukh_ppd_address("E1 6AN")
#'   sales[c("date", "price", "paon", "street", "category")]
#' })
#' }
ukh_ppd_address <- function(postcode) {
  .text(postcode, "postcode", "one full postcode")
  x <- toupper(gsub("[[:space:]]+", "", postcode))
  if (!grepl("^[A-Z]{1,2}[0-9][A-Z0-9]?[0-9][A-Z]{2}$", x)) {
    cli_abort(c("{.arg postcode} must be one full postcode, such as {.val E1 6AN}.",
                "i" = "For part of a postcode, use {.fn ukh_ppd}."), call = NULL)
  }
  x <- sub("(...)$", " \\1", x)

  # Land Registry's linked data are queried in a language called SPARQL. Each column
  # is a property of the sale (?tx) or of its address (?addr), and may be missing.
  terms <- c("?tx ppi:transactionId", "?tx ppi:pricePaid", "?tx ppi:transactionDate", "?addr lrc:postcode",
             "?tx ppi:propertyType", "?tx ppi:newBuild", "?tx ppi:estateType", "?addr lrc:paon",
             "?addr lrc:saon", "?addr lrc:street", "?addr lrc:locality", "?addr lrc:town",
             "?addr lrc:district", "?addr lrc:county", "?tx ppi:transactionCategory", "?tx ppi:recordStatus")
  query <- paste0(
    "PREFIX ppi: <http://landregistry.data.gov.uk/def/ppi/> ",
    "PREFIX lrc: <http://landregistry.data.gov.uk/def/common/> ",
    "SELECT ?", paste(.ppd_columns, collapse = " ?"), " WHERE { ?addr lrc:postcode \"", x, "\" . ",
    "?tx a ppi:TransactionRecord ; ppi:propertyAddress ?addr . ",
    paste0("OPTIONAL { ", terms, " ?", .ppd_columns, " }", collapse = " "), " }"
  )
  what <- paste("the sales at", x)
  answer <- .get_json("https://landregistry.data.gov.uk/landregistry/query", what,
                      form = list(query = query, output = "json"))
  if (!all(.ppd_columns %in% unlist(answer$head$vars)) || is.null(answer$results$bindings)) {
    .changed(what, "The answer was not a table of sales.")
  }
  d <- lapply(stats::setNames(nm = .ppd_columns), function(v) {
    vapply(answer$results$bindings, function(sale) sale[[v]]$value %||% NA_character_, "")
  })
  # The answer has a web address for each code, such as ".../common/semi-detached".
  letter <- function(v) toupper(substr(sub("^.*/", "", v), 1, 1))
  d$transaction_id <- sprintf("{%s}", d$transaction_id)
  d$price <- as.numeric(d$price)
  d$date <- as.Date(d$date)
  d$property_type <- letter(d$property_type)
  d$new_build <- unname(c(true = "Y", false = "N")[d$new_build])
  d$tenure <- letter(d$tenure)
  d$category <- unname(c(S = "A", A = "B")[letter(d$category)])  # standard, additional
  d$record_status <- letter(d$record_status)
  d <- as.data.frame(d)
  # A sale with two values for one column comes twice.
  d <- d[order(d$date, d$transaction_id), ]
  d <- d[!duplicated(d$transaction_id), ]
  rownames(d) <- NULL
  d
}
