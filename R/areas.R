#' Areas in the UK House Price Index
#'
#' Every area that [ukh_hpi()] covers: the UK and its countries, English regions,
#' counties, Inner and Outer London, and councils.
#'
#' `"West Midlands"` is the metropolitan county. The English region is
#' `"West Midlands Region"`.
#'
#' The table comes with the package and needs no download. It was made from Land
#' Registry's own list (`data-raw/hpi_regions.R` in the GitHub repository).
#'
#' @param tier `"all"` (default), `"country"`, `"region"` (the nine English
#'   regions), `"county"` (counties, metropolitan counties, Inner and Outer London)
#'   or `"la"` (councils).
#'
#' @return A data frame with columns `slug` (Land Registry's short name), `name`,
#'   `gss_code` (the code that official statistics use) and `tier`.
#'
#' @export
#' @examples
#' head(ukh_regions())
#' ukh_regions("region")
ukh_regions <- function(tier = "all") {
  .one_of(tier, "tier", c("all", "country", "region", "county", "la"))
  out <- hpi_regions[c("slug", "name", "gss_code", "tier")]
  if (tier != "all") out <- out[out$tier == tier, ]
  rownames(out) <- NULL
  out
}

# Names are compared without case, punctuation and words such as "City of" and
# "Borough Council", so "Bristol", "Bristol, City of", "city-of-bristol" and
# "Bristol City Council" are the same place. "City of London", "London, City of" and
# "London City" keep the word: "London" is the region.
.area_key <- function(x) {
  k <- gsub("&", " and ", tolower(x), fixed = TRUE)
  k <- trimws(gsub("[^a-z0-9]+", " ", gsub("['\u2019]", "", k)))
  k <- sub("^(council of )?(the )?((london|royal) borough of |borough of |city of (?!london)|county of |county )?",
           "", k, perl = TRUE)
  out <- sub(paste0(" (corporation|authority|(city|county) of|city|",
                    "((metropolitan |royal |county )?(borough|district)|city|county|town)? ?council)$"), "", k)
  out[out %in% "london" & grepl("^london city", k)] <- "city of london"
  out
}

# The row of `hpi_regions` for an area given by its name, GSS code or short name.
# NA when there is none. A few codes that have been replaced are kept too.
.area_row <- function(x) {
  code <- toupper(trimws(x))
  # A few short names are old ones: Folkestone and Hythe is "shepway".
  row <- match(tolower(code), hpi_regions$slug)
  if (is.na(row)) row <- match(code, hpi_regions$gss_code)
  if (is.na(row)) row <- match(code, hpi_regions$old_code, incomparables = NA)
  if (is.na(row)) row <- match(.area_key(x), .area_key(hpi_regions$name))
  row
}

# Stop: `x` is not among `names`. Suggests names that are spelt like it or contain it.
.no_match <- function(x, arg, names, hint) {
  key <- .area_key(x)
  keys <- .area_key(names)
  far <- utils::adist(key, keys)[1, ] / pmax(nchar(key), nchar(keys))
  ok <- far <= 0.34 | (nzchar(key) & grepl(key, keys, fixed = TRUE))
  near <- utils::head(unique(names[ok][order(far[ok])]), 5)
  # Everyday names that are spelt nothing like the official one.
  usual <- c("uk" = "United Kingdom", "gb" = "Great Britain", "britain" = "Great Britain",
             "greater london" = "London", "hull" = "City of Kingston upon Hull")[key]
  if (usual %in% names) near <- unname(usual)
  cli_abort(c(
    "{.arg {arg}}: there is nothing called {.val {x}}.",
    "i" = if (length(near)) "Did you mean {.or {.val {near}}}?",
    "i" = hint
  ), call = NULL)
}

# --- Checks of arguments ------------------------------------------------------

.text <- function(x, arg, what, many = FALSE) {
  ok <- is.character(x) && length(x) > 0 && (many || length(x) == 1) &&
    !anyNA(x) && all(nzchar(trimws(x)))
  if (!ok) cli_abort("{.arg {arg}} must be {what}, as text.", call = NULL)
}

.one_of <- function(x, arg, choices) {
  if (!is.character(x) || length(x) != 1 || !x %in% choices) {
    cli_abort("{.arg {arg}} must be one of {.or {.val {choices}}}.", call = NULL)
  }
}

# The first day of a month given as a date, a month ("2024-03") or a year. `month` is
# the month that a year alone stands for.
.month <- function(x, arg, month) {
  if (is.null(x)) return(NULL)
  text <- if (length(x) == 1 && !is.logical(x)) substr(format(x), 1, 10) else ""
  if (grepl("^[0-9]{4}$", text)) text <- paste0(text, month)
  if (grepl("^[0-9]{4}-[0-9]{2}$", text)) text <- paste0(text, "-01")
  day <- if (grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", text)) as.Date(text, format = "%Y-%m-%d") else NA
  if (is.na(day)) {
    cli_abort("{.arg {arg}} must be a date ({.val 2024-03-31}), a month ({.val 2024-03}) or a year ({.val 2024}).",
              call = NULL)
  }
  as.Date(format(day, "%Y-%m-01"))
}
