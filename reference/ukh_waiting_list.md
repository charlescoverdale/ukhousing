# Households on housing waiting lists in England

Households on each English council's housing register (its waiting list
for social housing) since 1987, from MHCLG's Live Table 600.

## Usage

``` r
ukh_waiting_list(area = NULL, from = NULL, to = NULL, refresh = FALSE)
```

## Source

Ministry of Housing, Communities and Local Government, Live Table 600.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies>

## Arguments

- area:

  Councils or English regions, as names (`"Manchester"`, `"London"`) or
  GSS codes. The code of an abolished district finds the council that
  replaced it.

- from, to:

  First and last year: `2015` is 31 March 2015, and so is `"2014-15"`.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with `year`, `gss_code`, `la_name`, `region_code`,
`region_name` and `households`. Needs the readODS package.

## Details

A register is not a count of households in need:

- Councils decide who may join and how often to remove people who no
  longer need to move. The Localism Act 2011 let them restrict who
  qualifies. Changes over time and differences between councils partly
  reflect that.

- A household can be on more than one register, so England's total
  counts some more than once. Council tenants waiting for a transfer are
  left out; tenants of other social landlords are not.

- The date is 31 March from 2019 and 1 April before. Figures before 2012
  are less reliable.

- Telford and Wrekin has had no register since March 2021. Epping Forest
  changed what it counts in 2022-23.

- MHCLG's estimates for councils that did not report are included. Where
  it made none the value is `NA`.

- Councils are on present boundaries. Districts abolished since are
  added to the council that replaced them.

## See also

Other social housing:
[`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md),
[`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md),
[`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md),
[`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md),
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md),
[`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md),
[`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md),
[`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = tempdir())
try({
  wl <- ukh_waiting_list(from = 2015)
  aggregate(households ~ year, wl, sum)

  head(ukh_waiting_list("London", from = 2025))
})
#> ℹ Downloading Live_Table_600.ods from GOV.UK.
#>   year  gss_code              la_name region_code region_name households
#> 1 2025 E09000001       City of London   E12000007      London        800
#> 2 2025 E09000002 Barking and Dagenham   E12000007      London       4253
#> 3 2025 E09000003               Barnet   E12000007      London       3485
#> 4 2025 E09000004               Bexley   E12000007      London       1640
#> 5 2025 E09000005                Brent   E12000007      London      36534
#> 6 2025 E09000006              Bromley   E12000007      London       3430
options(op)
# }
```
