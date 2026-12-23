# Look up Price Paid transactions by postcode

Fetches every Price Paid transaction recorded at a postcode from Land
Registry's SPARQL service, back to 1995. Faster than downloading the
yearly bulk file when you only want one postcode.

## Usage

``` r
ukh_ppd_address(postcode)
```

## Arguments

- postcode:

  Character. Full UK postcode (e.g. `"SW1A 1AA"`); the space is
  optional.

## Value

A data frame with the same columns as
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
one row per transaction, oldest first. Zero rows if none are recorded.

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  tx <- ukh_ppd_address("E1 6AN")
  tx[, c("date", "price", "paon", "street", "category")]
})
#>         date   price                          paon            street category
#> 1 2017-01-12   55000 GROUND FLOOR AND BASEMENT, 14 BRUSHFIELD STREET        B
#> 2 2020-12-04 1850000                            12 BRUSHFIELD STREET        B
options(op)
# }
```
