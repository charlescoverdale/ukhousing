# Transaction volumes for a region

Returns monthly residential transaction counts for a UK region. This is
a thin wrapper over
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
that extracts the `sales_volume` column with its date. Transaction
volumes lag the headline index by approximately five months because the
Land Registry needs the full transaction set to settle.

## Usage

``` r
ukh_transactions(region, from = NULL, to = NULL, refresh = FALSE)
```

## Arguments

- region:

  Character. Region slug, GSS code, or area name.

- from, to:

  Optional. Date range (YYYY-MM-DD).

- refresh:

  Logical. Re-download? Default `FALSE`.

## Value

A data frame with `date`, `region`, and `sales_volume`.

## See also

Other house price index:
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
[`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  tx <- ukh_transactions("england", from = "2020-01-01")
  head(tx)
})
#> ℹ Downloading UK HPI for "england"...
#> Error : Failed to download
#> <https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?location=http%3A%2F%2Flandregistry.data.gov.uk%2Fid%2Fregion%2Fengland&lang=en&from=2020-01-01>.
#> ✖ HTTP 403 Forbidden.
options(op)
# }
```
