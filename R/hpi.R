#' UK House Price Index
#'
#' Monthly average prices, the price index, price changes and the number of sales
#' for one area, from the UK House Price Index.
#'
#' # Where each series starts
#'
#' | Area | Prices from | Number of sales from |
#' |---|---|---|
#' | United Kingdom | April 1968 | January 2005 |
#' | England, Wales | April 1968 | January 1995 |
#' | Scotland | April 1968 | January 2004 |
#' | Northern Ireland | April 1968 | January 2005 |
#' | Great Britain | January 2004 | January 2004 |
#' | England and Wales together | January 1995 | January 1995 |
#' | English regions | April 1968, but April 1992 for the North East, South East and East of England, and January 1995 for the North West | January 1995 |
#' | Counties and councils, England and Wales | January 1995 | January 1995 |
#' | Councils, Scotland | January 2004 | January 2004 |
#' | Councils, Northern Ireland | January 2005 | January 2005 |
#'
#' Prices by type of property start with the number of sales; there are none for
#' councils in Northern Ireland. Prices by type of buyer (cash, mortgage, first-time
#' buyer, former owner-occupier) start in January 2012, or January 2011 for
#' first-time buyers in Scotland; there are none for the UK or Northern Ireland.
#'
#' # Reading the figures
#'
#' * Nothing is adjusted for the season or for inflation.
#' * Some prices are quarterly, and the same figure is repeated in each of the
#'   three months: Northern Ireland before 2002 and from 2005, the UK and Scotland
#'   before 2002, and England, Wales and the English regions before 1995.
#'   Northern Ireland's number of sales in a month is a third of the quarter's.
#' * Where prices are quarterly, `pct_change_monthly` is the change on the quarter before,
#'   repeated in the three months. So don't set it beside a country with monthly prices.
#' * Northern Ireland's series ends with the last quarter that is out. Land Registry's
#'   file goes on for a month or two with the same figures under later dates, which are
#'   left out here.
#' * `frequency` is Land Registry's own label. It also says "quarterly" for two
#'   series with a new figure every month: Scotland in 2002 and 2003, and England
#'   and Wales together from 1995 to 2001.
#' * Prices for areas smaller than a region are averages of three months.
#' * The latest two months have no number of sales, and no price for new or existing
#'   homes. Land Registry holds them back because many sales are not yet registered.
#'   Prices are revised for a year for the same reason.
#' * Numbers of sales are too low for much longer, and grow with each release. England
#'   had 45,479 sales for August 2025 when that figure first came out, and 69,968 a year
#'   later. The same two releases had 99,423 and 120,728 for March 2025. So do not
#'   compare `sales_volume` in recent months with a year earlier.
#'
#' @param region One area: a name (`"Westminster"`) or a GSS code (`"E09000033"`).
#'   [ukh_regions()] lists all 405.
#' @param from,to First and last month to return, as a date (`"2020-01-31"`),
#'   month (`"2020-01"`) or year (`2020`). A date stands for its month. Leave both
#'   out for the whole series.
#' @param refresh `TRUE` to download again. Otherwise a saved copy is used for a
#'   week, or for `getOption("ukhousing.cache_max_age")` days if you set that.
#'
#' @return A data frame with one row per month, in date order:
#'   \describe{
#'     \item{date}{First day of the month.}
#'     \item{region}{Land Registry's short name for the area.}
#'     \item{hpi}{House price index, January 2023 = 100.}
#'     \item{avg_price}{Average price, GBP. It is a geometric mean, adjusted for the
#'       mix of homes sold, so it is not the mean of the prices paid.}
#'     \item{pct_change_monthly, pct_change_annual}{Change in the price, per cent.}
#'     \item{sales_volume}{Number of sales.}
#'     \item{avg_price_detached, avg_price_semi, avg_price_terraced, avg_price_flat}{
#'       Average price by type of property, GBP.}
#'     \item{avg_price_cash, avg_price_mortgage, avg_price_new_build, avg_price_existing,
#'       avg_price_first_time_buyer, avg_price_former_owner}{Average price by type of
#'       buyer and by age of the property, GBP.}
#'     \item{frequency}{`"monthly"` or `"quarterly"`, as Land Registry labels it.}
#'   }
#'   A period with no data gives a warning and no rows.
#'
#' @source HM Land Registry, Registers of Scotland, Land and Property Services
#'   Northern Ireland and the Office for National Statistics, UK House Price Index.
#'   \url{https://www.gov.uk/government/publications/about-the-uk-house-price-index}
#'
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   london <- ukh_hpi("London", from = 2016)
#'   tail(london[c("date", "avg_price", "sales_volume")])
#' })
#' options(op)
#' }
ukh_hpi <- function(region, from = NULL, to = NULL, refresh = FALSE) {
  .text(region, "region", "the name or GSS code of one area")
  from <- .month(from, "from", "-01")
  to <- .month(to, "to", "-12")
  if (!is.null(from) && !is.null(to) && from > to) {
    cli_abort("{.arg from} is after {.arg to}.", call = NULL)
  }
  out <- .hpi_read(.hpi_slug(region, "region"), refresh)
  if (!is.null(from)) out <- out[out$date >= from, ]
  if (!is.null(to)) out <- out[out$date <= to, ]
  if (nrow(out) == 0) cli_warn("The UK House Price Index has nothing for {.val {region}} in this period.")
  rownames(out) <- NULL
  out
}

