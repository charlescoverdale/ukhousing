# Affordable housing supply in England

Additional affordable homes by council, financial year, tenure, provider
and funding programme, from MHCLG's affordable housing supply open data.
Completions start in 1991-92 and starts on site in 2015-16.

## Usage

``` r
ukh_affordable_supply(
  area = NULL,
  from = NULL,
  to = NULL,
  stage = c("completions", "starts"),
  tenure = NULL,
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Affordable
housing supply open data.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply>

## Arguments

- area:

  Councils or English regions, as names (`"Manchester"`, `"London"`) or
  GSS codes. The code of an abolished district finds the council that
  replaced it.

- from, to:

  First and last financial year, as `"2015-16"` or `2015`.

- stage:

  `"completions"` (default) or `"starts"`.

- tenure:

  Tenures to keep, such as `"Social Rent"` or `"Shared Ownership"`, in
  upper or lower case.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with a row for each combination of:

- year:

  Financial year, `"2024-25"`.

- gss_code, la_name, region_code, region_name:

  Present council and region.

- tenure:

  Such as `"Social Rent"`.

- stage:

  `"completion"` or `"start"`.

- build:

  `"new build"`, `"acquisition"`, or `NA` if not known.

- provider:

  `"LA"` council, `"PRP"` private registered provider (mostly housing
  associations), `"NRP"` other provider, or `NA`.

- s106:

  `TRUE` for homes built under a section 106 planning agreement.

- funding_stream:

  Programme that paid for them, such as `"AHP 21-26"`, the Affordable
  Homes Programme 2021-26, or `"SAHP 26-36"`, the Social and Affordable
  Homes Programme 2026-36.

- rural_urban:

  `"rural"` or `"urban"`.

- units:

  Homes.

## Reading the figures

- Councils are on present boundaries. Homes completed in Carlisle or
  Mendip are under Cumberland and Somerset.

- 6,340 completions since 1991-92 have no council (`gss_code` is `NA`).
  Two thirds of them have a region.

- New tenures came in over time: Intermediate Rent from 2003-04,
  Affordable Rent from 2011-12, London Affordable Rent from 2017-18 and
  First Homes from 2021-22. Shared ownership homes are labelled as such
  from 2012-13, but not all of them until 2016-17. The rest are in
  Affordable Home Ownership.

- Some London Affordable Rent homes have been counted as Social Rent
  since 2020-21.

- Starts in 2015-16 cover only homes reported through Homes England and
  the Greater London Authority. Councils have reported others since
  2016-17, but do not have to.

## See also

[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md)
for homes leaving the social stock, and
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md)
for the net change.

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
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
  ahs <- ukh_affordable_supply(from = "2020-21", tenure = "Social Rent")
  aggregate(units ~ year, ahs, sum)

  # Starts under the Social and Affordable Homes Programme 2026-36
  sahp <- ukh_affordable_supply(stage = "starts")
  sahp <- sahp[grepl("SAHP", sahp$funding_stream), ]
  aggregate(units ~ year + tenure, sahp, sum)
})
#> ℹ Downloading AHS_199192_to_202526_open_data.csv from GOV.UK.
#>      year           tenure units
#> 1 2025-26  Affordable Rent    65
#> 2 2025-26 Shared Ownership   498
#> 3 2025-26      Social Rent  1821
#> 4 2025-26          Unknown  1817
options(op)
# }
```
