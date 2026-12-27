#' UK House Price Index
#'
#' Monthly house prices, the price index, price changes and sales volumes for
#' the UK, its countries and regions, and local authorities, from the UK House
#' Price Index on HM Land Registry's linked data service.
#'
#' # Where each series starts
#'
#' | Area | Prices from | Sales volumes from |
#' |---|---|---|
#' | United Kingdom | April 1968 | January 2005 |
#' | England, Wales | April 1968 | January 1995 |
#' | Scotland | April 1968 | January 2004 |
#' | Northern Ireland | April 1968 | January 2005 |
#' | English regions | April 1968, but April 1992 for the North East, South East and East of England, and January 1995 for the North West | January 1995 |
#' | Counties and local authorities, England and Wales | January 1995 | January 1995 |
#' | Local authorities, Scotland | January 2004 | January 2004 |
#' | Local authorities, Northern Ireland | January 2005 | January 2005 |
#'
#' Prices by type of property start with the sales volumes; there are none for
#' local authorities in Northern Ireland. Prices by type of buyer (cash,
#' mortgage, first-time buyer, former owner-occupier) start in January 2012, or
#' January 2011 for first-time buyers in Scotland; there are none for the UK or
#' Northern Ireland.
#'
#' # Reading the figures
#'
#' * Some prices are quarterly, and the same figure is repeated in each of the
#'   three months: Northern Ireland, the UK before 2002, England, Wales and the
#'   English regions before 1995, and Scotland before 2004. `frequency` says
#'   which. Northern Ireland's sales volume in a month is a third of the quarter's.
#' * Prices for areas smaller than a region are averages of three months.
#' * The latest two months have no sales volume or new-build price. Land Registry
#'   holds them back because many sales are not yet registered. The latest prices
#'   are revised for the same reason.
#'
#' @param region The area: a name (`"Westminster"`), a GSS code (`"E09000033"`)
#'   or Land Registry's own short name (`"city-of-westminster"`).
#'   [ukh_regions()] lists all 405.
#' @param from,to First and last month to return, as a date (`"2020-01-31"`),
#'   month (`"2020-01"`) or year (`2020`). The month that contains the date is
#'   included. With neither, the whole series is returned.
#' @param refresh `TRUE` to download again. Otherwise a saved copy is used for up
#'   to `getOption("ukhousing.cache_max_age", 7)` days.
#'
#' @return A data frame with one row per month, in date order:
#'   \describe{
#'     \item{date}{First day of the month.}
#'     \item{region}{Land Registry's short name for the area.}
#'     \item{hpi}{House price index, January 2023 = 100.}
#'     \item{avg_price}{Average price, GBP. This is a mix-adjusted figure, not the
#'       mean of the prices paid.}
#'     \item{pct_change_monthly, pct_change_annual}{Change in the price, per cent.}
#'     \item{sales_volume}{Number of sales.}
#'     \item{avg_price_detached, avg_price_semi, avg_price_terraced, avg_price_flat}{
#'       Average price by type of property, GBP.}
#'     \item{avg_price_cash, avg_price_mortgage, avg_price_new_build, avg_price_existing,
#'       avg_price_first_time_buyer, avg_price_former_owner}{Average price by type of
#'       buyer and by age of the property, GBP.}
#'     \item{frequency}{`"monthly"` or `"quarterly"`.}
#'   }
#'
#' @source HM Land Registry, Registers of Scotland, Land and Property Services
#'   Northern Ireland and the Office for National Statistics, UK House Price Index.
#'   \url{https://www.gov.uk/government/publications/about-the-uk-house-price-index}
#'
#' @family house price index
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # The UK since 1968
#'   uk <- ukh_hpi("united-kingdom")
#'   range(uk$date)
#'
#'   # London since 2016
#'   london <- ukh_hpi("London", from = 2016)
#'   tail(london[c("date", "avg_price", "sales_volume")])
#' })
#' options(op)
#' }
ukh_hpi <- function(region, from = NULL, to = NULL, refresh = FALSE) {
  slug <- ukh_region_slug(region)
  dr <- ukh_date_range(from, to)
  out <- .hpi_tidy(.hpi_read(slug, region, refresh), slug)

  if (!is.null(dr$from)) {
    out <- out[out$date >= as.Date(format(dr$from, "%Y-%m-01")), , drop = FALSE]
  }
  if (!is.null(dr$to)) out <- out[out$date <= dr$to, , drop = FALSE]
  if (nrow(out) == 0L) {
    cli_warn("The UK House Price Index has nothing for {.val {slug}} in this period.")
  }
  rownames(out) <- NULL
  out
}

