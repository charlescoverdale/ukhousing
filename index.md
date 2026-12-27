# ukhousing

House prices, property sales, rents, planning data and social housing
statistics for the UK, from the bodies that publish them, in R.

| Source | What | Where | From |
|----|----|----|----|
| [HM Land Registry](https://landregistry.data.gov.uk/) | UK House Price Index | 405 areas: countries, regions, councils | 1968 to 2005, by area |
|  | Price Paid Data: single property sales | England and Wales | 1995 |
| [ONS](https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics) | Price Index of Private Rents and average rents | UK, by council | 2015 |
| [planning.data.gov.uk](https://www.planning.data.gov.uk/) | Conservation areas, brownfield land, listed buildings and more | England |  |
| [MHCLG](https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply) | New affordable homes | England, by council | 1991-92 |
|  | Social housing sales and demolitions |  | 1980-81 |
|  | Right to Buy replacements |  | 2012-13 |
|  | Dwellings by tenure |  | 2010 |
|  | Housing waiting lists |  | 1987 |
|  | Statutory homelessness |  | 2019 (England 1998) |

All are free and need no registration.

## Why a package?

This is some of the richest housing data anywhere, and each part comes
in its own format. Price Paid Data is a set of large CSV files with no
header row, in which a council goes by the name it had when the sale was
registered: Carlisle at first, Cumberland since 2023. The House Price
Index download returns the last 12 months unless told otherwise. MHCLG’s
tables are spreadsheets whose addresses change with every release and
whose layouts change every few years. `ukhousing` deals with that and
returns data frames.

## Installation

``` r

install.packages("ukhousing")

# The development version
# install.packages("pak")
pak::pak("charlescoverdale/ukhousing")
```

This page describes the development version. The [change
log](https://charlescoverdale.github.io/ukhousing/news/) lists what
differs from the version on CRAN.

## House prices

An area can be given by name, GSS code or Land Registry’s own short
name.
[`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
lists them all.

``` r

library(ukhousing)

uk <- ukh_hpi("United Kingdom")
range(uk$date)
#> [1] "1968-04-01" "2026-10-01"
tail(uk[c("date", "avg_price", "hpi", "pct_change_annual", "sales_volume")], 4)
#>           date avg_price   hpi pct_change_annual sales_volume
#> 700 2026-07-01    274114 105.0               2.0        70497
#> 701 2026-08-01    274460 105.2               1.4        57548
#> 702 2026-09-01    273367 104.8               1.4           NA
#> 703 2026-10-01    272566 104.5               1.1           NA
```

Sales volumes arrive two months after prices.
[`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
puts several areas side by side.

``` r

areas <- c("London", "Bristol", "Manchester", "Sunderland")
prices <- ukh_hpi_compare(areas, from = 1995)

colours <- c("#1f4e79", "#c0504d", "#4f7942", "#7f6084")
par(mar = c(2.5, 4, 2.5, 6), las = 1, bty = "n")
matplot(prices$date, prices[-1] / 1000, type = "l", lty = 1, lwd = 2, col = colours,
        xaxt = "n", xlab = "", ylab = "GBP thousand")
axis.Date(1, prices$date)
mtext(areas, side = 4, at = unlist(tail(prices[-1], 1)) / 1000, line = 0.3, col = colours)
title("Average house price, not adjusted for inflation", adj = 0, font.main = 1)
```

![Line chart of the average house price in London, Bristol, Manchester
and Sunderland since 1995](reference/figures/README-prices-1.png)

## Property sales

The first call for a year downloads its file, 110 to 240 MB. After that
a year takes seconds.

``` r

# Houses and flats sold in Manchester in 2024. Category A leaves out repossessions,
# buy-to-lets and sales to companies, as the House Price Index does.
mcr <- ukh_ppd(2024, la = "Manchester", category = "A")
nrow(mcr)
#> [1] 4998
tapply(mcr$price, mcr$property_type, median)
#>      D      F      S      T 
#> 408500 250000 282000 230000

# A council that has been reorganised includes the districts it replaced
cumbria <- ukh_ppd(2022, la = "Cumberland")
table(cumbria$district)
#> 
#>  ALLERDALE   CARLISLE   COPELAND CUMBERLAND 
#>       1474       1902       1090       1222
```

`ukh_ppd_address("E1 6AN")` finds every sale at one postcode without a
download, and
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
counts sales and prices by month, council or type of property.

## Rents

``` r

rents <- ukh_pipr("two bed")
latest <- rents[rents$date == max(rents$date), ]
latest[latest$region %in% c("London", "Wales", "Scotland", "North East"),
       c("date", "region", "rental_price_gbp", "annual_change_pct")]
#>             date     region rental_price_gbp annual_change_pct
#> 24024 2026-11-01     London             2253          3.716398
#> 28171 2026-11-01 North East              705          5.304879
#> 35893 2026-11-01   Scotland              917          1.403789
#> 45760 2026-11-01      Wales              783          3.448771
```

## Planning

``` r

conservation <- ukh_planning("conservation-area", la = "Westminster")
nrow(conservation)
#> [1] 56
head(conservation$name)
#> [1] "Regent's Park"           "Maida Vale"              "Queens Park Estate"     
#> [4] "Fisherton Street Estate" "Lisson Grove"            "Harley Street"
```

With `format = "sf"` the records come back as map data.
[`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)
lists the datasets and how many records each one holds: coverage varies
a lot between councils.

## Social housing in England

``` r

# New rented homes less sales and demolitions
net <- ukh_social_net(by = "england", from = 2019)
net[c("year", "additions", "sales_to_tenants", "other_sales", "demolitions", "net")]
#>      year additions sales_to_tenants other_sales demolitions   net
#> 1 2019-20     36781            16524        3161        4729 12367
#> 2 2020-21     31943            10116        2733        4037 15057
#> 3 2021-22     37083            15788        3087        2913 15295
#> 4 2022-23     38286            15806        2915        3224 16341
#> 5 2023-24     39276             9463        4504        3625 21684
#> 6 2024-25     40866            10058        5139        3265 22404

# Homes sold under Right to Buy, and those started or bought with the receipts
rtb <- ukh_rtb_ratio(by = "england", from = 2021)
data.frame(rtb["year"], round(rtb[c("eligible_sales", "replacements")]),
           per_sale = round(rtb$replacements_per_sale, 2))
#>      year eligible_sales replacements per_sale
#> 1 2021-22          10967         5116     0.47
#> 2 2022-23          11111         3598     0.32
#> 3 2023-24           7016         3445     0.49
#> 4 2024-25           7553         3702     0.49
#> 5 2025-26          14275         3452     0.24

# Households in temporary accommodation per 1,000 households, latest quarter
ta <- ukh_homelessness()
ta$per_1000 <- round(1000 * ta$ta_households / ta$area_households, 1)
head(ta[order(-ta$per_1000), c("quarter_end", "la_name", "ta_households", "per_1000")], 5)
#>     quarter_end     la_name ta_households per_1000
#> 288  2026-06-30      Newham          7774     61.5
#> 296  2026-06-30 Westminster          5240     50.7
#> 275  2026-06-30     Hackney          3645     32.4
#> 295  2026-06-30  Wandsworth          4468     31.1
#> 285  2026-06-30     Lambeth          4194     30.5
```

Councils are on present boundaries throughout.

## Functions

| Function | What it returns |
|----|----|
| **House prices** |  |
| [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md) | House Price Index, average prices and sales volumes for one area |
| [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md) | One measure for several areas |
| [`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md) | Monthly sales volumes for one area |
| [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md) | The areas, with their codes |
| **Property sales** |  |
| [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md), [`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md) | Single sales in a year or several, by council, postcode, price paid category and more |
| [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md) | Number of sales and prices by month, council or property type |
| [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md), [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md) | Every sale at a postcode, or one sale by its number |
| [`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md) | The path of a downloaded yearly file, or of the complete one |
| **Rents and planning** |  |
| [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md) | Private rents and their index, by bedrooms or property type |
| [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md), [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md) | Records from planning.data.gov.uk, and the datasets it has |
| **Social housing (England)** |  |
| [`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md) | New affordable homes by tenure, provider and funding |
| [`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md) | Starts and completions by programme, yearly, half-yearly or quarterly |
| [`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md) | Homes sold or demolished |
| [`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md) | New rented homes less sales and demolitions |
| [`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md), [`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md) | Homes paid for by Right to Buy receipts, and how they compare with sales |
| [`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md) | Dwellings by tenure |
| [`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md) | Households on housing registers |
| [`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md) | Homelessness assessments and temporary accommodation, by quarter |
| **Other** |  |
| [`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md) | The answer to your own query of Land Registry’s linked data |
| [`ukh_cache_info()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_cache_info.md), [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md) | The saved files |

## Saved files

Downloads are saved in `tools::R_user_dir("ukhousing", "cache")`. Once a
copy is a week old, the next call checks for a new release.
`refresh = TRUE` checks now, `options(ukhousing.cache_max_age = 30)`
waits longer, and `options(ukhousing.cache_dir = "path")` saves
elsewhere.

## Related packages

[ons](https://github.com/charlescoverdale/ons) (ONS statistics),
[boe](https://github.com/charlescoverdale/boe) (mortgage rates and
approvals), [hmrc](https://github.com/charlescoverdale/hmrc) (stamp duty
receipts), [obr](https://github.com/charlescoverdale/obr) (official
forecasts) and [inflateR](https://github.com/charlescoverdale/inflateR)
(prices in real terms).

## Issues

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/ukhousing/issues).

## Using the data

The sources publish under the [Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/),
and each function’s help page names its source. The addresses in Price
Paid Data are an exception: they include Royal Mail and Ordnance Survey
data, which may be used for personal or non-commercial purposes and to
show residential property prices, but not otherwise without permission.
See
[`?ukh_ppd`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

Contains HM Land Registry data © Crown copyright and database right
2021. This data is licensed under the Open Government Licence v3.0.
