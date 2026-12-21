# Statutory homelessness in England

Households assessed as homeless or threatened with homelessness, and
households in temporary accommodation, by quarter, for local
authorities, regions or England, from MHCLG's statutory homelessness
statistics (H-CLIC).

## Usage

``` r
ukh_homelessness(
  area = NULL,
  from = NULL,
  to = NULL,
  by = c("la", "region", "england"),
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Statutory
homelessness in England, detailed local authority tables and England
time series. Accredited official statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-homelessness>

## Arguments

- area:

  Optional character vector of English local authorities or regions, as
  names or GSS codes (local authority and region results only).

- from, to:

  Optional first and last quarter, as `"2025-06"` (the quarter ending
  June 2025) or a date.

- by:

  Level of the result: `"la"` (default), `"region"` or `"england"`.

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `quarter_end` (date), the area columns for
`by` (`gss_code` and `la_name` with `region_code` and `region_name`, or
`region_code` and `region_name`), and:

- assessments:

  Households given an initial assessment.

- owed_prevention:

  Assessed as threatened with homelessness within 56 days and owed a
  prevention duty.

- owed_relief:

  Assessed as homeless and owed a relief duty.

- ta_households:

  Households in temporary accommodation.

- ta_with_children:

  Of which, households with children.

- ta_children:

  Children in temporary accommodation.

- ta_bed_and_breakfast:

  Households in bed and breakfast hotels.

- area_households:

  Households in the area (ONS household projections), for rates; not in
  the England time series.

Requires the readODS package, and readxl for the quarters MHCLG
published as Excel files.

## Details

Local authority and region figures come from MHCLG's detailed local
authority tables, one file per quarter from April to June 2019; England
figures come from its England time series, which starts in April 2018
for assessments and in 1998 for temporary accommodation. Each quarter is
downloaded once and cached. With neither `from` nor `to`, only the
latest quarter is returned.

Assessments are counts during the quarter; temporary accommodation is
the number on the last day of the quarter. MHCLG suppresses small counts
for some councils (`NA`), and rounds region and England figures to the
nearest 10, so local authorities do not add up exactly to them; use
`by = "region"` or `"england"` for published totals. Some councils do
not report every quarter; MHCLG imputes the national figures, so
councils' rows are `NA` in those quarters. Councils are on current
boundaries, with districts since abolished added into their successor.

## See also

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md),
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md),
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md),
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  # Households in temporary accommodation in England since 1998
  eng <- ukh_homelessness(by = "england", from = 1998)
  eng[c("quarter_end", "ta_households", "ta_children")]

  # Latest quarter, London boroughs, per 1,000 households
  ldn <- ukh_homelessness("London")
  ldn$ta_per_1000 <- 1000 * ldn$ta_households / ldn$area_households
  ldn[order(-ldn$ta_per_1000), c("la_name", "ta_households", "ta_per_1000")]
})
#> ℹ Downloading StatutoryHomelessness_EnglandTimeSeries_Apr-Jun2026_202606.ods
#>   from GOV.UK...
#> ℹ Downloading
#>   StatutoryHomelessness_Apr-Jun2026_DetailedLocalAuthorityData_202606.ods from
#>   GOV.UK...
#>                   la_name ta_households ta_per_1000
#> 25                 Newham          7774   61.464263
#> 33            Westminster          5240   50.737337
#> 12                Hackney          3645   32.404897
#> 32             Wandsworth          4468   31.057325
#> 22                Lambeth          4194   30.501375
#> 28              Southwark          4253   30.309509
#> 26              Redbridge          2917   27.051088
#> 14               Haringey          2758   25.756444
#> 20 Kensington and Chelsea          1810   25.449586
#> 10                Enfield          3036   24.883410
#> 30          Tower Hamlets          3108   22.113914
#> 9                  Ealing          2942   21.052330
#> 8                 Croydon          3224   20.314548
#> 19              Islington          2090   20.308613
#> 5                   Brent          2458   20.015798
#> 3                  Barnet          3007   19.192106
#> 23               Lewisham          2209   17.553200
#> 13 Hammersmith and Fulham          1441   16.963918
#> 15                 Harrow          1513   16.245410
#> 11              Greenwich          1802   14.800578
#> 31         Waltham Forest          1507   14.176325
#> 7                  Camden          1368   13.463507
#> 2    Barking and Dagenham          1031   13.418189
#> 17             Hillingdon          1530   13.117171
#> 29                 Sutton          1109   13.024687
#> 16               Havering          1314   12.545830
#> 21   Kingston upon Thames           828   12.099072
#> 6                 Bromley          1504   10.853563
#> 27   Richmond upon Thames           721    8.709728
#> 24                 Merton           686    8.184302
#> 1          City of London            40    5.423729
#> 18               Hounslow           492    4.539625
#> 4                  Bexley           264    2.683745
options(op)
# }
```
