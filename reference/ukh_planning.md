# Query planning.data.gov.uk

Fetches records from the Digital Land planning data platform, which
hosts over 100 datasets on brownfield land, local plans, conservation
areas, listed buildings, flood risk zones, article 4 directions, tree
preservation zones and more.

## Usage

``` r
ukh_planning(
  dataset,
  la = NULL,
  limit = 1000L,
  format = c("data.frame", "raw", "sf")
)
```

## Arguments

- dataset:

  Character. Dataset slug. Common values: `"brownfield-land"`,
  `"local-plan"`, `"conservation-area"`, `"listed-building"`,
  `"article-4-direction-area"`, `"tree-preservation-zone"`,
  `"flood-risk-zone"`. See
  [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)
  for the full list.

- la:

  Optional. The local planning authority: its name (e.g.
  `"Westminster"`, `"Manchester City Council"`), its GSS code (e.g.
  `"E09000033"`), or its planning.data.gov.uk organisation entity
  number. England only.

- limit:

  Integer. Maximum records to return. Default `1000`.

- format:

  Character. Response format. `"data.frame"` (default) returns tidy
  data. `"raw"` returns the parsed JSON records as a list. `"sf"`
  returns an sf object with geometries.

## Value

A data frame (or list if `format = "raw"`, or sf object if
`format = "sf"`).

## Details

Records are fetched 500 at a time. The service lets the API page through
the first 10,000 records of a search only; for more, filter by `la` or
download the whole dataset from
`https://files.planning.data.gov.uk/dataset/<dataset>.csv`.

Some datasets are listed but hold few or no records yet; in particular
`"planning-application"` is empty. A query that finds nothing returns an
empty data frame with a warning.

## See also

Other planning:
[`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  bf <- ukh_planning("brownfield-land", limit = 100)
  head(bf)

  # Conservation areas in Westminster
  ca <- ukh_planning("conservation-area", la = "Westminster")
  nrow(ca)
})
#> [1] 56
options(op)
# }
```
