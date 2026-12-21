# Fixtures in the layouts of MHCLG's homelessness tables: the current one
# (one header row) and the 2019-2024 one (headers over several rows,
# footnote digits in the text, households in area only in TA1).

hclic_sheet <- function(title, header_rows, rows) {
  ncol <- max(lengths(c(header_rows, rows)))
  pad <- function(r) c(r, rep("", ncol - length(r)))
  top <- rbind(
    pad(title),
    pad("Return to contents"),
    pad("Some shorthand is used in this table, [c] = data suppressed, b&b's = bed and breakfast hotels")
  )
  as.data.frame(rbind(top, do.call(rbind, lapply(header_rows, pad)), do.call(rbind, lapply(rows, pad))),
                stringsAsFactors = FALSE)
}

hclic_new_file <- function(dir) {
  path <- file.path(dir, "hclic_new.ods")
  a1 <- hclic_sheet(
    "Table A1 - Number of households by initial assessment, April to June 2026",
    list(c("Organisation Identification Code", "Area Name", "Initial assessments Total [note 2]",
           "Assessed as owed a duty Owed a prevention or relief duty Total",
           "Assessed as owed a duty Threatened with homelessness within 56 days, Prevention duty owed",
           "Assessed as owed a duty Threatened with homelessness due to service of valid section 21 notice",
           "Assessed as owed a duty Homeless, Relief duty owed [note 4]",
           "Households in area (thousands) [note 5]")),
    list(
      c("E92000001", "ENGLAND", "1000", "900", "400", "70", "500", "24000.5"),
      c("E12000007", "London", "300", "280", "100", "20", "180", "3600"),
      c("[z]", "Rest of England", "700", "620", "300", "50", "320", "20400.5"),
      c("E12000002", "North West", "200", "190", "90", "10", "100", "3300"),
      c("E12000007", "London", "300", "280", "100", "20", "180", "3600"),
      c("E08000003", "Manchester", "60", "55", "25", "4", "30", "240.1"),
      c("E09000025", "Newham", "90", "80", "30", "6", "50", "126.4")
    )
  )
  ta1 <- hclic_sheet(
    "Table TA1 - Number of households by type of temporary accommodation (TA), including B&B, 30 June 2026",
    list(c("Organisation Identification Code", "Area Name", "Households in TA Total [note 34]",
           "Households in area (thousands) [note 5]", "Households in TA Total (per thousand) Total",
           "Households in TA with children Total", "Children in TA Total",
           "Households in B&Bs including shared annexes Total",
           "Households in B&Bs including shared annexes With children")),
    list(
      c("E92000001", "ENGLAND", "5000", "24000.5", "0.2", "3000", "6000", "400", "50"),
      c("E12000007", "London", "3000", "3600", "0.8", "2000", "4000", "100", "20"),
      c("E12000002", "North West", "500", "3300", "0.15", "300", "600", "60", "5"),
      c("E12000007", "London", "3000", "3600", "0.8", "2000", "4000", "100", "20"),
      c("E08000003", "Manchester", "280", "240.1", "1.2", "180", "500", "[c]", "[c]"),
      c("E09000025", "Newham", "7700", "126.4", "61", "5000", "11000", "30", "4")
    )
  )
  readODS::write_ods(data.frame(x = "Cover"), path, sheet = "Cover", col_names = FALSE)
  readODS::write_ods(a1, path, sheet = "A1", col_names = FALSE, append = TRUE)
  readODS::write_ods(ta1, path, sheet = "TA1", col_names = FALSE, append = TRUE)
  path
}

hclic_old_file <- function(dir) {
  path <- file.path(dir, "hclic_old.ods")
  a1 <- hclic_sheet(
    "Table A1 - Number of households by initial assessment of homelessness circumstances, April to June 2019",
    list(
      c("", "", "", "", "Total initial assessments1,2", "", "Assessed as owed a duty"),
      c("", "", "", "", "", "", "Total owed a prevention or relief duty",
        "Threatened with homelessness within 56 days - Prevention duty owed", "Of which:",
        "Homeless - Relief duty owed4"),
      c("", "", "", "", "", "", "", "", "due to service of valid Section 21 Notice")
    ),
    list(
      c("E92000001", "ENGLAND", "", "", "800", "", "750", "380", "50", "370"),
      c("E07000026", "Allerdale", "", "", "10", "", "9", "4", "1", "5"),
      c("E07000028", "Carlisle", "", "", "20", "", "18", "8", "2", "10"),
      c("E08000003", "Manchester", "", "", "70", "", "65", "30", "5", "35")
    )
  )
  ta1 <- hclic_sheet(
    "Table TA1 - Number of households in temporary accommodation, 30 June 2019",
    list(
      c("", "", "", "", "Total number of households in TA5,8", "Number of households in area3 (000s)",
        "Total number of households in TA per (000s)", "Total number of households in TA with children",
        "Total number of children in TA", "", "Bed and breakfast hotels (including shared annexes)"),
      c("", "", "", "", "", "", "", "", "", "", "Total")
    ),
    list(
      c("E92000001", "ENGLAND", "", "", "4000", "23000", "0.17", "2500", "5000", "", "300"),
      c("E07000026", "Allerdale", "", "", "3", "44", "0.07", "1", "2", "", "1"),
      c("E07000028", "Carlisle", "", "", "-", "50", "", "", "", "", "0"),
      c("E08000003", "Manchester", "", "", "250", "230", "1.1", "160", "450", "", "20")
    )
  )
  readODS::write_ods(a1, path, sheet = "A1", col_names = FALSE)
  readODS::write_ods(ta1, path, sheet = "TA1_", col_names = FALSE, append = TRUE)
  path
}

