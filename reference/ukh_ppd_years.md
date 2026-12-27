# Price Paid Data for several years

Calls
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
for each year and joins the results.

## Usage

``` r
ukh_ppd_years(years, ..., from = NULL, to = NULL)
```

## Arguments

- years:

  Years, from 1995.

- ...:

  Other arguments of
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
  such as `la`, `postcode` and `property_type`.

- from, to:

  First and last day of sale. Years outside them are not downloaded.

## Value

A data frame as from
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## See also

Other price paid data:
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md)

## Examples

``` r
if (FALSE) { # interactive()
# Both years' sales in what is now Somerset, under old and new names
som <- ukh_ppd_years(2021:2022, la = "Somerset", category = "A")
table(som$district, format(som$date, "%Y"))
}
```
