#' Private rents
#'
#' Average rents, the rent index and the change in rents each month since January
#' 2015, from the Office for National Statistics' Price Index of Private Rents. These
#' have been official statistics since 20 May 2026. Before that the ONS called them
#' official statistics in development, as the cover of its workbook still did in
#' December 2026.
#'
#' # Areas
#'
#' The UK, Great Britain, the four countries, the English regions, and local areas.
#' In England and Wales these are councils: all but the City of London and the Isles
#' of Scilly, which have no figures. In Scotland (18) and Northern Ireland (8) they
#' are rental market areas, which do not always match councils. The ONS gives
#' Northern Ireland's rental market areas no code, so `gss_code` is `NA` for them:
#' pick them by `region`.
#'
#' # Reading the figures
#'
#' * Rents cover both new and existing tenancies. Scotland's have been mainly for
#'   homes newly advertised, though the Scottish Government now collects more on
#'   existing tenancies.
#' * Nothing is seasonally adjusted.
#' * Northern Ireland's figures stop two months before the others. The UK figures
#'   for those two months rest on an estimate for Northern Ireland.
#' * Rents are rounded to the nearest pound, so take changes from `index` or the
#'   change columns.
#'
#' @param property The series to return: `"all"` (default), a number of bedrooms
#'   (`"one bed"`, `"two bed"`, `"three bed"`, `"four or more bed"`) or a type of
#'   property (`"detached"`, `"semidetached"`, `"terraced"`, `"flat maisonette"`).
#' @inheritParams ukh_hpi
#'
#' @return A data frame with a row for each area and month:
#'   \describe{
#'     \item{date}{First day of the month.}
#'     \item{gss_code, region}{Code and name of the area.}
#'     \item{parent_region}{Region or country it is in. `NA` for the UK, Great
#'       Britain, the countries and the English regions.}
#'     \item{index}{Rent index, January 2023 = 100.}
#'     \item{monthly_change_pct, annual_change_pct}{Change in the index, per cent.}
#'     \item{rental_price_gbp}{Average monthly rent, GBP.}
#'   }
#'   Figures that the ONS does not publish are `NA`.
#'
#' @source Office for National Statistics, Price Index of Private Rents, UK:
#'   monthly price statistics.
#'   \url{https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics}
#'
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   rents <- ukh_pipr()
#'   uk <- rents[rents$region == "United Kingdom", ]
#'   tail(uk[c("date", "rental_price_gbp", "annual_change_pct")])
#' })
#' options(op)
#' }
ukh_pipr <- function(property = "all", refresh = FALSE) {
  .one_of(property, "property", c("all", "one bed", "two bed", "three bed", "four or more bed", "detached",
                                  "semidetached", "terraced", "flat maisonette"))
  what <- "the ONS workbook of private rents"
  path <- .fetch("pipr.xlsx", .pipr_address(what), what, starts = "^PK", refresh)
  # Everything is read as text, because gaps are marked "[x]" or "[z]". The names of
  # the columns are on the row that starts with "Time period", below some notes.
  sheet <- tryCatch(
    suppressMessages(readxl::read_excel(path, "Table 1", col_names = FALSE, col_types = "text")),
    error = function(e) .changed(what, conditionMessage(e))
  )
  top <- match("Time period", sheet[[1]])
  raw <- as.data.frame(sheet[-seq_len(max(top, 0, na.rm = TRUE)), ])
  if (!is.na(top)) names(raw) <- unlist(sheet[top, ])

  columns <- c(gss_code = "Area code", region = "Area name", parent_region = "Region or country name",
               index = "Index", monthly_change_pct = "Monthly change", annual_change_pct = "Annual change",
               rental_price_gbp = "Rental price")
  figures <- names(columns)[4:7]
  if (property != "all") columns[figures] <- paste(columns[figures], property)
  gone <- setdiff(c("Time period", columns), names(raw))
  if (length(gone)) .changed(what, paste("It no longer has the column", gone[1]))

  raw <- raw[!is.na(raw[["Area code"]]), ]
  out <- lapply(raw[columns], function(v) ifelse(grepl("^\\[", v), NA_character_, v))
  names(out) <- names(columns)
  bad <- function(text, number) any(is.na(number) & !is.na(text))
  number <- suppressWarnings(lapply(out[figures], as.numeric))
  # Excel stores a date as the number of days since the end of 1899.
  date <- as.Date(suppressWarnings(as.numeric(raw[["Time period"]])), origin = "1899-12-30")
  if (!length(date) || anyNA(date) || any(mapply(bad, out[figures], number))) {
    .changed(what, "It has something other than dates and numbers in the columns for them.")
  }
  out[figures] <- number
  out <- data.frame(date = date, out)
  out <- out[order(out$region, out$date), ]
  rownames(out) <- NULL
  out
}

# The address of the latest workbook. The dataset's page lists every release, newest
# first, and each release lists its file.
.pipr_address <- function(what) {
  site <- "https://www.ons.gov.uk"
  page <- "/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics"
  first <- function(x) if (length(x)) x[[1]]
  release <- first(.get_json(paste0(site, page, "/data"), what)$datasets)$uri
  file <- if (is.character(release)) first(.get_json(paste0(site, release, "/data"), what)$downloads)$file
  if (!isTRUE(grepl("\\.xlsx$", file))) .changed(what, "The ONS page no longer lists it.")
  paste0(site, "/file?uri=", release, "/", file)
}