# The whole series for one area. Without both dates the service sends the latest
# 12 months (no dates) or nothing (`to` alone), so both are always sent and the
# period asked for is cut out afterwards. That also means one file per area.
.hpi_read <- function(slug, region, refresh = FALSE) {
  path <- file.path(ukh_cache_dir(), paste0("hpi_all_", slug, ".csv"))
  if (ukh_cache_stale(path, refresh)) {
    cli_inform(c("i" = "Downloading the UK House Price Index for {.val {slug}}."))
    withCallingHandlers(
      ukh_download(.hpi_csv_url(slug), path,
                   what = paste0("the UK House Price Index for \"", slug, "\"")),
      ukhousing_http = function(e) {
        # Land Registry answers an area it does not know with HTTP 400.
        if (identical(e$status, 400L) && !slug %in% hpi_regions$slug) .unknown_region(region)
      }
    )
  }
  utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE, encoding = "UTF-8")
}

.unknown_region <- function(region) {
  near <- .region_suggest(region)
  now <- .replaced_by(region)
  cli_abort(c(
    "The UK House Price Index has no area called {.val {region}}.",
    "i" = if (!is.null(now)) "That district is now part of {now}." else
      if (length(near)) "Did you mean {.val {near}}?",
    "i" = "{.fn ukh_regions} lists every area."
  ), class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
}

#' Compare the UK House Price Index across areas
#'
#' One measure from [ukh_hpi()], with a column for each area.
#'
#' @param regions Areas, as in [ukh_hpi()].
#' @param measure The column of [ukh_hpi()] to return, `"avg_price"` by default.
#' @inheritParams ukh_hpi
#'
#' @return A data frame with `date` and a column for each area, named by Land
#'   Registry's short name. Months one area has and another does not are `NA`.
#'
#' @family house price index
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   prices <- ukh_hpi_compare(
#'     c("London", "Manchester", "Newcastle upon Tyne"),
#'     from = 2015
#'   )
#'   head(prices)
#' })
#' options(op)
#' }
ukh_hpi_compare <- function(regions, measure = "avg_price",
                           from = NULL, to = NULL, refresh = FALSE) {
  if (!is.character(regions) || length(regions) < 1L || anyNA(regions)) {
    cli_abort("{.arg regions} must be a character vector of areas.", call = NULL)
  }
  if (!is.character(measure) || length(measure) != 1L || !measure %in% .hpi_measures) {
    cli_abort("{.arg measure} must be one of {.val {(.hpi_measures)}}.", call = NULL)
  }
  slugs <- vapply(regions, ukh_region_slug, character(1L), USE.NAMES = FALSE)
  out <- NULL
  for (i in which(!duplicated(slugs))) {
    df <- ukh_hpi(regions[i], from = from, to = to, refresh = refresh)
    one <- stats::setNames(df[c("date", measure)], c("date", slugs[i]))
    out <- if (is.null(out)) one else merge(out, one, by = "date", all = TRUE)
  }
  out <- out[order(out$date), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Number of homes sold each month
#'
#' The `sales_volume` column of [ukh_hpi()]. Volumes start in 1995 in England and
#' Wales, 2004 in Scotland and 2005 in Northern Ireland and the UK. The latest two
#' months are `NA`, because many of their sales are not yet registered.
#'
#' @inheritParams ukh_hpi
#'
#' @return A data frame with `date`, `region` and `sales_volume`.
#'
#' @family house price index
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   tx <- ukh_transactions("England", from = 2020)
#'   head(tx)
#' })
#' options(op)
#' }
ukh_transactions <- function(region, from = NULL, to = NULL, refresh = FALSE) {
  ukh_hpi(region, from = from, to = to, refresh = refresh)[c("date", "region", "sales_volume")]
}

.hpi_csv_url <- function(slug, from = "1968-01-01", to = format(Sys.Date())) {
  # Pin the language. Without `lang`, the download sometimes comes back with
  # Welsh column headers after someone else has asked for the Welsh page.
  params <- list(location = paste0("http://landregistry.data.gov.uk/id/region/", slug),
                 lang = "en", from = from, to = to)
  q <- vapply(params, utils::URLencode, character(1L), reserved = TRUE)
  paste0("https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?",
         paste(names(params), q, sep = "=", collapse = "&"))
}

# Column of the download for each measure.
.hpi_columns <- c(
  hpi = "House price index All property types",
  avg_price = "Average price All property types",
  pct_change_monthly = "Percentage change (monthly) All property types",
  pct_change_annual = "Percentage change (yearly) All property types",
  sales_volume = "Sales volume All property types",
  avg_price_detached = "Average price Detached houses",
  avg_price_semi = "Average price Semi-detached houses",
  avg_price_terraced = "Average price Terraced houses",
  avg_price_flat = "Average price Flats and maisonettes",
  avg_price_cash = "Average price Cash purchases",
  avg_price_mortgage = "Average price Mortgage purchases",
  avg_price_new_build = "Average price New build",
  avg_price_existing = "Average price Existing properties",
  avg_price_first_time_buyer = "Average price First-time buyers",
  avg_price_former_owner = "Average price Former owner-occupiers"
)
.hpi_measures <- names(.hpi_columns)

.hpi_tidy <- function(raw, slug) {
  names(raw) <- .hpi_english_names(names(raw))
  gone <- setdiff(c("Period", "Reporting period", .hpi_columns), names(raw))
  if (length(gone)) {
    cli_abort(c(
      "The UK House Price Index download has changed.",
      "x" = "Missing column{?s}: {.val {gone}}.",
      "i" = "Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
    ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  num <- function(v) if (is.character(v)) suppressWarnings(as.numeric(v)) else as.numeric(v)
  out <- data.frame(date = .hpi_date(raw[["Period"]]), region = rep(slug, nrow(raw)),
                    stringsAsFactors = FALSE)
  for (m in .hpi_measures) out[[m]] <- num(raw[[.hpi_columns[[m]]]])
  out$frequency <- as.character(raw[["Reporting period"]])
  out <- out[order(out$date), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# "2020-01" as the first of the month.
.hpi_date <- function(x) {
  x <- as.character(x)
  ok <- grepl("^[0-9]{4}-(0[1-9]|1[0-2])$", x)
  if (!all(ok)) {
    cli_abort("Could not read the month {.val {x[!ok][1L]}} in the UK House Price Index download.",
              class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  as.Date(paste0(x, rep("-01", length(x))), format = "%Y-%m-%d")
}

# Land Registry has at times served the English address with Welsh headers.
# Translate them, so that such a file still reads.
.hpi_english_names <- function(n) {
  cy <- c(
    "Newid canrannol \\(blynyddol\\)" = "Percentage change (yearly)",
    "Newid canrannol \\(misol\\)" = "Percentage change (monthly)",
    "Pris cyfartalog" = "Average price",
    "Mynegai prisiau tai" = "House price index",
    "Nifer y gwerthiannau" = "Sales volume",
    "Pob math o eiddo" = "All property types",
    "Tai ar wah\u00e2n" = "Detached houses",
    "Tai p\u00e2r" = "Semi-detached houses",
    "Tai teras" = "Terraced houses",
    "Fflatiau a fflatiau deulawr" = "Flats and maisonettes",
    "Prynwyr am y tro cyntaf" = "First-time buyers",
    "Cyn berchen-feddianwyr" = "Former owner-occupiers",
    "Pryniannau arian parod" = "Cash purchases",
    "Pryniannau morgais" = "Mortgage purchases",
    "Adeilad newydd" = "New build",
    "Eiddo presennol" = "Existing properties"
  )
  for (i in seq_along(cy)) {
    n <- gsub(names(cy)[i], cy[[i]], n, ignore.case = TRUE)
  }
  n
}
