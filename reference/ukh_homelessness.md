# Statutory homelessness in England

Households assessed as homeless or threatened with homelessness, and
households in temporary accommodation, by quarter, for councils, regions
or England, from MHCLG's statutory homelessness statistics.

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
homelessness in England: detailed local authority tables and England
time series.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-homelessness>

## Arguments

- area:

  Councils or English regions, as names or GSS codes. Not used with
  `by = "england"`.

- from, to:

  First and last quarter: `"2025-06"` for the quarter ending June 2025,
  a year, or a date. A quarter is included if its last day is in the
  period.

- by:

  `"la"` (default), `"region"` or `"england"`.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with `quarter_end` (date); the area columns for `by`
(`gss_code`, `la_name`, `region_code`, `region_name`, or the last two);
and:

- assessments:

  Households given an initial assessment.

- owed_prevention:

  Assessed as threatened with homelessness and owed a prevention duty.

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

  Households in the area. See above.

Needs the readODS package, and readxl for the quarters that MHCLG
published as Excel files.

## Details

With neither `from` nor `to`, only the latest quarter is returned.
Councils and regions start with April to June 2019. England starts with
April to June 2018 for assessments and 1998 for temporary accommodation.
Councils and regions come from one file per quarter, each downloaded
once, so a long period takes a few minutes the first time.

## Reading the figures

- Assessments are counts over the quarter. Temporary accommodation is
  the number on its last day.

- `NA` for a council means that it did not send usable figures that
  quarter. MHCLG estimates for them in the figures for England, and in
  those for regions from the detailed tables, so use `by = "region"` or
  `"england"` rather than adding up councils.

- Councils are on present boundaries. Districts abolished since are
  added to the council that replaced them; if one of them is `NA`, so is
  the total.

- Revisions: MHCLG's England series is revised each quarter, but the
  older quarterly files for councils are not always. England totals for
  past quarters differ between the two by up to 3,870 households.

## Households in the area

`area_households` is for working out rates. MHCLG takes it from the ONS
household projections and it has some faults:

- It moved to newer projections in September 2025, so rates before and
  after are not quite comparable. The figure rose 30 per cent in
  Cambridge and fell 20 per cent in Westminster. Region figures are
  rounded to 10,000 in September and December 2020 and December 2023.

- For the quarter to June 2021 one sheet of MHCLG's file has 13
  councils' figures against the wrong council. This function uses the
  other sheet, which has no figure for 29 councils: those are `NA`.

- MHCLG's figures for Somerset in the three quarters to December 2023
  (183,091, against 257,037 afterwards) and for the South West and
  England in the quarter to June 2025 (about 220,000 too many) are
  wrong. They are returned as published.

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
  tail(eng[c("quarter_end", "ta_households", "ta_children")])

  # Latest quarter, London boroughs, per 1,000 households
  ldn <- ukh_homelessness("London")
  ldn$ta_per_1000 <- 1000 * ldn$ta_households / ldn$area_households
  head(ldn[order(-ldn$ta_per_1000), c("la_name", "ta_households", "ta_per_1000")])
})
#> ℹ Downloading StatutoryHomelessness_EnglandTimeSeries_Apr-Jun2026_202606.ods
#>   from GOV.UK.
#> ℹ Downloading
#>   StatutoryHomelessness_Apr-Jun2026_DetailedLocalAuthorityData_202606.ods from
#>   GOV.UK.
#>        la_name ta_households ta_per_1000
#> 25      Newham          7774    61.46426
#> 33 Westminster          5240    50.73734
#> 12     Hackney          3645    32.40490
#> 32  Wandsworth          4468    31.05733
#> 22     Lambeth          4194    30.50137
#> 28   Southwark          4253    30.30951
options(op)
# }
```
