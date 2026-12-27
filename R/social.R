# Social and affordable housing (England), from MHCLG open data.

.ahs_page <- "/government/statistical-data-sets/live-tables-on-affordable-housing-supply"
.ahs_title <- "^Affordable housing supply open data$"
.shs_page <- "/government/statistical-data-sets/live-tables-on-social-housing-sales"
.shs_title <- "^Social housing sales open data$"

.low_cost_rent <- c("Social Rent", "London Affordable Rent", "Affordable Rent")

#' Affordable housing supply in England
#'
#' Additional affordable homes by council, financial year, tenure, provider and
#' funding programme, from MHCLG's affordable housing supply open data.
#' Completions start in 1991-92 and starts on site in 2015-16.
#'
#' # Reading the figures
#'
#' * Councils are on present boundaries. Homes completed in Carlisle or Mendip are
#'   under Cumberland and Somerset.
#' * 6,340 completions since 1991-92 have no council (`gss_code` is `NA`). Two
#'   thirds of them have a region.
#' * New tenures came in over time: Intermediate Rent from 2003-04, Affordable Rent
#'   from 2011-12, London Affordable Rent from 2017-18 and First Homes from 2021-22.
#'   Shared ownership homes are labelled as such from 2012-13, but not all of them
#'   until 2016-17. The rest are in Affordable Home Ownership.
#' * Some London Affordable Rent homes have been counted as Social Rent since
#'   2020-21.
#' * Starts in 2015-16 cover only homes reported through Homes England and the
#'   Greater London Authority. Councils have reported others since 2016-17, but do
#'   not have to.
#'
#' @param area Councils or English regions, as names (`"Manchester"`, `"London"`)
#'   or GSS codes. The code of an abolished district finds the council that replaced
#'   it.
#' @param from,to First and last financial year, as `"2015-16"` or `2015`.
#' @param stage `"completions"` (default) or `"starts"`.
#' @param tenure Tenures to keep, such as `"Social Rent"` or `"Shared Ownership"`,
#'   in upper or lower case.
#' @param refresh `TRUE` to look for a new release now rather than when the saved
#'   copy is `getOption("ukhousing.cache_max_age", 7)` days old.
#'
#' @return A data frame with a row for each combination of:
#'   \describe{
#'     \item{year}{Financial year, `"2024-25"`.}
#'     \item{gss_code, la_name, region_code, region_name}{Present council and
#'       region.}
#'     \item{tenure}{Such as `"Social Rent"`.}
#'     \item{stage}{`"completion"` or `"start"`.}
#'     \item{build}{`"new build"`, `"acquisition"`, or `NA` if not known.}
#'     \item{provider}{`"LA"` council, `"PRP"` private registered provider (mostly
#'       housing associations), `"NRP"` other provider, or `NA`.}
#'     \item{s106}{`TRUE` for homes built under a section 106 planning agreement.}
#'     \item{funding_stream}{Programme that paid for them, such as `"AHP 21-26"`,
#'       the Affordable Homes Programme 2021-26, or `"SAHP 26-36"`, the Social and
#'       Affordable Homes Programme 2026-36.}
#'     \item{rural_urban}{`"rural"` or `"urban"`.}
#'     \item{units}{Homes.}
#'   }
#'
#' @source Ministry of Housing, Communities and Local Government, Affordable housing
#'   supply open data.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply}
#'
#' @seealso [ukh_social_sales()] for homes leaving the social stock, and
#'   [ukh_social_net()] for the net change.
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   ahs <- ukh_affordable_supply(from = "2020-21", tenure = "Social Rent")
#'   aggregate(units ~ year, ahs, sum)
#'
#'   # Starts under the Social and Affordable Homes Programme 2026-36
#'   sahp <- ukh_affordable_supply(stage = "starts")
#'   sahp <- sahp[grepl("SAHP", sahp$funding_stream), ]
#'   aggregate(units ~ year + tenure, sahp, sum)
#' })
#' options(op)
#' }
ukh_affordable_supply <- function(area = NULL, from = NULL, to = NULL,
                                  stage = c("completions", "starts"),
                                  tenure = NULL, refresh = FALSE) {
  stage <- match.arg(stage)
  d <- .govuk_cached("social_affordable_supply", .ahs_page, .ahs_title,
                     .ahs_tidy, refresh = refresh)
  if (!is.null(tenure)) {
    d <- d[tolower(d$tenure) %in% .match_values(tenure, d$tenure, "tenure"), , drop = FALSE]
  }
  d <- d[d$stage == sub("s$", "", stage), , drop = FALSE]
  d <- d[.fy_filter(d$year, from, to), , drop = FALSE]
  d <- .area_filter(d, area)
  rownames(d) <- NULL
  d
}

