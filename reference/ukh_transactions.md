# Number of homes sold each month

The `sales_volume` column of
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md).
Volumes start in 1995 in England and Wales, 2004 in Scotland and 2005 in
Northern Ireland and the UK. The latest two months are `NA`, because
many of their sales are not yet registered.

## Usage

``` r
ukh_transactions(region, from = NULL, to = NULL, refresh = FALSE)
```

## Arguments

- region:

  The area: a name (`"Westminster"`), a GSS code (`"E09000033"`) or Land
  Registry's own short name (`"city-of-westminster"`).
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  lists all 405.

- from, to:

  First and last month to return, as a date (`"2020-01-31"`), month
  (`"2020-01"`) or year (`2020`). The month that contains the date is
  included. With neither, the whole series is returned.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for up to
  `getOption("ukhousing.cache_max_age", 7)` days.

## Value

A data frame with `date`, `region` and `sales_volume`.

## See also

Other house price index:
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
[`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  tx <- ukh_transactions("England", from = 2020)
  head(tx)
})
#> ℹ Downloading the UK House Price Index for "england".
#>         date  region sales_volume
#> 1 2020-01-01 england        56603
#> 2 2020-02-01 england        56568
#> 3 2020-03-01 england        57626
#> 4 2020-04-01 england        23673
#> 5 2020-05-01 england        30798
#> 6 2020-06-01 england        46664
options(op)
# }
```
