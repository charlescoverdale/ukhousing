.ons_pipr_landing <- "https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics"

.pipr_measures <- c(
  "all", "one bed", "two bed", "three bed", "four or more bed",
  "detached", "semidetached", "terraced", "flat maisonette"
)

#' ONS Price Index of Private Rents
#'
#' Average private rents, the rent index and rent inflation each month since
#' January 2015, from the Office for National Statistics' Price Index of Private
#' Rents (PIPR).
#'
#' # Areas
#'
#' The UK, Great Britain, the four countries, the English regions, and local areas.
#' In England and Wales these are local authorities. In Scotland (18) and Northern
#' Ireland (8) they are rental market areas, which are groups of councils. The ONS
#' gives Northern Ireland's rental market areas no code, so `gss_code` is `NA` for
#' them: pick them by `region`.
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
#'   Figures the ONS does not publish are `NA`. Needs the \pkg{readxl} package.
#'
#' @source Office for National Statistics, Price Index of Private Rents, UK:
#'   monthly price statistics.
#'   \url{https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics}
#'
#' @family ons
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
  if (!is.character(property) || length(property) != 1L || !property %in% .pipr_measures) {
    cli_abort("{.arg property} must be one of {.val {(.pipr_measures)}}.", call = NULL)
  }
  if (!requireNamespace("readxl", quietly = TRUE)) {
    cli_abort("The {.pkg readxl} package is required to read the ONS rents workbook.", call = NULL)
  }
  cache_path <- file.path(ukh_cache_dir(), "pipr.xlsx")

  if (ukh_cache_stale(cache_path, refresh)) {
    cli_inform(c("i" = "Downloading the ONS Price Index of Private Rents."))
    ukh_download(.pipr_xlsx_url(), cache_path, what = "the ONS Price Index of Private Rents")
  }

  raw <- as.data.frame(readxl::read_excel(cache_path, sheet = "Table 1",
                                          skip = 2, col_types = "text",
                                          .name_repair = "minimal"))
  .pipr_tidy(raw, property)
}

# The dataset's page lists every release, newest first, and each release lists its
# file. Both are read through the ONS website's JSON view (/data after the path).
.pipr_xlsx_url <- function() {
  what <- "the list of ONS private rents releases"
  get_json <- function(url) ukh_json(ukh_perform(ukh_request(url), what), what)
  layout <- function() cli_abort(c(
    "Could not find the workbook on the ONS private rents page.",
    "i" = "The page may have changed. Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
  ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  releases <- get_json(paste0(.ons_pipr_landing, "/data"))$datasets
  release <- if (length(releases)) releases[[1]]$uri
  if (is.null(release)) layout()
  files <- get_json(paste0("https://www.ons.gov.uk", release, "/data"))$downloads
  file <- if (length(files)) files[[1]]$file
  if (is.null(file) || !grepl("\\.xlsx$", file)) layout()
  paste0("https://www.ons.gov.uk/file?uri=", release, "/", file)
}

.pipr_tidy <- function(raw, property = "all") {
  suffix <- if (property == "all") "" else paste0(" ", property)
  cols <- c(
    index              = paste0("Index", suffix),
    monthly_change_pct = paste0("Monthly change", suffix),
    annual_change_pct  = paste0("Annual change", suffix),
    rental_price_gbp   = paste0("Rental price", suffix)
  )
  needed <- c("Time period", "Area code", "Area name",
              "Region or country name", cols)
  missing <- setdiff(needed, names(raw))
  if (length(missing) > 0L) {
    cli_abort(c(
      "The ONS rents workbook has changed.",
      "x" = "Missing column{?s}: {.val {missing}}.",
      "i" = "Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
    ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  raw <- raw[!is.na(raw[["Area code"]]), , drop = FALSE]

  # Read as text so "[x]" and "[z]" markers can be dropped explicitly.
  # Dates are Excel serial numbers once read as text.
  num <- function(v) suppressWarnings(as.numeric(ifelse(grepl("^\\[", v), NA, v)))
  serial <- num(raw[["Time period"]])
  date <- as.Date(serial, origin = "1899-12-30")
  text <- function(v) ifelse(grepl("^\\[", v), NA_character_, v)

  out <- data.frame(
    date               = date,
    gss_code           = text(raw[["Area code"]]),
    region             = raw[["Area name"]],
    parent_region      = text(raw[["Region or country name"]]),
    index              = num(raw[[cols[["index"]]]]),
    monthly_change_pct = num(raw[[cols[["monthly_change_pct"]]]]),
    annual_change_pct  = num(raw[[cols[["annual_change_pct"]]]]),
    rental_price_gbp   = num(raw[[cols[["rental_price_gbp"]]]]),
    stringsAsFactors = FALSE
  )
  if (anyNA(out$date)) {
    cli_abort("Could not read the months in the ONS rents workbook.",
              class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  out <- out[order(out$region, out$date), , drop = FALSE]
  rownames(out) <- NULL
  out
}
