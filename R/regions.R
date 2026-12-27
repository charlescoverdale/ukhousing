#' Areas in the UK House Price Index
#'
#' Every area with a UK House Price Index: the UK and its countries, English
#' regions, counties, metropolitan counties, Inner and Outer London, and councils.
#' [ukh_hpi()] accepts any of the short name, the name and the GSS code.
#'
#' `"West Midlands"` is the metropolitan county. The English region is
#' `"West Midlands Region"`.
#'
#' The table comes from Land Registry's linked data and the full HPI file
#' (`data-raw/hpi_regions.R` in the GitHub repository).
#'
#' @param tier `"all"` (default), `"country"`, `"region"` (the nine English
#'   regions), `"county"` (counties, metropolitan counties, Inner and Outer London)
#'   or `"la"` (councils).
#'
#' @return A data frame with columns `slug` (Land Registry's short name), `name`,
#'   `gss_code` and `tier`.
#'
#' @family helpers
#' @export
#' @examples
#' # All regions
#' head(ukh_regions())
#'
#' # Just the nine English regions
#' ukh_regions(tier = "region")
#'
#' # Country-level series
#' ukh_regions(tier = "country")
ukh_regions <- function(tier = c("all", "country", "region", "county", "la")) {
  tier <- match.arg(tier)
  out <- hpi_regions
  if (tier != "all") {
    out <- out[out$tier == tier, , drop = FALSE]
    rownames(out) <- NULL
  }
  out
}
