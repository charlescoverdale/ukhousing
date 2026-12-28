# Build the table of Price Paid district names stored in R/sysdata.rda.
#
# Every Price Paid record keeps the name its district had when the sale was
# registered. Somerset's sales registered before April 2023 are under Mendip, Sedgemoor, South
# Somerset, Taunton Deane, West Somerset, and Somerset West and Taunton. This
# table maps every district name to the council that covers the area now, so that
# ukh_ppd(la = "Somerset") can find them.
#
# No official list does this for the names Land Registry uses, so the match is
# made on postcodes: a postcode's council today is the district on its sales
# since 2024. A district is given to the council that holds most of its sales.
# `share` says how much that is.
#
# Reads the full 1995 and 2024 files (140 and 163 MB) and the first 5 MB of
# every other year (about 29,000 sales each, in no particular order). Set
# UKHOUSING_RAW to a folder to keep them.
#
# Run it from the package root when councils have been reorganised, after
# hpi_regions.R: Rscript data-raw/ppd_districts.R

pkgload::load_all(".", quiet = TRUE)
raw <- Sys.getenv("UKHOUSING_RAW", tempfile("ppd_"))
dir.create(raw, showWarnings = FALSE, recursive = TRUE)
years <- 1995:2026

fetch <- function(year, whole) {
  file <- file.path(raw, paste0(if (whole) "full" else "", year, ".csv"))
  if (!file.exists(file)) {
    req <- httr2::request(sprintf(
      "https://price-paid-data.publicdata.landregistry.gov.uk/pp-%d.csv", year))
    req <- httr2::req_user_agent(req, "ukhousing R package data-raw")
    if (!whole) req <- httr2::req_headers(req, Range = "bytes=0-4999999")
    httr2::req_perform(req, path = file)
    Sys.sleep(1)
  }
  lines <- readLines(file, encoding = "UTF-8", warn = FALSE)
  if (!whole) lines <- lines[-length(lines)]  # cut off part way
  d <- utils::read.csv(text = lines, header = FALSE, quote = "\"", comment.char = "",
                       colClasses = c(rep("NULL", 3), "character", rep("NULL", 8),
                                      "character", rep("NULL", 3)))
  names(d) <- c("postcode", "district")
  d[nzchar(d$postcode), ]
}

# --- Each postcode's council now ----------------------------------------------

top <- function(group, value) {
  n <- as.data.frame(table(group = group, value = value), stringsAsFactors = FALSE)
  n <- n[n$Freq > 0, ]
  n <- n[order(n$group, -n$Freq), ]
  n$share <- n$Freq / ave(n$Freq, n$group, FUN = sum)
  n
}
recent <- rbind(fetch(2024, TRUE), fetch(2025, FALSE), fetch(2026, FALSE))
districts_now <- sort(unique(recent$district))
key <- paste(recent$postcode, recent$district, sep = "|")
n <- table(key)
pd <- data.frame(postcode = sub("\\|.*", "", names(n)), district = sub(".*\\|", "", names(n)),
                 n = as.integer(n))
pd <- pd[order(pd$postcode, -pd$n), ]
now <- pd[!duplicated(pd$postcode), ]

# --- Every district name, and where its sales are now -------------------------

first <- fetch(1995, TRUE)
first$year <- 1995L
later <- do.call(rbind, lapply(setdiff(years, 1995), function(y) {
  d <- fetch(y, FALSE)
  d$year <- rep(y, nrow(d))
  d
}))
all <- rbind(first, later)
all$now <- now$district[match(all$postcode, now$postcode)]
seen <- tapply(all$year, all$district, max)

# Districts abolished by 1998 are judged on all their sales of 1995. For the
# others 1995 is left out: York and several unitary authorities took parts of
# their neighbours in April 1996 and the neighbours kept their names.
early <- names(seen)[seen <= 1999 & !names(seen) %in% districts_now]
use <- all[!is.na(all$now) &
             ifelse(all$district %in% early, all$year == 1995, all$year >= 1997), ]
moved <- top(use$district, use$now)
best <- moved[!duplicated(moved$group), ]

out <- data.frame(district = names(seen), stringsAsFactors = FALSE)
out$current <- out$district %in% districts_now
hit <- match(out$district, best$group)
out$now <- ifelse(out$current, out$district, best$value[hit])
out$share <- ifelse(out$current, 1, round(best$share[hit], 3))

# Names on one or a few records with no match by postcode.
print(out[is.na(out$now), ])
print(table(all$district[all$district %in% out$district[is.na(out$now)]]))
by_hand <- c("DWYFOR" = "GWYNEDD", "BRYHER" = "ISLES OF SCILLY",
             "ST MARY'S" = "ISLES OF SCILLY", "CARDIGANSHIRE" = "CEREDIGION")
blank <- is.na(out$now)
out$now[blank] <- by_hand[out$district[blank]]
out$share[blank] <- NA
stopifnot(!anyNA(out$now), all(out$now %in% districts_now))

# --- Codes and names of the councils ------------------------------------------

councils <- hpi_regions[grepl("^(E0|W0)", hpi_regions$gss_code), c("gss_code", "name")]
names(councils)[2] <- "la_name"
# The one council with no House Price Index.
councils <- rbind(councils, data.frame(gss_code = "E06000053", la_name = "Isles of Scilly"))
district_key <- function(x) {
  x <- .area_key(x)
  same <- c("wrekin" = "telford and wrekin", "rhondda cynon taff" = "rhondda cynon taf")
  ifelse(x %in% names(same), same[x], x)
}
i <- match(district_key(districts_now), district_key(councils$la_name))
print(data.frame(district = districts_now[is.na(i)]))
print(councils[!seq_len(nrow(councils)) %in% i, ])
stopifnot(!anyNA(i), !anyDuplicated(i))

j <- match(out$now, districts_now)
ppd_districts <- data.frame(
  district = out$district,
  gss_code = councils$gss_code[i[j]],
  la_name = councils$la_name[i[j]],
  current = out$current,
  share = out$share,
  stringsAsFactors = FALSE
)
ppd_districts <- ppd_districts[order(ppd_districts$gss_code, !ppd_districts$current,
                                     ppd_districts$district), ]
rownames(ppd_districts) <- NULL
stopifnot(!anyDuplicated(ppd_districts$district),
          sum(ppd_districts$current) == nrow(councils))

cat(nrow(ppd_districts), "names,", sum(!ppd_districts$current), "of them no longer used\n")
print(ppd_districts[!is.na(ppd_districts$share) & ppd_districts$share < 0.975, ])

# For the help page: councils that took a sizeable part of a district that
# kept its name, by their sales of 1995.
f <- all[all$year == 1995 & !is.na(all$now), ]
f$home <- ppd_districts$la_name[match(f$district, ppd_districts$district)]
f$is <- ppd_districts$la_name[match(f$now, ppd_districts$district)]
lost <- top(f$is, ifelse(f$home == f$is, "own", f$district))
print(lost[lost$value != "own" & lost$share > 0.025, c("group", "value", "share")])

ppd_districts <- ppd_districts[c("district", "gss_code", "current")]
sys <- new.env()
load("R/sysdata.rda", envir = sys)
assign("ppd_districts", ppd_districts, envir = sys)
save(list = c("hpi_regions", "ppd_districts"), envir = sys, file = "R/sysdata.rda",
     compress = "bzip2", version = 2)
