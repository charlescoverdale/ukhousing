# Fixtures in the shape MHCLG publishes: a few rows of each open-data CSV.

ahs_csv <- function(dir) {
  path <- file.path(dir, "ahs.csv")
  writeLines(c(
    "LA_code,LA_name,County_code,County_name,Metropolitan_county_code,Metropolitan_county_name,Region_code,Region_name,MSA_code,MSA_name,Rural_urban,Year,Tenure,Completions,s106,Type,Provider,Funding_stream,LAD25CD,LAD25NM,Units",
    "E08000003,Manchester,[z],[z],E11000001,Greater Manchester,E12000002,North West,[z],[z],Urban,2024-25,Social Rent,Completion,N,NB,LA,AHP 21-26,E08000003,Manchester,40",
    "E08000003,Manchester,[z],[z],E11000001,Greater Manchester,E12000002,North West,[z],[z],Urban,2024-25,Affordable Rent,Completion,Y,AQ,PRP,s106 nil grant,E08000003,Manchester,10",
    "E08000003,Manchester,[z],[z],E11000001,Greater Manchester,E12000002,North West,[z],[z],Urban,2024-25,Shared Ownership,Completion,N,NB,PRP,AHP 21-26,E08000003,Manchester,25",
    "E08000003,Manchester,[z],[z],E11000001,Greater Manchester,E12000002,North West,[z],[z],Urban,2025-26,Social Rent,Start,N,U,U,SAHP 26-36,E08000003,Manchester,30",
    "E07000028,Carlisle,[z],[z],[z],[z],E12000002,North West,[z],[z],Rural,2024-25,Social Rent,Completion,N,NB,PRP,AHP 21-26,E06000063,Cumberland,7",
    "E07000026,Allerdale,[z],[z],[z],[z],E12000002,North West,[z],[z],Rural,2024-25,Social Rent,Completion,N,NB,PRP,AHP 21-26,E06000063,Cumberland,5",
    "E08000003,Manchester,[z],[z],E11000001,Greater Manchester,E12000002,North West,[z],[z],Urban,2024-25,London Affordable Rent,Completion,N,NB,LA,GLA Other,E08000003,Manchester,0",
    "[x],LA Unknown,[z],[z],[z],[z],[x],[x],[z],[z],[x],2024-25,Social Rent,Completion,N,NB,PRP,Other Grant/Public Funding,[x],[x],3"
  ), path)
  path
}

shs_csv <- function(dir) {
  path <- file.path(dir, "shs.csv")
  writeLines(c(
    "LA_Code,LA_Name,LAD24CD,LAD24NM,LAD24TYPE,CTY24CD,CTY24NM,MCTY24CD,MCTY24NM,RGN24CD,RGN24NM,Year,Provider,Disposal Type,Disposal Detail Tier 1,Disposal Detail Tier 2,Disposal Detail Tier 3,Units",
    "E08000003,Manchester,E08000003,Manchester,E08,,,E11000001,Greater Manchester,E12000002,North West,2024-25,LA,Sale,Sales to sitting tenants,Right to Buy,Right to Buy,12",
    "E08000003,Manchester,E08000003,Manchester,E08,,,E11000001,Greater Manchester,E12000002,North West,2024-25,PRP,Sale,Other Sales,Other Sales,Other Sales,4",
    "E08000003,Manchester,E08000003,Manchester,E08,,,E11000001,Greater Manchester,E12000002,North West,2024-25,PRP,Sale,LCHO sales,LCHO sales,LCHO sales,9",
    "E08000003,Manchester,E08000003,Manchester,E08,,,E11000001,Greater Manchester,E12000002,North West,2024-25,LA,Demolition,Demolition,Demolition,Demolition,6",
    "E07000028,Carlisle,E07000028,Carlisle,E07,E10000006,Cumbria,,,E12000002,North West,2024-25,LA,Sale,Sales to sitting tenants,Right to Buy,Right to Buy,2",
    "E07000026,Allerdale,E07000026,Allerdale,E07,E10000006,Cumbria,,,E12000002,North West,2024-25,LA,Sale,Sales to sitting tenants,Right to Buy,Right to Buy,1"
  ), path)
  path
}

# Serve the fixtures through the cache layer, as if downloaded.
local_fake_social <- function(env = parent.frame()) {
  dir <- withr::local_tempdir("ukh_social_", .local_envir = env)
  withr::local_options(ukhousing.cache_dir = dir, .local_envir = env)
  ahs <- .ahs_tidy(ahs_csv(dir))
  shs <- .shs_tidy(shs_csv(dir))
  local_mocked_bindings(
    .govuk_cached = function(key, ...) if (key == "social_sales") shs else ahs,
    .env = env
  )
}

