# Compare house prices across areas

One measure from
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
with a column for each area.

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

  Names or GSS codes of areas, as in
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md).

- measure:

  The column of
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  to return, `"avg_price"` by default.

- from, to:

  First and last month to return, as a date (`"2020-01-31"`), month
  (`"2020-01"`) or year (`2020`). A date stands for its month. Leave
  both out for the whole series.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for a week,
  or for `getOption("ukhousing.cache_max_age")` days if you set that.

## Value

A data frame with `date` and a column for each area, named by Land
Registry's short name. Months that one area has and another does not are
`NA`.

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  prices <- ukh_hpi_compare(c("London", "Manchester", "Sunderland"), from = 2015)
  head(prices)
})
#> ℹ Downloading the UK House Price Index for "london".
#> Error : Could not download the UK House Price Index for "london".
#> ✖ landregistry.data.gov.uk answered with HTTP error 403.
#> ℹ Address:
#>   <https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?location=http%3A%2F%2Flandregistry.data.gov.uk%2Fid%2Fregion%2Flondon&lang=en&from=1968-01-01&to=2026-12-31>
options(op)
# }
```
