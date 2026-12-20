# UK House Price Index

Fetches monthly UK House Price Index data for a region from the HM Land
Registry linked data service. Coverage: 405 areas (countries, regions,
counties, local authorities) from January 1995 (England and Wales),
January 2004 (Scotland), January 2005 (Northern Ireland).

## Usage

``` r
ukh_hpi(region, from = NULL, to = NULL, refresh = FALSE)
```

## Arguments

- region:

  Character. Region slug, GSS code, or area name (e.g.
  `"city-of-westminster"`, `"Westminster"`, `"E09000033"`). See
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  for all 405 areas.

- from, to:

  Optional character or Date. Start and end dates in ISO format
  (YYYY-MM-DD). Default returns the full available history.

- refresh:

  Logical. Re-download even if cached? Default `FALSE`.

## Value

A data frame with one row per month. Columns include `date`, `region`,
`hpi`, `avg_price`, `pct_change_monthly`, `pct_change_annual`,
`sales_volume`, plus property-type and buyer-type average prices.

## Details

The returned data frame includes the headline index, average price,
monthly and annual percentage change, sales volume, and breakdowns by
property type (detached, semi-detached, terraced, flat) and by buyer
type (cash, mortgage, first-time buyer, former owner occupier, new
build, existing property).

Sales volumes lag the headline index by approximately five months
because the Land Registry needs the full transaction set to settle.

## See also

Other house price index:
[`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md),
[`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  # All UK average house prices
  uk <- ukh_hpi("united-kingdom")
  head(uk)

  # London, last 10 years
  london <- ukh_hpi("london", from = "2016-01-01")
  tail(london)
})
#> ℹ Downloading UK HPI for "united-kingdom"...
#> ℹ Downloading UK HPI for "london"...
#>           date region  hpi avg_price pct_change_monthly pct_change_annual
#> 125 2026-05-01 london 96.3    549606               -0.5              -2.8
#> 126 2026-06-01 london 97.0    553980                0.8              -2.5
#> 127 2026-07-01 london 96.9    552902               -0.2              -2.8
#> 128 2026-08-01 london 97.0    553650                0.1              -2.4
#> 129 2026-09-01 london 95.6    545815               -1.4              -3.5
#> 130 2026-10-01 london 93.9    536220               -1.8              -3.8
#>     sales_volume avg_price_detached avg_price_semi avg_price_terraced
#> 125         5291            1145628         717585             636649
#> 126         5527            1158916         718255             643113
#> 127         6195            1168539         727400             644927
#> 128         4711            1160135         728180             646243
#> 129           NA            1162960         718665             637398
#> 130           NA            1128258         707489             624780
#>     avg_price_flat avg_price_cash avg_price_mortgage avg_price_new_build
#> 125         427393         583837             542602              505086
#> 126         431042         591645             546137              488301
#> 127         426818         589016             545440              491883
#> 128         427604         583431             547768              491252
#> 129         420666         575295             539985                  NA
#> 130         413999         564405             530688                  NA
#>     avg_price_existing avg_price_first_time_buyer avg_price_former_owner
#> 125             551579                     468787                 688881
#> 126             556941                     471362                 696084
#> 127             555642                     469436                 696241
#> 128             556456                     472787                 693132
#> 129                 NA                     465793                 683771
#> 130                 NA                     458859                 669894
options(op)
# }
```
