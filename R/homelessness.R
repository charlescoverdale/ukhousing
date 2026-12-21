# Statutory homelessness (England), from MHCLG's H-CLIC statistics.

.hclic_page <- "/government/statistical-data-sets/live-tables-on-homelessness"
.hclic_england_title <- "^Statutory homelessness England level time series"
.hclic_la_title <- "^Detailed local authority level tables: (January|April|July|October) to (March|June|September|December) ([0-9]{4})"

# Measures and how to find their columns. Each column's label is its header
# cells joined top to bottom; a measure is the first column whose label
# matches `include` and not `exclude`. The wording has changed over the
# years ("Total initial assessments", "Total number of households
# assessed", "Initial assessments Total").
.hclic_measures <- list(
  assessments = list(sheet = "A1", include = "total initial assessments|total number of households assessed|initial assessments total"),
  owed_prevention = list(sheet = "A1", include = "prevention duty owed", exclude = "section 21|of which"),
  owed_relief = list(sheet = "A1", include = "relief duty owed"),
  ta_households = list(sheet = "TA1", include = "total number of households in ta|households in ta total", exclude = "per |per\\(|with children"),
  ta_with_children = list(sheet = "TA1", include = "households in ta with children"),
  ta_children = list(sheet = "TA1", include = "children in ta", exclude = "households"),
  ta_bed_and_breakfast = list(sheet = "TA1", include = "bed and breakfast|b&b", exclude = "with child|weeks|16 or 17"),
  area_households = list(sheet = "A1", include = "households in area")
)

