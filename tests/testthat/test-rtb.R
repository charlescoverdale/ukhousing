# Fixtures in the shape of MHCLG's Right to Buy open-data CSVs.

rtb_repl_csv <- function(dir, extra = character(0L)) {
  path <- file.path(dir, "rtb_repl.csv")
  writeLines(c(
    '"LA_Code","la_name","RGN25CD","RGN25NM","LAD25CD","LAD25NM","Year","Provider","Replacement_Type_1","Replacement_Type_2","Units"',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","LA","Starts and Acquisitions","Starts",5',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","LA","Starts and Acquisitions","Acquisitions",3',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","HE/GLA","Starts and Acquisitions","Starts",2',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","LA","Completions","Completions",4',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2016-17","LA","Starts and Acquisitions","Unknown Starts or Acquisitions",6',
    '"E06000028","Bournemouth","E12000009","South West","E06000058","Bournemouth, Christchurch and Poole","2024-25","LA","Starts and Acquisitions","Acquisitions",1',
    '"E06000029","Poole","E12000009","South West","E06000058","Bournemouth, Christchurch and Poole","2024-25","LA","Starts and Acquisitions","Acquisitions",2',
    extra
  ), path)
  path
}

rtb_sales_csv <- function(dir) {
  path <- file.path(dir, "rtb_sales.csv")
  writeLines(c(
    '"LA_Code","la_name","RGN25CD","RGN25NM","LAD25CD","LAD25NM","Year","Eligible_Sale_Type_1","Eligible_Sale_Type_2","Units"',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","All Eligible Sales","Right to Buy",20',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","All Eligible Sales","Shared Ownership",0.5',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2016-17","All Eligible Sales","Unknown",30',
    '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2010-11","All Eligible Sales","Unknown",50',
    '"E08000007","Stockport","E12000002","North West","E08000007","Stockport","2024-25","All Eligible Sales","Right to Buy",10'
  ), path)
  path
}

local_fake_rtb <- function(env = parent.frame()) {
  dir <- withr::local_tempdir("ukh_rtb_", .local_envir = env)
  withr::local_options(ukhousing.cache_dir = dir, .local_envir = env)
  repl <- .rtb_repl_tidy(rtb_repl_csv(dir))
  sales <- .rtb_sales_tidy(rtb_sales_csv(dir))
  local_mocked_bindings(
    .govuk_cached = function(key, ...) if (key == "rtb_sales") sales else repl,
    .env = env
  )
}

test_that(".rtb_repl_tidy labels types and sums merged districts", {
  d <- .rtb_repl_tidy(rtb_repl_csv(withr::local_tempdir()))
  expect_equal(sum(d$units), 23)
  expect_setequal(unique(d$type), c("start", "acquisition", "completion", "start or acquisition"))
  bcp <- d[d$gss_code == "E06000058", ]
  expect_equal(nrow(bcp), 1L)
  expect_equal(bcp$units, 3)
  expect_equal(bcp$region_name, "South West")
})

test_that(".rtb_repl_tidy warns about a replacement type it does not know", {
  dir <- withr::local_tempdir()
  extra <- '"E08000003","Manchester","E12000002","North West","E08000003","Manchester","2024-25","LA","Starts and Acquisitions","Conversions",9'
  expect_warning(d <- .rtb_repl_tidy(rtb_repl_csv(dir, extra)), "Conversions")
  expect_equal(d$units[d$type == "conversions"], 9)
})

test_that(".rtb_sales_tidy keeps fractional sales", {
  d <- .rtb_sales_tidy(rtb_sales_csv(withr::local_tempdir()))
  expect_equal(sum(d$units), 110.5)
  expect_true("Shared Ownership" %in% d$type)
})

test_that("ukh_rtb_replacements filters by year, provider and area", {
  local_fake_rtb()
  expect_equal(sum(ukh_rtb_replacements()$units), 23)
  expect_equal(sum(ukh_rtb_replacements(from = "2024-25")$units), 17)
  expect_equal(sum(ukh_rtb_replacements(provider = "he/gla")$units), 2)
  expect_equal(sum(ukh_rtb_replacements(area = "E06000028")$units), 3)
  expect_equal(sum(ukh_rtb_replacements(area = "South West")$units), 3)
  expect_error(ukh_rtb_replacements(provider = "PRP"), "HE/GLA")
  expect_error(ukh_rtb_replacements(area = "Cardiff"), "England only")
})

test_that("ukh_rtb_ratio sets replacements against eligible sales", {
  local_fake_rtb()
  eng <- ukh_rtb_ratio(by = "england")
  expect_equal(eng$year, c("2016-17", "2024-25"))
  expect_equal(eng$eligible_sales, c(30, 30.5))
  expect_equal(eng$replacements, c(6, 13))
  expect_equal(eng$completions, c(0, 4))
  expect_equal(eng$replacements_per_sale, c(6 / 30, 13 / 30.5))

  la <- ukh_rtb_ratio()
  expect_equal(nrow(la), 3L * 2L)
  stock <- la[la$gss_code == "E08000007" & la$year == "2024-25", ]
  expect_equal(stock$replacements, 0)
  expect_equal(stock$replacements_per_sale, 0)
  bcp <- la[la$gss_code == "E06000058" & la$year == "2024-25", ]
  expect_equal(bcp$replacements, 3)
  expect_true(is.na(bcp$replacements_per_sale))

  reg <- ukh_rtb_ratio(by = "region")
  expect_setequal(unique(reg$region_name), c("North West", "South West"))
  expect_equal(sum(reg$replacements), sum(eng$replacements))

  # A council with sales but no replacements gets zeros, not an error.
  s <- ukh_rtb_ratio("Stockport")
  expect_equal(s$eligible_sales, c(0, 10))
  expect_equal(s$replacements, c(0, 0))

  expect_equal(nrow(ukh_rtb_ratio("Manchester", from = 2020)), 1L)
  expect_error(ukh_rtb_ratio("Manchester", by = "england"), "area")
  expect_error(ukh_rtb_ratio(to = "2011-12"), "no year in common")
})

test_that("ukh_rtb_replacements and ukh_rtb_ratio work live", {
  skip_on_cran()
  skip_if_offline()
  repl <- suppressMessages(ukh_rtb_replacements())
  expect_true("2012-13" %in% repl$year)
  expect_setequal(unique(repl$provider), c("LA", "HE/GLA"))
  expect_true(all(repl$type %in% c("start", "acquisition", "start or acquisition", "completion")))
  expect_true(all(repl$gss_code %in% c(hpi_regions$gss_code, "E06000053")))

  eng <- suppressMessages(ukh_rtb_ratio(by = "england"))
  la <- suppressMessages(ukh_rtb_ratio())
  # Local authorities add up to England.
  totals <- rowsum(la[c("eligible_sales", "replacements", "completions")], la$year)
  expect_equal(unname(as.matrix(totals)),
               unname(as.matrix(eng[c("eligible_sales", "replacements", "completions")])))
  # MHCLG revises past years in each release, so check scale, not values.
  expect_gt(sum(eng$eligible_sales), 100000)
  expect_gt(sum(eng$replacements), 40000)
})
