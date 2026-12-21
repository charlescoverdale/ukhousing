# Net change in the social rented stock in England

New social rented homes minus homes lost from the social rented stock,
by financial year, for local authorities, regions or England. Combines
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md)
(additions) with
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md)
(losses), for the years both cover.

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

## Arguments

- area:

  Optional character vector of English local authorities or regions, as
  names (`"Manchester"`, `"London"`) or GSS codes (`"E08000003"`,
  `"E12000007"`). Codes of abolished districts resolve to their
  successor. `NULL` (default) returns all of England.

- from, to:

  Optional first and last financial year, as `"2015-16"` or `2015`.

- by:

  Level of the result: `"la"` (default, current local authorities),
  `"region"` or `"england"`. Homes MHCLG cannot place in a local
  authority count towards England only.

- tenure:

  Tenures counted as additions. Default: the three low-cost rented
  tenures, `"Social Rent"`, `"London Affordable Rent"` and
  `"Affordable Rent"`.

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year`, the area columns for `by` (`gss_code`
and `la_name`, or `region_code` and `region_name`), `additions`,
`sales_to_tenants`, `other_sales`, `demolitions` and `net`
(`additions - sales_to_tenants - other_sales - demolitions`). Local
authority and region results include a row for every area and year, with
zeros where nothing was recorded.

## Details

Additions are completions of the tenures in `tenure`, new build and
acquisitions, by any provider. Losses are sales to sitting tenants
(Right to Buy, Preserved Right to Buy, Right to Acquire and Voluntary
Right to Buy), other sales and demolitions. Fully staircased shared
ownership sales are left out: those homes leave the shared ownership
stock, not the rented stock. Changes of tenure within the stock, such as
Social Rent homes re-let at Affordable Rent, are not recorded in either
source, so with `tenure = "Social Rent"` the result overstates the
change in Social Rent homes.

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
#> ℹ Downloading AHS_199192_to_202526_open_data.csv from GOV.UK...
#> ℹ Downloading SHSD_Open_Data_1980_2025.csv from GOV.UK...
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
