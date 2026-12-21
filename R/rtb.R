# Right to Buy sales and replacements (England), from MHCLG open data.

.rtb_repl_title <- "^Right to Buy replacements open data$"
.rtb_sales_title <- "^Right to Buy sales open data$"

.rtb_types <- c(
  "Starts" = "start",
  "Acquisitions" = "acquisition",
  "Unknown Starts or Acquisitions" = "start or acquisition",
  "Completions" = "completion"
)

#' Right to Buy replacements in England
#'
#' Homes started, bought and completed in England with money from Right to
#' Buy sales of council homes, by local authority, financial year and
#' provider, from the MHCLG Right to Buy replacements open data (2012-13
#' onwards). Since Right to Buy was reinvigorated in April 2012, councils
#' keep part of the receipt from each sale to fund a replacement home and
#' pass the rest to the government, which funds replacements through Homes
#' England and the Greater London Authority (GLA).
#'
#' MHCLG counts a home as replaced when it is started on site or acquired.
#' Completions are a separate count of the same new-build homes once
#' finished, so do not add them to starts. Starts and acquisitions are
#' reported separately from 2017-18; earlier rows are
#' `"start or acquisition"`. Homes England did not separately identify
#' starts funded from receipts in 2023-24, so that year is an undercount,
#' and council completions come from a different return from 2021-22.
#'
#' Local authorities are on current boundaries, as in
#' [ukh_affordable_supply()]; homes funded by Homes England or the GLA are
#' counted in the local authority where they are.
#'
#' @inheritParams ukh_affordable_supply
#' @param provider Optional: `"LA"` (local authority) or `"HE/GLA"` (Homes
#'   England or the GLA).
#'
#' @return A data frame with columns `year` (financial year, `"2025-26"`),
#'   `gss_code`, `la_name`, `region_code`, `region_name`, `provider`
#'   (`"LA"` or `"HE/GLA"`), `type` (`"start"`, `"acquisition"`,
#'   `"start or acquisition"` or `"completion"`) and `units`.
#'
#' @source Ministry of Housing, Communities and Local Government, Right to
#'   Buy replacements open data, from the Pooling of Housing Capital
#'   Receipts return, Homes England and the GLA. Official statistics.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales}
#'
#' @seealso [ukh_rtb_ratio()] to set replacements against sales.
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   repl <- ukh_rtb_replacements(from = "2017-18")
#'   xtabs(units ~ year + type, repl)
#' })
#' options(op)
#' }
ukh_rtb_replacements <- function(area = NULL, from = NULL, to = NULL,
                                 provider = NULL, refresh = FALSE) {
  d <- .govuk_cached("rtb_replacements", .shs_page, .rtb_repl_title,
                     .rtb_repl_tidy, refresh = refresh)
  d <- d[.fy_filter(d$year, from, to), , drop = FALSE]
  if (!is.null(provider)) {
    provider <- toupper(provider)
    bad <- setdiff(provider, c("LA", "HE/GLA"))
    if (length(bad)) {
      cli_abort("{.arg provider} must be {.val LA} or {.val HE/GLA}, not {.val {bad}}.", call = NULL)
    }
    d <- d[d$provider %in% provider, , drop = FALSE]
  }
  if (!is.null(area)) {
    codes <- .match_area(area, c(d$gss_code, d$region_code), c(d$la_name, d$region_name))
    d <- d[d$gss_code %in% codes | d$region_code %in% codes, , drop = FALSE]
  }
  rownames(d) <- NULL
  d
}

