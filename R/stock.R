# Dwelling stock by tenure and housing waiting lists (England), from MHCLG
# live tables.

.stock_page <- "/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants"
.stock_title <- "^Table 100: number of dwellings by tenure and district"
.waiting_page <- "/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies"
.waiting_title <- "^Table 600: number of households on local authority housing registers"

.stock_tenures <- c("Local authority", "Private registered provider",
                    "Other public sector", "Private sector")

#' Dwelling stock by tenure in England
#'
#' Homes in each English council's area on 31 March, by tenure, since 2010, from
#' MHCLG's Live Table 100. Council homes (`"Local authority"`) and housing
#' association homes (`"Private registered provider"`) make up the social stock.
#'
#' * Private sector stock is what is left when the other tenures are taken from an
#'   estimate of all homes, rolled forward from the Census. It is not exact to the
#'   last home, and the latest four years are provisional until the next Census.
#' * Housing association stock includes bedspaces in hostels and the like, which
#'   puts it about 60,000 to 87,000 above MHCLG's Tables 104 and 109.
#' * For a few councils in 2012 to 2018 MHCLG's published total is not the sum of
#'   its tenures: Cheshire East in 2013 differs by about 5,600.
#' * Councils are on present boundaries. Districts abolished since are added to the
#'   council that replaced them.
#'
#' @inheritParams ukh_affordable_supply
#' @param from,to First and last year: `2015` is 31 March 2015, and so is
#'   `"2014-15"`.
#' @param tenure Tenures to keep: `"Local authority"`, `"Private registered
#'   provider"`, `"Other public sector"` or `"Private sector"`, in upper or lower
#'   case.
#'
#' @return A data frame with `year`, `gss_code`, `la_name`, `region_code`,
#'   `region_name`, `tenure` and `dwellings`. Needs the \pkg{readODS} package.
#'
#' @source Ministry of Housing, Communities and Local Government, Live Table 100.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants}
#'
#' @seealso [ukh_waiting_list()] for households on housing registers.
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   stock <- ukh_dwelling_stock("Manchester", from = 2020)
#'   tapply(stock$dwellings, stock[c("year", "tenure")], sum)
#'
#'   # Social housing share of all homes in England
#'   eng <- ukh_dwelling_stock(from = 2025)
#'   social <- eng$tenure %in% c("Local authority", "Private registered provider")
#'   sum(eng$dwellings[social]) / sum(eng$dwellings)
#' })
#' options(op)
#' }
ukh_dwelling_stock <- function(area = NULL, from = NULL, to = NULL,
                               tenure = NULL, refresh = FALSE) {
  .need_readods("MHCLG's Table 100")
  d <- .govuk_cached("dwelling_stock", .stock_page, .stock_title,
                     .t100_tidy, refresh = refresh, ext = ".ods")
  if (!is.null(tenure)) {
    d <- d[tolower(d$tenure) %in% .match_values(tenure, d$tenure, "tenure"), , drop = FALSE]
  }
  d <- d[.year_filter(d$year, from, to), , drop = FALSE]
  d <- .area_filter(d, area)
  rownames(d) <- NULL
  d
}

#' Households on housing waiting lists in England
#'
#' Households on each English council's housing register (its waiting list for social
#' housing) since 1987, from MHCLG's Live Table 600.
#'
#' A register is not a count of households in need:
#'
#' * Councils decide who may join and how often to remove people who no longer need
#'   to move. The Localism Act 2011 let them restrict who qualifies. Changes over
#'   time and differences between councils partly reflect that.
#' * A household can be on more than one register, so England's total counts some
#'   more than once. Council tenants waiting for a transfer are left out; tenants of
#'   other social landlords are not.
#' * The date is 31 March from 2019 and 1 April before. Figures before 2012 are less
#'   reliable.
#' * Telford and Wrekin has had no register since March 2021. Epping Forest changed
#'   what it counts in 2022-23.
#' * MHCLG's estimates for councils that did not report are included. Where it made
#'   none the value is `NA`.
#' * Councils are on present boundaries. Districts abolished since are added to the
#'   council that replaced them.
#'
#' @inheritParams ukh_dwelling_stock
#'
#' @return A data frame with `year`, `gss_code`, `la_name`, `region_code`,
#'   `region_name` and `households`. Needs the \pkg{readODS} package.
#'
#' @source Ministry of Housing, Communities and Local Government, Live Table 600.
#'   \url{https://www.gov.uk/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies}
#'
#' @family social housing
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   wl <- ukh_waiting_list(from = 2015)
#'   aggregate(households ~ year, wl, sum)
#'
#'   head(ukh_waiting_list("London", from = 2025))
#' })
#' options(op)
#' }
ukh_waiting_list <- function(area = NULL, from = NULL, to = NULL,
                             refresh = FALSE) {
  .need_readods("MHCLG's Table 600")
  d <- .govuk_cached("waiting_list", .waiting_page, .waiting_title,
                     .t600_tidy, refresh = refresh, ext = ".ods")
  d <- d[.year_filter(d$year, from, to), , drop = FALSE]
  d <- .area_filter(d, area)
  rownames(d) <- NULL
  d
}

