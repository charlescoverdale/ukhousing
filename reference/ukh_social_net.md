# Net change in the social rented stock in England

New low-cost rented homes less homes sold or demolished, by financial
year: for England since 1997-98, and for councils and regions since
2011-12. It combines
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md)
(additions) with
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md)
(losses).

## Usage

``` r
ukh_social_net(
  area = NULL,
  from = NULL,
  to = NULL,
  by = c("la", "region", "england"),
  tenure = .low_cost_rent,
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Affordable
housing supply open data and Social housing sales and demolitions open
data.
<https://www.gov.uk/government/statistics/social-housing-sales-and-demolitions-2024-25-england>

## Arguments

- area:

  Councils or regions, as names or GSS codes. With `by = "region"`,
  regions only. Not used with `by = "england"`.

- from, to:

  First and last financial year, as `"2015-16"` or `2015`.

- by:

  `"la"` (default, present-day councils), `"region"` or `"england"`.
  Homes that MHCLG cannot place in a council count towards England only.

- tenure:

  Tenures counted as additions: `"Social Rent"`,
  `"London Affordable Rent"` and `"Affordable Rent"` by default.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with a row for every area and year, zero where nothing was
recorded: `year`; the area columns (`gss_code` and `la_name`, or
`region_code` and `region_name`); `additions`; `sales_to_tenants`;
`other_sales`; `demolitions`; and `net`, which is additions less the
other three.

## Details

Additions are completions, new and bought, of the tenures in `tenure`.
Losses are sales to sitting tenants (Right to Buy and the like), other
sales, and demolitions. Sales of shared ownership homes to their owners
are left out, because those homes were not rented.

## What it leaves out

This is a balance of two sets of statistics, not a measured change:

- Losses are not split by rent. With `tenure = "Social Rent"` alone,
  losses of every tenure are taken from additions of one, so the fall in
  Social Rent homes is overstated in that respect. Conversions of Social
  Rent homes to Affordable Rent, which work the other way, are in
  neither source.

- Losses cover councils with a Housing Revenue Account and housing
  associations with 1,000 homes or more. Additions cover every provider.

- The series starts when the losses were first recorded: demolitions in
  1997-98, and housing associations' sales and demolitions by council in
  2011-12. Other sales by housing associations are missing from
  England's figures until 2001-02.

- About 100 to 2,000 losses a year have no council or region, and up to
  220 new homes a year have a region but no council. So councils do not
  quite add up to their region, or regions to England.

MHCLG publishes its own estimate for England, as official statistics in
development, in "Social housing sales and demolitions". It allows for
conversions and other changes. For social and affordable rent it was
19,777 in 2022-23, 23,441 in 2023-24 and 21,794 in 2024-25. This
function gives 16,341, 21,684 and 22,404. For Social Rent alone MHCLG
has falls of 4,055, 1,687 and 3,834 where this function has 12,497,
7,267 and 6,196, so use MHCLG's for that. (Figures as released by
December 2026.)

## See also

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md),
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md),
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  eng <- ukh_social_net(by = "england", from = 2010)
  eng

  ukh_social_net("Manchester", from = 2015)
})
#> ℹ Downloading SHSD_Open_Data_1980_2025.csv from GOV.UK.
#>       year  gss_code    la_name additions sales_to_tenants other_sales
#> 1  2015-16 E08000003 Manchester        79              358         115
#> 2  2016-17 E08000003 Manchester       142              389           9
#> 3  2017-18 E08000003 Manchester       208              485          40
#> 4  2018-19 E08000003 Manchester       147              436           4
#> 5  2019-20 E08000003 Manchester        96              419           3
#> 6  2020-21 E08000003 Manchester       191              209           7
#> 7  2021-22 E08000003 Manchester       365              376           7
#> 8  2022-23 E08000003 Manchester       196              499           9
#> 9  2023-24 E08000003 Manchester       242              250           7
#> 10 2024-25 E08000003 Manchester       413              254          18
#>    demolitions  net
#> 1           66 -460
#> 2           38 -294
#> 3            4 -321
#> 4            4 -297
#> 5           32 -358
#> 6            4  -29
#> 7            0  -18
#> 8           57 -369
#> 9           30  -45
#> 10          41  100
options(op)
# }
```
