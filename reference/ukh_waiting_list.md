# Households on housing waiting lists in England

Households on each English local authority's housing register (its
waiting list for social housing) on 31 March, from MHCLG Live Table 600
(1987 onwards).

## Usage

``` r
ukh_waiting_list(area = NULL, from = NULL, to = NULL, refresh = FALSE)
```

## Source

Ministry of Housing, Communities and Local Government, Live Table 600,
from Local Authority Housing Statistics and earlier returns. Accredited
official statistics.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies>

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

- refresh:

  Logical. Look for a new release even if the cached copy is recent?
  Default `FALSE`.

## Value

A data frame with columns `year`, `gss_code`, `la_name`, `region_code`,
`region_name` and `households`. Requires the readODS package.

## Details

A register is not a count of households in need. Councils decide who may
join and how often to remove households who no longer need to move, and
many cut their registers after the Localism Act 2011 let them restrict
who qualifies, so changes over time and differences between councils
partly reflect policy. Until 2018 the count is for 1 April rather than
31 March. Telford and Wrekin has had no register since March 2021.
Values MHCLG imputed for councils that did not report are included;
values it could not impute are `NA`.

Local authorities are on current boundaries: registers of districts
since abolished are added into the authority that covers the area now.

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
  wl <- ukh_waiting_list(from = 2010)
  aggregate(households ~ year, wl, sum)

  ukh_waiting_list("London", from = 2026)
})
#> ℹ Downloading Live_Table_600.ods from GOV.UK...
#>    year  gss_code                la_name region_code region_name households
#> 1  2026 E09000001         City of London   E12000007      London       1060
#> 2  2026 E09000002   Barking and Dagenham   E12000007      London       4912
#> 3  2026 E09000003                 Barnet   E12000007      London       3773
#> 4  2026 E09000004                 Bexley   E12000007      London       1540
#> 5  2026 E09000005                  Brent   E12000007      London      37926
#> 6  2026 E09000006                Bromley   E12000007      London       3430
#> 7  2026 E09000007                 Camden   E12000007      London       6048
#> 8  2026 E09000008                Croydon   E12000007      London       8536
#> 9  2026 E09000009                 Ealing   E12000007      London       5984
#> 10 2026 E09000010                Enfield   E12000007      London       7033
#> 11 2026 E09000011              Greenwich   E12000007      London      25483
#> 12 2026 E09000012                Hackney   E12000007      London       7901
#> 13 2026 E09000013 Hammersmith and Fulham   E12000007      London       2248
#> 14 2026 E09000014               Haringey   E12000007      London      14665
#> 15 2026 E09000015                 Harrow   E12000007      London       2022
#> 16 2026 E09000016               Havering   E12000007      London       1405
#> 17 2026 E09000017             Hillingdon   E12000007      London       2005
#> 18 2026 E09000018               Hounslow   E12000007      London       5100
#> 19 2026 E09000019              Islington   E12000007      London      16766
#> 20 2026 E09000020 Kensington and Chelsea   E12000007      London       2829
#> 21 2026 E09000021   Kingston upon Thames   E12000007      London       1935
#> 22 2026 E09000022                Lambeth   E12000007      London      24660
#> 23 2026 E09000023               Lewisham   E12000007      London      11084
#> 24 2026 E09000024                 Merton   E12000007      London      11249
#> 25 2026 E09000025                 Newham   E12000007      London      43912
#> 26 2026 E09000026              Redbridge   E12000007      London       4646
#> 27 2026 E09000027   Richmond upon Thames   E12000007      London       2415
#> 28 2026 E09000028              Southwark   E12000007      London      16406
#> 29 2026 E09000029                 Sutton   E12000007      London       3284
#> 30 2026 E09000030          Tower Hamlets   E12000007      London      31382
#> 31 2026 E09000031         Waltham Forest   E12000007      London      14340
#> 32 2026 E09000032             Wandsworth   E12000007      London       8126
#> 33 2026 E09000033            Westminster   E12000007      London       7047
options(op)
# }
```
