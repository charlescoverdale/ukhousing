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
#' Homes started, bought and completed with money from Right to Buy sales, by
#' council, financial year and who provided them, since 2012-13, from MHCLG's Right
#' to Buy replacements open data.
#'
#' Since April 2012 councils have been able to keep receipts from Right to Buy sales
#' to pay for replacement homes. Receipts they do not spend in time, or choose to
#' return, go to Homes England and the Greater London Authority (GLA), which pay
#' for replacements with them.
#'
#' * MHCLG counts a home as a replacement when it is started or bought. Completions
#'   count the same new homes again once they are finished, so do not add them to
#'   starts.
#' * Starts and acquisitions are separate from 2017-18. Before that they are
#'   `"start or acquisition"`.
#' * Homes England has not recorded separately which starts were paid for from
#'   receipts since 2023-24, so the figures from then on may be too low.
#' * Councils' completions come from a different return from 2021-22.
#' * Use these figures, not the `"Right to Buy recycled receipts"` funding stream in
#'   [ukh_affordable_supply()]. The two differ, and MHCLG prefers these.
#' * Councils are on present boundaries. Homes paid for by Homes England or the GLA
#'   are under the council where they stand.
#'
#' @inheritParams ukh_affordable_supply
#' @param provider `"LA"` for councils, or `"HE/GLA"` for Homes England and the GLA.
#'
#' @return A data frame with `year` (financial year), `gss_code`, `la_name`,
#'   `region_code`, `region_name`, `provider`, `type` (`"start"`, `"acquisition"`,
#'   `"start or acquisition"` or `"completion"`) and `units`.
#'
#' @source Ministry of Housing, Communities and Local Government, Right to Buy
#'   replacements open data.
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
#'   tapply(repl$units, repl[c("year", "type")], sum)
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
  d <- .area_filter(d, area)
  rownames(d) <- NULL
  d
}

#' Right to Buy sales against replacements in England
#'
#' Council homes sold under Right to Buy and the replacements paid for from the
#' receipts, by financial year since 2012-13, for councils, regions or England.
#'
#' `replacements_per_sale` sets the two against each other in the same year, but
#' councils may take years to spend a receipt: three at first, five since April 2021,
#' and ten for receipts from 2027-28
#' ([MHCLG guidance](https://www.gov.uk/government/publications/retained-right-to-buy-receipts-and-their-use-for-replacement-supply-guidance)).
#' So compare totals over several years, not one.
#'
#' * Sales are "eligible sales", those whose receipts come under MHCLG's rules. A
#'   few are shared ownership or other discounted sales to tenants. Right to Buy
#'   sales of homes built after July 2008 are left out. The full count is in
#'   [ukh_social_sales()], which is published about six months later.
#' * Replacements are starts and acquisitions, by councils, Homes England and the
#'   GLA. See [ukh_rtb_replacements()] for what they cover.
#' * This is not the government's former target of one replacement for each
#'   additional sale, which was measured against a 2012 forecast. MHCLG stopped
#'   reporting that in 2025.
#'
#' @inheritParams ukh_social_net
#'
#' @return A data frame with a row for every area and year, zero where nothing was
#'   recorded: `year`; the area columns (`gss_code` and `la_name`, or `region_code`
#'   and `region_name`); `eligible_sales` (some councils report fractions of a
#'   sale); `replacements`; `completions`; and `replacements_per_sale`, `NA` in a
#'   year with no sales.
#'
#' @source Ministry of Housing, Communities and Local Government, Right to Buy sales
#'   open data and Right to Buy replacements open data.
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
  .no_area_for_england(area, by)
  repl <- .govuk_cached("rtb_replacements", .shs_page, .rtb_repl_title,
                        .rtb_repl_tidy, refresh = refresh)
  sales <- .govuk_cached("rtb_sales", .shs_page, .rtb_sales_title,
                         .rtb_sales_tidy, refresh = refresh)
  years <- sort(intersect(unique(repl$year), unique(sales$year)))
  start <- years[1L]
  years <- years[.fy_filter(years, from, to)]
  if (!length(years)) {
    cli_abort("There are no Right to Buy replacements for this period. The series starts in {start}.", call = NULL)
  }
  repl <- repl[repl$year %in% years, , drop = FALSE]
  sales <- sales[sales$year %in% years, , drop = FALSE]

  out <- .panel_sum(list(
    eligible_sales = sales,
    replacements = repl[repl$type %in% .rtb_types[1:3], , drop = FALSE],
    completions = repl[repl$type == "completion", , drop = FALSE]
  ), years, .panel_areas(area, rbind(repl[.area_cols], sales[.area_cols]), by))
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
