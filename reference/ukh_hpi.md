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
#> Error : Failed to download
#> <https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?location=http%3A%2F%2Flandregistry.data.gov.uk%2Fid%2Fregion%2Funited-kingdom&lang=en>.
#> ✖ HTTP 403 Forbidden.
options(op)
# }
```