#' Right to Buy sales against replacements in England
#'
#' Council homes sold under Right to Buy and the replacement homes funded
#' from the receipts, by financial year, for local authorities, regions or
#' England (2012-13 onwards), from the MHCLG Right to Buy sales and
#' replacements open data.
#'
#' Sales are "eligible sales": council sales whose receipts fall under the
#' pooling rules. Nearly all are Right to Buy sales; a few are shared
#' ownership and other discounted sales to tenants. Right to Buy sales of
#' homes built after July 2008 are left out. They are published about six
#' months before the full count of Right to Buy sales in
#' [ukh_social_sales()], which is MHCLG's definitive source, so the latest
#' year appears here first.
#'
#' Replacements are starts and acquisitions funded by the receipts, by
#' councils, Homes England and the GLA (see [ukh_rtb_replacements()]).
#' `replacements_per_sale` compares the two in the same year, but councils
#' have three years (five since April 2021) to spend a receipt, so compare
#' totals over several years rather than a single year. It is not the
#' former one-for-one replacement target, which was measured against sales
#' above a 2012 forecast and which MHCLG stopped reporting in 2025.
#'
#' @inheritParams ukh_social_net
#'
#' @return A data frame with columns `year`, the area columns for `by`
#'   (`gss_code` and `la_name`, or `region_code` and `region_name`),
#'   `eligible_sales` (local authorities report some sales as fractions),
#'   `replacements` (starts and acquisitions), `completions` and
#'   `replacements_per_sale` (`replacements / eligible_sales`, `NA` with no
#'   sales). Local authority and region results include a row for every
#'   area and year, with zeros where nothing was recorded.
#'
#' @source Ministry of Housing, Communities and Local Government, Right to
#'   Buy sales open data and Right to Buy replacements open data. Official
#'   statistics.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   ukh_rtb_ratio(by = "england")
#'
#'   # Totals since 2012-13 for one council
#'   man <- ukh_rtb_ratio("Manchester")
#'   colSums(man[c("eligible_sales", "replacements", "completions")])
#' })
#' options(op)
#' }
ukh_rtb_ratio <- function(area = NULL, from = NULL, to = NULL,
                          by = c("la", "region", "england"), refresh = FALSE) {
  by <- match.arg(by)
  if (!is.null(area) && by == "england") {
    cli_abort("Leave {.arg area} empty when {.code by = \"england\"}.", call = NULL)
  }
  repl <- .govuk_cached("rtb_replacements", .shs_page, .rtb_repl_title,
                        .rtb_repl_tidy, refresh = refresh)
  sales <- .govuk_cached("rtb_sales", .shs_page, .rtb_sales_title,
                         .rtb_sales_tidy, refresh = refresh)
  repl <- repl[.fy_filter(repl$year, from, to), , drop = FALSE]
  sales <- sales[.fy_filter(sales$year, from, to), , drop = FALSE]
  # Years are fixed before the area filter, so a council with sales but no
  # replacements gets zeros rather than an error.
  years <- sort(intersect(unique(repl$year), unique(sales$year)))
  if (!length(years)) {
    cli_abort("The Right to Buy sales and replacements data have no year in common for this selection.", call = NULL)
  }
  if (!is.null(area)) {
    codes <- .match_area(area,
                         c(repl$gss_code, repl$region_code, sales$gss_code, sales$region_code),
                         c(repl$la_name, repl$region_name, sales$la_name, sales$region_name))
    repl <- repl[repl$gss_code %in% codes | repl$region_code %in% codes, , drop = FALSE]
    sales <- sales[sales$gss_code %in% codes | sales$region_code %in% codes, , drop = FALSE]
  }

  out <- .panel_sum(list(
    eligible_sales = sales,
    replacements = repl[repl$type %in% .rtb_types[1:3], , drop = FALSE],
    completions = repl[repl$type == "completion", , drop = FALSE]
  ), years, .by_cols(by))
  out$replacements_per_sale <- ifelse(out$eligible_sales > 0,
                                      out$replacements / out$eligible_sales,
                                      NA_real_)
  out
}

# --- tidying --------------------------------------------------------------

.rtb_area_frame <- function(d) {
  la <- .lad_cols(d)
  data.frame(
    year = d$Year,
    gss_code = la$gss_code,
    la_name = la$la_name,
    region_code = .vintage_col(d, "RGN", "CD"),
    region_name = .vintage_col(d, "RGN", "NM"),
    stringsAsFactors = FALSE
  )
}

.rtb_repl_tidy <- function(csv) {
  d <- .read_mhclg_csv(csv, c("Year", "Provider", "Replacement_Type_2", "Units"))
  type <- unname(.rtb_types[d$Replacement_Type_2])
  new <- unique(d$Replacement_Type_2[is.na(type) & !is.na(d$Replacement_Type_2)])
  if (length(new)) {
    cli_warn("MHCLG's Right to Buy replacements file has a new replacement type {.val {new}}; it is kept but not counted as a replacement or a completion.")
    type[is.na(type)] <- tolower(d$Replacement_Type_2[is.na(type)])
  }
  out <- .rtb_area_frame(d)
  out$provider <- d$Provider
  out$type <- type
  out$units <- suppressWarnings(as.numeric(d$Units))
  out <- out[!is.na(out$units), , drop = FALSE]
  out <- .collapse_units(out)
  out[order(out$year, out$gss_code, out$provider, out$type), , drop = FALSE]
}

.rtb_sales_tidy <- function(csv) {
  d <- .read_mhclg_csv(csv, c("Year", "Eligible_Sale_Type_2", "Units"))
  out <- .rtb_area_frame(d)
  out$type <- d$Eligible_Sale_Type_2
  out$units <- suppressWarnings(as.numeric(d$Units))
  out <- out[!is.na(out$units), , drop = FALSE]
  out <- .collapse_units(out)
  out[order(out$year, out$gss_code, out$type), , drop = FALSE]
}
