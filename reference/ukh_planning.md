# Planning records for England

Records from planning.data.gov.uk, the government's collection of
planning data from councils and national bodies: conservation areas,
brownfield land, listed buildings, tree preservation zones, flood risk
zones and others.

## Usage

``` r
ukh_planning(dataset, la = NULL, limit = 1000)
```

## Source

Ministry of Housing, Communities and Local Government, Planning Data. If
you publish the records, the page of each dataset gives the credit to
print. <https://www.planning.data.gov.uk/>

## Arguments

- dataset:

  Name of the dataset, such as `"conservation-area"`,
  `"brownfield-land"`, `"listed-building"`,
  `"article-4-direction-area"`, `"tree-preservation-zone"` or
  `"flood-risk-zone"`. They are listed at
  <https://www.planning.data.gov.uk/dataset/>. Follow a link: the name
  is the last part of the address.

- la:

  One planning authority: the name (`"Westminster"`, `"Kent"`,
  `"Peak District"`) or GSS code (`"E09000033"`) of a council, county or
  national park. It means the authority that supplied the record, not
  the place: the records of a county council do not include those of its
  districts, and records from national bodies, such as listed buildings,
  are not under any council.

- limit:

  The most records to return: 1,000 by default, and no more than the
  10,000 that the service allows. A warning says when there are more.

## Value

A data frame with a row for each record and a column for each field, all
of them text. The first 13 are always there: `entry.date`, `start.date`,
`end.date`, `entity` (the record's number), `name`, `dataset`,
`typology`, `reference`, `prefix`, `organisation.entity`, `geometry`,
`point` and `quality`. The others depend on the dataset. If there is
nothing, a warning and no rows.

## Details

Coverage varies. Many datasets hold only the councils that have supplied
them so far, and the site warns that its data may not cover all of
England. No records for a council does not mean that it has none. The
conservation areas also contain some duplicates, which the site says it
is working on.

For a map, the sf package reads the shapes. Use `geometry` for areas and
`point` for datasets that hold points only, such as `"brownfield-land"`:
`sf::st_as_sf(d, wkt = "geometry", crs = 4326)`. It stops at a record
that has none, so leave those out first:
`d <- d[which(d$geometry != ""), ]`.

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  areas <- ukh_planning("conservation-area", la = "Westminster")
  head(areas[c("name", "designation.date")])
})
#> ℹ Downloading the list of organisations on planning.data.gov.uk.
#> ℹ Records supplied by City of Westminster.
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■                 
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Error : Could not download "conservation-area" from planning.data.gov.uk.
#> ✖ No answer from www.planning.data.gov.uk: Timeout was reached
#>   [www.planning.data.gov.uk]:
#> ℹ Check your internet connection, or try again later.
options(op)
# }
```