#' Statutory homelessness in England
#'
#' Households assessed as homeless or threatened with homelessness, and
#' households in temporary accommodation, by quarter, for local
#' authorities, regions or England, from MHCLG's statutory homelessness
#' statistics (H-CLIC).
#'
#' Local authority and region figures come from MHCLG's detailed local
#' authority tables, one file per quarter from April to June 2019; England
#' figures come from its England time series, which starts in April 2018
#' for assessments and in 1998 for temporary accommodation. Each quarter
#' is downloaded once and cached. With neither `from` nor `to`, only the
#' latest quarter is returned.
#'
#' Assessments are counts during the quarter; temporary accommodation is
#' the number on the last day of the quarter. MHCLG suppresses small counts
#' for some councils (`NA`), and rounds region and England figures to the
#' nearest 10, so local authorities do not add up exactly to them; use
#' `by = "region"` or `"england"` for published totals. Some councils do
#' not report every quarter; MHCLG imputes the national figures, so
#' councils' rows are `NA` in those quarters. Councils are on current
#' boundaries, with districts since abolished added into their successor.
#'
#' @param area Optional character vector of English local authorities or
#'   regions, as names or GSS codes (local authority and region results
#'   only).
#' @param from,to Optional first and last quarter, as `"2025-06"` (the
#'   quarter ending June 2025) or a date.
#' @param by Level of the result: `"la"` (default), `"region"` or
#'   `"england"`.
#' @param refresh Logical. Look for a new release even if the cached copy
#'   is recent? Default `FALSE`.
#'
#' @return A data frame with columns `quarter_end` (date), the area columns
#'   for `by` (`gss_code` and `la_name` with `region_code` and
#'   `region_name`, or `region_code` and `region_name`), and:
#'   \describe{
#'     \item{assessments}{Households given an initial assessment.}
#'     \item{owed_prevention}{Assessed as threatened with homelessness
#'       within 56 days and owed a prevention duty.}
#'     \item{owed_relief}{Assessed as homeless and owed a relief duty.}
#'     \item{ta_households}{Households in temporary accommodation.}
#'     \item{ta_with_children}{Of which, households with children.}
#'     \item{ta_children}{Children in temporary accommodation.}
#'     \item{ta_bed_and_breakfast}{Households in bed and breakfast hotels.}
#'     \item{area_households}{Households in the area (ONS household
#'       projections), for rates; not in the England time series.}
#'   }
#'   Requires the \pkg{readODS} package, and \pkg{readxl} for the quarters
#'   MHCLG published as Excel files.
#'
#' @source Ministry of Housing, Communities and Local Government,
#'   Statutory homelessness in England, detailed local authority tables
#'   and England time series. Accredited official statistics.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-homelessness}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # Households in temporary accommodation in England since 1998
#'   eng <- ukh_homelessness(by = "england", from = 1998)
#'   eng[c("quarter_end", "ta_households", "ta_children")]
#'
#'   # Latest quarter, London boroughs, per 1,000 households
#'   ldn <- ukh_homelessness("London")
#'   ldn$ta_per_1000 <- 1000 * ldn$ta_households / ldn$area_households
#'   ldn[order(-ldn$ta_per_1000), c("la_name", "ta_households", "ta_per_1000")]
#' })
#' options(op)
#' }
ukh_homelessness <- function(area = NULL, from = NULL, to = NULL,
                             by = c("la", "region", "england"),
                             refresh = FALSE) {
  by <- match.arg(by)
  if (!is.null(area) && by == "england") {
    cli_abort("Leave {.arg area} empty when {.code by = \"england\"}.", call = NULL)
  }
  .need_readods("MHCLG's homelessness tables")
  lo <- if (is.null(from)) NULL else .quarter_arg(from, "from", end = FALSE)
  hi <- if (is.null(to)) NULL else .quarter_arg(to, "to", end = TRUE)
  latest_only <- is.null(lo) && is.null(hi)

  if (by == "england") {
    d <- .govuk_cached("homelessness_england", .hclic_page, .hclic_england_title,
                       .hclic_england_tidy, refresh = refresh)
    keep <- if (latest_only) d$quarter_end == max(d$quarter_end) else .in_range(d$quarter_end, lo, hi)
    d <- d[keep, , drop = FALSE]
    rownames(d) <- NULL
    return(d)
  }

  quarters <- .hclic_quarters(.govuk_index("homelessness_index", .hclic_page, refresh))
  pick <- if (latest_only) quarters$quarter_end == max(quarters$quarter_end) else .in_range(quarters$quarter_end, lo, hi)
  quarters <- quarters[pick, , drop = FALSE]
  if (!nrow(quarters)) {
    cli_abort("MHCLG has published no local authority homelessness tables for this period; they start with April to June 2019.", call = NULL)
  }
  d <- do.call(rbind, lapply(seq_len(nrow(quarters)), function(i) {
    q <- quarters[i, ]
    out <- .govuk_cached(paste0("homelessness_", format(q$quarter_end, "%Y%m")),
                         .hclic_page, NULL, .hclic_la_tidy,
                         refresh = refresh, url = q$url)
    out$quarter_end <- rep(q$quarter_end, nrow(out))
    out
  }))

  measures <- names(.hclic_measures)
  if (by == "region") {
    d <- d[grepl("^E12", d$gss_code), , drop = FALSE]
    d <- data.frame(quarter_end = d$quarter_end, region_code = d$gss_code,
                    region_name = d$la_name, d[measures], stringsAsFactors = FALSE)
    codes_col <- "region_code"
  } else {
    d <- d[grepl("^E0[6-9]", d$gss_code), , drop = FALSE]
    d$gss_code <- .lad_current(d$gss_code)
    d <- .add_regions(d)
    # Add abolished districts into their successor; a suppressed count in
    # any of them leaves the successor's count NA.
    key <- paste(d$quarter_end, d$gss_code)
    first <- !duplicated(key)
    sums <- rowsum(as.matrix(d[measures]), factor(key, levels = key[first]), reorder = FALSE)
    d <- data.frame(quarter_end = d$quarter_end[first], gss_code = d$gss_code[first],
                    la_name = d$la_name[first], region_code = d$region_code[first],
                    region_name = d$region_name[first], sums, stringsAsFactors = FALSE,
                    row.names = NULL)
    codes_col <- "gss_code"
  }
  if (!is.null(area)) {
    if (by == "region") {
      codes <- .match_area(area, d$region_code, d$region_name)
      d <- d[d$region_code %in% codes, , drop = FALSE]
    } else {
      codes <- .match_area(area, c(d$gss_code, d$region_code), c(d$la_name, d$region_name))
      d <- d[d$gss_code %in% codes | d$region_code %in% codes, , drop = FALSE]
    }
  }
  d <- d[order(d$quarter_end, d[[codes_col]]), , drop = FALSE]
  rownames(d) <- NULL
  d
}

