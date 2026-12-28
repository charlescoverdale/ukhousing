# Build the UK HPI region lookup stored in R/sysdata.rda.
#
# Slugs and English names come from the Land Registry SPARQL endpoint (every
# ukhpi:Region). GSS codes come from the UK HPI full file, because the
# owl:sameAs links on the endpoint cover fewer than half the regions and
# still carry pre-reorganisation codes for nine of them (Sheffield E08000019,
# Buckinghamshire E10000002, ...). Those are kept in `old_code`, so that lists of
# codes from before the changes still work.
#
# Run it from the package root when Land Registry adds an area, which the weekly live
# test reports: Rscript data-raw/hpi_regions.R

sparql <- function(query) {
  resp <- httr2::request("http://landregistry.data.gov.uk/landregistry/query") |>
    httr2::req_headers(Accept = "text/csv") |>
    httr2::req_body_form(query = query) |>
    httr2::req_perform()
  utils::read.csv(text = httr2::resp_body_string(resp), stringsAsFactors = FALSE)
}

regions <- sparql('
PREFIX ukhpi: <http://landregistry.data.gov.uk/def/ukhpi/>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX owl: <http://www.w3.org/2002/07/owl#>
SELECT ?region ?label ?gss WHERE {
  ?region a ukhpi:Region ; rdfs:label ?label .
  FILTER(lang(?label) = "en" || lang(?label) = "")
  OPTIONAL {
    ?region owl:sameAs ?gss .
    FILTER(STRSTARTS(STR(?gss), "http://statistics.data.gov.uk/id/statistical-geography/"))
  }
}')
regions$slug <- sub(".*/region/", "", regions$region)
regions$sparql_gss <- sub(".*/", "", regions$gss)

# Latest full file: try this month and the previous five.
months <- format(seq(as.Date(format(Sys.Date(), "%Y-%m-01")), by = "-1 month",
                     length.out = 6), "%Y-%m")
full <- NULL
for (m in months) {
  url <- sprintf(paste0("https://publicdata.landregistry.gov.uk/market-trend-data/",
                        "house-price-index-data/UK-HPI-full-file-%s.csv"), m)
  full <- tryCatch(utils::read.csv(url, stringsAsFactors = FALSE, encoding = "UTF-8")[, c("RegionName", "AreaCode")],
                   error = function(e) NULL, warning = function(w) NULL)
  if (!is.null(full)) break
}
stopifnot(!is.null(full))
# Names carry stray whitespace ("King's Lynn and West Norfolk ").
full$RegionName <- trimws(full$RegionName)
regions$label <- trimws(regions$label)
full <- unique(full)

m <- match(tolower(regions$label), tolower(full$RegionName))
stopifnot(!anyNA(m), !anyDuplicated(regions$slug))
regions$gss_code <- full$AreaCode[m]

tier_of <- function(code) {
  p <- substr(code, 1L, 3L)
  ifelse(p %in% c("K02", "K03", "K04", "E92", "W92", "S92", "N92"), "country",
  ifelse(p == "E12", "region",
  # Metropolitan counties (E11) and Inner and Outer London (E13) sit between
  # the English regions and local authorities, like the shire counties.
  ifelse(p %in% c("E10", "E11", "E13"), "county", "la")))
}

hpi_regions <- data.frame(
  slug = regions$slug,
  name = regions$label,
  gss_code = regions$gss_code,
  tier = tier_of(regions$gss_code),
  stringsAsFactors = FALSE
)
tier_order <- match(hpi_regions$tier, c("country", "region", "county", "la"))
hpi_regions <- hpi_regions[order(tier_order, hpi_regions$name), ]
rownames(hpi_regions) <- NULL

old <- regions$sparql_gss[match(hpi_regions$slug, regions$slug)]
hpi_regions$old_code <- ifelse(!is.na(old) & nzchar(old) & old != hpi_regions$gss_code, old, NA)

# R/sysdata.rda also holds the table made by data-raw/ppd_districts.R.
sys <- new.env()
load("R/sysdata.rda", envir = sys)
assign("hpi_regions", hpi_regions, envir = sys)
save(list = c("hpi_regions", "ppd_districts"), envir = sys, file = "R/sysdata.rda",
     compress = "bzip2", version = 2)
