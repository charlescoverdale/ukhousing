# Price Paid Data by month, type of property or district

Number of sales, median and mean price, and total value for one year. It
reads the same file as
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
which is downloaded on the first call.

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

  Year of the sales, 1995 or later. The current year by default; Land
  Registry has no file for it until its first sales are published.

- by:

  `"month"` (default), `"property_type"` or `"la"`. `"la"` groups by the
  district name on the record, so sales in a council formed since are
  under the districts it replaced.

- la:

  Councils: names (`"Westminster"`, `"Somerset"`), GSS codes
  (`"E06000066"`) or old district names (`"Mendip"`). See the section on
  councils below.

- category:

  `"A"` (default), `"B"`, or `NULL` for both. See
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

- refresh:

  `TRUE` to download the year again. Otherwise a saved copy more than
  `getOption("ukhousing.cache_max_age", 7)` days old is replaced only
  when the size of Land Registry's file has changed.

## Value

A data frame with a row for each group: the group (`month` as
`"2024-01"`, `property_type`, or `la`), `n`, `median_price`,
`mean_price` and `total_value` (GBP).

## Details

Medians and means are of the prices paid. They depend on which homes
happened to sell, so they move differently from the average price in
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
which allows for that.

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
if (FALSE) { # interactive()
s <- ukh_ppd_summary(2025)
head(s)
}
```
