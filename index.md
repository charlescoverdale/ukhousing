# ukhousing

Access UK housing data from official sources in R. House prices,
individual property transactions, planning data, and rental price
indices.

## The UK has world-class housing data. It is also a mess.

The UK publishes some of the richest housing data anywhere in the world.
Every residential transaction in England and Wales since 1995 is public.
Planning applications, brownfield land registers, affordability ratios,
rental price indices, and stamp duty receipts are all available at no
cost, with long back-series, and at local authority resolution.

The catch is that this data is scattered across roughly ten
institutions, each with its own format, access pattern, and quirks:

- **HM Land Registry** publishes the UK House Price Index via a
  linked-data SPARQL endpoint plus a REST API, and Price Paid Data as
  multi-gigabyte bulk CSVs with no header row
- **planning.data.gov.uk** (Digital Land) has a clean REST API with JSON
  and GeoJSON output
- **ONS** publishes the Price Index of Private Rents as a monthly
  workbook (its Beta API copy stopped at January 2024), and
  affordability ratios only as Excel workbooks with multi-row headers
- **MHCLG** publishes housing supply data as ODS live tables whose file
  URLs change on every republication
- **HMRC** publishes Stamp Duty Land Tax statistics as ODS/XLSX
- **VOA** publishes private rental market data separately, also as ODS
- **Registers of Scotland** and **NI Land & Property Services** hold
  equivalent data for those jurisdictions in different formats

`ukhousing` wraps Land Registry’s UK HPI and Price Paid Data,
planning.data.gov.uk, and the ONS Price Index of Private Rents, and
exposes them through a consistent R interface.

## Installation

``` r

install.packages("ukhousing")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/ukhousing")
```

## Data sources covered

