# Cut the test extracts in tests/testthat/fixtures out of the published files.
#
# Run from the package root:
#
#   UKHOUSING_RAW=<folder> Rscript data-raw/test_fixtures.R
#
# The folder holds MHCLG's files under their own names, hpi/<slug>.csv,
# pp/full2024.csv, pp/2021.csv, pipr.xlsx and planning_organisations.json. Files
# that are missing are downloaded. Every extract is rows of a real file as
# published, with these exceptions: the addresses in the Price Paid records are cut
# down to town, council and postcode sector ("E1 4AA" for every postcode in E1 4),
# and the register of planning organisations keeps only the fields the package reads.
#
# Needs readODS, readxl and openxlsx.

pkgload::load_all(".", quiet = TRUE)
raw <- Sys.getenv("UKHOUSING_RAW")
stopifnot(dir.exists(raw))
out <- function(name) file.path("tests", "testthat", "fixtures", name)
dir.create(out(""), showWarnings = FALSE)
src <- function(name, url = NULL) {
  path <- file.path(raw, name)
  if (!file.exists(path)) {
    stopifnot(!is.null(url))
    dir.create(dirname(path), showWarnings = FALSE)
    ukh_download(url, path)
    Sys.sleep(1)
  }
  path
}
write_lines <- function(x, name) {
  con <- file(out(name), "wb")
  on.exit(close(con))
  writeLines(enc2utf8(x), con, sep = "\n", useBytes = TRUE)
}

# --- House Price Index --------------------------------------------------------
# Around every date at which something changes: the first months, the start of
# sales volumes, the move from quarterly to monthly prices, and the latest months.
months <- c("1968-04", "1968-05", "1994-11", "1994-12", "1995-01", "1995-02",
            "2001-12", "2002-01", "2003-12", "2004-01", "2004-12", "2005-01",
            "2011-12", "2012-01", "2023-01", format(seq(as.Date("2025-06-01"), by = "month",
                                                       length.out = 17), "%Y-%m"))
for (s in c("united-kingdom", "northern-ireland", "leeds")) {
  x <- readLines(src(file.path("hpi", paste0(s, ".csv")), .hpi_csv_url(s)), encoding = "UTF-8")
  period <- vapply(strsplit(gsub('"', "", x), ",", fixed = TRUE), `[`, "", 4L)
  write_lines(x[c(TRUE, period[-1] %in% months)], paste0("hpi_", s, ".csv"))
}

# --- Price Paid ---------------------------------------------------------------
# Postcode districts that share a first letter, councils whose official name is not
# the name in the data, and districts that Somerset replaced.
ppd <- function(file, pick, name) {
  x <- readLines(file, encoding = "UTF-8", warn = FALSE)
  x <- x[grepl("\"$", x)]  # the first 5 MB of a year may stop part way through a line
  d <- utils::read.csv(text = x, header = FALSE, quote = "\"", colClasses = "character",
                       comment.char = "", col.names = .ppd_cols)
  d <- d[pick(d), ]
  d$paon <- "1"
  d$saon <- d$street <- d$locality <- ""
  d$postcode <- sub("[A-Z]{2}$", "AA", d$postcode)
  d <- d[order(d$date, d$transaction_id), ]
  write_lines(do.call(paste, c(lapply(d, function(v) paste0('"', v, '"')), sep = ",")), name)
}
first <- function(group, n) stats::ave(seq_along(group), group, FUN = seq_along) <= n
ppd(src("pp/full2024.csv"), function(d) {
  area <- sub(" .*", "", d$postcode)
  east <- grepl("^E(1|1W|2|10|11|14|17|18)$", area)
  council <- d$district %in% c(
    "CITY OF WESTMINSTER", "CITY OF BRISTOL", "CITY OF KINGSTON UPON HULL", "HEREFORDSHIRE",
    "ST HELENS", "WREKIN", "RHONDDA CYNON TAFF", "BOURNEMOUTH, CHRISTCHURCH AND POOLE",
    "SOMERSET", "COUNTY DURHAM", "SWALE"
  )
  # Some of each council, some of each kind, a sale with no postcode.
  (east & first(paste(area, east), 5)) |
    (council & first(paste(d$district, d$category, d$property_type), 2)) |
    (d$postcode == "" & first(d$postcode, 3))
}, "pp-2024.csv")
ppd(src("pp/2021.csv"), function(d) {
  d$district %in% c("MENDIP", "SEDGEMOOR", "SOUTH SOMERSET", "SOMERSET WEST AND TAUNTON",
                    "NORTH SOMERSET", "SWALE") & first(d$district, 6)
}, "pp-2021.csv")

