# UK House Price Index

Fetches monthly UK House Price Index data for a region from the HM Land
Registry linked data service. Coverage: 441+ areas (countries, regions,
counties, local authorities) from January 1995 (England and Wales),
January 2004 (Scotland), January 2005 (Northern Ireland).

## Usage

``` r
ukh_hpi(region, from = NULL, to = NULL, refresh = FALSE)
```

## Arguments

- region:

  Character. Region slug, GSS code, or common name (e.g.
  `"westminster"`, `"Westminster"`, `"E09000033"`). See
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  for common options.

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
#> 124 2026-04-01 london 96.8    552735                1.3              -2.1
#> 125 2026-05-01 london 96.5    550801               -0.3              -2.6
#> 126 2026-06-01 london 97.2    554693                0.7              -2.4
#> 127 2026-07-01 london 96.5    550749               -0.7              -3.2
#> 128 2026-08-01 london 96.9    553359                0.5              -2.4
#> 129 2026-09-01 london 95.6    545579               -1.4              -3.5
#>     sales_volume avg_price_detached avg_price_semi avg_price_terraced
#> 124         5133            1146650         713664             637495
#> 125         5210            1146591         718181             637726
#> 126         5123            1164839         719457             644200
#> 127         5191            1166293         726741             643692
#> 128           NA            1156717         727262             645701
#> 129           NA            1152601         717223             637130
#>     avg_price_flat avg_price_cash avg_price_mortgage avg_price_new_build
#> 124         432457         591126             544747              500155
#> 125         428638         586201             543546              502211
#> 126         431280         592982             546735              477881
#> 127         424217         585132             543746              473161
#> 128         427619         582533             547664                  NA
#> 129         420985         574859             539835                  NA
#>     avg_price_existing avg_price_first_time_buyer avg_price_former_owner
#> 124             555108                     470246                 695309
#> 125             552989                     469242                 691917
#> 126             558221                     471398                 698540
#> 127             554318                     467974                 693683
#> 128                 NA                     472545                 693457
#> 129                 NA                     465648                 684084
options(op)
# }
```
