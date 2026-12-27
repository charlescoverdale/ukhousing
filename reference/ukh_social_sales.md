# Social housing sales and demolitions in England

Homes sold or demolished by councils and housing associations, by
council, financial year and kind of sale, from MHCLG's social housing
sales and demolitions open data.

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
sales and demolitions open data.
<https://www.gov.uk/government/statistical-data-sets/live-tables-on-social-housing-sales>

## Arguments

- area:

  Councils or English regions, as names (`"Manchester"`, `"London"`) or
  GSS codes. The code of an abolished district finds the council that
  replaced it.

- from, to:

  First and last financial year, as `"2015-16"` or `2015`.

- provider:

  Who owned the home: `"LA"` for councils or `"PRP"` for private
  registered providers, mostly housing associations.

- refresh:

  `TRUE` to look for a new release now rather than when the saved copy
  is `getOption("ukhousing.cache_max_age", 7)` days old.

## Value

A data frame with a row for each combination of:

- year:

  Financial year.

- gss_code, la_name, region_code, region_name:

  Present council and region.

- provider:

  `"LA"` or `"PRP"`.

- disposal:

  `"sale"` or `"demolition"`.

- route:

  `"Sales to sitting tenants"`, `"Other Sales"`, `"LCHO sales"` or
  `"Demolition"`.

- scheme:

  The same in more detail, such as `"Right to Buy"`.

- units:

  Homes.

## What is recorded from when

|  |  |  |
|----|----|----|
|  | Council homes | Housing association homes |
| Sales to sitting tenants | 1980-81 | 1996-97 |
| Other sales | 1990-91 | 2001-02 |
| Demolitions | 1997-98 | 1997-98 |
| Shared ownership bought in full ("LCHO sales") | 2018-19 | 2001-02 |

- **Housing association figures by council start in 2011-12.** Before
  that they are recorded for England only, and `gss_code` is `NA`:
  16,161 homes in 2002-03, for example, against 75,549 with a council.
  Adding up councils misses them.

- `scheme` splits sales to sitting tenants by housing associations
  (Preserved Right to Buy, Right to Acquire, Voluntary Right to Buy)
  only from 2022-23. Earlier ones are
  `"Unspecified sales to sitting tenants"`.

- Councils are on present boundaries, as in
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
