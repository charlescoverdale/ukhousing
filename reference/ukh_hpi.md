# UK House Price Index

Monthly average prices, the price index, price changes and the number of
sales for one area, from the UK House Price Index.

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

  One area: a name (`"Westminster"`) or a GSS code (`"E09000033"`).
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  lists all 405.

- from, to:

  First and last month to return, as a date (`"2020-01-31"`), month
  (`"2020-01"`) or year (`2020`). A date stands for its month. Leave
  both out for the whole series.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for a week,
  or for `getOption("ukhousing.cache_max_age")` days if you set that.

## Value

A data frame with one row per month, in date order:

- date:

  First day of the month.

- region:

  Land Registry's short name for the area.

- hpi:

  House price index, January 2023 = 100.

- avg_price:

  Average price, GBP. It is a geometric mean, adjusted for the mix of
  homes sold, so it is not the mean of the prices paid.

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

  `"monthly"` or `"quarterly"`, as Land Registry labels it.

A period with no data gives a warning and no rows.

## Where each series starts

|  |  |  |
|----|----|----|
| Area | Prices from | Number of sales from |
| United Kingdom | April 1968 | January 2005 |
| England, Wales | April 1968 | January 1995 |
| Scotland | April 1968 | January 2004 |
| Northern Ireland | April 1968 | January 2005 |
| Great Britain | January 2004 | January 2004 |
| England and Wales together | January 1995 | January 1995 |
| English regions | April 1968, but April 1992 for the North East, South East and East of England, and January 1995 for the North West | January 1995 |
| Counties and councils, England and Wales | January 1995 | January 1995 |
| Councils, Scotland | January 2004 | January 2004 |
| Councils, Northern Ireland | January 2005 | January 2005 |

Prices by type of property start with the number of sales; there are
none for councils in Northern Ireland. Prices by type of buyer (cash,
mortgage, first-time buyer, former owner-occupier) start in January
2012, or January 2011 for first-time buyers in Scotland; there are none
for the UK or Northern Ireland.

## Reading the figures

- Nothing is adjusted for the season or for inflation.

- Some prices are quarterly, and the same figure is repeated in each of
  the three months: Northern Ireland before 2002 and from 2005, the UK
  and Scotland before 2002, and England, Wales and the English regions
  before 1995. Northern Ireland's number of sales in a month is a third
  of the quarter's.

- `frequency` is Land Registry's own label. It also says "quarterly" for
  two series with a new figure every month: Scotland in 2002 and 2003,
  and England and Wales together from 1995 to 2001.

- Prices for areas smaller than a region are averages of three months.

- The latest two months have no number of sales, and no price for new or
  existing homes. Land Registry holds them back because many sales are
  not yet registered. Prices are revised for a year for the same reason.

- Numbers of sales are too low for much longer, and grow with each
  release. England had 45,479 sales for August 2025 when that figure
  first came out, and 69,968 a year later. For March 2025 the first
  release to show August had four fifths of the sales counted by now. So
  do not compare `sales_volume` in recent months with a year earlier.

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  london <- ukh_hpi("London", from = 2016)
  tail(london[c("date", "avg_price", "sales_volume")])
})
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
