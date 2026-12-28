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
#> ℹ Downloading the UK House Price Index for "manchester".
#> ℹ Downloading the UK House Price Index for "sunderland".
#>         date london manchester sunderland
#> 1 2015-01-01 431270     128873      99619
#> 2 2015-02-01 433331     128736     101304
#> 3 2015-03-01 433259     128771     101178
#> 4 2015-04-01 439403     128869     101138
#> 5 2015-05-01 445154     131114     100413
#> 6 2015-06-01 449070     131653     102707
options(op)
# }
```
