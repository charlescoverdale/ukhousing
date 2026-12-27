# Run a SPARQL query

Sends a SPARQL query to Land Registry's linked data service, or to
another endpoint, and returns the answer as a data frame. Use it for
questions the other functions do not cover. The service holds the UK
House Price Index and Price Paid Data. It needs no key.

## Usage

``` r
ukh_sparql(query, endpoint = "land-registry", timeout = 60)
```

## Arguments

- query:

  A SPARQL `SELECT` or `ASK` query.

- endpoint:

  `"land-registry"` (default) or the address of another SPARQL endpoint.

- timeout:

  Seconds to wait for an answer.

## Value

For `SELECT`, a data frame with a column for each variable and a row for
each result. Every column is text, and a variable with no value is `NA`.
A query that finds nothing gives no rows. For `ASK`, one row with the
column `boolean`.

## See also

Other helpers:
[`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  # Westminster's index and average price in January 2020
  q <- '
  PREFIX ukhpi: <http://landregistry.data.gov.uk/def/ukhpi/>
  SELECT ?hpi ?avgPrice WHERE {
    <http://landregistry.data.gov.uk/data/ukhpi/region/city-of-westminster/month/2020-01>
      ukhpi:housePriceIndex ?hpi ;
      ukhpi:averagePrice    ?avgPrice .
  }'
  ukh_sparql(q)
})
#>     hpi avgPrice
#> 1 87.50  1072220
options(op)
# }
```