# --- helpers --------------------------------------------------------------

# "2025-06" -> the quarter ending June 2025; dates and "2025-06-30" too.
# A bare year means its first (`from`) or last (`to`) quarter.
.quarter_arg <- function(x, name, end) {
  if (inherits(x, "Date")) return(x)
  x <- as.character(x)
  if (length(x) == 1L && grepl("^[0-9]{4}$", x)) {
    return(as.Date(paste0(x, if (end) "-12-31" else "-01-01")))
  }
  if (length(x) == 1L && grepl("^[0-9]{4}-[0-9]{2}$", x)) {
    first <- as.Date(paste0(x, "-01"))
    if (!end) return(first)
    return(seq(first, by = "month", length.out = 2L)[2L] - 1L)
  }
  d <- if (length(x) == 1L) tryCatch(as.Date(x), error = function(e) NA) else NA
  if (is.na(d)) {
    cli_abort("{.arg {name}} must be a quarter such as {.val 2025-06}, a year or a date.", call = NULL)
  }
  d
}

.in_range <- function(dates, lo, hi) {
  keep <- rep(TRUE, length(dates))
  if (!is.null(lo)) keep <- keep & dates >= lo
  if (!is.null(hi)) keep <- keep & dates <= hi
  keep
}

# Quarterly local authority files listed on the page, by quarter end. The
# accessible duplicates of some files are skipped.
.hclic_quarters <- function(att) {
  att <- att[grepl(.hclic_la_title, att$title) & !grepl("accessible", att$title, ignore.case = TRUE), , drop = FALSE]
  month <- sub(paste0(.hclic_la_title, ".*$"), "\\2", att$title)
  year <- sub(paste0(.hclic_la_title, ".*$"), "\\3", att$title)
  end_month <- match(month, month.name)
  first <- as.Date(sprintf("%s-%02d-01", year, end_month))
  quarter_end <- as.Date(vapply(first, function(f) {
    as.character(seq(f, by = "month", length.out = 2L)[2L] - 1L)
  }, character(1L)))
  out <- data.frame(quarter_end = quarter_end, url = att$url, stringsAsFactors = FALSE)
  out <- out[!duplicated(out$quarter_end), , drop = FALSE]
  out[order(out$quarter_end), , drop = FALSE]
}

.sheet_names <- function(path) {
  if (grepl("\\.xlsx?$", path, ignore.case = TRUE)) {
    if (!requireNamespace("readxl", quietly = TRUE)) {
      cli_abort("The {.pkg readxl} package is required to read this quarter's file, which MHCLG published as an Excel workbook.", call = NULL)
    }
    readxl::excel_sheets(path)
  } else {
    readODS::list_ods_sheets(path)
  }
}

.read_sheet_text <- function(path, sheet) {
  if (grepl("\\.xlsx?$", path, ignore.case = TRUE)) {
    x <- suppressMessages(as.data.frame(readxl::read_excel(
      path, sheet = sheet, col_names = FALSE, col_types = "text"
    )))
    x[] <- lapply(x, as.character)
    x
  } else {
    .read_ods_text(path, sheet)
  }
}

# Normalised header label of each column: header cells above the first
# data row joined, lower case, without notes or footnote digits.
.column_labels <- function(x, first_data) {
  head_rows <- x[seq_len(first_data - 1L), , drop = FALSE]
  lab <- vapply(head_rows, function(v) paste(v[!is.na(v) & nzchar(trimws(v))], collapse = " "), character(1L))
  lab <- tolower(gsub("\\[note [0-9]+\\]", "", lab))
  lab <- gsub("([a-z&])[0-9][0-9,]*", "\\1", lab)
  trimws(gsub("\\s+", " ", lab))
}

.find_measure <- function(labels, m) {
  hit <- grepl(m$include, labels)
  if (!is.null(m$exclude)) hit <- hit & !grepl(m$exclude, labels)
  which(hit)[1]
}

