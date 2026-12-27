# Dwelling stock by tenure in England

Homes in each English council's area on 31 March, by tenure, since 2010,
from MHCLG's Live Table 100. Council homes (`"Local authority"`) and
housing association homes (`"Private registered provider"`) make up the
social stock.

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

Ministry of Housing, Communities and Local Government, Live Table 100.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants>

## Arguments

- area:

  Councils or English regions, as names (`"Manchester"`, `"London"`) or
  GSS codes. The code of an abolished district finds the council that
  replaced it.

- from, to:

  First and last year: `2015` is 31 March 2015, and so is `"2014-15"`.

- tenure:

  Tenures to keep: `"Local authority"`, `"Private registered provider"`,
  `"Other public sector"` or `"Private sector"`, in upper or lower case.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with `year`, `gss_code`, `la_name`, `region_code`,
`region_name`, `tenure` and `dwellings`. Needs the readODS package.

## Details

- Private sector stock is what is left when the other tenures are taken
  from an estimate of all homes, rolled forward from the Census. It is
  not exact to the last home, and the latest four years are provisional
  until the next Census.

- Housing association stock includes bedspaces in hostels and the like,
  which puts it about 60,000 to 87,000 above MHCLG's Tables 104 and 109.

- For a few councils in 2012 to 2018 MHCLG's published total is not the
  sum of its tenures: Cheshire East in 2013 differs by about 5,600.

- Councils are on present boundaries. Districts abolished since are
  added to the council that replaced them.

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
  stock <- ukh_dwelling_stock("Manchester", from = 2020)
  tapply(stock$dwellings, stock[c("year", "tenure")], sum)

  # Social housing share of all homes in England
  eng <- ukh_dwelling_stock(from = 2025)
  social <- eng$tenure %in% c("Local authority", "Private registered provider")
  sum(eng$dwellings[social]) / sum(eng$dwellings)
})
#> ℹ Downloading LiveTable100.ods from GOV.UK.
#> [1] 0.1653788
options(op)
# }
```