# --- Planning organisations ---------------------------------------------------
orgs <- jsonlite::fromJSON(
  src("planning_organisations.json", paste0(.planning_base, "/organisation.json")),
  simplifyVector = FALSE
)$organisations
orgs <- orgs[c("local-authority", "national-park-authority", "development-corporation",
               "local-resilience-forum")]
orgs <- lapply(orgs, function(g) lapply(g, function(o) {
  o[intersect(c("entity", "name", "statistical-geography", "end-date"), names(o))]
}))
write_lines(as.character(jsonlite::toJSON(list(organisations = orgs), auto_unbox = TRUE)),
            "planning_organisations.json")

# --- GOV.UK pages -------------------------------------------------------------
# The title and address of every file on the pages, decoys included.
pages <- lapply(stats::setNames(nm = c(.ahs_page, .shs_page, .stock_page, .waiting_page, .hclic_page)),
                function(p) {
  path <- file.path(raw, paste0("page_", sub("^.*live-tables-on-", "", p), ".json"))
  if (!file.exists(path)) {
    writeBin(httr2::resp_body_raw(httr2::req_perform(ukh_request(paste0(.govuk_content_api, p)))), path)
    Sys.sleep(1)
  }
  lapply(jsonlite::fromJSON(path, simplifyVector = FALSE)$details$attachments, `[`, c("title", "url"))
})
write_lines(as.character(jsonlite::toJSON(pages, auto_unbox = TRUE)), "govuk_pages.json")

# --- MHCLG open data ----------------------------------------------------------
gov <- function(page, file) {
  path <- file.path(raw, file)
  if (!file.exists(path)) {
    att <- .govuk_attachments(page)
    src(file, att$url[basename(att$url) == utils::URLencode(file)][1L])
  }
  path
}
keep_la <- c("Manchester", "Newham", "Cumberland", "Somerset", "Isles of Scilly")
years <- c("1996-97", "1997-98", "2010-11", "2011-12", "2023-24", "2024-25", "2025-26")
cut_csv <- function(path, keep, name) {
  x <- readLines(path, encoding = "UTF-8", warn = FALSE)
  d <- utils::read.csv(text = x, colClasses = "character", check.names = FALSE)
  stopifnot(nrow(d) == length(x) - 1L)
  write_lines(x[c(TRUE, keep(d))], name)
}
la_col <- function(d) d[[grep("^LAD[0-9]{2}NM$", names(d))]]
no_la <- function(d) !grepl("^E0", d[[grep("^LAD[0-9]{2}CD$", names(d))]])
cut_csv(gov(.ahs_page, "AHS_199192_to_202526_open_data.csv"), function(d) {
  d$Year %in% years & (la_col(d) %in% keep_la | no_la(d))
}, "affordable_supply.csv")
cut_csv(gov(.shs_page, "SHSD_Open_Data_1980_2025.csv"), function(d) {
  # Housing associations' demolitions were first recorded by council in 2011-12.
  first_year <- d$Year == "2011-12" & d$Provider == "PRP" & d[["Disposal Type"]] == "Demolition"
  first_year | (d$Year %in% years & (la_col(d) %in% keep_la | no_la(d)))
}, "social_sales.csv")
cut_csv(gov(.shs_page, "Right_to_Buy_sales_open_data.csv"),
        function(d) la_col(d) %in% keep_la, "rtb_sales.csv")
