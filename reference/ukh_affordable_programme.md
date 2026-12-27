# Affordable homes funded by Homes England and the GLA, by programme

Starts and completions of affordable homes in England paid for by Homes
England and the Greater London Authority (GLA), by tenure, from MHCLG's
Live Table 1012. It gives the Social and Affordable Homes Programme
2026-36, the Affordable Homes Programme 2021-26, and all programmes
together since 2009-10.

## Usage

``` r
ukh_affordable_programme(
  programme = c("sahp", "ahp", "all"),
  period = c("year", "half", "quarter"),
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Live Table 1012
and the accompanying management information, from Homes England and the
Greater London Authority.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply>

## Arguments

- programme:

  `"sahp"` (default, the Social and Affordable Homes Programme 2026-36,
  including bridge funding), `"ahp"` (Affordable Homes Programme
  2021-26) or `"all"` (every Homes England and GLA programme, from
  2009-10).

- period:

  `"year"` (default, financial-year totals; the current year appears
  once it is complete), `"half"` (April to September and October to
  March; for all programmes from 2022-23) or `"quarter"` (April to June
  and October to December, from the management information, from
  2025-26).

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with columns `programme`, `year` (financial year,
`"2025-26"`), `period` (`"year"`, `"Apr-Sep"`, `"Oct-Mar"`, `"Apr-Jun"`
or `"Oct-Dec"`), `stage` (`"start"` or `"completion"`), `tenure`,
`units` and `status` (`"official statistics"` or
`"management information"`). Starts whose tenure Strategic Partners have
not yet confirmed are counted as `"Unknown"`. Requires the readODS
package.

## Details

Half-year figures come out twice a year, sooner than the figures by
council in
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md).
Those count all affordable homes, including the ones built without grant
under planning agreements. In between, MHCLG publishes April to June and
October to December as management information.

Some homes counted here as Social Rent since 2020-21 are London
Affordable Rent. Homes with no recorded date are put in October to
March. The figures include affordable pitches, which the main tables
leave out.

## See also

Other social housing:
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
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
  # Social and Affordable Homes Programme starts, by half year
  sahp <- ukh_affordable_programme(period = "half")
  sahp[sahp$stage == "start", ]

  # Social Rent starts across all programmes since 2009-10
  all <- ukh_affordable_programme("all")
  all[all$stage == "start" & all$tenure == "Social Rent", ]
})
#> ℹ Downloading Live_Table_1012.ods from GOV.UK.
#>          programme    year period stage      tenure units              status
#> 5   All programmes 2009-10   year start Social Rent 39492 official statistics
#> 14  All programmes 2010-11   year start Social Rent 35645 official statistics
#> 24  All programmes 2011-12   year start Social Rent  3123 official statistics
#> 35  All programmes 2012-13   year start Social Rent  4457 official statistics
#> 46  All programmes 2013-14   year start Social Rent  3903 official statistics
#> 57  All programmes 2014-15   year start Social Rent  2321 official statistics
#> 68  All programmes 2015-16   year start Social Rent   954 official statistics
#> 79  All programmes 2016-17   year start Social Rent   742 official statistics
#> 91  All programmes 2017-18   year start Social Rent  1792 official statistics
#> 104 All programmes 2018-19   year start Social Rent  1989 official statistics
#> 117 All programmes 2019-20   year start Social Rent  3635 official statistics
#> 130 All programmes 2020-21   year start Social Rent  3396 official statistics
#> 144 All programmes 2021-22   year start Social Rent  3345 official statistics
#> 158 All programmes 2022-23   year start Social Rent  6369 official statistics
#> 172 All programmes 2023-24   year start Social Rent  5294 official statistics
#> 186 All programmes 2024-25   year start Social Rent  8557 official statistics
#> 200 All programmes 2025-26   year start Social Rent 11364 official statistics
options(op)
# }
```
