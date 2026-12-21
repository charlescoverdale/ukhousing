# Affordable housing supply in England

Additional affordable homes in England by local authority, financial
year, tenure, provider and funding programme, from the MHCLG affordable
housing supply open data (1991-92 onwards). The funding stream column
identifies homes funded by a named programme, such as the Affordable
Homes Programme 2021-26 (`"AHP 21-26"`) and its successor, the Social
and Affordable Homes Programme 2026-36 (`"SAHP 26-36"`).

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
housing supply open data. Accredited official statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply>

## Arguments

- area:

  Optional character vector of English local authorities or regions, as
  names (`"Manchester"`, `"London"`) or GSS codes (`"E08000003"`,
  `"E12000007"`). Codes of abolished districts resolve to their
  successor. `NULL` (default) returns all of England.

- from, to:

  Optional first and last financial year, as `"2015-16"` or `2015`.

- stage:

  `"completions"` (default) or `"starts"` (starts on site, recorded from
  2015-16 for homes funded by Homes England and the GLA, and section 106
  homes).

- tenure:

  Optional character vector of tenures to keep, such as `"Social Rent"`
  or `"Shared Ownership"` (case-insensitive).

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame, one row per combination of the columns below: `year`
(financial year, `"2024-25"`), `gss_code` and `la_name` (current local
authority; `NA` where MHCLG does not know it), `region_code`,
`region_name`, `tenure`, `stage` (`"completion"` or `"start"`), `build`
(`"new build"`, `"acquisition"` or `NA`), `provider` (`"LA"` local
authority, `"PRP"` private registered provider, `"NRP"` non-registered
provider, or `NA`), `s106` (`TRUE` for homes delivered through section
106 agreements), `funding_stream`, `rural_urban` and `units`.

## Details

Local authorities are on current boundaries: homes reported by a
district since abolished (for example Carlisle or Mendip) are counted in
the authority that covers the area now (Cumberland, Somerset).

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
#> ℹ Downloading AHS_199192_to_202526_open_data.csv from GOV.UK...
#>      year           tenure units
#> 1 2025-26  Affordable Rent    65
#> 2 2025-26 Shared Ownership   498
#> 3 2025-26      Social Rent  1821
#> 4 2025-26          Unknown  1817
options(op)
# }
```