# --- helpers --------------------------------------------------------------

.need_readods <- function(what) {
  if (!requireNamespace("readODS", quietly = TRUE)) {
    cli_abort("The {.pkg readODS} package is required to read {what}.", call = NULL)
  }
}

# Snapshot years (stock on 31 March 2015 is 2015). A financial year
# "2014-15" means its last day, so 2015.
.year_filter <- function(years, from, to) {
  lo <- if (is.null(from)) -Inf else .year_arg(from, "from")
  hi <- if (is.null(to)) Inf else .year_arg(to, "to")
  if (lo > hi) cli_abort("{.arg from} is after {.arg to}.", call = NULL)
  years >= lo & years <= hi
}

.year_arg <- function(x, name) {
  if (length(x) != 1L || is.na(x) || !.is_fy(as.character(x))) {
    cli_abort("{.arg {name}} must be a year, such as {.val 2015}, or a financial year, {.val 2014-15}.",
              call = NULL)
  }
  x <- as.character(x)
  .fy_start(x) + as.integer(nchar(x) == 7L)
}

# Read one sheet of a live table as text, with no header.
.read_ods_text <- function(path, sheet) {
  x <- suppressMessages(readODS::read_ods(
    path, sheet = sheet, col_names = FALSE, col_types = NA, as_tibble = FALSE
  ))
  x[] <- lapply(x, as.character)
  x
}