#' Social housing sales and demolitions in England
#'
#' Homes sold or demolished by councils and housing associations, by council,
#' financial year and kind of sale, from MHCLG's social housing sales and
#' demolitions open data.
#'
#' # What is recorded from when
#'
#' | | Council homes | Housing association homes |
#' |---|---|---|
#' | Sales to sitting tenants | 1980-81 | 1996-97 |
#' | Other sales | 1990-91 | 2001-02 |
#' | Demolitions | 1997-98 | 1997-98 |
#' | Shared ownership bought in full ("LCHO sales") | 2018-19 | 2001-02 |
#'
#' * **Housing association figures by council start in 2011-12.** Before that they
#'   are recorded for England only, and `gss_code` is `NA`: 16,161 homes in 2002-03,
#'   for example, against 75,549 with a council. Adding up councils misses them.
#' * `scheme` splits sales to sitting tenants by housing associations (Preserved
#'   Right to Buy, Right to Acquire, Voluntary Right to Buy) only from 2022-23.
#'   Earlier ones are `"Unspecified sales to sitting tenants"`.
#' * Councils are on present boundaries, as in [ukh_affordable_supply()].
#'
#' @inheritParams ukh_affordable_supply
#' @param provider Who owned the home: `"LA"` for councils or `"PRP"` for private
#'   registered providers, mostly housing associations.
#'
#' @return A data frame with a row for each combination of:
#'   \describe{
#'     \item{year}{Financial year.}
#'     \item{gss_code, la_name, region_code, region_name}{Present council and
#'       region.}
#'     \item{provider}{`"LA"` or `"PRP"`.}
#'     \item{disposal}{`"sale"` or `"demolition"`.}
#'     \item{route}{`"Sales to sitting tenants"`, `"Other Sales"`, `"LCHO sales"` or
#'       `"Demolition"`.}
#'     \item{scheme}{The same in more detail, such as `"Right to Buy"`.}
#'     \item{units}{Homes.}
#'   }
#'
#' @source Ministry of Housing, Communities and Local Government, Social housing
#'   sales and demolitions open data.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   rtb <- ukh_social_sales(from = 2015, provider = "LA")
#'   rtb <- rtb[rtb$scheme == "Right to Buy", ]
#'   aggregate(units ~ year, rtb, sum)
#' })
#' options(op)
#' }
ukh_social_sales <- function(area = NULL, from = NULL, to = NULL,
                             provider = NULL, refresh = FALSE) {
  d <- .govuk_cached("social_sales", .shs_page, .shs_title, .shs_tidy,
                     refresh = refresh)
  d <- d[.fy_filter(d$year, from, to), , drop = FALSE]
  if (!is.null(provider)) {
    provider <- toupper(provider)
    bad <- setdiff(provider, c("LA", "PRP"))
    if (length(bad)) {
      cli_abort("{.arg provider} must be {.val LA} or {.val PRP}, not {.val {bad}}.", call = NULL)
    }
    d <- d[d$provider %in% provider, , drop = FALSE]
  }
  d <- .area_filter(d, area)
  rownames(d) <- NULL
  d
}