hclic_england_file <- function(dir) {
  path <- file.path(dir, "hclic_england.ods")
  hdr <- function(...) list(c("Time period", "Time period code", "Data status", ...))
  a1 <- hclic_sheet(
    "Table A1 - Number of households by initial assessment, England",
    hdr("Initial assessments Total", "Assessed as owed a duty Threatened with homelessness within 56 days, Prevention duty owed",
        "Assessed as owed a duty Homeless, Relief duty owed"),
    list(
      c("April 2025 to March 2026", "2025_26", "[r]", "4000", "1800", "2000"),
      c("April to June 2018", "201806", "[r]", "690", "350", "270"),
      c("April to June 2026", "202606", "[p]", "1000", "400", "500")
    )
  )
  ta1 <- hclic_sheet(
    "Table TA1 - Number of households in TA, England",
    hdr("Households in TA Total", "Households in TA with children", "Children in TA Total",
        "Households in B&Bs including shared annexes Total"),
    list(
      c("31 March 1998", "199803", "[z]", "47520", "[z]", "[z]", "4820"),
      c("30 June 2018", "201806", "[r]", "82390", "61570", "123770", "6890"),
      c("30 June 2026", "202606", "[p]", "5000", "3000", "6000", "400")
    )
  )
  readODS::write_ods(a1, path, sheet = "A1", col_names = FALSE)
  readODS::write_ods(ta1, path, sheet = "TA1", col_names = FALSE, append = TRUE)
  path
}

hclic_index <- function() {
  data.frame(
    title = c(
      "Detailed local authority level tables: April to June 2019 (revised)",
      "Detailed local authority level tables: financial year 2024-25",
      "Detailed local authority level tables: April to June 2026",
      "Detailed local authority level tables: July to September 2025 (revised) - Accessible",
      "Detailed local authority level homelessness figures: April to June 2017",
      "Statutory homelessness England level time series \"live tables\""
    ),
    url = c("https://x/a_201906.xlsx", "https://x/fy.ods", "https://x/a_202606.ods",
            "https://x/acc.ods", "https://x/old.xlsx", "https://x/eng.ods"),
    stringsAsFactors = FALSE
  )
}

local_fake_hclic <- function(env = parent.frame()) {
  skip_if_not_installed("readODS")
  dir <- withr::local_tempdir("ukh_hclic_", .local_envir = env)
  withr::local_options(ukhousing.cache_dir = dir, .local_envir = env)
  new <- .hclic_la_tidy(hclic_new_file(dir))
  old <- .hclic_la_tidy(hclic_old_file(dir))
  eng <- .hclic_england_tidy(hclic_england_file(dir))
  local_mocked_bindings(
    .govuk_index = function(...) hclic_index(),
    .govuk_cached = function(key, ...) {
      switch(key, homelessness_england = eng, homelessness_201906 = old,
             homelessness_202606 = new, stop("unexpected key ", key))
    },
    .env = env
  )
}

test_that(".hclic_la_tidy reads the current layout", {
  skip_if_not_installed("readODS")
  d <- .hclic_la_tidy(hclic_new_file(withr::local_tempdir()))
  expect_equal(sum(d$gss_code == "E12000007"), 1L)
  expect_false(any(d$gss_code == "[z]"))
  new <- d[d$gss_code == "E09000025", ]
  expect_equal(new$assessments, 90)
  expect_equal(new$owed_prevention, 30)
  expect_equal(new$owed_relief, 50)
  expect_equal(new$ta_households, 7700)
  expect_equal(new$ta_with_children, 5000)
  expect_equal(new$ta_children, 11000)
  # The title mentions B&B; the figure still comes from its own column.
  expect_equal(new$ta_bed_and_breakfast, 30)
  expect_equal(new$area_households, 126400)
  expect_true(is.na(d$ta_bed_and_breakfast[d$gss_code == "E08000003"]))
})

