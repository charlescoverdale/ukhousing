# Look up one Price Paid transaction

Asks Land Registry's SPARQL service for one sale, without a download.

## Usage

``` r
ukh_ppd_transaction(id)
```

## Arguments

- id:

  The sale's `transaction_id` from
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
  with or without the curly brackets.

## Value

A data frame with the columns of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
and one row, or none if there is no such sale.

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
  ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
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