cut_csv(gov(.shs_page, "Right_to_Buy_replacements_open_data.csv"),
        function(d) la_col(d) %in% keep_la, "rtb_replacements.csv")

# --- MHCLG spreadsheets -------------------------------------------------------
# Whole when small. Otherwise the rows above the data and a few rows of data.
invisible(file.copy(gov(.ahs_page, "Live_Table_1012.ods"), out("table_1012.ods"), overwrite = TRUE))
invisible(file.copy(gov(.ahs_page, "AH_Q1_2026-27_MI.ods"), out("table_1012_mi.ods"), overwrite = TRUE))

write_book <- function(sheets, name) {
  path <- out(name)
  unlink(path)
  for (i in seq_along(sheets)) {
    x <- sheets[[i]]
    x[is.na(x)] <- ""
    readODS::write_ods(x, path, sheet = names(sheets)[i], col_names = FALSE, append = i > 1L)
  }
}
cut_sheet <- function(path, sheet, keep) {
  x <- .read_sheet_text(path, sheet)
  code <- "^(E[0-9]{8}|[0-9]{6})$"
  col <- which.max(vapply(x, function(v) sum(grepl(code, v)), integer(1L)))
  top <- seq_len(which(grepl(code, x[[col]]))[1L] - 1L)
  x[c(top, setdiff(which(x[[col]] %in% keep), top)), , drop = FALSE]
}
codes <- c(
  "E92000001", sprintf("E1200000%d", 1:9),
  "E08000003", "E09000025", "E07000026", "E07000028", "E07000029", "E06000063", "E06000064",
  "E07000187", "E07000188", "E07000189", "E07000246", "E06000066", "E06000053", "E08000016",
  "E08000038",
  # Rows out of line with their names on one sheet of the June 2021 file, and those
  # with an old projection or none on one sheet of the June 2020 file.
  "E06000047", "E08000026", "E07000163", "E07000226", "E09000008", "E07000096", "E07000107",
  "E06000015", "E07000035", "E08000017", "E06000059", "E07000108", "E08000027", "E07000143",
  "E07000225", "E09000001", "E07000073", "E07000155", "E09000033"
)
# For the stock and waiting lists, every district that makes up a council or none.
whole <- c("E92000001", "E08000003", "E09000025", "E07000026", "E07000028", "E07000029",
           "E06000063", sprintf("E0700%04d", c(187:191, 246)), "E06000066", "E06000053",
           "E08000016", "E08000038", "E06000049", "E06000020")
t100 <- gov(.stock_page, "LiveTable100.ods")
write_book(lapply(c("2009" = "2009", "2010" = "2010", "2013" = "2013", "2025" = "2025"), function(s) {
  if (s == "2009") utils::head(.read_ods_text(t100, s), 12L) else cut_sheet(t100, s, whole)
}), "table_100.ods")
t600 <- gov(.waiting_page, "Live_Table_600.ods")
write_book(list(Local_Authority_Data = cut_sheet(t600, "Local_Authority_Data", whole)), "table_600.ods")

