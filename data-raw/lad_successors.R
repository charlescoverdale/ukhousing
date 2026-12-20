# Build the local authority successor table stored in R/sysdata.rda.
#
# Maps GSS codes of English local authority districts that have been
# abolished or recoded to the district that covers them now, so that series
# published on different boundary vintages join on one code. The social
# housing sales open data, for example, still carries the Cumbria, North
# Yorkshire and Somerset districts abolished in April 2023 and the Barnsley
# and Sheffield codes replaced in 2024.
#
# Source: the affordable housing supply open data, which reports each row's
# authority as it was (LA_code) and as it is now (LAD25CD), plus the old
# codes in the UK HPI region table. Run from the package root after
# data-raw/hpi_regions.R: Rscript data-raw/lad_successors.R

pkgload::load_all(".", quiet = TRUE)

page <- "/government/statistical-data-sets/live-tables-on-affordable-housing-supply"
url <- ukhousing:::.govuk_attachment_url(page, "^Affordable housing supply open data$")
ahs <- utils::read.csv(url, stringsAsFactors = FALSE, na.strings = c("", "[x]", "[z]"))

pairs <- unique(ahs[!is.na(ahs$LA_code) & !is.na(ahs$LAD25CD) & ahs$LA_code != ahs$LAD25CD,
                    c("LA_code", "LAD25CD", "LAD25NM")])
stopifnot(!anyDuplicated(pairs$LA_code))

# Old codes the HPI table knows (Barnsley E08000016 -> E08000038, ...).
hpi <- ukhousing:::hpi_regions
aliases <- ukhousing:::hpi_gss_aliases
la_alias <- aliases[substr(names(aliases), 1L, 3L) %in% c("E06", "E07", "E08", "E09")]
extra <- data.frame(
  LA_code = names(la_alias),
  LAD25CD = hpi$gss_code[match(la_alias, hpi$slug)],
  LAD25NM = hpi$name[match(la_alias, hpi$slug)],
  stringsAsFactors = FALSE
)
extra <- extra[!extra$LA_code %in% pairs$LA_code & extra$LA_code != extra$LAD25CD, ]

lad_successors <- rbind(pairs, extra)
names(lad_successors) <- c("old_code", "gss_code", "la_name")
lad_successors <- lad_successors[order(lad_successors$old_code), ]
rownames(lad_successors) <- NULL
stopifnot(!anyDuplicated(lad_successors$old_code),
          !any(lad_successors$old_code %in% lad_successors$gss_code))

sys <- new.env()
if (file.exists("R/sysdata.rda")) load("R/sysdata.rda", envir = sys)
assign("lad_successors", lad_successors, envir = sys)
save(list = ls(sys), envir = sys, file = "R/sysdata.rda", compress = "bzip2")
