# List UK HPI regions

Returns every area the UK House Price Index publishes: the UK and its
countries, the English regions, counties, metropolitan counties, Inner
and Outer London, and local authorities, with the slug Land Registry
uses, the area name and the GSS code. Any of the three can be passed to
[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md).

## Usage

``` r
ukh_regions(tier = c("all", "country", "region", "county", "la"))
```

## Arguments

- tier:

  Character. Filter by tier: `"all"` (default), `"country"`, `"region"`
  (the nine English regions), `"county"` (shire and metropolitan
  counties, Inner and Outer London), or `"la"` (local authorities).

## Value

A data frame with columns `slug`, `name`, `gss_code`, and `tier`.

## Details

The table was built from the Land Registry linked data service and the
UK HPI full file by `data-raw/hpi_regions.R` in the GitHub repository.
Note that `"west-midlands"` is the metropolitan county; the English
region is `"west-midlands-region"`.

## See also

Other helpers:
[`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md)

## Examples

``` r
# All regions
head(ukh_regions())
#>                slug              name  gss_code    tier
#> 1           england           England E92000001 country
#> 2 england-and-wales England and Wales K04000001 country
#> 3     great-britain     Great Britain K03000001 country
#> 4  northern-ireland  Northern Ireland N92000002 country
#> 5          scotland          Scotland S92000003 country
#> 6    united-kingdom    United Kingdom K02000001 country

# Just the nine English regions
ukh_regions(tier = "region")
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

# Country-level series
ukh_regions(tier = "country")
#>                slug              name  gss_code    tier
#> 1           england           England E92000001 country
#> 2 england-and-wales England and Wales K04000001 country
#> 3     great-britain     Great Britain K03000001 country
#> 4  northern-ireland  Northern Ireland N92000002 country
#> 5          scotland          Scotland S92000003 country
#> 6    united-kingdom    United Kingdom K02000001 country
#> 7             wales             Wales W92000004 country
```