| Source | Coverage |
|----|----|
| [HM Land Registry](https://landregistry.data.gov.uk/) | UK HPI (405 areas) + Price Paid Data (28M+ transactions since 1995) |
| [planning.data.gov.uk](https://www.planning.data.gov.uk/) | 200+ datasets: brownfield land, local plans, listed buildings, conservation areas, article 4 directions, flood risk zones (England) |
| [ONS](https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics) | Price Index of Private Rents and average rents (UK, countries, regions and about 350 local authorities, from January 2015) |
| [MHCLG](https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply) | Affordable housing supply (from 1991-92), social housing sales and demolitions (from 1980-81) and Right to Buy sales and replacements (from 2012-13), dwelling stock by tenure (from 2010), housing waiting lists (from 1987) and statutory homelessness (quarterly from 2019; temporary accommodation in England from 1998), by local authority; Social and Affordable Homes Programme starts and completions, half-yearly (England) |

All sources are free and need no registration. A SPARQL escape hatch
([`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md))
is provided for queries the dedicated helpers don’t cover.

## Quick start

``` r

library(ukhousing)

# UK average house prices, monthly
uk <- ukh_hpi("united-kingdom", from = "2020-01-01")
head(uk)
#>        date         region  hpi avg_price pct_change_monthly pct_change_annual
#>  2020-01-01 united-kingdom 81.9    213657                0.1               1.6
#>  2020-02-01 united-kingdom 81.4    212429               -0.6               1.3
#> ...

# All Westminster flats sold in 2024
wm <- ukh_ppd(2024, la = "Westminster", property_type = "flat")
head(wm)
```

## House Price Index

Regions can be given as a Land Registry slug, a GSS code or an area
name.
[`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
lists all 405.

``` r

# The same series three ways
ukh_hpi("city-of-westminster")
ukh_hpi("E09000033")
ukh_hpi("Westminster")

# Compare prices across regions
prices <- ukh_hpi_compare(
  c("london", "manchester", "newcastle-upon-tyne"),
  measure = "avg_price",
  from = "2015-01-01"
)
plot(prices$date, prices$london, type = "l", ylim = range(prices[-1], na.rm = TRUE))
lines(prices$date, prices$manchester, col = "red")
lines(prices$date, prices$`newcastle-upon-tyne`, col = "blue")
```

## Price Paid Data

The Land Registry publishes every residential property sale in England
and Wales since 1995. The 2025 file is about 175 MB and holds about a
million transactions. The first call for a year downloads and parses it;
later calls read a parsed copy from the cache (about 2.5 seconds for a
year).

About one sale in six is category B (“additional price paid”:
repossessions, buy-to-let and other sales to companies). Land Registry’s
House Price Index leaves these out. Use `category = "A"` to do the same;
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
does by default.

``` r

# Detached houses sold in Manchester for over GBP 1m during 2024
manchester <- ukh_ppd(
  year = 2024,
  la = "Manchester",
  property_type = "detached",
  category = "A"
)
manchester[manchester$price > 1e6, c("date", "postcode", "price", "street")]

# Monthly transaction counts nationally
summary <- ukh_ppd_summary(2024, by = "month")
plot(as.Date(paste0(summary$month, "-01")), summary$n, type = "l")

# Every recorded sale at one postcode, with no bulk download
ukh_ppd_address("E1 6AN")
```

## Planning

``` r

# Conservation areas in Westminster (name, GSS code or organisation number)
ca <- ukh_planning("conservation-area", la = "Westminster")

# Brownfield register sites in Manchester, as an sf object
bf <- ukh_planning("brownfield-land", la = "Manchester", format = "sf")
```

## Social and affordable housing

New affordable homes by tenure and funding programme, Right to Buy and
other sales, demolitions, the net change in the social rented stock, the
homes funded from Right to Buy receipts, the dwelling stock by tenure,
the households on waiting lists, and statutory homelessness, for every
English local authority. Each comes from an MHCLG open-data file, found
through the GOV.UK Content API, so a new release is picked up without a
package update.

``` r

# Social Rent completions in England, by year
sr <- ukh_affordable_supply(from = "2015-16", tenure = "Social Rent")
aggregate(units ~ year, sr, sum)

# Social and Affordable Homes Programme 2026-36: starts and completions
# by tenure, half-yearly (Live Table 1012), or by local authority
sahp <- ukh_affordable_programme(period = "half")
starts <- ukh_affordable_supply(stage = "starts", from = "2025-26")
starts[grepl("SAHP", starts$funding_stream), ]

# Council homes sold under Right to Buy in Manchester
rtb <- ukh_social_sales("Manchester", provider = "LA")

# New low-cost rented homes minus sales and demolitions
ukh_social_net(by = "england", from = 2015)
#>       year additions sales_to_tenants other_sales demolitions   net
#>    2015-16     23268            17572        4700        6546 -5550
#>    ...
#>    2024-25     40866            10058        5139        3265 22404

# Right to Buy sales against the replacements funded from their receipts
ukh_rtb_ratio(by = "england", from = 2021)
#>      year eligible_sales replacements completions replacements_per_sale
#>   2021-22          10967         5116        3167                 0.47
#>   2022-23          11111         3598        3203                 0.32
#>   2023-24           7016         3445        2263                 0.49
#>   2024-25           7553         3702        2066                 0.49
#>   2025-26          14275         3452        2597                 0.24

# Households on waiting lists per 100 social homes, 31 March 2025
stock <- ukh_dwelling_stock(from = 2025, to = 2025,
                            tenure = c("Local authority", "Private registered provider"))
social <- aggregate(dwellings ~ gss_code + la_name, stock, sum)
waiting <- ukh_waiting_list(from = 2025, to = 2025)
m <- merge(social, waiting[c("gss_code", "households")])
round(100 * sum(m$households, na.rm = TRUE) / sum(m$dwellings), 1)
#> [1] 31.4

# Households in temporary accommodation: England since 1998, and the
# latest quarter by council, per 1,000 households
eng <- ukh_homelessness(by = "england", from = 1998)
la <- ukh_homelessness()
la$ta_per_1000 <- round(1000 * la$ta_households / la$area_households, 1)
head(la[order(-la$ta_per_1000), c("la_name", "ta_households", "ta_per_1000")], 3)
#>      la_name ta_households ta_per_1000
#>       Newham          7774        61.5
#>  Westminster          5240        50.7
#>      Hackney          3645        32.4
```

Local authorities are on current boundaries: homes reported by districts
since abolished (Carlisle, Mendip, Harrogate) count towards the
authority that covers the area now.

## Functions

### Land Registry

| Function | Description |
|----|----|
| [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md) | UK HPI time series for a region |
| [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md) | One measure across multiple regions |
| [`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md) | Monthly transaction volumes (shortcut) |
| [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md) | Individual property transactions |
| [`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md) | Download a bulk PPD CSV (yearly or complete) |
| [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md) | Aggregated PPD statistics |
| [`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md) | PPD across multiple years, row-bound |
| [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md) | Look up a single transaction by ID |
| [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md) | Look up transactions by postcode |

### Planning

| Function | Description |
|----|----|
| [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md) | Query planning entities (supports `format = "sf"`) |
| [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md) | List available datasets |

### ONS

| Function | Description |
|----|----|
| [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md) | Price Index of Private Rents and average rents (monthly, UK, regions and local authorities, by bedrooms or property type) |

### MHCLG (England)

| Function | Description |
|----|----|
| [`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md) | Affordable housing completions and starts by local authority, tenure, provider and funding programme |
| [`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md) | Homes England and GLA starts and completions by programme (SAHP 2026-36, AHP 2021-26, all) and tenure, yearly, half-yearly or quarterly (Live Table 1012) |
| [`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md) | Right to Buy and other sales, and demolitions, of council and housing association homes |
| [`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md) | Net change in the social rented stock by local authority, region or England |
| [`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md) | Homes started, bought and completed with Right to Buy receipts, by local authority and provider |
| [`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md) | Right to Buy sales against replacements, by local authority, region or England |
| [`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md) | Dwellings by tenure (council, housing association, other public, private) on 31 March, by local authority (Live Table 100) |
| [`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md) | Households on council housing registers on 31 March, by local authority, from 1987 (Live Table 600) |
| [`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md) | Homelessness assessments and households in temporary accommodation, quarterly, by local authority, region or England (H-CLIC) |

### Advanced

| Function | Description |
|----|----|
| [`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md) | Raw SPARQL query against Land Registry or any SPARQL endpoint |

### Helpers

| Function | Description |
|----|----|
| [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md) | All 405 UK HPI areas: slug, name, GSS code |
| [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md) | Empty the local cache |
| [`ukh_cache_info()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_cache_info.md) | Show cached files |

## Caching

Downloads are cached to `tools::R_user_dir("ukhousing", "cache")` by
default. Subsequent calls are instant. The monthly series
([`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
[`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md),
[`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md))
are fetched again once the cached copy is more than 7 days old, so new
monthly releases come through; change this with
`options(ukhousing.cache_max_age = <days>)`. The MHCLG files are checked
on the same schedule and downloaded again only when GOV.UK lists a new
release. Price Paid files are checked against Land Registry once the
cached copy is more than 7 days old and re-downloaded if Land Registry’s
copy has changed (it republishes every yearly file monthly as late
registrations arrive); the complete 5.5 GB file is only re-fetched with
`refresh = TRUE`. Override the location with
`options(ukhousing.cache_dir = "/path/to/dir")`. Use
[`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)
to remove all cached files.

## Data coverage

- UK HPI: 405 areas, from January 1995 (E&W), 2004 (Scotland), 2005
  (Northern Ireland)
- Price Paid Data: every residential sale in England and Wales since
  1995 (~28 million records)
- Planning: 200+ datasets on the England planning system, of uneven
  coverage (the `planning-application` dataset is still empty)

## Related packages

| Package | Description |
|----|----|
| [ons](https://github.com/charlescoverdale/ons) | UK Office for National Statistics data |
| [hmrc](https://github.com/charlescoverdale/hmrc) | HM Revenue and Customs data (Stamp Duty Land Tax) |
| [boe](https://github.com/charlescoverdale/boe) | Bank of England data (mortgage rates, lending) |
| [obr](https://github.com/charlescoverdale/obr) | Office for Budget Responsibility forecasts |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Inflation adjustment for real-terms house prices |
| [inflationkit](https://github.com/charlescoverdale/inflationkit) | Inflation analysis (housing component of CPI) |
| [inequality](https://github.com/charlescoverdale/inequality) | Inequality and poverty measurement |

## Issues

Report bugs or request features at [GitHub
Issues](https://github.com/charlescoverdale/ukhousing/issues).

## Keywords

UK housing, land registry, price paid data, UK HPI, planning, brownfield
land, MHCLG, housing data, house prices, property, real estate
