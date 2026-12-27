# Datasets on planning.data.gov.uk

Lists every dataset that
[`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
can fetch and how many records it holds.

## Usage

``` r
ukh_planning_datasets()
```

## Value

A data frame with a row for each dataset. All columns are text. The
useful ones are `dataset` (the name to give
[`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)),
`name`, `typology`, `entity.count` (records held) and `phase`.

## See also

Other planning:
[`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  ds <- ukh_planning_datasets()
  ds$records <- as.numeric(ds$entity.count)
  head(ds[order(-ds$records), c("dataset", "records")])
})
#>                     dataset  records
#> 212          title-boundary 22838303
#> 82          flood-risk-zone   780636
#> 107         listed-building   382404
#> 213   transport-access-node   364324
#> 215                    tree   285023
#> 216 tree-preservation-order   142958
options(op)
# }
```