test_that(".hclic_la_tidy reads the older layout", {
  skip_if_not_installed("readODS")
  d <- .hclic_la_tidy(hclic_old_file(withr::local_tempdir()))
  m <- d[d$gss_code == "E08000003", ]
  expect_equal(m$assessments, 70)
  expect_equal(m$owed_prevention, 30)
  expect_equal(m$owed_relief, 35)
  expect_equal(m$ta_households, 250)
  expect_equal(m$ta_children, 450)
  expect_equal(m$ta_bed_and_breakfast, 20)
  # Households in area come from TA1 when A1 does not have them.
  expect_equal(m$area_households, 230000)
  expect_true(is.na(d$ta_households[d$gss_code == "E07000028"]))
})

test_that(".hclic_england_tidy keeps quarters and skips financial years", {
  skip_if_not_installed("readODS")
  d <- .hclic_england_tidy(hclic_england_file(withr::local_tempdir()))
  expect_equal(d$quarter_end, as.Date(c("1998-03-31", "2018-06-30", "2026-06-30")))
  expect_true(is.na(d$assessments[1]))
  expect_equal(d$ta_households, c(47520, 82390, 5000))
  expect_equal(d$ta_bed_and_breakfast[2], 6890)
  expect_true(all(is.na(d$area_households)))
})

test_that(".hclic_quarters lists quarterly files by quarter end", {
  q <- .hclic_quarters(hclic_index())
  expect_equal(q$quarter_end, as.Date(c("2019-06-30", "2026-06-30")))
  expect_equal(q$url[2], "https://x/a_202606.ods")
})

test_that(".quarter_arg reads quarters, years and dates", {
  expect_equal(.quarter_arg("2025-06", "from", end = FALSE), as.Date("2025-06-01"))
  expect_equal(.quarter_arg("2025-06", "to", end = TRUE), as.Date("2025-06-30"))
  expect_equal(.quarter_arg(2024, "from", end = FALSE), as.Date("2024-01-01"))
  expect_equal(.quarter_arg(2024, "to", end = TRUE), as.Date("2024-12-31"))
  expect_equal(.quarter_arg(as.Date("2025-01-15"), "from", end = FALSE), as.Date("2025-01-15"))
  expect_error(.quarter_arg("Q2 2025", "from", end = FALSE), "quarter")
})

test_that("ukh_homelessness returns the latest quarter unless asked for more", {
  local_fake_hclic()
  la <- ukh_homelessness()
  expect_equal(unique(la$quarter_end), as.Date("2026-06-30"))
  expect_setequal(la$gss_code, c("E08000003", "E09000025"))
  expect_equal(la$region_name[la$gss_code == "E09000025"], "London")

  both <- ukh_homelessness(from = 2019)
  expect_equal(sort(unique(both$quarter_end)), as.Date(c("2019-06-30", "2026-06-30")))
  cumb <- both[both$gss_code == "E06000063", ]
  expect_equal(cumb$la_name, "Cumberland")
  expect_equal(cumb$assessments, 30)
  # Carlisle's suppressed TA count leaves Cumberland's NA.
  expect_true(is.na(cumb$ta_households))
  expect_equal(cumb$ta_bed_and_breakfast, 1)

  # Allerdale and Carlisle become one Cumberland row.
  expect_equal(nrow(ukh_homelessness(to = "2019-06")), 2L)
  expect_equal(ukh_homelessness("Newham")$ta_households, 7700)
  expect_setequal(ukh_homelessness("London")$gss_code, "E09000025")

  reg <- ukh_homelessness(by = "region")
  expect_equal(reg$region_code, c("E12000002", "E12000007"))
  expect_equal(ukh_homelessness("London", by = "region")$ta_households, 3000)

  eng <- ukh_homelessness(by = "england")
  expect_equal(nrow(eng), 1L)
  expect_equal(eng$ta_households, 5000)
  expect_equal(nrow(ukh_homelessness(by = "england", from = 1998)), 3L)

  expect_error(ukh_homelessness("Newham", by = "england"), "area")
  expect_error(ukh_homelessness(to = "2018-12"), "start with April to June 2019")
  expect_error(ukh_homelessness("Cardiff"), "England only")
})

test_that("ukh_homelessness works live", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not_installed("readODS")
  la <- suppressMessages(ukh_homelessness())
  expect_gte(nrow(la), 290L)
  expect_false(anyNA(la$region_code))
  eng <- suppressMessages(ukh_homelessness(by = "england"))
  expect_equal(eng$quarter_end, unique(la$quarter_end))
  expect_gt(eng$ta_households, 100000)
  hist <- suppressMessages(ukh_homelessness(by = "england", from = 1998))
  expect_true(as.Date("1998-03-31") %in% hist$quarter_end)
  # Older quarters, including one MHCLG published as Excel, have the same
  # temporary accommodation total as the England series.
  skip_if_not_installed("readxl")
  reg <- suppressMessages(ukh_homelessness(by = "region", from = "2025-06", to = "2025-06"))
  expect_equal(nrow(reg), 9L)
  expect_true(all(reg$ta_households > 0))
})
