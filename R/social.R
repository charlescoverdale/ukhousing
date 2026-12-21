# Social and affordable housing (England), from MHCLG open data.

.ahs_page <- "/government/statistical-data-sets/live-tables-on-affordable-housing-supply"
.ahs_title <- "^Affordable housing supply open data$"
.shs_page <- "/government/statistical-data-sets/live-tables-on-social-housing-sales"
.shs_title <- "^Social housing sales open data$"

.low_cost_rent <- c("Social Rent", "London Affordable Rent", "Affordable Rent")

#' Affordable housing supply in England
#'
#' Additional affordable homes in England by local authority, financial
#' year, tenure, provider and funding programme, from the MHCLG affordable
#' housing supply open data (1991-92 onwards). The funding stream column
#' identifies homes funded by a named programme, such as the Affordable
#' Homes Programme 2021-26 (`"AHP 21-26"`) and its successor, the Social and
#' Affordable Homes Programme 2026-36 (`"SAHP 26-36"`).
#'
#' Local authorities are on current boundaries: homes reported by a
#' district since abolished (for example Carlisle or Mendip) are counted
#' in the authority that covers the area now (Cumberland, Somerset).
#'
#' @param area Optional character vector of English local authorities or
#'   regions, as names (`"Manchester"`, `"London"`) or GSS codes
#'   (`"E08000003"`, `"E12000007"`). Codes of abolished districts resolve
#'   to their successor. `NULL` (default) returns all of England.
#' @param from,to Optional first and last financial year, as `"2015-16"`
#'   or `2015`.
#' @param stage `"completions"` (default) or `"starts"` (starts on site,
#'   recorded from 2015-16 for homes funded by Homes England and the GLA,
#'   and section 106 homes).
#' @param tenure Optional character vector of tenures to keep, such as
#'   `"Social Rent"` or `"Shared Ownership"` (case-insensitive).
#' @param refresh Logical. Look for a new release even if the cached copy
#'   is recent? Default `FALSE`.
#'
#' @return A data frame, one row per combination of the columns below:
#'   `year` (financial year, `"2024-25"`), `gss_code` and `la_name`
#'   (current local authority; `NA` where MHCLG does not know it),
#'   `region_code`, `region_name`, `tenure`, `stage` (`"completion"` or
#'   `"start"`), `build` (`"new build"`, `"acquisition"` or `NA`),
#'   `provider` (`"LA"` local authority, `"PRP"` private registered
#'   provider, `"NRP"` non-registered provider, or `NA`), `s106` (`TRUE`
#'   for homes delivered through section 106 agreements), `funding_stream`,
#'   `rural_urban` and `units`.
#'
#' @source Ministry of Housing, Communities and Local Government,
#'   Affordable housing supply open data. Accredited official statistics.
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
  if (!is.null(area)) {
    codes <- .match_area(area, c(d$gss_code, d$region_code), c(d$la_name, d$region_name))
    d <- d[d$gss_code %in% codes | d$region_code %in% codes, , drop = FALSE]
  }
  rownames(d) <- NULL
  d
}

#' Social housing sales and demolitions in England
#'
#' Homes that left the social housing stock in England, by local
#' authority, financial year, landlord and route, from the MHCLG social
#' housing sales and demolitions open data (1980-81 onwards). Covers Right
#' to Buy and other sales to sitting tenants, other sales, sales of
#' shared ownership homes whose owners have bought the whole home ("fully
#' staircased LCHO sales") and demolitions, for both council and housing
#' association stock.
#'
#' Local authorities are on current boundaries, as in
#' [ukh_affordable_supply()].
#'
#' @inheritParams ukh_affordable_supply
#' @param provider Optional landlord before the sale: `"LA"` (local
#'   authority) or `"PRP"` (private registered provider, mostly housing
#'   associations).
#'
#' @return A data frame with columns `year`, `gss_code`, `la_name`,
#'   `region_code`, `region_name`, `provider`, `disposal` (`"sale"` or
#'   `"demolition"`), `route` (`"Sales to sitting tenants"`,
#'   `"Other Sales"`, `"LCHO sales"` or `"Demolition"`), `scheme` (the
#'   finest breakdown: `"Right to Buy"`, `"Preserved Right to Buy"`,
#'   `"Right to Acquire"` and so on, split out from 2022-23) and `units`.
#'
#' @source Ministry of Housing, Communities and Local Government, Social
#'   housing sales and demolitions open data, from Local Authority Housing
#'   Statistics and the Regulator of Social Housing's Statistical Data
#'   Return. Accredited official statistics.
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
  if (!is.null(area)) {
    codes <- .match_area(area, c(d$gss_code, d$region_code), c(d$la_name, d$region_name))
    d <- d[d$gss_code %in% codes | d$region_code %in% codes, , drop = FALSE]
  }
  rownames(d) <- NULL
  d
}

