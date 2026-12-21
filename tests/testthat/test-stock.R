# Fixtures in the layout of MHCLG Live Tables 100 and 600.

ods_sheet <- function(title, hdr, rows) {
  top <- matrix("", nrow = 3, ncol = length(hdr))
  top[1, 1] <- title
  top[2, 1] <- "This worksheet contains one table."
  as.data.frame(rbind(top, hdr, do.call(rbind, rows)), stringsAsFactors = FALSE)
}

t100_file <- function(dir) {
  path <- file.path(dir, "t100.ods")
  s2009 <- ods_sheet(
    "Table 100: Number of Dwellings by Tenure and district, England, 2009",
    c("Old ONS code", "LA Code", "Local Authority Name", "Region", "Local Authority",
      "Housing association", "Other public sector", "Private sector", "Total"),
    list(c("35UB", "A2905", "Alnwick", "NE", "1764", "694", "209", "13530.9", "16197.9"))
  )
  s2010 <- ods_sheet(
    "Table 100: Number of Dwellings by Tenure and district, England, 2010 [note 2]",
    c("ONS code", "LA code", "Local Authority Name", "Region", "Local Authority",
      "Housing association", "Other public sector [note 5]", "Private sector", "Total"),
    list(
      c("E92000001", "", "ENGLAND", "", "100", "200", "10", "1000.5", "1310.5"),
      c("E07000028", "", "Carlisle", "NW", "2", "50", "1", "400.4", "453.4"),
      c("E07000026", "", "Allerdale", "NW", "1", "40", "0", "300", "341"),
      c("E07000101", "", "Stevenage", "EE", "80", "20", "5", "200", "305"),
      c("E08000003", "", "Manchester", "NW", "17", "90", "4", "100.1", "211.1")
    )
  )
  s2025 <- ods_sheet(
    "Number of Dwellings by Tenure and district, England, 2025 [p]",
    c("Old ONS code", "New ONS code", "Area", "Local authority",
      "Private registered provider", "Other public sector [note 5]", "Private sector", "Total"),
    list(
      c("", "E92000001", "England", "98", "240", "9", "1180", "1527"),
      c("", "", "London boroughs", "", "", "", "", ""),
      c("00CC", "E08000016", "Barnsley", "10", "20", "0", "100", "130"),
      c("", "E06000063", "Cumberland", "3", "95", "1", "750", "849"),
      c("", "E07000243", "Stevenage", "70", "25", "5", "210", "310"),
      c("", "E08000003", "Manchester", "15", "100", "3", "120", "238")
    )
  )
  readODS::write_ods(data.frame(x = "Contents"), path, sheet = "Contents", col_names = FALSE)
  for (s in c("2009", "2010", "2025")) {
    sheet <- switch(s, "2009" = s2009, "2010" = s2010, "2025" = s2025)
    readODS::write_ods(sheet, path, sheet = s, col_names = FALSE, append = TRUE)
  }
  path
}

t600_file <- function(dir) {
  path <- file.path(dir, "t600.ods")
  hdr <- c("Local authority code", "Local authority", "LAD25NM", "LAD25CD", "Region code",
           "Region name", "Country", "Notes", "2021", "2022", "2023", "2024", "2026")
  la <- ods_sheet("Local Authority Data", hdr, list(
    c("E07000026", "Allerdale", "Cumberland", "E06000063", "E12000002", "North West", "England", "", "[x]", "100", "[z]", "[z]", "[z]"),
    c("E07000028", "Carlisle", "Cumberland", "E06000063", "E12000002", "North West", "England", "", "150", "200", "[z]", "[z]", "[z]"),
    c("E06000063", "Cumberland", "Cumberland", "E06000063", "E12000002", "North West", "England", "", "[z]", "[z]", "320", "330", "340"),
    c("E08000003", "Manchester", "Manchester", "E08000003", "E12000002", "North West", "England", "", "4900", "5000", "[x]", "5200", "5300"),
    c("E06000020", "Telford and Wrekin", "Telford and Wrekin", "E06000020", "E12000005", "West Midlands", "England", "[note 5]", "0", "0", "0", "[x]", "0")
  ))
  readODS::write_ods(data.frame(x = "Cover"), path, sheet = "Cover", col_names = FALSE)
  readODS::write_ods(data.frame(x = "Regional"), path, sheet = "Regional_Data", col_names = FALSE, append = TRUE)
  readODS::write_ods(la, path, sheet = "Local_Authority_Data", col_names = FALSE, append = TRUE)
  path
}

local_fake_stock <- function(env = parent.frame()) {
  skip_if_not_installed("readODS")
  dir <- withr::local_tempdir("ukh_stock_", .local_envir = env)
  withr::local_options(ukhousing.cache_dir = dir, .local_envir = env)
  stock <- .t100_tidy(t100_file(dir))
  wl <- .t600_tidy(t600_file(dir))
  local_mocked_bindings(
    .govuk_cached = function(key, ...) if (key == "waiting_list") wl else stock,
    .env = env
  )
}

