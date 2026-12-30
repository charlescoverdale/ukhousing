# Price Paid Data: sales at a postcode

Asks Land Registry for every sale recorded at one postcode since 1995,
without downloading a file. Your computer keeps no copy.

## Usage

``` r
ukh_ppd_address(postcode)
```

## Source

HM Land Registry, Price Paid Data.
<https://www.gov.uk/guidance/about-the-price-paid-data>

## Arguments

- postcode:

  One full postcode, such as `"SW1A 1AA"`, with or without the space.
  For part of a postcode use
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## Value

A data frame with the columns of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
oldest sale first. It has no rows if nothing is recorded there.

## Details

The limits on using addresses are the same as for
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

## Examples

``` r
# \donttest{
try({
  sales <- ukh_ppd_address("E1 6AN")
  sales[c("date", "price", "paon", "street", "category")]
})
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■                 
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Error : Could not download the sales at E1 6AN.
#> ✖ landregistry.data.gov.uk answered with HTTP error 429.
#> ℹ Try again later.
#> ℹ Address: <https://landregistry.data.gov.uk/landregistry/query>
# }
```