test_that(".ahs_tidy maps abolished districts to their successor and sums them", {
  d <- .ahs_tidy(ahs_csv(withr::local_tempdir()))
  cumb <- d[which(d$gss_code == "E06000063"), ]
  expect_equal(nrow(cumb), 1L)
  expect_equal(cumb$units, 12)
  expect_equal(cumb$la_name, "Cumberland")
  expect_equal(sum(d$units), 120)
  expect_true(any(is.na(d$gss_code)))
  m <- d[which(d$gss_code == "E08000003" & d$tenure == "Affordable Rent"), ]
  expect_equal(m$build, "acquisition")
  expect_true(m$s106)
  expect_equal(m$provider, "PRP")
  expect_true(is.na(d$provider[d$stage == "start"]))
})

test_that(".shs_tidy keeps the disposal breakdown and current boundaries", {
  d <- .shs_tidy(shs_csv(withr::local_tempdir()))
  expect_setequal(unique(d$gss_code), c("E08000003", "E06000063"))
  expect_equal(d$units[d$gss_code == "E06000063"], 3)
  expect_equal(d$la_name[d$gss_code == "E06000063"], "Cumberland")
  expect_setequal(unique(d$disposal), c("sale", "demolition"))
})

test_that("ukh_affordable_supply filters by stage, tenure, year and area", {
  local_fake_social()
  expect_equal(sum(ukh_affordable_supply()$units), 90)
  expect_equal(sum(ukh_affordable_supply(stage = "starts")$units), 30)
  expect_equal(sum(ukh_affordable_supply(tenure = "social rent")$units), 55)
  expect_equal(nrow(ukh_affordable_supply(from = "2025-26")), 0L)
  expect_equal(sum(ukh_affordable_supply(area = "Manchester")$units), 75)
  expect_equal(sum(ukh_affordable_supply(area = "E07000028")$units), 12)
  expect_equal(sum(ukh_affordable_supply(area = "north west")$units), 87)
  expect_error(ukh_affordable_supply(tenure = "Council"), "Unknown tenure")
  expect_error(ukh_affordable_supply(area = "Cardiff"), "England only")
  expect_error(ukh_affordable_supply(area = "Manchster"), "Did you mean")
  expect_error(ukh_affordable_supply(from = "2024/25"), "financial year")
})

test_that("ukh_social_sales filters by provider", {
  local_fake_social()
  expect_equal(sum(ukh_social_sales(provider = "la")$units), 21)
  expect_error(ukh_social_sales(provider = "HA"), "LA")
})

test_that("ukh_social_net subtracts rented-stock losses only", {
  local_fake_social()
  la <- ukh_social_net()
  man <- la[la$gss_code == "E08000003", ]
  expect_equal(man$additions, 50)
  expect_equal(man$sales_to_tenants, 12)
  expect_equal(man$other_sales, 4)
  expect_equal(man$demolitions, 6)
  expect_equal(man$net, 28)
  expect_equal(la$net[la$gss_code == "E06000063"], 12 - 3)

  eng <- ukh_social_net(by = "england")
  expect_equal(eng$year, "2024-25")
  expect_equal(eng$additions, 65)
  expect_equal(eng$net, 65 - 15 - 4 - 6)

  reg <- ukh_social_net(by = "region")
  expect_equal(reg$region_code, "E12000002")
  expect_equal(reg$additions, 62)

  expect_equal(ukh_social_net(tenure = "Social Rent", by = "england")$additions, 55)
  expect_error(ukh_social_net("Manchester", by = "england"), "area")
})

test_that(".govuk_cached reuses the cache while the attachment URL is unchanged", {
  dir <- withr::local_tempdir()
  withr::local_options(ukhousing.cache_dir = dir, ukhousing.cache_max_age = 0)
  url <- "https://assets.publishing.service.gov.uk/media/abc/file.csv"
  downloads <- 0L
  local_mocked_bindings(
    .govuk_attachment_url = function(path, pattern) url,
    ukh_download = function(url, dest, progress = TRUE) {
      downloads <<- downloads + 1L
      writeLines("a\n1", dest)
      dest
    }
  )
  tidy <- function(csv) utils::read.csv(csv)
  suppressMessages({
    .govuk_cached("k", "/p", "t", tidy)
    .govuk_cached("k", "/p", "t", tidy)
  })
  expect_equal(downloads, 1L)
  url <- "https://assets.publishing.service.gov.uk/media/def/file.csv"
  suppressMessages(.govuk_cached("k", "/p", "t", tidy))
  expect_equal(downloads, 2L)
})

