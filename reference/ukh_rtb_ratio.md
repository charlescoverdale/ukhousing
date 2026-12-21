# Right to Buy sales against replacements in England

Council homes sold under Right to Buy and the replacement homes funded
from the receipts, by financial year, for local authorities, regions or
England (2012-13 onwards), from the MHCLG Right to Buy sales and
replacements open data.

## Usage

``` r
ukh_rtb_ratio(
  area = NULL,
  from = NULL,
  to = NULL,
  by = c("la", "region", "england"),
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Right to Buy
sales open data and Right to Buy replacements open data. Official
statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales>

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

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year`, the area columns for `by` (`gss_code`
and `la_name`, or `region_code` and `region_name`), `eligible_sales`
(local authorities report some sales as fractions), `replacements`
(starts and acquisitions), `completions` and `replacements_per_sale`
(`replacements / eligible_sales`, `NA` with no sales). Local authority
and region results include a row for every area and year, with zeros
where nothing was recorded.

## Details

Sales are "eligible sales": council sales whose receipts fall under the
pooling rules. Nearly all are Right to Buy sales; a few are shared
ownership and other discounted sales to tenants. Right to Buy sales of
homes built after July 2008 are left out. They are published about six
months before the full count of Right to Buy sales in
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
which is MHCLG's definitive source, so the latest year appears here
first.

Replacements are starts and acquisitions funded by the receipts, by
councils, Homes England and the GLA (see
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md)).
`replacements_per_sale` compares the two in the same year, but councils
have three years (five since April 2021) to spend a receipt, so compare
totals over several years rather than a single year. It is not the
former one-for-one replacement target, which was measured against sales
above a 2012 forecast and which MHCLG stopped reporting in 2025.

## See also

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md),
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md),
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  ukh_rtb_ratio(by = "england")

  # Totals since 2012-13 for one council
  man <- ukh_rtb_ratio("Manchester")
  colSums(man[c("eligible_sales", "replacements", "completions")])
})
#> ℹ Downloading Right_to_Buy_replacements_open_data.csv from GOV.UK...
#> ℹ Downloading Right_to_Buy_sales_open_data.csv from GOV.UK...
#> eligible_sales   replacements    completions 
#>           2196            127             35 
options(op)
# }
```
