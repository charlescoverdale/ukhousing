# The live sources against figures that their publishers print elsewhere: Land
# Registry's full HPI file, MHCLG's live tables and statistical releases, and the
# ONS workbook, all as they stood on 27 December 2026. Publishers revise recent
# figures a little, so these allow 2 per cent.

near <- function(x, y, tolerance = 0.02) expect_lt(abs(x / y - 1), tolerance)

live <- function(env = parent.frame()) {
  skip_on_cran()
  skip_if_offline("www.gov.uk")
  withr::local_options(ukhousing.cache_dir = withr::local_tempdir("ukh_live_", .local_envir = env),
                       .local_envir = env)
}

test_that("Land Registry: the House Price Index", {
  live()
  skip_if_land_registry_refuses_ci("hpi")
  uk <- quietly(ukh_hpi("United Kingdom"))
  expect_equal(min(uk$date), as.Date("1968-04-01"))
  expect_true(Sys.Date() - max(uk$date) < 120)
  near(uk$avg_price[1], 3311)
  near(uk$avg_price[uk$date == as.Date("2005-01-01")], 138759)
  near(sum(uk$sales_volume[format(uk$date, "%Y") == "2005"]), 1.1e6, 0.25)
  expect_equal(uk$hpi[uk$date == as.Date("2023-01-01")], 100)
  expect_error(quietly(ukh_hpi("Westminister")), "City of Westminster", class = "ukhousing_unknown_area")
})

test_that("Land Registry: single sales", {
  live()
  skip_if_land_registry_refuses_ci("sparql")
  d <- ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
  expect_equal(d$price, 635000)
  expect_equal(d$date, as.Date("2025-05-14"))
  expect_equal(d$category, "A")
  street <- ukh_ppd_address("E1 6AN")
  expect_true(1850000 %in% street$price)
  expect_equal(unique(street$postcode), "E1 6AN")
  expect_false(anyDuplicated(street$transaction_id) > 0)
  hpi <- ukh_sparql(paste(
    "PREFIX ukhpi: <http://landregistry.data.gov.uk/def/ukhpi/>",
    "SELECT ?p WHERE {",
    "<http://landregistry.data.gov.uk/data/ukhpi/region/united-kingdom/month/2005-01>",
    "ukhpi:averagePrice ?p }"))
  near(as.numeric(hpi$p), 138759)
})

test_that("Land Registry: the yearly files are where the package looks", {
  live()
  # The size only. A year is over 100 MB.
  url <- "https://price-paid-data.publicdata.landregistry.gov.uk/pp-2009.csv"
  resp <- ukh_perform(httr2::req_method(ukh_request(url), "HEAD"), "pp-2009.csv", ok_status = 403L)
  skip_if(httr2::resp_status(resp) == 403L && isTRUE(as.logical(Sys.getenv("CI", "false"))),
          "Land Registry refused this CI runner")
  near(as.numeric(httr2::resp_header(resp, "content-length")) / 1e6, 108, 0.05)
})

test_that("ONS: rents", {
  live()
  skip_if_not_installed("readxl")
  d <- quietly(ukh_pipr())
  expect_gte(length(unique(d$region)), 350L)
  expect_true(Sys.Date() - max(d$date) < 120)
  expect_equal(d$index[d$region == "Leeds" & d$date == as.Date("2023-01-01")], 100)
})

test_that("MHCLG: affordable homes, sales and replacements", {
  live()
  d <- quietly(ukh_affordable_supply())
  sum_of <- function(y, t = NULL) sum(d$units[d$year == y & (is.null(t) | d$tenure %in% t)])
  # Table 1000.
  near(sum_of("2024-25"), 64758)
  near(sum_of("2025-26"), 66897)
  near(sum_of("2025-26", "Social Rent"), 16583)
  # Table 678: sales of council homes.
  s <- quietly(ukh_social_sales(from = 2024, to = 2024, provider = "LA"))
  near(sum(s$units[s$disposal == "sale"]), 7990)
  n <- quietly(ukh_social_net(from = 2023, to = 2024, by = "england"))
  expect_equal(n$net > 15000 & n$net < 30000, c(TRUE, TRUE))
  r <- quietly(ukh_rtb_ratio(from = 2021, to = 2021, by = "england"))
  near(r$eligible_sales, 10967)
  near(r$replacements, 5116)
})

test_that("MHCLG: Table 1012, stock, waiting lists and homelessness", {
  live()
  skip_if_not_installed("readODS")
  p <- quietly(ukh_affordable_programme("all"))
  near(sum(p$units[p$year == "2025-26" & p$stage == "start"]), 42499)
  st <- quietly(ukh_dwelling_stock(from = 2025, to = 2025))
  expect_equal(length(unique(st$gss_code)), 296L)
  w <- quietly(ukh_waiting_list())
  expect_true(all(w$gss_code %in% lad_regions$gss_code))
  near(sum(w$households[w$year == 2025], na.rm = TRUE), 1.34e6, 0.05)
  e <- quietly(ukh_homelessness(by = "england", from = 2026))
  near(e$ta_households[e$quarter_end == as.Date("2026-06-30")], 136280)
  l <- quietly(ukh_homelessness())
  expect_equal(nrow(l), 296L)
  near(sum(l$area_households), 24.6e6, 0.05)
})

test_that("planning.data.gov.uk: records and the register", {
  live()
  register <- .planning_orgs()
  expect_gt(sum(register$group == "local-authority"), 300L)
  d <- quietly(ukh_planning("conservation-area", la = "Westminster"))
  expect_gt(nrow(d), 40L)
  sets <- ukh_planning_datasets()
  expect_true(all(c("conservation-area", "brownfield-land") %in% sets$dataset))
})