.ods_layout_error <- function(what) {
  cli_abort(c(
    "Could not read {what}.",
    "i" = "Its layout may have changed. Please report this at {.url https://github.com/charlescoverdale/ukhousing/issues}."
  ), class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
}

# Add rows of districts since abolished into their successor. `units` is
# NA where the value is not available, and so is the successor's total for
# that year.
.to_current <- function(d) {
  current <- .lad_current(d$gss_code)
  moved <- !is.na(d$gss_code) & current != d$gss_code
  d$la_name[moved] <- lad_successors$la_name[match(d$gss_code[moved], lad_successors$old_code)]
  d$gss_code <- current
  d <- .add_regions(d)
  .collapse_units(d)
}

# Current names and regions from the package's district table; districts
# it does not know keep the name and region (if any) given in the file.
.add_regions <- function(d) {
  hit <- match(d$gss_code, lad_regions$gss_code)
  known <- !is.na(hit)
  d$la_name[known] <- lad_regions$la_name[hit[known]]
  if (is.null(d$region_code)) d$region_code <- NA_character_
  if (is.null(d$region_name)) d$region_name <- NA_character_
  d$region_code[known] <- lad_regions$region_code[hit[known]]
  d$region_name[known] <- lad_regions$region_name[hit[known]]
  d
}

# Live Table 100 has one sheet per year (31 March). Each has a header row
# with the tenure columns and "Total", and a column of GSS codes. Sheets
# without GSS codes (2009) are skipped.
.t100_tidy <- function(path) {
  sheets <- grep("^[0-9]{4}$", readODS::list_ods_sheets(path), value = TRUE)
  out <- list()
  for (sh in sheets) {
    x <- .read_ods_text(path, sh)
    head_row <- which(apply(x, 1L, function(r) any(trimws(r) == "Total", na.rm = TRUE)))
    is_code <- function(v) grepl("^E0[6-9][0-9]{6}$", v)
    n_codes <- vapply(x, function(v) sum(is_code(v)), integer(1L))
    if (length(head_row) != 1L || max(n_codes) == 0L) next
    code_col <- which.max(n_codes)
    hdr <- tolower(trimws(gsub("\\[note [0-9]+\\]", "", unname(unlist(x[head_row, ])))))
    cols <- c(
      "Local authority" = match("local authority", hdr),
      "Private registered provider" = which(hdr %in% c("private registered provider", "housing association"))[1],
      "Other public sector" = match("other public sector", hdr),
      "Private sector" = match("private sector", hdr)
    )
    if (anyNA(cols)) .ods_layout_error(paste0("MHCLG's Table 100 (", sh, ")"))
    body <- x[is_code(x[[code_col]]), , drop = FALSE]
    name_col <- which(hdr %in% c("area", "local authority name"))[1]
    for (t in names(cols)) {
      out[[length(out) + 1L]] <- data.frame(
        year = as.integer(sh),
        gss_code = body[[code_col]],
        la_name = if (is.na(name_col)) NA_character_ else trimws(body[[name_col]]),
        tenure = t,
        units = suppressWarnings(as.numeric(body[[cols[[t]]]])),
        stringsAsFactors = FALSE
      )
    }
  }
  if (!length(out)) .ods_layout_error("MHCLG's Table 100")
  d <- .to_current(do.call(rbind, out))
  names(d)[names(d) == "units"] <- "dwellings"
  d <- d[c("year", "gss_code", "la_name", "region_code", "region_name", "tenure", "dwellings")]
  d <- d[order(d$year, d$gss_code, match(d$tenure, .stock_tenures)), , drop = FALSE]
  rownames(d) <- NULL
  d
}

# Live Table 600, sheet Local_Authority_Data: one row per district as it
# was, with its current district (LADnnCD) and region, and a column per
# year. "[z]" marks years a district did not exist; "[x]" a value that is
# not available.
.t600_tidy <- function(path) {
  sheets <- readODS::list_ods_sheets(path)
  sh <- grep("^Local.?Authority", sheets, value = TRUE, ignore.case = TRUE)
  if (length(sh) != 1L) .ods_layout_error("MHCLG's Table 600")
  x <- .read_ods_text(path, sh)
  head_row <- which(apply(x, 1L, function(r) any(grepl("^LAD[0-9]{2}CD$", r))))
  if (length(head_row) != 1L) .ods_layout_error("MHCLG's Table 600")
  hdr <- trimws(gsub("\\[note [0-9]+\\]", "", unname(unlist(x[head_row, ]))))
  body <- x[seq.int(head_row + 1L, nrow(x)), , drop = FALSE]
  names(body) <- hdr
  body <- body[grepl("^E0", body[[grep("^LAD[0-9]{2}CD$", hdr)[1]]]), , drop = FALSE]
  la <- .lad_cols(body)
  year_cols <- grep("^[0-9]{4}$", hdr, value = TRUE)
  reg_code <- grep("^region code$", hdr, ignore.case = TRUE)
  reg_name <- grep("^region name$", hdr, ignore.case = TRUE)
  if (!length(year_cols) || length(reg_code) != 1L || length(reg_name) != 1L) {
    .ods_layout_error("MHCLG's Table 600")
  }
  reg_code <- body[[reg_code]]
  reg_name <- body[[reg_name]]
  d <- data.frame(
    year = rep(as.integer(year_cols), each = nrow(body)),
    gss_code = la$gss_code,
    la_name = la$la_name,
    region_code = reg_code,
    region_name = reg_name,
    raw = unlist(body[year_cols], use.names = FALSE),
    stringsAsFactors = FALSE
  )
  d <- d[!is.na(d$raw) & d$raw != "[z]", , drop = FALSE]
  d$units <- suppressWarnings(as.numeric(d$raw))
  d$raw <- NULL
  d <- .to_current(d)
  names(d)[names(d) == "units"] <- "households"
  d <- d[order(d$year, d$gss_code), , drop = FALSE]
  rownames(d) <- NULL
  d
}
