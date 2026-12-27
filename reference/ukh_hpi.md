# UK House Price Index

Monthly house prices, the price index, price changes and sales volumes
for the UK, its countries and regions, and local authorities, from the
UK House Price Index on HM Land Registry's linked data service.

## Usage

``` r
ukh_hpi(region, from = NULL, to = NULL, refresh = FALSE)
```

## Source

HM Land Registry, Registers of Scotland, Land and Property Services
Northern Ireland and the Office for National Statistics, UK House Price
Index.
<https://www.gov.uk/government/publications/about-the-uk-house-price-index>

## Arguments

- region:

  The area: a name (`"Westminster"`), a GSS code (`"E09000033"`) or Land
  Registry's own short name (`"city-of-westminster"`).
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  lists all 405.

- from, to:

  First and last month to return, as a date (`"2020-01-31"`), month
  (`"2020-01"`) or year (`2020`). The month that contains the date is
  included. With neither, the whole series is returned.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for up to
  `getOption("ukhousing.cache_max_age", 7)` days.

## Value

A data frame with one row per month, in date order:

- date:

  First day of the month.

- region:

  Land Registry's short name for the area.

- hpi:

  House price index, January 2023 = 100.

- avg_price:

  Average price, GBP. This is a mix-adjusted figure, not the mean of the
  prices paid.

- pct_change_monthly, pct_change_annual:

  Change in the price, per cent.

- sales_volume:

  Number of sales.

- avg_price_detached, avg_price_semi, avg_price_terraced,
  avg_price_flat:

  Average price by type of property, GBP.

- avg_price_cash, avg_price_mortgage, avg_price_new_build,
  avg_price_existing, avg_price_first_time_buyer,
  avg_price_former_owner:

  Average price by type of buyer and by age of the property, GBP.

- frequency:

  `"monthly"` or `"quarterly"`.

## Where each series starts

|  |  |  |
|----|----|----|
| Area | Prices from | Sales volumes from |
| United Kingdom | April 1968 | January 2005 |
| England, Wales | April 1968 | January 1995 |
| Scotland | April 1968 | January 2004 |
| Northern Ireland | April 1968 | January 2005 |
| English regions | April 1968, but April 1992 for the North East, South East and East of England, and January 1995 for the North West | January 1995 |
| Counties and local authorities, England and Wales | January 1995 | January 1995 |
| Local authorities, Scotland | January 2004 | January 2004 |
| Local authorities, Northern Ireland | January 2005 | January 2005 |

Prices by type of property start with the sales volumes; there are none
for local authorities in Northern Ireland. Prices by type of buyer
(cash, mortgage, first-time buyer, former owner-occupier) start in
January 2012, or January 2011 for first-time buyers in Scotland; there
are none for the UK or Northern Ireland.

## Reading the figures

- Some prices are quarterly, and the same figure is repeated in each of
  the three months: Northern Ireland, the UK before 2002, England, Wales
  and the English regions before 1995, and Scotland before 2004.
  `frequency` says which. Northern Ireland's sales volume in a month is
  a third of the quarter's.

- Prices for areas smaller than a region are averages of three months.

- The latest two months have no sales volume or new-build price. Land
  Registry holds them back because many sales are not yet registered.
  The latest prices are revised for the same reason.

## See also

Other house price index:
[`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md),
[`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  # The UK since 1968
  uk <- ukh_hpi("united-kingdom")
  range(uk$date)

  # London since 2016
  london <- ukh_hpi("London", from = 2016)
  tail(london[c("date", "avg_price", "sales_volume")])
})
#> ℹ Downloading the UK House Price Index for "united-kingdom".
#> ℹ Downloading the UK House Price Index for "london".
#>           date avg_price sales_volume
#> 125 2026-05-01    549606         5291
#> 126 2026-06-01    553980         5527
#> 127 2026-07-01    552902         6195
#> 128 2026-08-01    553650         4711
#> 129 2026-09-01    545815           NA
#> 130 2026-10-01    536220           NA
options(op)
# }
```
