# Download a Price Paid Data file

Downloads HM Land Registry's Price Paid Data for one year, or for every
year since 1995, as a CSV file, and returns its path. The file has no
header; the columns are those of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## Usage

``` r
ukh_ppd_bulk(
  year = as.integer(format(Sys.Date(), "%Y")),
  full = FALSE,
  refresh = FALSE
)
```

## Arguments

- year:

  Year of the file. Ignored when `full = TRUE`.

- full:

  `TRUE` for the complete file, 1995 to now: 5.6 GB in November 2026. It
  is too large to read into most computers' memory. A year is 110 to 240
  MB.

- refresh:

  `TRUE` to download again. Otherwise a saved file more than
  `getOption("ukhousing.cache_max_age", 7)` days old is replaced when
  the size of Land Registry's file has changed. The complete file is
  never replaced without `refresh = TRUE`; a warning says when there is
  a newer one.

## Value

The path of the file in the cache folder.

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
if (FALSE) { # interactive()
path <- ukh_ppd_bulk(2025)
file.size(path)
}
```
