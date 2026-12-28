# Areas in the UK House Price Index

Every area that
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
covers: the UK and its countries, English regions, counties, Inner and
Outer London, and councils.

## Usage

``` r
ukh_regions(tier = "all")
```

## Arguments

- tier:

  `"all"` (default), `"country"`, `"region"` (the nine English regions),
  `"county"` (counties, metropolitan counties, Inner and Outer London)
  or `"la"` (councils).

## Value

A data frame with columns `slug` (Land Registry's short name), `name`,
`gss_code` (the code that official statistics use) and `tier`.

## Details

`"West Midlands"` is the metropolitan county. The English region is
`"West Midlands Region"`.

The table comes with the package and needs no download. It was made from
Land Registry's own list (`data-raw/hpi_regions.R` in the GitHub
repository).

## Examples

``` r
head(ukh_regions())
#>                slug              name  gss_code    tier
#> 1           england           England E92000001 country
#> 2 england-and-wales England and Wales K04000001 country
#> 3     great-britain     Great Britain K03000001 country
#> 4  northern-ireland  Northern Ireland N92000002 country
#> 5          scotland          Scotland S92000003 country
#> 6    united-kingdom    United Kingdom K02000001 country
ukh_regions("region")
#>                       slug                     name  gss_code   tier
#> 1            east-midlands            East Midlands E12000004 region
#> 2          east-of-england          East of England E12000006 region
#> 3                   london                   London E12000007 region
#> 4               north-east               North East E12000001 region
#> 5               north-west               North West E12000002 region
#> 6               south-east               South East E12000008 region
#> 7               south-west               South West E12000009 region
#> 8     west-midlands-region     West Midlands Region E12000005 region
#> 9 yorkshire-and-the-humber Yorkshire and The Humber E12000003 region
```