#' Net change in the social rented stock in England
#'
#' New social rented homes minus homes lost from the social rented stock,
#' by financial year, for local authorities, regions or England. Combines
#' [ukh_affordable_supply()] (additions) with [ukh_social_sales()]
#' (losses), for the years both cover.
#'
#' Additions are completions of the tenures in `tenure`, new build and
#' acquisitions, by any provider. Losses are sales to sitting tenants
#' (Right to Buy, Preserved Right to Buy, Right to Acquire and Voluntary
#' Right to Buy), other sales and demolitions. Fully staircased shared
#' ownership sales are left out: those homes leave the shared ownership
#' stock, not the rented stock. Changes of tenure within the stock, such
#' as Social Rent homes re-let at Affordable Rent, are not recorded in
#' either source, so with `tenure = "Social Rent"` the result overstates
#' the change in Social Rent homes.
#'
#' @inheritParams ukh_affordable_supply
#' @param by Level of the result: `"la"` (default, current local
#'   authorities), `"region"` or `"england"`. Homes MHCLG cannot place in
#'   a local authority count towards England only.
#' @param tenure Tenures counted as additions. Default: the three
#'   low-cost rented tenures, `"Social Rent"`, `"London Affordable Rent"`
#'   and `"Affordable Rent"`.
#'
#' @return A data frame with columns `year`, the area columns for `by`
#'   (`gss_code` and `la_name`, or `region_code` and `region_name`),
#'   `additions`, `sales_to_tenants`, `other_sales`, `demolitions` and
#'   `net` (`additions - sales_to_tenants - other_sales - demolitions`).
#'   Local authority and region results include a row for every area and
#'   year, with zeros where nothing was recorded.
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
  if (!is.null(area) && by == "england") {
    cli_abort("Leave {.arg area} empty when {.code by = \"england\"}.", call = NULL)
  }
  add <- ukh_affordable_supply(area = area, from = from, to = to,
                               tenure = tenure, refresh = refresh)
  loss <- ukh_social_sales(area = area, from = from, to = to, refresh = refresh)
  loss <- loss[loss$route != "LCHO sales", , drop = FALSE]

  years <- intersect(unique(add$year), unique(loss$year))
  if (!length(years)) {
    cli_abort("The affordable supply and social housing sales data have no year in common for this selection.", call = NULL)
  }
  years <- sort(years)
  route <- loss$route
  out <- .panel_sum(list(
    additions = add,
    sales_to_tenants = loss[route == "Sales to sitting tenants", , drop = FALSE],
    other_sales = loss[route == "Other Sales", , drop = FALSE],
    demolitions = loss[route == "Demolition", , drop = FALSE]
  ), years, .by_cols(by))
  out$net <- out$additions - out$sales_to_tenants - out$other_sales - out$demolitions
  out
}

#' Affordable homes funded by Homes England and the GLA, by programme
#'
#' Starts and completions of affordable homes funded by Homes England and
#' the Greater London Authority, England, by tenure, from MHCLG Live Table
#' 1012. Separates the Social and Affordable Homes Programme 2026-36
#' (including its bridge funding) and the Affordable Homes Programme
#' 2021-26 from all programmes together. Table 1012 is published twice a
#' year with half-year figures; MHCLG also publishes the April to June and
#' October to December quarters in between, as management information.
#'
#' Table 1012 is England-wide and comes out sooner than the local authority
#' figures in [ukh_affordable_supply()], which count all affordable homes,
#' including those built without grant through planning obligations.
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
#' @param refresh Logical. Look for a new release even if the cached copy
#'   is recent? Default `FALSE`.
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
  if (!requireNamespace("readODS", quietly = TRUE)) {
    cli_abort("The {.pkg readODS} package is required to read MHCLG's Table 1012.", call = NULL)
  }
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
    ), call = NULL)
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

# Area columns for `by` in the summary functions.
.by_cols <- function(by) {
  switch(by,
    la = c("gss_code", "la_name"),
    region = c("region_code", "region_name"),
    england = character(0L)
  )
}

# Sum `units` of each data frame in `parts` (named by output column) by
# year and area, giving one row per year and area in `key_cols` (or per
# year when `key_cols` is empty) with zeros where nothing was recorded.
# Rows not placed in an area count towards England only.
.panel_sum <- function(parts, years, key_cols) {
  parts <- lapply(parts, function(p) p[p$year %in% years, , drop = FALSE])
  if (length(key_cols)) {
    parts <- lapply(parts, function(p) p[!is.na(p[[key_cols[1]]]), , drop = FALSE])
    areas <- unique(do.call(rbind, lapply(parts, function(p) p[key_cols])))
    areas <- areas[!duplicated(areas[[1]]), , drop = FALSE]
    areas <- areas[order(areas[[1]]), , drop = FALSE]
    out <- areas[rep(seq_len(nrow(areas)), times = length(years)), , drop = FALSE]
    out <- cbind(year = rep(years, each = nrow(areas)), out, stringsAsFactors = FALSE)
    key_of <- function(d) paste(d$year, d[[key_cols[1]]])
  } else {
    out <- data.frame(year = years, stringsAsFactors = FALSE)
    key_of <- function(d) d$year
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
    cli_abort("Could not find the {.field {prefix}..{suffix}} column in the MHCLG file; its layout may have changed.", call = NULL)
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
    ), call = NULL)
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