#' Net change in the social rented stock in England
#'
#' New low-cost rented homes less homes sold or demolished, by financial year: for
#' England since 1997-98, and for councils and regions since 2011-12. It combines
#' [ukh_affordable_supply()] (additions) with [ukh_social_sales()] (losses).
#'
#' Additions are completions, new and bought, of the tenures in `tenure`. Losses are
#' sales to sitting tenants (Right to Buy and the like), other sales, and
#' demolitions. Sales of shared ownership homes to their owners are left out,
#' because those homes were not rented.
#'
#' # What it leaves out
#'
#' This is a balance of two sets of statistics, not a measured change:
#'
#' * Losses are not split by rent. With `tenure = "Social Rent"` alone, losses of
#'   every tenure are taken from additions of one, so the fall in Social Rent homes
#'   is overstated in that respect. Conversions of Social Rent homes to Affordable
#'   Rent, which work the other way, are in neither source.
#' * Losses cover councils with a Housing Revenue Account and housing associations
#'   with 1,000 homes or more. Additions cover every provider.
#' * The series starts when the losses were first recorded: demolitions in 1997-98,
#'   and housing associations' sales and demolitions by council in 2011-12. Other
#'   sales by housing associations are missing from England's figures until 2001-02.
#' * About 100 to 2,000 losses a year have no council or region, and up to 220 new
#'   homes a year have a region but no council. So councils do not quite add up to
#'   their region, or regions to England.
#'
#' MHCLG publishes its own estimate for England, as official statistics in
#' development, in "Social housing sales and demolitions". It allows for
#' conversions and other changes. For social and affordable rent it was 19,777 in
#' 2022-23, 23,441 in 2023-24 and 21,794 in 2024-25. This function gives 16,341,
#' 21,684 and 22,404. For Social Rent alone MHCLG has falls of 4,055, 1,687 and
#' 3,834 where this function has 12,497, 7,267 and 6,196, so use MHCLG's for that.
#' (Figures as released by December 2026.)
#'
#' @inheritParams ukh_affordable_supply
#' @param area Councils or regions, as names or GSS codes. With `by = "region"`,
#'   regions only. Not used with `by = "england"`.
#' @param by `"la"` (default, present-day councils), `"region"` or `"england"`.
#'   Homes that MHCLG cannot place in a council count towards England only.
#' @param tenure Tenures counted as additions: `"Social Rent"`, `"London Affordable
#'   Rent"` and `"Affordable Rent"` by default.
#'
#' @return A data frame with a row for every area and year, zero where nothing was
#'   recorded: `year`; the area columns (`gss_code` and `la_name`, or `region_code`
#'   and `region_name`); `additions`; `sales_to_tenants`; `other_sales`;
#'   `demolitions`; and `net`, which is additions less the other three.
#'
#' @source Ministry of Housing, Communities and Local Government, Affordable
#'   housing supply open data and Social housing sales and demolitions open data.
#'   \url{https://www.gov.uk/government/statistics/social-housing-sales-and-demolitions-2024-25-england}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   eng <- ukh_social_net(by = "england", from = 2010)
#'   eng
#'
#'   ukh_social_net("Manchester", from = 2015)
#' })
#' options(op)
#' }
ukh_social_net <- function(area = NULL, from = NULL, to = NULL,
                           by = c("la", "region", "england"),
                           tenure = .low_cost_rent, refresh = FALSE) {
  by <- match.arg(by)
  .no_area_for_england(area, by)
  add <- ukh_affordable_supply(refresh = refresh)
  loss <- ukh_social_sales(refresh = refresh)
  # The years are settled before anything is filtered out, so that a council with
  # nothing in a year has zeros for it. A year in which demolitions were not
  # collected is left out, not counted as a year without any.
  years <- sort(intersect(unique(add$year), unique(loss$year)))
  # Housing associations' losses were at first recorded for England only.
  counted <- loss$disposal == "demolition" & loss$provider == "PRP" &
    (by == "england" | !is.na(loss$gss_code))
  start <- min(loss$year[counted])
  years <- years[years >= start & .fy_filter(years, from, to)]
  about <- paste("The series for", switch(by, la = "councils", region = "regions", "England"),
                 "starts in", start)
  if (!length(years)) {
    cli_abort(c("There is no net change for this period.", "i" = "{about}."), call = NULL)
  }
  if (!is.null(from) && .fy_arg(from, "from") < .fy_start(start)) {
    cli_inform(c("i" = "{about}, when demolitions and housing association sales were first recorded for them."))
  }
  add <- add[tolower(add$tenure) %in% .match_values(tenure, add$tenure, "tenure") &
               add$year %in% years, , drop = FALSE]
  loss <- loss[loss$year %in% years, , drop = FALSE]

  out <- .panel_sum(list(
    additions = add,
    sales_to_tenants = loss[loss$route == "Sales to sitting tenants", , drop = FALSE],
    other_sales = loss[loss$route == "Other Sales", , drop = FALSE],
    demolitions = loss[loss$route == "Demolition", , drop = FALSE]
  ), years, .panel_areas(area, rbind(add[.area_cols], loss[.area_cols]), by))
  out$net <- out$additions - out$sales_to_tenants - out$other_sales - out$demolitions
  out
}

