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
`options(ukhousing.cache_max_age = <days>)`. Price Paid files are
checked against Land Registry once the cached copy is more than 7 days
old and re-downloaded if Land Registry’s copy has changed (it
republishes every yearly file monthly as late registrations arrive); the
complete 5.5 GB file is only re-fetched with `refresh = TRUE`. Override
the location with `options(ukhousing.cache_dir = "/path/to/dir")`. Use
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
