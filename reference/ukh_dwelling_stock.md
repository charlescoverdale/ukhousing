# Dwelling stock by tenure in England

Dwellings in each English local authority on 31 March, by tenure, from
MHCLG Live Table 100 (2010 onwards). Council homes (`"Local authority"`)
and housing association homes (`"Private registered provider"`) make up
the social housing stock.

## Usage

``` r
ukh_dwelling_stock(
  area = NULL,
  from = NULL,
  to = NULL,
  tenure = NULL,
  refresh = FALSE
)
```

## Source

Ministry of Housing, Communities and Local Government, Live Table 100,
from Dwelling stock estimates in England. Accredited official
statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants>

## Arguments

- area:

  Optional character vector of English local authorities or regions, as
  names (`"Manchester"`, `"London"`) or GSS codes (`"E08000003"`,
  `"E12000007"`). Codes of abolished districts resolve to their
  successor. `NULL` (default) returns all of England.

- from, to:

  Optional first and last year, as `2015` (the stock on 31 March 2015).
  A financial year such as `"2014-15"` means its last day, 31 March
  2015.

- tenure:

  Optional character vector of tenures to keep: `"Local authority"`,
  `"Private registered provider"`, `"Other public sector"` or
  `"Private sector"` (case-insensitive).

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year`, `gss_code`, `la_name`, `region_code`,
`region_name`, `tenure` and `dwellings`. Summed, the four tenures give
the total stock; for a few councils in 2012 to 2018 MHCLG's published
total differs from the sum of its tenures (Cheshire East in 2013, by
about 5,600 dwellings). Requires the readODS package.

## Details

Council stock comes from Local Authority Housing Statistics and housing
association stock from the Regulator of Social Housing. Private sector
stock is an estimate: total dwellings, rolled forward from the Census,
less the other tenures, so it is not exact to the last dwelling. MHCLG
marks the latest four years provisional until the next Census.

Local authorities are on current boundaries: districts since abolished
are added into the authority that covers the area now.

## See also

[`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md)
for households on housing registers.

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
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
  stock <- ukh_dwelling_stock("Manchester")
  xtabs(dwellings ~ year + tenure, stock)

  # Social housing share of all dwellings in England
  eng <- ukh_dwelling_stock(from = 2025)
  social <- eng$tenure %in% c("Local authority", "Private registered provider")
  sum(eng$dwellings[social]) / sum(eng$dwellings)
})
#> ℹ Downloading LiveTable100.ods from GOV.UK...
#> [1] 0.1653788
options(op)
# }
```
