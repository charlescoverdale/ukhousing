# Planning data for England

Records from planning.data.gov.uk, the government's collection of
planning and housing data from local planning authorities and national
bodies: brownfield land, conservation areas, listed buildings, article 4
directions, tree preservation zones, flood risk zones and others.

## Usage

``` r
ukh_planning(
  dataset,
  la = NULL,
  limit = 1000L,
  format = c("data.frame", "raw", "sf")
)
```

## Source

Ministry of Housing, Communities and Local Government, Planning Data.
<https://www.planning.data.gov.uk/>

## Arguments

- dataset:

  Name of the dataset, such as `"brownfield-land"`,
  `"conservation-area"`, `"listed-building"`,
  `"article-4-direction-area"`, `"tree-preservation-zone"` or
  `"flood-risk-zone"`.
  [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)
  lists them all.

- la:

  One authority whose records to return: its name (`"Westminster"`,
  `"Manchester City Council"`, `"Peak District"`), GSS code
  (`"E09000033"`) or entity number on planning.data.gov.uk. This is the
  authority that supplied the record, not the place: the records of a
  county council do not include those of its districts, and records from
  national bodies such as Historic England (listed buildings) are not
  under any council.

- limit:

  The most records to return, 1,000 by default. `Inf` for as many as the
  service allows.

- format:

  `"data.frame"` (default), `"raw"` for a list of the records as the
  service sends them, or `"sf"` for an sf object with the boundaries or
  points.

## Value

With `format = "data.frame"`, a data frame with a row for each record
and a column for each field, all of them text. The fields depend on the
dataset. A search that finds nothing gives a warning and no rows. With
`format = "sf"`, sf decides the type of each column.

## Details

Coverage depends on the dataset. Some are complete for England; others
hold only the authorities that have supplied them so far, so no records
for a council does not mean that it has none. About half of the datasets
listed hold nothing yet, `"planning-application"` among them.

The service lets a search run through its first 10,000 records only. For
more, choose one authority with `la` or download the whole dataset from
`https://files.planning.data.gov.uk/dataset/<dataset>.csv`.

## See also

Other planning:
[`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  bf <- ukh_planning("brownfield-land", limit = 100)
  head(bf[c("name", "reference", "point")])

  # Conservation areas supplied by Westminster
  ca <- ukh_planning("conservation-area", la = "Westminster")
  nrow(ca)
})
#> ℹ Records supplied by City of Westminster.
#> [1] 56
options(op)
# }
```
