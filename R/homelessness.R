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
#' Households assessed as homeless or threatened with homelessness, and households
#' in temporary accommodation, by quarter, for councils, regions or England, from
#' MHCLG's statutory homelessness statistics.
#'
#' With neither `from` nor `to`, only the latest quarter is returned. Councils and
#' regions start with April to June 2019. England starts with April to June 2018 for
#' assessments and 1998 for temporary accommodation. Councils and regions come from
#' one file per quarter, each downloaded once, so a long period takes a few minutes
#' the first time.
#'
#' # Reading the figures
#'
#' * Assessments are counts over the quarter. Temporary accommodation is the number
#'   on its last day.
#' * `NA` for a council means that it did not send usable figures that quarter.
#'   MHCLG estimates for them in the figures for England, and in those for regions
#'   from the detailed tables, so use `by = "region"` or `"england"` rather than
#'   adding up councils.
#' * Councils are on present boundaries. Districts abolished since are added to the
#'   council that replaced them; if one of them is `NA`, so is the total.
#' * Revisions: MHCLG's England series is revised each quarter, but the older
#'   quarterly files for councils are not always. England totals for past quarters
#'   differ between the two by up to 3,870 households.
#'
#' # Households in the area
#'
#' `area_households` is for working out rates. MHCLG takes it from the ONS household
#' projections and it has some faults:
#'
#' * It moved to newer projections in September 2025, so rates before and after are
#'   not quite comparable. The figure rose 30 per cent in Cambridge and fell 20 per
#'   cent in Westminster. Region figures are rounded to 10,000 in September and
#'   December 2020 and December 2023.
#' * For the quarter to June 2021 one sheet of MHCLG's file has 13 councils' figures
#'   against the wrong council. This function uses the other sheet, which has no
#'   figure for 29 councils: those are `NA`.
#' * MHCLG's figures for Somerset in the three quarters to December 2023 (183,091,
#'   against 257,037 afterwards) and for the South West and England in the quarter to
#'   June 2025 (about 220,000 too many) are wrong. They are returned as published.
#'
#' @param area Councils or English regions, as names or GSS codes. Not used with
#'   `by = "england"`.
#' @param from,to First and last quarter: `"2025-06"` for the quarter ending June
#'   2025, a year, or a date. A quarter is included if its last day is in the period.
#' @param by `"la"` (default), `"region"` or `"england"`.
#' @param refresh `TRUE` to look for a new release now rather than when the saved
#'   copy is `getOption("ukhousing.cache_max_age", 7)` days old.
#'
#' @return A data frame with `quarter_end` (date); the area columns for `by`
#'   (`gss_code`, `la_name`, `region_code`, `region_name`, or the last two); and:
#'   \describe{
#'     \item{assessments}{Households given an initial assessment.}
#'     \item{owed_prevention}{Assessed as threatened with homelessness and owed a
#'       prevention duty.}
#'     \item{owed_relief}{Assessed as homeless and owed a relief duty.}
#'     \item{ta_households}{Households in temporary accommodation.}
#'     \item{ta_with_children}{Of which, households with children.}
#'     \item{ta_children}{Children in temporary accommodation.}
#'     \item{ta_bed_and_breakfast}{Households in bed and breakfast hotels.}
#'     \item{area_households}{Households in the area. See above.}
#'   }
#'   Needs the \pkg{readODS} package, and \pkg{readxl} for the quarters that MHCLG
#'   published as Excel files.
#'
#' @source Ministry of Housing, Communities and Local Government, Statutory
#'   homelessness in England: detailed local authority tables and England time
#'   series.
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
#'   tail(eng[c("quarter_end", "ta_households", "ta_children")])
#'
#'   # Latest quarter, London boroughs, per 1,000 households
#'   ldn <- ukh_homelessness("London")
#'   ldn$ta_per_1000 <- 1000 * ldn$ta_households / ldn$area_households
#'   head(ldn[order(-ldn$ta_per_1000), c("la_name", "ta_households", "ta_per_1000")])
#' })
#' options(op)
#' }
ukh_homelessness <- function(area = NULL, from = NULL, to = NULL,
                             by = c("la", "region", "england"),
                             refresh = FALSE) {
  by <- match.arg(by)
  .no_area_for_england(area, by)
  .need_readods("MHCLG's homelessness tables")
  dr <- ukh_date_range(from, to)
  lo <- dr$from
  hi <- dr$to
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
                         .hclic_page, NULL,
                         function(path) .hclic_la_tidy(path, format(q$quarter_end, "%Y-%m")),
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
  d <- if (by == "la") .area_filter(d, area) else if (!is.null(area)) {
    d[d$region_code %in% .match_area(area, d, by), , drop = FALSE]
  } else d
  d <- d[order(d$quarter_end, d[[codes_col]]), , drop = FALSE]
  rownames(d) <- NULL
  d
}

# --- helpers --------------------------------------------------------------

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
  quarter_end <- .month_end(as.Date(paste(year, match(month, month.name), "01", sep = "-")))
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
# authority rows. `period` is the quarter's last month, "2021-06".
.hclic_la_tidy <- function(path, period = "") {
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
  # Both sheets give the households in each area. A1's are used unless it has none.
  # In the file for the quarter to June 2021 the A1 column is out of line with the
  # names, and TA1's are right. (In the file for June 2020 it is TA1 that is faulty,
  # with zeros and an older projection.)
  if (!is.null(parts$TA1)) {
    ta <- .hclic_sheet(path, sheets, "TA1", "area_households", code_re)
    other <- ta$area_households[match(d$gss_code, ta$code)]
    apart <- sum(grepl("^E0", d$gss_code) & other > 0 &
                   abs(d$area_households / other - 1) > 0.2, na.rm = TRUE)
    if (all(is.na(d$area_households)) || (apart > 5L && identical(period, "2021-06"))) {
      d$area_households <- other
    } else if (apart > 5L) {
      cli_warn(c(
        "MHCLG's file for the quarter to {period} gives {apart} councils two very different counts of households in the area.",
        "i" = "Check {.field area_households} before using it."
      ))
    }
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
  .month_end(as.Date(paste(substr(code, 1L, 4L), substr(code, 5L, 6L), "01", sep = "-")))
}
