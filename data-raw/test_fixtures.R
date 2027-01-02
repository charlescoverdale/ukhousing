# Cut the test extracts in tests/testthat/fixtures out of the published files.
#
# Run from the package root:
#
#   UKHOUSING_RAW=<folder> Rscript data-raw/test_fixtures.R
#
# The folder holds hpi/<slug>.csv, pp/full2024.csv, pp/2021.csv, pipr.xlsx and
# planning_organisations.json, all as published. Every extract is rows of a real file as
# published, with these exceptions: the addresses in the Price Paid records are cut
# down to town, council and postcode sector ("E1 4AA" for every postcode in E1 4),
# and the register of planning organisations keeps only the fields the package reads.
#
# Needs openxlsx.

pkgload::load_all(".", quiet = TRUE)
raw <- Sys.getenv("UKHOUSING_RAW")
stopifnot(dir.exists(raw))
out <- function(name) file.path("tests", "testthat", "fixtures", name)
dir.create(out(""), showWarnings = FALSE)
src <- function(name) {
  path <- file.path(raw, name)
  stopifnot(file.exists(path))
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
for (s in c("united-kingdom", "leeds", "northern-ireland")) {
  x <- readLines(src(file.path("hpi", paste0(s, ".csv"))), encoding = "UTF-8")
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
                       comment.char = "", col.names = .ppd_columns)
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
orgs <- jsonlite::fromJSON(src("planning_organisations.json"), simplifyVector = FALSE)$organisations
orgs <- orgs[c("local-authority", "national-park-authority", "development-corporation",
               "local-resilience-forum")]
orgs <- lapply(orgs, function(g) lapply(g, function(o) {
  o[intersect(c("entity", "name", "statistical-geography", "end-date"), names(o))]
}))
write_lines(as.character(jsonlite::toJSON(list(organisations = orgs), auto_unbox = TRUE)),
            "planning_organisations.json")

# --- ONS rents ----------------------------------------------------------------
x <- as.data.frame(readxl::read_excel(src("pipr.xlsx"), sheet = "Table 1", col_names = FALSE,
                                      col_types = "text", .name_repair = "minimal"))
names(x) <- paste0("c", seq_along(x))
serial <- as.numeric(as.Date(c("2015-01-01", "2016-01-01", "2023-01-01", "2026-08-01", "2026-09-01",
                               "2026-10-01", "2026-11-01")) - as.Date("1899-12-30"))
places <- c("United Kingdom", "Northern Ireland", "Leeds", "Lothian", "Belfast BRMA", "London")
keep <- c(1:3, which(x$c1 %in% as.character(serial) & x$c3 %in% places))
openxlsx::write.xlsx(list("Table 1" = x[keep, ]), out("pipr.xlsx"), colNames = FALSE, overwrite = TRUE)