.area_cols <- c("gss_code", "la_name", "region_code", "region_name")

#' Affordable homes funded by Homes England and the GLA, by programme
#'
#' Starts and completions of affordable homes in England paid for by Homes England
#' and the Greater London Authority (GLA), by tenure, from MHCLG's Live Table 1012.
#' It gives the Social and Affordable Homes Programme 2026-36, the Affordable Homes
#' Programme 2021-26, and all programmes together since 2009-10.
#'
#' Half-year figures come out twice a year, sooner than the figures by council in
#' [ukh_affordable_supply()]. Those count all affordable homes, including the ones
#' built without grant under planning agreements. In between, MHCLG publishes April
#' to June and October to December as management information.
#'
#' Some homes counted here as Social Rent since 2020-21 are London Affordable Rent.
#' Homes with no recorded date are put in October to March. The figures include
#' affordable pitches, which the main tables leave out.
#'
#' @param programme `"sahp"` (default, the Social and Affordable Homes
#'   Programme 2026-36, including bridge funding), `"ahp"` (Affordable
#'   Homes Programme 2021-26) or `"all"` (every Homes England and GLA
#'   programme, from 2009-10).
#' @param period `"year"` (default, financial-year totals; the current
#'   year appears once it is complete), `"half"` (April to September and
#'   October to March; for all programmes from 2022-23) or `"quarter"`
#'   (April to June and October to December, from the management
#'   information, from 2025-26).
#' @inheritParams ukh_affordable_supply
#'
#' @return A data frame with columns `programme`, `year` (financial year,
#'   `"2025-26"`), `period` (`"year"`, `"Apr-Sep"`, `"Oct-Mar"`,
#'   `"Apr-Jun"` or `"Oct-Dec"`), `stage` (`"start"` or `"completion"`),
#'   `tenure`, `units` and `status` (`"official statistics"` or
#'   `"management information"`). Starts whose tenure Strategic Partners
#'   have not yet confirmed are counted as `"Unknown"`. Requires the
#'   \pkg{readODS} package.
#'
#' @source Ministry of Housing, Communities and Local Government, Live
#'   Table 1012 and the accompanying management information, from Homes
#'   England and the Greater London Authority.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # Social and Affordable Homes Programme starts, by half year
#'   sahp <- ukh_affordable_programme(period = "half")
#'   sahp[sahp$stage == "start", ]
#'
#'   # Social Rent starts across all programmes since 2009-10
#'   all <- ukh_affordable_programme("all")
#'   all[all$stage == "start" & all$tenure == "Social Rent", ]
#' })
#' options(op)
#' }
ukh_affordable_programme <- function(programme = c("sahp", "ahp", "all"),
                                     period = c("year", "half", "quarter"),
                                     refresh = FALSE) {
  programme <- match.arg(programme)
  period <- match.arg(period)
  .need_readods("MHCLG's Table 1012")
  d <- if (period == "quarter") {
    .govuk_cached("social_programme_mi", .ahs_page, .t1012_mi_title,
                  .t1012_tidy, refresh = refresh, ext = ".ods")
  } else {
    .govuk_cached("social_programme", .ahs_page, .t1012_title,
                  .t1012_tidy, refresh = refresh, ext = ".ods")
  }
  d <- d[d$programme == .t1012_programmes[[programme]], , drop = FALSE]
  keep <- switch(period,
    year = d$period == "year",
    half = d$period %in% c("Apr-Sep", "Oct-Mar"),
    quarter = d$period %in% c("Apr-Jun", "Oct-Dec")
  )
  d <- d[keep, , drop = FALSE]
  rownames(d) <- NULL
  d
}

