# Price Paid Data summary

Returns summary statistics from Price Paid Data for a given year,
aggregated by month, property type, or local authority. Useful when the
user wants counts and median prices without loading 150 MB of individual
transactions.

## Usage

``` r
ukh_ppd_summary(
  year = as.integer(format(Sys.Date(), "%Y")),
  by = c("month", "property_type", "la"),
  la = NULL,
  refresh = FALSE
)
```

## Arguments

- year:

  Integer. Year to summarise.

- by:

  Character. Aggregation dimension: `"month"`, `"property_type"`, or
  `"la"`. Default `"month"`.

- la:

  Optional character. Restrict to one local authority.

- refresh:

  Logical. Re-download even if cached? Default `FALSE`.

## Value

A data frame with one row per group and columns `n`, `median_price`,
`mean_price`, `total_value`.

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  # Monthly transaction counts and medians, nationally
  s <- ukh_ppd_summary(2025, by = "month")
  head(s)
})
#> ℹ Loading pp-2025.csv from cache.
#>     month      n median_price mean_price total_value
#> 1 2025-01  69584       285000   408264.0 28408645318
#> 2 2025-02  78107       285000   394811.2 30837521196
#> 3 2025-03 145343       315000   397849.6 57824660036
#> 4 2025-04  44769       245000   373167.7 16706343776
#> 5 2025-05  66352       265000   371901.6 24676415280
#> 6 2025-06  79352       280000   393043.2 31188761911
options(op)
# }
```