# Rows of one sheet with a GSS code, with the columns for `measures`.
.hclic_sheet <- function(path, sheets, sheet, measures, code_re) {
  sh <- grep(paste0("^", sheet, "_?$"), sheets, value = TRUE)
  if (length(sh) != 1L) return(NULL)
  x <- .read_sheet_text(path, sh)
  n_codes <- vapply(x, function(v) sum(grepl(code_re, v)), integer(1L))
  if (max(n_codes) == 0L) return(NULL)
  code_col <- which.max(n_codes)
  rows <- which(grepl(code_re, x[[code_col]]))
  labels <- .column_labels(x, rows[1])
  # Titles and notes sit above the code and name columns; only the columns
  # to their right hold figures.
  labels[seq_len(code_col + 1L)] <- ""
  out <- data.frame(code = x[[code_col]][rows], name = trimws(x[[code_col + 1L]][rows]),
                    stringsAsFactors = FALSE)
  for (m in measures) {
    j <- .find_measure(labels, .hclic_measures[[m]])
    out[[m]] <- if (is.na(j)) NA_real_ else suppressWarnings(as.numeric(x[[j]][rows]))
  }
  out
}

# One quarter's detailed local authority file: England, region and local
# authority rows.
.hclic_la_tidy <- function(path) {
  sheets <- .sheet_names(path)
  code_re <- "^E(92|12|0[6-9])[0-9]{6}$"
  by_sheet <- split(names(.hclic_measures), vapply(.hclic_measures, `[[`, "", "sheet"))
  parts <- lapply(names(by_sheet), function(s) {
    .hclic_sheet(path, sheets, s, by_sheet[[s]], code_re)
  })
  names(parts) <- names(by_sheet)
  if (is.null(parts$A1) && is.null(parts$TA1)) {
    .ods_layout_error("this quarter's MHCLG homelessness tables")
  }
  base <- if (is.null(parts$A1)) parts$TA1 else parts$A1
  d <- data.frame(gss_code = base$code, la_name = base$name, stringsAsFactors = FALSE)
  for (s in names(parts)) {
    p <- parts[[s]]
    for (m in by_sheet[[s]]) {
      d[[m]] <- if (is.null(p)) NA_real_ else p[[m]][match(d$gss_code, p$code)]
    }
  }
  # Households in area appear in TA1 when A1 lacks them.
  if (all(is.na(d$area_households)) && !is.null(parts$TA1)) {
    ta <- .hclic_sheet(path, sheets, "TA1", "area_households", code_re)
    d$area_households <- ta$area_households[match(d$gss_code, ta$code)]
  }
  d$area_households <- round(d$area_households * 1000)
  # London is listed on its own and again among the regions.
  d <- d[!duplicated(d$gss_code), , drop = FALSE]
  d[c("gss_code", "la_name", names(.hclic_measures))]
}

# The England time series: one row per period, with a period code
# (202606 for the quarter ending June 2026; financial years are skipped).
.hclic_england_tidy <- function(path) {
  sheets <- readODS::list_ods_sheets(path)
  code_re <- "^[0-9]{4}(03|06|09|12)$"
  by_sheet <- split(names(.hclic_measures), vapply(.hclic_measures, `[[`, "", "sheet"))
  parts <- lapply(names(by_sheet), function(s) .hclic_sheet(path, sheets, s, by_sheet[[s]], code_re))
  names(parts) <- names(by_sheet)
  if (is.null(parts$A1) || is.null(parts$TA1)) {
    .ods_layout_error("MHCLG's England homelessness time series")
  }
  codes <- sort(unique(c(parts$A1$code, parts$TA1$code)))
  d <- data.frame(quarter_end = .code_to_date(codes))
  for (s in names(parts)) {
    for (m in by_sheet[[s]]) d[[m]] <- parts[[s]][[m]][match(codes, parts[[s]]$code)]
  }
  if (all(is.na(d$area_households))) {
    ta <- .hclic_sheet(path, sheets, "TA1", "area_households", code_re)
    d$area_households <- ta$area_households[match(codes, ta$code)]
  }
  d$area_households <- round(d$area_households * 1000)
  d[c("quarter_end", names(.hclic_measures))]
}

.code_to_date <- function(code) {
  first <- as.Date(paste0(substr(code, 1L, 4L), "-", substr(code, 5L, 6L), "-01"))
  as.Date(vapply(first, function(f) as.character(seq(f, by = "month", length.out = 2L)[2L] - 1L),
                 character(1L)))
}
