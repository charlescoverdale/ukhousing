# Private rents

Average rents, the rent index and the change in rents each month since
January 2015, from the Office for National Statistics' Price Index of
Private Rents. These have been official statistics since 20 May 2026.
Before that the ONS called them official statistics in development, as
the cover of its workbook still did in December 2026.

## Usage

``` r
ukh_pipr(property = "all", refresh = FALSE)
```

## Source

Office for National Statistics, Price Index of Private Rents, UK:
monthly price statistics.
<https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics>

## Arguments

- property:

  The series to return: `"all"` (default), a number of bedrooms
  (`"one bed"`, `"two bed"`, `"three bed"`, `"four or more bed"`) or a
  type of property (`"detached"`, `"semidetached"`, `"terraced"`,
  `"flat maisonette"`).

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for a week,
  or for `getOption("ukhousing.cache_max_age")` days if you set that.

## Value

A data frame with a row for each area and month:

- date:

  First day of the month.

- gss_code, region:

  Code and name of the area.

- parent_region:

  Region or country it is in. `NA` for the UK, Great Britain, the
  countries and the English regions.

- index:

  Rent index, January 2023 = 100.

- monthly_change_pct, annual_change_pct:

  Change in the index, per cent.

- rental_price_gbp:

  Average monthly rent, GBP.

Figures that the ONS does not publish are `NA`.

## Areas

The UK, Great Britain, the four countries, the English regions, and
local areas. In England and Wales these are councils: all but the City
of London and the Isles of Scilly, which have no figures. In Scotland
(18) and Northern Ireland (8) they are rental market areas, which do not
always match councils. The ONS gives Northern Ireland's rental market
areas no code, so `gss_code` is `NA` for them: pick them by `region`.

## Reading the figures

- Rents cover both new and existing tenancies. Scotland's have been
  mainly for homes newly advertised, though the Scottish Government now
  collects more on existing tenancies.

- Nothing is seasonally adjusted.

- Northern Ireland's figures stop two months before the others. The UK
  figures for those two months rest on an estimate for Northern Ireland.

- Rents are rounded to the nearest pound, so take changes from `index`
  or the change columns.

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  rents <- ukh_pipr()
  uk <- rents[rents$region == "United Kingdom", ]
  tail(uk[c("date", "rental_price_gbp", "annual_change_pct")])
})
#> ℹ Downloading the ONS workbook of private rents.
#>             date rental_price_gbp annual_change_pct
#> 45040 2026-06-01             1388          3.267715
#> 45041 2026-07-01             1393          3.677038
#> 45042 2026-08-01             1400          3.825583
#> 45043 2026-09-01             1406          3.787043
#> 45044 2026-10-01             1411          3.794205
#> 45045 2026-11-01             1415          3.585678
options(op)
# }
```