test_that(".t100_tidy reads every sheet with GSS codes onto current boundaries", {
  skip_if_not_installed("readODS")
  d <- .t100_tidy(t100_file(withr::local_tempdir()))
  expect_equal(sort(unique(d$year)), c(2010L, 2025L))
  expect_setequal(unique(d$tenure), .stock_tenures)
  expect_false("E92000001" %in% d$gss_code)

  cumb <- d[d$gss_code == "E06000063" & d$year == 2010L, ]
  expect_equal(nrow(cumb), 4L)
  expect_equal(cumb$dwellings[cumb$tenure == "Local authority"], 3)
  expect_equal(sum(cumb$dwellings), 794.4)
  expect_equal(unique(cumb$la_name), "Cumberland")

  stev <- d[d$gss_code == "E07000243", ]
  expect_equal(sort(unique(stev$year)), c(2010L, 2025L))
  expect_equal(unique(stev$region_name), "East of England")

  barn <- d[d$gss_code == "E08000038", ]
  expect_equal(unique(barn$la_name), "Barnsley")
  expect_equal(unique(barn$region_code), "E12000003")
  expect_equal(sum(d$dwellings[d$year == 2025L]), 130 + 849 + 310 + 238)
})

test_that(".t600_tidy adds districts into successors and keeps missing values missing", {
  skip_if_not_installed("readODS")
  d <- .t600_tidy(t600_file(withr::local_tempdir()))
  cumb <- d[d$gss_code == "E06000063", ]
  expect_equal(cumb$year, c(2021L, 2022L, 2023L, 2024L, 2026L))
  # 2021: Allerdale not available, so Cumberland is not either.
  expect_equal(cumb$households, c(NA, 300, 320, 330, 340))
  expect_equal(unique(cumb$la_name), "Cumberland")
  expect_true(is.na(d$households[d$gss_code == "E08000003" & d$year == 2023L]))
  expect_equal(d$households[d$gss_code == "E06000020" & d$year == 2026L], 0)
  expect_equal(unique(d$region_name[d$gss_code == "E06000020"]), "West Midlands")
})

test_that("ukh_dwelling_stock filters by tenure, year and area", {
  local_fake_stock()
  # Three councils in 2010 and four in 2025, four tenures each.
  expect_equal(nrow(ukh_dwelling_stock()), (3L + 4L) * 4L)
  la <- ukh_dwelling_stock(tenure = "local authority")
  expect_equal(unique(la$tenure), "Local authority")
  expect_equal(sort(unique(ukh_dwelling_stock(from = 2015)$year)), 2025L)
  expect_equal(sort(unique(ukh_dwelling_stock(from = "2024-25")$year)), 2025L)
  expect_equal(sort(unique(ukh_dwelling_stock(to = "2009-10")$year)), 2010L)
  expect_setequal(unique(ukh_dwelling_stock(area = "North West")$gss_code), c("E06000063", "E08000003"))
  expect_equal(unique(ukh_dwelling_stock(area = "E07000028")$gss_code), "E06000063")
  expect_error(ukh_dwelling_stock(tenure = "Council"), "Unknown tenure")
  expect_error(ukh_dwelling_stock(from = "2015/16"), "year")
})

test_that("ukh_waiting_list filters by year and area", {
  local_fake_stock()
  expect_equal(sum(ukh_waiting_list(from = 2026)$households), 340 + 5300 + 0)
  expect_equal(nrow(ukh_waiting_list("Manchester")), 5L)
  expect_equal(unique(ukh_waiting_list("E07000028")$gss_code), "E06000063")
  expect_error(ukh_waiting_list("Cardiff"), "England only")
})

test_that("ukh_dwelling_stock and ukh_waiting_list work live", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not_installed("readODS")
  st <- suppressMessages(ukh_dwelling_stock())
  expect_true(2010L %in% st$year)
  latest <- st[st$year == max(st$year), ]
  expect_gte(length(unique(latest$gss_code)), 290L)
  expect_false(anyNA(st$region_code))
  social <- latest$tenure %in% c("Local authority", "Private registered provider")
  share <- sum(latest$dwellings[social]) / sum(latest$dwellings)
  expect_gt(share, 0.1)
  expect_lt(share, 0.25)

  wl <- suppressMessages(ukh_waiting_list())
  expect_true(1987L %in% wl$year)
  expect_false(anyNA(wl$region_code))
  expect_gt(sum(wl$households[wl$year == max(wl$year)], na.rm = TRUE), 500000)
  expect_true(all(wl$gss_code %in% lad_regions$gss_code))
})
