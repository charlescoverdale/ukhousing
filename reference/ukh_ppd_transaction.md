# Look up a single Price Paid transaction by ID

Fetches one transaction from the Land Registry linked data service by
its transaction unique identifier, as found in the `transaction_id`
column of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## Usage

``` r
ukh_ppd_transaction(id)
```

## Arguments

- id:

  Character. A transaction unique identifier (GUID, with or without
  curly braces).

## Value

A one-row data frame with the same columns as
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
or a zero-row data frame if the transaction is not found.

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  tx <- ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
  tx
})
#> Error : Failed to query the Land Registry API.
#> ✖ HTTP 403 Forbidden.
options(op)
# }
```
