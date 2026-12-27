# Right to Buy replacements in England

Homes started, bought and completed with money from Right to Buy sales,
by council, financial year and who provided them, since 2012-13, from
MHCLG's Right to Buy replacements open data.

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
replacements open data.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales>

## Arguments

- area:

  Councils or English regions, as names (`"Manchester"`, `"London"`) or
  GSS codes. The code of an abolished district finds the council that
  replaced it.

- from, to:

  First and last financial year, as `"2015-16"` or `2015`.

- provider:

  `"LA"` for councils, or `"HE/GLA"` for Homes England and the GLA.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with `year` (financial year), `gss_code`, `la_name`,
`region_code`, `region_name`, `provider`, `type` (`"start"`,
`"acquisition"`, `"start or acquisition"` or `"completion"`) and
`units`.

## Details

Since April 2012 councils have been able to keep receipts from Right to
Buy sales to pay for replacement homes. Receipts they do not spend in
time, or choose to return, go to Homes England and the Greater London
Authority (GLA), which pay for replacements with them.

- MHCLG counts a home as a replacement when it is started or bought.
  Completions count the same new homes again once they are finished, so
  do not add them to starts.

- Starts and acquisitions are separate from 2017-18. Before that they
  are `"start or acquisition"`.

- Homes England has not recorded separately which starts were paid for
  from receipts since 2023-24, so the figures from then on may be too
  low.

- Councils' completions come from a different return from 2021-22.

- Use these figures, not the `"Right to Buy recycled receipts"` funding
  stream in
  [`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md).
  The two differ, and MHCLG prefers these.

- Councils are on present boundaries. Homes paid for by Homes England or
  the GLA are under the council where they stand.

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
  tapply(repl$units, repl[c("year", "type")], sum)
})
#>          type
#> year      acquisition completion start start or acquisition
#>   2017-18        2012       2235  3038                  158
#>   2018-19        2449       2501  2682                  177
#>   2019-20        2890       2255  3216                   NA
#>   2020-21        2598       1993  3606                   NA
#>   2021-22        2431       3167  2685                   NA
#>   2022-23        1203       3203  2395                   NA
#>   2023-24        1665       2263  1780                   NA
#>   2024-25        2145       2066  1557                   NA
#>   2025-26        1895       2597  1557                   NA
options(op)
# }
```
