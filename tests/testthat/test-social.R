# The extracts hold every row for five councils in seven years, and rows with no
# council. Expected values were added up from them with Python.

test_that("affordable homes add up by tenure and stage", {
  serve_fixtures()
  d <- quietly(ukh_affordable_supply("Manchester", from = "2024-25", to = "2024-25"))
  expect_equal(c(tapply(d$units, d$tenure, sum)),
               c("Affordable Rent" = 172, "Intermediate Rent" = 19, "Shared Ownership" = 220,
                 "Social Rent" = 241))
  expect_equal(unique(d$stage), "completion")
  s <- quietly(ukh_affordable_supply("E08000003", from = 2024, to = 2024, stage = "starts"))
  expect_equal(sum(s$units), 98 + 98 + 303 + 263 + 13 + 12)
  expect_equal(sum(quietly(ukh_affordable_supply("Newham", 2023, 2023,
                                                 tenure = "london affordable rent"))$units), 405)
  expect_false(anyDuplicated(d[names(d) != "units"]) > 0)
})

test_that("districts since abolished count towards the council that replaced them", {
  serve_fixtures()
  d <- quietly(ukh_affordable_supply("Cumberland", from = 2011, to = 2011))
  # Allerdale 150, Carlisle 188 and Copeland 38.
  expect_equal(sum(d$units), 376)
  expect_equal(unique(d$gss_code), "E06000063")
  expect_equal(quietly(ukh_affordable_supply("E07000028", from = 2011, to = 2011)), d)
  expect_error(quietly(ukh_affordable_supply("Carlisle")), "now part of Cumberland",
               class = "ukhousing_unknown_area")
})

test_that("sales and demolitions are read by provider and route", {
  serve_fixtures()
  d <- quietly(ukh_social_sales("Manchester", from = "2024-25", to = "2024-25"))
  total <- function(p, r) sum(d$units[d$provider == p & d$route == r])
  expect_equal(total("LA", "Sales to sitting tenants"), 136)
  expect_equal(total("PRP", "Sales to sitting tenants"), 118)
  expect_equal(total("PRP", "LCHO sales"), 53)
  expect_equal(total("PRP", "Other Sales"), 18)
  expect_equal(total("PRP", "Demolition"), 41)
  expect_equal(unique(quietly(ukh_social_sales(provider = "la"))$provider), "LA")
  expect_error(quietly(ukh_social_sales(provider = "council")), "PRP")
  # Before 2011-12 a housing association's losses have no council.
  old <- quietly(ukh_social_sales(to = "2010-11", provider = "PRP"))
  expect_true(all(is.na(old$gss_code)))
})

test_that("net change is new homes less every loss from the rented stock", {
  serve_fixtures()
  m <- quietly(ukh_social_net("Manchester", from = 2024, to = 2024))
  expect_equal(m$additions, 241 + 172)
  expect_equal(m$sales_to_tenants, 136 + 118)
  # Low-cost home ownership sales are not of rented homes.
  expect_equal(m$other_sales, 18)
  expect_equal(m$demolitions, 41)
  expect_equal(m$net, 100)
  sr <- quietly(ukh_social_net("Manchester", from = 2024, to = 2024, tenure = "Social Rent"))
  expect_equal(sr$net, 100 - 172)
})

test_that("a council's figures never come out under a region's name", {
  serve_fixtures()
  for (f in list(ukh_social_net, ukh_rtb_ratio)) {
    expect_error(quietly(f("Manchester", by = "region")), "not a region",
                 class = "ukhousing_unknown_area")
    expect_error(quietly(f("London", by = "england")), "Leave")
    nw <- quietly(f("North West", from = 2024, to = 2024, by = "region"))
    expect_equal(nw$region_code, "E12000002")
    # A region with `by = "la"` is every council in it.
    la <- quietly(f("North West", from = 2024, to = 2024))
    expect_setequal(la$gss_code, lad_regions$gss_code[lad_regions$region_name == "North West"])
  }
})

test_that("there is a row for every council and year, with zeros where nothing happened", {
  serve_fixtures()
  d <- quietly(ukh_social_net(from = 2023))
  expect_equal(nrow(d), 296L * length(unique(d$year)))
  expect_false(anyNA(d))
  s <- quietly(ukh_social_net("Isles of Scilly", from = 2023, to = 2024))
  expect_equal(s$year, c("2023-24", "2024-25"))
  expect_equal(s$additions, c(0, 0))
  expect_equal(s$sales_to_tenants[2], 1)
})

