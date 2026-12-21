# Right to Buy replacements in England

Homes started, bought and completed in England with money from Right to
Buy sales of council homes, by local authority, financial year and
provider, from the MHCLG Right to Buy replacements open data (2012-13
onwards). Since Right to Buy was reinvigorated in April 2012, councils
keep part of the receipt from each sale to fund a replacement home and
pass the rest to the government, which funds replacements through Homes
England and the Greater London Authority (GLA).

## Usage

``` r
ukh_rtb_replacements(
  area = NULL,
  from = NULL,
  to = NULL,
  provider = NULL,
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Right to Buy
replacements open data, from the Pooling of Housing Capital Receipts
return, Homes England and the GLA. Official statistics.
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

  Optional: `"LA"` (local authority) or `"HE/GLA"` (Homes England or the
  GLA).

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year` (financial year, `"2025-26"`),
`gss_code`, `la_name`, `region_code`, `region_name`, `provider` (`"LA"`
or `"HE/GLA"`), `type` (`"start"`, `"acquisition"`,
`"start or acquisition"` or `"completion"`) and `units`.

## Details

MHCLG counts a home as replaced when it is started on site or acquired.
Completions are a separate count of the same new-build homes once
finished, so do not add them to starts. Starts and acquisitions are
reported separately from 2017-18; earlier rows are
`"start or acquisition"`. Homes England did not separately identify
starts funded from receipts in 2023-24, so that year is an undercount,
and council completions come from a different return from 2021-22.

Local authorities are on current boundaries, as in
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md);
homes funded by Homes England or the GLA are counted in the local
authority where they are.

## See also

[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md)
to set replacements against sales.

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md),
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md),
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  repl <- ukh_rtb_replacements(from = "2017-18")
  xtabs(units ~ year + type, repl)
})
#>          type
#> year      acquisition completion start start or acquisition
#>   2017-18        2012       2235  3038                  158
#>   2018-19        2449       2501  2682                  177
#>   2019-20        2890       2255  3216                    0
#>   2020-21        2598       1993  3606                    0
#>   2021-22        2431       3167  2685                    0
#>   2022-23        1203       3203  2395                    0
#>   2023-24        1665       2263  1780                    0
#>   2024-25        2145       2066  1557                    0
#>   2025-26        1895       2597  1557                    0
options(op)
# }
```
