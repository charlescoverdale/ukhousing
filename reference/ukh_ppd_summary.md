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
  category = "A",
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

- category:

  Character or `NULL`. Price Paid category to include: `"A"` (default,
  standard market sales, as in Land Registry's House Price Index), `"B"`
  (additional price paid), or `NULL` for both. See
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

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
#> 1 2025-01  57483       299950   377396.6 21693889214
#> 2 2025-02  65606       300000   368903.7 24202297535
#> 3 2025-03 123861       326000   387690.5 48019735882
#> 4 2025-04  34052       252000   337649.4 11497638519
#> 5 2025-05  53938       275000   352551.6 19015930724
#> 6 2025-06  64529       290000   362070.9 23364075063
options(op)
# }
```
