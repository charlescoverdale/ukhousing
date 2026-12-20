# Compare UK HPI across multiple regions

Fetches the UK House Price Index for several regions and returns a wide
data frame with one measure (e.g. average price or annual % change) as a
column per region. Useful for regional comparison charts.

## Usage

``` r
ukh_hpi_compare(
  regions,
  measure = "avg_price",
  from = NULL,
  to = NULL,
  refresh = FALSE
)
```

## Arguments

- regions:

  Character vector of region slugs, GSS codes, or names. Columns of the
  result are named by slug.

- measure:

  Character. Which measure to return. One of `"avg_price"`, `"hpi"`,
  `"pct_change_annual"`, `"pct_change_monthly"`, or `"sales_volume"`.
  Default `"avg_price"`.

- from, to:

  Optional character or Date. Date range.

- refresh:

  Logical. Re-download even if cached? Default `FALSE`.

## Value

A wide data frame with a `date` column and one column per region.

## See also

Other house price index:
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
[`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  prices <- ukh_hpi_compare(
    c("london", "manchester", "newcastle-upon-tyne"),
    measure = "avg_price",
    from = "2015-01-01"
  )
  head(prices)
})
#> ℹ Downloading UK HPI for "london"...
#> Error : Failed to download
#> <https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?location=http%3A%2F%2Flandregistry.data.gov.uk%2Fid%2Fregion%2Flondon&lang=en&from=2015-01-01>.
#> ✖ HTTP 403 Forbidden.
options(op)
# }
```