test_that("councils, regions and England agree in every year they share", {
  serve_fixtures()
  la <- quietly(ukh_social_net())
  region <- quietly(ukh_social_net(by = "region"))
  england <- quietly(ukh_social_net(by = "england"))
  cols <- c("additions", "sales_to_tenants", "other_sales", "demolitions", "net")
  sums <- function(d) as.matrix(rowsum(d[cols], d$year))
  years <- rownames(sums(la))
  expect_equal(rownames(sums(region)), years)
  # What each level adds is exactly the homes with no council or no region.
  by_year <- function(d) {
    v <- as.numeric(tapply(d$units, factor(d$year, years), sum))
    ifelse(is.na(v), 0, v)
  }
  new <- quietly(ukh_affordable_supply(tenure = .low_cost_rent))
  lost <- quietly(ukh_social_sales())
  lost <- lost[lost$route != "LCHO sales", ]
  gap <- function(big, small) unname(sums(big)[years, "net"] - sums(small)[, "net"])
  expect_equal(gap(region, la), by_year(new[is.na(new$gss_code) & !is.na(new$region_code), ]))
  expect_equal(gap(england, region),
               by_year(new[is.na(new$region_code), ]) - by_year(lost[is.na(lost$region_code), ]))
  expect_true(any(gap(region, la) != 0) && any(gap(england, region) != 0))
})

test_that("a series starts when every loss was first recorded at that level", {
  serve_fixtures()
  expect_equal(min(quietly(ukh_social_net())$year), "2011-12")
  expect_equal(min(quietly(ukh_social_net(by = "region"))$year), "2011-12")
  expect_equal(min(quietly(ukh_social_net(by = "england"))$year), "1997-98")
  expect_message(ukh_social_net(from = 1990), "councils starts in 2011-12")
  expect_error(quietly(ukh_social_net(to = 2010)), "starts in 2011-12")
  # England, 1997-98, from the extract: three rented tenures less all losses.
  e <- quietly(ukh_social_net(by = "england", from = 1997, to = 1997))
  s <- quietly(ukh_social_sales(from = 1997, to = 1997))
  expect_equal(e$demolitions, sum(s$units[s$route == "Demolition"]))
  expect_gt(e$demolitions, 1610)
})

test_that("Table 1012 gives the programme, period and tenure asked for", {
  skip_if_not_installed("readODS")
  serve_fixtures()
  h <- quietly(ukh_affordable_programme("all", "half"))
  at <- function(d, y, p, t = "Social Rent", s = "start") {
    d$units[d$year == y & d$period == p & d$tenure == t & d$stage == s]
  }
  expect_equal(at(h, "2025-26", "Oct-Mar"), 9264)
  expect_equal(at(h, "2026-27", "Apr-Sep"), 7486)
  expect_equal(sum(h$units[h$year == "2026-27" & h$stage == "start"]), 14642)
  y <- quietly(ukh_affordable_programme("all"))
  expect_equal(at(y, "2025-26", "year"), 11364)
  expect_equal(sum(y$units[y$year == "2025-26" & y$stage == "start"]), 42499)
  # A year that is not over yet has no total.
  expect_false("2026-27" %in% y$year)
  s <- quietly(ukh_affordable_programme("sahp", "half"))
  expect_equal(at(s, "2026-27", "Apr-Sep"), 2490)
  expect_equal(unique(s$programme), "SAHP 26-36")
  a <- quietly(ukh_affordable_programme("ahp", "half"))
  expect_equal(at(a, "2026-27", "Apr-Sep", s = "completion"), 3702)
  q <- quietly(ukh_affordable_programme("all", "quarter"))
  expect_equal(unique(q$status), "management information")
  expect_true(all(q$period %in% c("Apr-Jun", "Oct-Dec")))
})

test_that("a tenure row the reader does not see is reported", {
  body <- data.frame(a = c("Starts", "Starts"), b = c("Social Rent", "All Starts"), c = c("10", "25"))
  expect_warning(.t1012_check_totals(body, 3L, "x"), "do not add up")
})

test_that("financial years are read strictly", {
  expect_equal(.fy_arg("2024-25", "from"), 2024L)
  expect_equal(.fy_arg(1999, "from"), 1999L)
  expect_equal(.fy_arg("1999-00", "from"), 1999L)
  for (x in list("2024-06", "2024/25", "24-25", NA, c(2020, 2021), "2024-2025", as.Date("2024-04-01"))) {
    expect_error(.fy_arg(x, "from"), "financial year")
  }
  serve_fixtures()
  expect_error(quietly(ukh_affordable_supply(from = 2024, to = 2020)), "after")
  expect_error(quietly(ukh_affordable_supply(tenure = "Council")), "Social Rent")
})