test_that(".govuk_cached falls back to the cache when GOV.UK is down", {
  dir <- withr::local_tempdir()
  withr::local_options(ukhousing.cache_dir = dir, ukhousing.cache_max_age = 0)
  saveRDS(structure(data.frame(a = 1), source_url = "u"), file.path(dir, "k.rds"))
  local_mocked_bindings(.govuk_attachment_url = function(path, pattern) stop("offline"))
  expect_warning(out <- .govuk_cached("k", "/p", "t", identity), "cached copy")
  expect_equal(out$a, 1)
  expect_error(.govuk_cached("k", "/p", "t", identity, refresh = TRUE), "offline")
})

test_that(".govuk_attachment_url picks the single matching attachment", {
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(body = list(details = list(attachments = list(
      list(title = "Affordable housing supply open data", url = "https://x/a.csv"),
      list(title = "Affordable housing supply data dictionary", url = "https://x/d.docx")
    ))))
  })
  expect_equal(.govuk_attachment_url("/p", "^Affordable housing supply open data$"), "https://x/a.csv")
  expect_error(.govuk_attachment_url("/p", "^Affordable"), "found 2")
})

test_that("ukh_affordable_supply and ukh_social_net work live", {
  skip_on_cran()
  skip_if_offline()
  ahs <- ukh_affordable_supply(from = "2024-25", to = "2024-25")
  expect_gt(sum(ahs$units), 50000)
  expect_true(all(grepl("^E0", stats::na.omit(ahs$gss_code))))
  sahp <- ukh_affordable_supply(stage = "starts", from = "2025-26")
  expect_gt(sum(sahp$units[grepl("SAHP", sahp$funding_stream)]), 0)

  sales <- ukh_social_sales(from = "2024-25")
  expect_gt(sum(sales$units), 10000)
  # Every authority is a current one (the Isles of Scilly have no UK HPI).
  expect_true(all(stats::na.omit(sales$gss_code) %in% c(hpi_regions$gss_code, "E06000053")))

  eng <- ukh_social_net(by = "england", from = 2020)
  expect_true(all(eng$additions > 0))
  expect_equal(eng$net, eng$additions - eng$sales_to_tenants - eng$other_sales - eng$demolitions)
})

# --- Table 1012 --------------------------------------------------------------

# Write sheets in Table 1012's layout: title, two text rows, a header row
# starting "Type", then one row per stage and tenure.
t1012_sheet <- function(title, periods, starts, completions) {
  tenures <- c("Social Rent", "Affordable Rent", "Unknown")
  num <- function(v) suppressWarnings(as.numeric(v))
  total <- function(m) apply(m, 2, function(v) {
    if (all(is.na(num(v)))) "[z]" else as.character(sum(num(v), na.rm = TRUE))
  })
  rows <- rbind(
    cbind("Starts", tenures, "", starts),
    cbind("Starts", "All Starts", "[note 9]", t(total(starts))),
    cbind("Completions", tenures, "", completions),
    cbind("Completions", "All Completions", "", t(total(completions)))
  )
  top <- matrix("", nrow = 4, ncol = ncol(rows))
  top[1, 1] <- title
  top[2, 1] <- "This worksheet contains one table."
  top[3, 1] <- "This table contains notes."
  top[4, ] <- c("Type", "Tenure", "Notes", periods)
  as.data.frame(rbind(top, rows), stringsAsFactors = FALSE)
}

t1012_file <- function(dir, mi = FALSE) {
  path <- file.path(dir, if (mi) "mi.ods" else "t1012.ods")
  m <- function(...) matrix(as.character(c(...)), nrow = 3, byrow = TRUE)
  if (!mi) {
    all <- t1012_sheet(
      "Table 1012: Affordable Housing Starts and Completions funded by Homes England and the Greater London Authority",
      c("2009-10", "2025-26 (Apr-Sep)", "2025-26 (Oct-Mar)", "2025-26 (year total)", "2026-27 (Apr-Sep)", "2026-27 (year total)"),
      m(100, 10, 20, 30, 40, "[z]", "[z]", 5, 5, 10, 6, "[z]", 0, 1, 2, 3, 4, "[z]"),
      m(90, 8, 12, 20, 9, "[z]", "[z]", 1, 1, 2, 2, "[z]", 0, 0, 0, 0, 0, "[z]")
    )
    sahp <- t1012_sheet(
      "Table 1012: ... (2026-36 Social and Affordable Homes Programme only, including Bridge Funding)",
      c("2025-26 (Apr-Sep)", "2025-26 (Oct-Mar)", "2025-26 (year total)", "2026-27 (Apr-Sep) [note 15]", "2026-27 (year total)"),
      m(0, 7, 7, 11, "[z]", 0, 1, 1, 2, "[z]", 3, 4, 7, 5, "[z]"),
      m(0, 0, 0, 1, "[z]", 0, 0, 0, 0, "[z]", 0, 0, 0, 0, "[z]")
    )
    readODS::write_ods(data.frame(x = "Cover"), path, sheet = "Cover", col_names = FALSE)
    readODS::write_ods(all, path, sheet = "Live_Table_1012", col_names = FALSE, append = TRUE)
    readODS::write_ods(sahp, path, sheet = "Live_Table_1012_SAHP_only", col_names = FALSE, append = TRUE)
  } else {
    q <- t1012_sheet(
      "Management Information: ... (SAHP Inc Bridge Funding) [note 15]",
      "2026-27 (Apr-Jun) [note 15]",
      m(6, 1, 2), m(1, 0, 0)
    )
    readODS::write_ods(q, path, sheet = "MI_1012_(SAHP_inc_Bridge)_Q1", col_names = FALSE)
  }
  path
}

