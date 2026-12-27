# Look up the sales at a postcode

Asks Land Registry's SPARQL service for every sale recorded at one
postcode since 1995, without a download.

## Usage

``` r
ukh_ppd_address(postcode)
```

## Arguments

- postcode:

  A full postcode, such as `"SW1A 1AA"`, with or without the space. For
  part of a postcode use
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## Value

A data frame with the columns of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
oldest sale first. It has no rows if nothing is recorded there.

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
