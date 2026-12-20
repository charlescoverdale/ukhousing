#' List UK HPI regions
#'
#' Returns every area the UK House Price Index publishes: the UK and its
#' countries, the English regions, counties, metropolitan counties, Inner
#' and Outer London, and local authorities, with the slug Land Registry
#' uses, the area name and the GSS code. Any of the three can be passed to
#' [ukh_hpi()].
#'
#' The table was built from the Land Registry linked data service and the
#' UK HPI full file by `data-raw/hpi_regions.R` in the GitHub repository.
#' Note that `"west-midlands"` is the metropolitan county; the English
#' region is `"west-midlands-region"`.
#'
#' @param tier Character. Filter by tier: `"all"` (default), `"country"`,
#'   `"region"` (the nine English regions), `"county"` (shire and
#'   metropolitan counties, Inner and Outer London), or `"la"` (local
#'   authorities).
#'
#' @return A data frame with columns `slug`, `name`, `gss_code`, and
#'   `tier`.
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
