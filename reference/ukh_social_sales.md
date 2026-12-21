# Social housing sales and demolitions in England

Homes that left the social housing stock in England, by local authority,
financial year, landlord and route, from the MHCLG social housing sales
and demolitions open data (1980-81 onwards). Covers Right to Buy and
other sales to sitting tenants, other sales, sales of shared ownership
homes whose owners have bought the whole home ("fully staircased LCHO
sales") and demolitions, for both council and housing association stock.

## Usage

``` r
ukh_social_sales(
  area = NULL,
  from = NULL,
  to = NULL,
  provider = NULL,
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Social housing
sales and demolitions open data, from Local Authority Housing Statistics
and the Regulator of Social Housing's Statistical Data Return.
Accredited official statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales>

## Arguments

- area:

  Optional character vector of English local authorities or regions, as
  names (`"Manchester"`, `"London"`) or GSS codes (`"E08000003"`,
  `"E12000007"`). Codes of abolished districts resolve to their
  successor. `NULL` (default) returns all of England.

- from, to:

  Optional first and last financial year, as `"2015-16"` or `2015`.

- provider:

  Optional landlord before the sale: `"LA"` (local authority) or `"PRP"`
  (private registered provider, mostly housing associations).

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year`, `gss_code`, `la_name`, `region_code`,
`region_name`, `provider`, `disposal` (`"sale"` or `"demolition"`),
`route` (`"Sales to sitting tenants"`, `"Other Sales"`, `"LCHO sales"`
or `"Demolition"`), `scheme` (the finest breakdown: `"Right to Buy"`,
`"Preserved Right to Buy"`, `"Right to Acquire"` and so on, split out
from 2022-23) and `units`.

## Details

Local authorities are on current boundaries, as in
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md).

## See also

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md),
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md),
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md),
[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  rtb <- ukh_social_sales(from = 2015, provider = "LA")
  rtb <- rtb[rtb$scheme == "Right to Buy", ]
  aggregate(units ~ year, rtb, sum)
})
#>       year units
#> 1  2015-16 12220
#> 2  2016-17 13433
#> 3  2017-18 12750
#> 4  2018-19 10926
#> 5  2019-20 10568
#> 6  2020-21  6918
#> 7  2021-22 10969
#> 8  2022-23 11223
#> 9  2023-24  7068
#> 10 2024-25  7617
options(op)
# }
```
