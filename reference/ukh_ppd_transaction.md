# Look up a single Price Paid transaction by ID

Fetches one transaction from Land Registry's SPARQL service by its
transaction unique identifier, as found in the `transaction_id` column
of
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
#>                           transaction_id  price       date postcode
#> 1 {42C129E4-C259-60A9-E063-4804A8C0C25D} 635000 2025-05-14 LN11 8GN
#>   property_type new_build tenure paon saon       street locality  town
#> 1             D         N      F    2 <NA> KENWICK VIEW     <NA> LOUTH
#>       district       county category record_status
#> 1 EAST LINDSEY LINCOLNSHIRE        A             A
options(op)
# }
```
