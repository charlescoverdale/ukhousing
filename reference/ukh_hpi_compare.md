# Compare the UK House Price Index across areas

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

  Areas, as in
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md).

- measure:

  The column of
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  to return, `"avg_price"` by default.

- from, to:

  First and last month to return, as a date (`"2020-01-31"`), month
  (`"2020-01"`) or year (`2020`). The month that contains the date is
  included. With neither, the whole series is returned.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for up to
  `getOption("ukhousing.cache_max_age", 7)` days.

## Value

A data frame with `date` and a column for each area, named by Land
Registry's short name. Months one area has and another does not are
`NA`.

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
    c("London", "Manchester", "Newcastle upon Tyne"),
    from = 2015
  )
  head(prices)
})
#> ℹ Downloading the UK House Price Index for "manchester".
#> ℹ Downloading the UK House Price Index for "newcastle-upon-tyne".
#>         date london manchester newcastle-upon-tyne
#> 1 2015-01-01 431270     128873              142419
#> 2 2015-02-01 433331     128736              143341
#> 3 2015-03-01 433259     128771              144666
#> 4 2015-04-01 439403     128869              147495
#> 5 2015-05-01 445154     131114              148367
#> 6 2015-06-01 449070     131653              150261
options(op)
# }
```