test_that(".t1012_tidy reads programmes, periods and tenures", {
  skip_if_not_installed("readODS")
  d <- .t1012_tidy(t1012_file(withr::local_tempdir()))
  expect_setequal(unique(d$programme), c("All programmes", "SAHP 26-36"))
  expect_false(any(grepl("^All ", d$tenure)))
  expect_false(anyNA(d$units))
  expect_equal(unique(d$status), "official statistics")

  a <- d[d$programme == "All programmes", ]
  expect_setequal(unique(a$year), c("2009-10", "2025-26", "2026-27"))
  expect_equal(a$period[a$year == "2009-10"][1], "year")
  expect_setequal(unique(a$period[a$year == "2025-26"]), c("Apr-Sep", "Oct-Mar", "year"))
  expect_false("year" %in% a$period[a$year == "2026-27"])
  expect_equal(sum(a$units[a$year == "2025-26" & a$period == "year" & a$stage == "start"]), 30 + 10 + 3)

  s <- d[d$programme == "SAHP 26-36", ]
  expect_equal(sum(s$units[s$year == "2026-27" & s$stage == "start"]), 11 + 2 + 5)
})

test_that(".t1012_tidy marks management information", {
  skip_if_not_installed("readODS")
  d <- .t1012_tidy(t1012_file(withr::local_tempdir(), mi = TRUE))
  expect_equal(unique(d$status), "management information")
  expect_equal(unique(d$period), "Apr-Jun")
  expect_equal(unique(d$programme), "SAHP 26-36")
})

test_that(".t1012_check_totals warns when tenures stop adding up", {
  body <- data.frame(
    a = c("Starts", "Starts", "Starts"),
    b = c("Social Rent", "Affordable Rent", "All Starts"),
    c = "",
    d = c("1", "2", "4"),
    stringsAsFactors = FALSE
  )
  expect_warning(.t1012_check_totals(body, 4L, "x"), "do not add up")
  body$d[3] <- "3"
  expect_silent(.t1012_check_totals(body, 4L, "x"))
})

test_that("ukh_affordable_programme filters by programme and period", {
  skip_if_not_installed("readODS")
  dir <- withr::local_tempdir()
  withr::local_options(ukhousing.cache_dir = dir)
  official <- .t1012_tidy(t1012_file(dir))
  mi <- .t1012_tidy(t1012_file(dir, mi = TRUE))
  local_mocked_bindings(
    .govuk_cached = function(key, ...) if (key == "social_programme_mi") mi else official
  )
  y <- ukh_affordable_programme()
  expect_equal(unique(y$programme), "SAHP 26-36")
  expect_equal(unique(y$period), "year")
  expect_equal(unique(y$year), "2025-26")
  h <- ukh_affordable_programme("all", "half")
  expect_setequal(unique(h$period), c("Apr-Sep", "Oct-Mar"))
  q <- ukh_affordable_programme(period = "quarter")
  expect_equal(unique(q$status), "management information")
  expect_equal(nrow(ukh_affordable_programme("ahp")), 0L)
  expect_error(ukh_affordable_programme("council"))
})

test_that("ukh_affordable_programme works live", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not_installed("readODS")
  s <- expect_silent(suppressMessages(ukh_affordable_programme(period = "half")))
  expect_gt(sum(s$units[s$stage == "start"]), 4000)
  a <- suppressMessages(ukh_affordable_programme("all"))
  expect_true("2009-10" %in% a$year)
  expect_true(all(c("Social Rent", "Affordable Rent") %in% a$tenure))
  # The SAHP year total matches the affordable housing supply open data.
  ahs <- suppressMessages(ukh_affordable_supply(stage = "starts", from = "2025-26", to = "2025-26"))
  sahp_year <- suppressMessages(ukh_affordable_programme())
  expect_equal(
    sum(sahp_year$units[sahp_year$year == "2025-26" & sahp_year$stage == "start"]),
    sum(ahs$units[grepl("SAHP", ahs$funding_stream)])
  )
  q <- suppressMessages(ukh_affordable_programme("all", "quarter"))
  expect_gt(nrow(q), 0L)
})
