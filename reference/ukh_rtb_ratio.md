# Right to Buy sales against replacements in England

Council homes sold under Right to Buy and the replacements paid for from
the receipts, by financial year since 2012-13, for councils, regions or
England.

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
sales open data and Right to Buy replacements open data.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales>

## Arguments

- area:

  Councils or regions, as names or GSS codes. With `by = "region"`,
  regions only. Not used with `by = "england"`.

- from, to:

  First and last financial year, as `"2015-16"` or `2015`.

- by:

  `"la"` (default, present-day councils), `"region"` or `"england"`.
  Homes that MHCLG cannot place in a council count towards England only.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with a row for every area and year, zero where nothing was
recorded: `year`; the area columns (`gss_code` and `la_name`, or
`region_code` and `region_name`); `eligible_sales` (some councils report
fractions of a sale); `replacements`; `completions`; and
`replacements_per_sale`, `NA` in a year with no sales.

## Details

`replacements_per_sale` sets the two against each other in the same
year, but councils may take years to spend a receipt: three at first,
five since April 2021, and ten for receipts from 2027-28 ([MHCLG
guidance](https://www.gov.uk/government/publications/retained-right-to-buy-receipts-and-their-use-for-replacement-supply-guidance)).
So compare totals over several years, not one.

- Sales are "eligible sales", those whose receipts come under MHCLG's
  rules. A few are shared ownership or other discounted sales to
  tenants. Right to Buy sales of homes built after July 2008 are left
  out. The full count is in
  [`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md),
  which is published about six months later.

- Replacements are starts and acquisitions, by councils, Homes England
  and the GLA. See
  [`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md)
  for what they cover.

- This is not the government's former target of one replacement for each
  additional sale, which was measured against a 2012 forecast. MHCLG
  stopped reporting that in 2025.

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
#> ℹ Downloading Right_to_Buy_replacements_open_data.csv from GOV.UK.
#> ℹ Downloading Right_to_Buy_sales_open_data.csv from GOV.UK.
#> eligible_sales   replacements    completions 
#>           2196            127             35 
options(op)
# }
```