# Land Registry's short name for an area.
.hpi_slug <- function(region, arg) {
  row <- .area_row(region)
  if (!is.na(row)) return(hpi_regions$slug[row])
  # An old district, such as Mendip, has no index of its own.
  code <- ppd_districts$gss_code[match(.area_key(region), .area_key(ppd_districts$district))]
  now <- hpi_regions$name[match(code, hpi_regions$gss_code, incomparables = NA)]
  .no_match(region, arg, hpi_regions$name,
            if (is.na(now)) "{.fn ukh_regions} lists every area." else paste0("That district is now part of ", now, "."))
}

# The column of Land Registry's file for each measure.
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

# The whole series for one area. Without both dates the service sends only the latest
# 12 months, and without `lang` it sometimes sends Welsh column names.
.hpi_read <- function(slug, refresh) {
  what <- paste0("the UK House Price Index for \"", slug, "\"")
  address <- httr2::url_modify(
    "https://landregistry.data.gov.uk/app/ukhpi/download/new.csv",
    query = list(location = paste0("http://landregistry.data.gov.uk/id/region/", slug),
                 lang = "en", from = "1968-01-01", to = format(Sys.Date()))
  )
  path <- .fetch(paste0("hpi_all_", slug, ".csv"), address, what, starts = "^[^\n]*Period", refresh)
  raw <- utils::read.csv(path, check.names = FALSE, encoding = "UTF-8")

  gone <- setdiff(c("Period", "Reporting period", .hpi_columns), names(raw))
  if (length(gone)) .changed(what, paste("It no longer has the column", gone[1]))
  date <- as.Date(paste0(raw$Period, rep("-01", nrow(raw))), format = "%Y-%m-%d")
  numbers <- raw[.hpi_columns]
  # A column with no figures at all is read as logical.
  if (!nrow(raw) || anyNA(date) || !all(vapply(numbers, function(v) is.numeric(v) || is.logical(v), NA))) {
    .changed(what, "It has no months, or something other than numbers in a column of figures.")
  }
  out <- data.frame(date = date, region = slug,
                    stats::setNames(lapply(numbers, as.numeric), names(.hpi_columns)),
                    frequency = raw[["Reporting period"]])
  out <- out[order(out$date), ]
  # Until a quarter is out, the file repeats the one before it under the new months.
  quarter <- paste(format(out$date, "%Y"), quarters(out$date))
  newest <- quarter == quarter[nrow(out)]
  if (out$frequency[nrow(out)] == "quarterly" && sum(newest) < 3) out <- out[!newest, ]
  out
}

#' Compare house prices across areas
#'
#' One measure from [ukh_hpi()], with a column for each area.
#'
#' @param regions Names or GSS codes of areas, as in [ukh_hpi()].
#' @param measure The column of [ukh_hpi()] to return, `"avg_price"` by default.
#' @inheritParams ukh_hpi
#'
#' @return A data frame with `date` and a column for each area, named by Land
#'   Registry's short name. Months that one area has and another does not are `NA`.
#'
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   prices <- ukh_hpi_compare(c("London", "Manchester", "Sunderland"), from = 2015)
#'   head(prices)
#' })
#' options(op)
#' }
ukh_hpi_compare <- function(regions, measure = "avg_price", from = NULL, to = NULL, refresh = FALSE) {
  .text(regions, "regions", "names or GSS codes of areas", many = TRUE)
  .one_of(measure, "measure", names(.hpi_columns))
  slugs <- unique(vapply(regions, .hpi_slug, "", arg = "regions"))
  one <- function(slug) stats::setNames(ukh_hpi(slug, from, to, refresh)[c("date", measure)], c("date", slug))
  Reduce(function(x, y) merge(x, y, by = "date", all = TRUE), lapply(slugs, one))
}