.t1012_title <- "^Table 1012:"
.t1012_mi_title <- "^Affordable housing starts and completions delivered by Homes England and the GLA management information"
.t1012_programmes <- c(
  sahp = "SAHP 26-36",
  ahp = "AHP 21-26",
  all = "All programmes"
)

# Read every data sheet of Table 1012 or its management information. Each
# sheet has a title in row 1 naming the programme, a header row starting
# "Type", then one row per stage and tenure with a column per period.
.t1012_tidy <- function(path) {
  sheets <- readODS::list_ods_sheets(path)
  out <- list()
  for (sh in sheets) {
    x <- suppressMessages(readODS::read_ods(
      path, sheet = sh, col_names = FALSE, col_types = NA, as_tibble = FALSE
    ))
    x[] <- lapply(x, as.character)
    head_row <- which(trimws(x[[1]]) == "Type")
    if (length(head_row) != 1L) next
    title <- x[[1]][1]
    programme <- if (grepl("Social and Affordable Homes Programme|SAHP", title)) {
      "SAHP 26-36"
    } else if (grepl("Affordable Homes Programme", title)) {
      "AHP 21-26"
    } else {
      "All programmes"
    }
    hdr <- trimws(gsub("\\[note [0-9]+\\]", "", unname(unlist(x[head_row, ]))))
    cols <- which(grepl("^[0-9]{4}-[0-9]{2}", hdr))
    body <- x[seq.int(head_row + 1L, nrow(x)), , drop = FALSE]
    body <- body[!is.na(body[[1]]) & body[[1]] %in% c("Starts", "Completions"), , drop = FALSE]
    if (!nrow(body) || !length(cols)) next
    .t1012_check_totals(body, cols, sh)
    body <- body[!grepl("^All ", body[[2]]), , drop = FALSE]
    inside <- sub("^[^(]*\\(?([^)]*)\\)?.*$", "\\1", hdr[cols])
    per <- ifelse(grepl("\\(", hdr[cols]) & inside != "year total", inside, "year")
    for (j in seq_along(cols)) {
      out[[length(out) + 1L]] <- data.frame(
        programme = programme,
        year = substr(hdr[cols[j]], 1L, 7L),
        period = per[j],
        stage = ifelse(body[[1]] == "Starts", "start", "completion"),
        tenure = trimws(body[[2]]),
        units = suppressWarnings(as.numeric(body[[cols[j]]])),
        status = if (grepl("^MI", sh) || grepl("^Management Information", title)) {
          "management information"
        } else {
          "official statistics"
        },
        stringsAsFactors = FALSE
      )
    }
  }
  if (!length(out)) {
    cli_abort(c(
      "Found no data sheets in MHCLG's Table 1012 file.",
      "i" = "Its layout may have changed. Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
    ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  d <- do.call(rbind, out)
  d <- d[!is.na(d$units), , drop = FALSE]
  d <- d[order(d$programme, d$year, d$period, d$stage), , drop = FALSE]
  rownames(d) <- NULL
  d
}

# The "All Starts" and "All Completions" rows are dropped so that tenures
# can be summed; warn if they no longer equal the sum of the tenure rows,
# which would mean a tenure row the parser does not see.
.t1012_check_totals <- function(body, cols, sheet) {
  num <- function(v) suppressWarnings(as.numeric(v))
  for (stage in c("Starts", "Completions")) {
    rows <- body[body[[1]] == stage, , drop = FALSE]
    total <- rows[grepl("^All ", rows[[2]]), , drop = FALSE]
    parts <- rows[!grepl("^All ", rows[[2]]), , drop = FALSE]
    if (nrow(total) != 1L) next
    for (j in cols) {
      t <- num(total[[j]])
      if (is.na(t)) next
      if (abs(sum(num(parts[[j]]), na.rm = TRUE) - t) > 0.5) {
        cli_warn("In MHCLG's Table 1012 ({sheet}), {tolower(stage)} by tenure do not add up to the total; the layout may have changed.")
        return(invisible(FALSE))
      }
    }
  }
  invisible(TRUE)
}

# --- tidying --------------------------------------------------------------

# Sum `units` of each data frame in `parts` (named by output column) by year and
# area, with a row for every year in `years` and every area in `areas` (columns code
# and name), or for every year when `areas` is NULL. Zero where nothing was
# recorded. Rows with no area count towards England only.
.panel_sum <- function(parts, years, areas = NULL) {
  if (is.null(areas)) {
    out <- data.frame(year = years, stringsAsFactors = FALSE)
    key_of <- function(d) d$year
  } else {
    out <- areas[rep(seq_len(nrow(areas)), times = length(years)), , drop = FALSE]
    out <- cbind(year = rep(years, each = nrow(areas)), out, stringsAsFactors = FALSE)
    code <- names(areas)[1L]
    key_of <- function(d) paste(d$year, d[[code]])
  }
  key <- key_of(out)
  for (nm in names(parts)) {
    p <- parts[[nm]]
    v <- if (nrow(p)) as.numeric(tapply(p$units, key_of(p), sum)[key]) else rep(NA_real_, length(key))
    v[is.na(v)] <- 0
    out[[nm]] <- v
  }
  rownames(out) <- NULL
  out
}

# The areas a summary by council or region has rows for.
.panel_areas <- function(area, d, by) {
  if (by == "england") return(NULL)
  out <- .areas(d, by)
  if (is.null(area)) return(out)
  codes <- .match_area(area, d, by)
  if (by == "la") {
    la <- unique(rbind(lad_regions[c("gss_code", "region_code")], d[c("gss_code", "region_code")]))
    codes <- c(codes, la$gss_code[la$region_code %in% codes])
  }
  out <- out[out[[1]] %in% codes, , drop = FALSE]
  rownames(out) <- NULL
  out
}

# Current local authority code and name from a file's LADnnCD / LADnnNM
# columns, mapping abolished districts to their successor.
.lad_cols <- function(d) {
  gss <- .vintage_col(d, "LAD", "CD")
  name <- .vintage_col(d, "LAD", "NM")
  current <- .lad_current(gss)
  moved <- !is.na(gss) & current != gss
  name[moved] <- lad_successors$la_name[match(gss[moved], lad_successors$old_code)]
  list(gss_code = current, la_name = name)
}

# Columns whose names carry a boundary vintage (LAD25CD, RGN24NM, ...).
.vintage_col <- function(d, prefix, suffix) {
  hit <- grep(paste0("^", prefix, "[0-9]{2}", suffix, "$"), names(d), value = TRUE)
  if (length(hit) != 1L) {
    cli_abort("Could not find the {.field {prefix}..{suffix}} column in the MHCLG file; its layout may have changed.",
              class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  d[[hit]]
}

.read_mhclg_csv <- function(csv, required) {
  d <- utils::read.csv(csv, colClasses = "character", check.names = FALSE,
                       na.strings = c("", "NULL", "[x]", "[z]"),
                       encoding = "UTF-8", strip.white = TRUE)
  names(d) <- sub("^\ufeff", "", names(d))
  missing <- setdiff(required, names(d))
  if (length(missing)) {
    cli_abort(c(
      "The MHCLG file is missing expected column{?s} {.field {missing}}.",
      "i" = "Its layout may have changed. Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
    ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  d
}

# Sum `units` over rows that agree on every other column (several
# abolished districts map to one current authority).
.collapse_units <- function(d) {
  keys <- setdiff(names(d), "units")
  k <- do.call(paste, c(lapply(d[keys], function(x) ifelse(is.na(x), "\r", as.character(x))), sep = "\t"))
  first <- !duplicated(k)
  out <- d[first, , drop = FALSE]
  out$units <- as.numeric(rowsum(d$units, factor(k, levels = k[first]), reorder = FALSE)[, 1])
  out
}

.ahs_tidy <- function(csv) {
  d <- .read_mhclg_csv(csv, c("Region_code", "Region_name", "Year", "Tenure",
                              "Completions", "s106", "Type", "Provider",
                              "Funding_stream", "Rural_urban", "Units"))
  la <- .lad_cols(d)
  na_u <- function(x) ifelse(x %in% c("U", "Unknown"), NA_character_, x)
  out <- data.frame(
    year = d$Year,
    gss_code = la$gss_code,
    la_name = la$la_name,
    region_code = d$Region_code,
    region_name = d$Region_name,
    tenure = d$Tenure,
    stage = tolower(d$Completions),
    build = unname(c(NB = "new build", AQ = "acquisition")[d$Type]),
    provider = na_u(d$Provider),
    s106 = d$s106 == "Y",
    funding_stream = d$Funding_stream,
    rural_urban = tolower(d$Rural_urban),
    units = suppressWarnings(as.numeric(d$Units)),
    stringsAsFactors = FALSE
  )
  out <- out[!is.na(out$units), , drop = FALSE]
  out <- .collapse_units(out)
  out[order(out$year, out$gss_code, out$tenure), , drop = FALSE]
}

.shs_tidy <- function(csv) {
  d <- .read_mhclg_csv(csv, c("LA_Code", "Year", "Provider", "Disposal Type",
                              "Disposal Detail Tier 1", "Disposal Detail Tier 3",
                              "Units"))
  la <- .lad_cols(d)
  out <- data.frame(
    year = d$Year,
    gss_code = la$gss_code,
    la_name = la$la_name,
    region_code = .vintage_col(d, "RGN", "CD"),
    region_name = .vintage_col(d, "RGN", "NM"),
    provider = d$Provider,
    disposal = tolower(d[["Disposal Type"]]),
    route = d[["Disposal Detail Tier 1"]],
    scheme = d[["Disposal Detail Tier 3"]],
    units = suppressWarnings(as.numeric(d$Units)),
    stringsAsFactors = FALSE
  )
  out <- out[!is.na(out$units), , drop = FALSE]
  out <- .collapse_units(out)
  out[order(out$year, out$gss_code, out$provider), , drop = FALSE]
}

# Case-insensitive match of user values against the values present;
# returns them lower-cased.
.match_values <- function(x, present, what) {
  if (!is.character(x) || anyNA(x) || !length(x)) {
    cli_abort("{.arg {what}} must be a character vector.", call = NULL)
  }
  valid <- sort(unique(present))
  bad <- x[!tolower(x) %in% tolower(valid)]
  if (length(bad)) {
    cli_abort(c(
      "Unknown {what} {.val {bad}}.",
      "i" = "Available: {.val {valid}}."
    ), call = NULL)
  }
  tolower(x)
}