hclic <- function(file, name) {
  path <- gov(.hclic_page, file)
  sheets <- .sheet_names(path)
  use <- stats::setNames(nm = grep("^(A1|TA1)_?$", sheets, value = TRUE))
  cut <- lapply(use, function(s) cut_sheet(path, s, codes))
  if (grepl("xlsx$", name)) {
    openxlsx::write.xlsx(cut, out(name), colNames = FALSE, overwrite = TRUE)
  } else {
    write_book(cut, name)
  }
}
hclic("DetailedLA_201906_revised.xlsx", "homelessness_201906.xlsx")
hclic("Detailed_LA_202006_Revised_Fixed.ods", "homelessness_202006.ods")
hclic("DetailedLA_202106_revised_corrected.ods", "homelessness_202106.ods")
hclic("StatutoryHomelessness_Apr-Jun2026_DetailedLocalAuthorityData_202606.ods", "homelessness_202606.ods")
eng <- gov(.hclic_page, "StatutoryHomelessness_EnglandTimeSeries_Apr-Jun2026_202606.ods")
periods <- c("199803", "201806", "201906", "202006", "202106", "202606")
write_book(lapply(c(A1 = "A1", TA1 = "TA1"), function(s) {
  x <- .read_ods_text(eng, s)
  col <- which.max(vapply(x, function(v) sum(grepl("^[0-9]{6}$", v)), integer(1L)))
  first <- which(grepl("^[0-9]{4}", x[[col]]))[1L]
  # The financial-year row is there to be skipped.
  x[c(seq_len(first), which(x[[col]] %in% periods)), , drop = FALSE]
}), "homelessness_england.ods")

# --- ONS rents ----------------------------------------------------------------
pipr <- src("pipr.xlsx", if (!file.exists(file.path(raw, "pipr.xlsx"))) .pipr_xlsx_url())
x <- as.data.frame(readxl::read_excel(pipr, sheet = "Table 1", col_names = FALSE,
                                      col_types = "text", .name_repair = "minimal"))
names(x) <- paste0("c", seq_along(x))
serial <- as.numeric(as.Date(c("2015-01-01", "2016-01-01", "2023-01-01", "2026-08-01", "2026-09-01",
                               "2026-10-01", "2026-11-01")) - as.Date("1899-12-30"))
places <- c("United Kingdom", "Northern Ireland", "Leeds", "Lothian", "Belfast BRMA", "London")
keep <- c(1:3, which(x$c1 %in% as.character(serial) & x$c3 %in% places))
openxlsx::write.xlsx(list("Table 1" = x[keep, ]), out("pipr.xlsx"), colNames = FALSE, overwrite = TRUE)

# --- An extract must read as the whole file does ------------------------------
same <- function(tidy, whole, part, by, value) {
  a <- tidy(part)
  b <- tidy(whole)
  i <- match(do.call(paste, a[by]), do.call(paste, b[by]))
  stopifnot(nrow(a) > 0L, !anyNA(i))
  for (v in value) stopifnot(identical(a[[v]], b[[v]][i]))
  cat(basename(part), nrow(a), "rows agree with the whole file\n")
}
f <- names(.hclic_measures)
june <- function(p) function(path) .hclic_la_tidy(path, p)
same(june("2019-06"), file.path(raw, "DetailedLA_201906_revised.xlsx"), out("homelessness_201906.xlsx"), "gss_code", f)
same(june("2020-06"), file.path(raw, "Detailed_LA_202006_Revised_Fixed.ods"), out("homelessness_202006.ods"), "gss_code", f)
same(june("2021-06"), file.path(raw, "DetailedLA_202106_revised_corrected.ods"), out("homelessness_202106.ods"), "gss_code", f)
same(june("2026-06"), file.path(raw, "StatutoryHomelessness_Apr-Jun2026_DetailedLocalAuthorityData_202606.ods"),
     out("homelessness_202606.ods"), "gss_code", f)
same(.hclic_england_tidy, eng, out("homelessness_england.ods"), "quarter_end", f)
same(.t100_tidy, t100, out("table_100.ods"), c("year", "gss_code", "tenure"), "dwellings")
same(.t600_tidy, t600, out("table_600.ods"), c("year", "gss_code"), "households")
read_pipr <- function(path) .pipr_tidy(as.data.frame(readxl::read_excel(
  path, sheet = "Table 1", skip = 2, col_types = "text", .name_repair = "minimal")))
same(read_pipr, pipr, out("pipr.xlsx"), c("date", "region"),
     c("gss_code", "index", "annual_change_pct", "rental_price_gbp"))
print(file.size(list.files(out(""), full.names = TRUE)) |> stats::setNames(list.files(out(""))))
