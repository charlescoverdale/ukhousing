# ukhousing

Access UK housing data from official sources in R: house prices,
individual property sales, rents, planning data, social housing and
homelessness.

## The UK has world-class housing data. It is also a mess.

The UK publishes some of the richest housing data anywhere in the world.
Almost every home sold in England and Wales since 1995 is on the public
record, with its price and address. Rents, conservation areas, Right to
Buy sales, waiting lists and homelessness are free as well, with long
back-series, down to the level of the council.

The catch is that the data are scattered across publishers, each with
its own format, access pattern and quirks:

- **HM Land Registry** publishes Price Paid Data as large CSV files with
  no header row, 110 to 240 MB for each year. Its House Price Index is
  linked data, and the download gives the last 12 months unless told
  otherwise
- **ONS** publishes private rents as a workbook that is replaced each
  month
- **planning.data.gov.uk** lists 227 datasets, and about half of them
  are still empty
- **MHCLG** publishes social housing and homelessness as files whose
  addresses change with every release and whose layouts change every few
  years

Then councils themselves keep changing. Somerset became one council in
April 2023, and sales registered before that are filed under four
districts that no longer exist. Search the 2022 file for “SOMERSET” and
you find 2,848 sales. There were 11,745.

`ukhousing` puts all of this behind one set of functions. It finds the
current file, saves it, puts abolished districts on today’s boundaries,
and returns a data frame.

## How is this different from what already exists?

You can download the files yourself. For one council and one year that
looks like this:

``` r

# Without ukhousing
url <- "https://price-paid-data.publicdata.landregistry.gov.uk/pp-2022.csv"
download.file(url, "pp-2022.csv")                  # about 180 MB
raw <- read.csv("pp-2022.csv", header = FALSE)     # 16 columns, no names
somerset <- raw[raw$V13 %in% c("SOMERSET", "MENDIP", "SEDGEMOOR", "SOUTH SOMERSET",
                               "SOMERSET WEST AND TAUNTON"), ]
# ... name the columns, decode the property types, repeat for each year ...

# With ukhousing
somerset <- ukh_ppd(2022, la = "Somerset")
```

[uklr](https://github.com/kvasilopoulos/uklr) by Kostas Vasilopoulos
sends queries to Land Registry for the price index, transactions and
price paid records. It left CRAN in March 2026 and is available from
GitHub. `ukhousing` covers the same Land Registry series and adds rents,
planning, social housing and homelessness, so that prices can be set
beside the rest of the housing system.

## Installation

``` r

install.packages("ukhousing")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/ukhousing")
```

This page describes the development version. The [change
log](https://charlescoverdale.github.io/ukhousing/news/) lists what
differs from the version on CRAN.

## Data sources covered

| Source | What | Where | From |
|----|----|----|----|
| [HM Land Registry](https://landregistry.data.gov.uk/) | UK House Price Index | 405 areas: countries, regions, councils | 1968 to 2005, by area |
|  | Price Paid Data: single property sales | England and Wales | 1995 |
| [ONS](https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics) | Price Index of Private Rents and average rents | UK, by council | 2015 |
| [planning.data.gov.uk](https://www.planning.data.gov.uk/) | Conservation areas, brownfield land, listed buildings and more | England |  |
| [MHCLG](https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply) | New affordable homes | England, by council | 1991-92 |
|  | Social housing sales and demolitions |  | 1980-81 |
|  | Right to Buy replacements |  | 2012-13 |
|  | Dwellings by tenure |  | 2010 |
|  | Housing waiting lists |  | 1987 |
|  | Statutory homelessness |  | 2019 (England 1998) |

All are free and need no registration.

## Examples: who can afford a home?

Each example below adds a piece to the same question.

### 1. How far apart have house prices moved?

``` r

library(ukhousing)

areas <- c("London", "Bristol", "Manchester", "Sunderland")
prices <- ukh_hpi_compare(areas, from = 1995)

colours <- c("#1f4e79", "#c0504d", "#4f7942", "#7f6084")
par(mar = c(2.5, 4, 2.5, 6), las = 1, bty = "l")
matplot(prices$date, prices[-1] / 1000, type = "l", lty = 1, lwd = 2, col = colours,
        ylim = c(0, 600), yaxs = "i", xaxt = "n", xlab = "", ylab = "GBP thousand")
axis.Date(1, prices$date)
mtext(areas, side = 4, at = unlist(tail(prices[-1], 1)) / 1000, line = 0.3, col = colours)
title("Average house price, not adjusted for inflation", adj = 0, font.main = 1)
```

![Line chart of the average house price in London, Bristol, Manchester
and Sunderland since 1995](reference/figures/README-prices-1.png)

In January 1995 the average home in London cost 2.3 times as much as one
in Sunderland. By October 2026 it cost 3.6 times as much.

### 2. What does that buy?

An average hides what was sold. Price Paid Data lists single sales, so
you can split them by type of home:

``` r

# Detached, semi-detached, terraced, flat. Category A leaves out repossessions,
# buy-to-lets and sales to companies, as the House Price Index does.
manchester <- ukh_ppd(2024, la = "Manchester", category = "A")
sunderland <- ukh_ppd(2024, la = "Sunderland", category = "A")

rbind(Manchester = tapply(manchester$price, manchester$property_type, median),
      Sunderland = tapply(sunderland$price, sunderland$property_type, median))[, c("D", "S", "T", "F")]
#>                 D      S      T      F
#> Manchester 408500 282000 230000 250000
#> Sunderland 278000 157500 118000  73625
```

The first call for a year downloads its file. After that a year takes
seconds. `ukh_ppd_address("E1 6AN")` finds every sale at one postcode
with no download at all.

### 3. Is renting any easier?

``` r

rents <- ukh_pipr("two bed")
latest <- max(rents$date)
before <- seq(latest, by = "-5 years", length.out = 2)[2]
cities <- c("London", "Bristol, City of", "Manchester", "Sunderland")

now  <- rents[rents$date == latest & rents$region %in% cities, ]
then <- rents[rents$date == before, ]
now$rise_pct <- round(100 * (now$index / then$index[match(now$gss_code, then$gss_code)] - 1), 1)
now[c("date", "region", "rental_price_gbp", "rise_pct")]
#>             date           region rental_price_gbp rise_pct
#> 5291  2026-11-01 Bristol, City of             1570     35.9
#> 24024 2026-11-01           London             2253     37.1
#> 25168 2026-11-01       Manchester             1250     44.2
#> 41613 2026-11-01       Sunderland              658     30.6
```

The last column is the rise in rents over five years. It is largest in
Manchester, at 44.2 per cent.

### 4. Where is building restricted?

Planning rules are data too. Westminster’s conservation areas come back
as a table, or as map data with `format = "sf"`:

``` r

conservation <- ukh_planning("conservation-area", la = "Westminster")
nrow(conservation)
#> [1] 56
head(conservation$name)
#> [1] "Regent's Park"           "Maida Vale"              "Queens Park Estate"     
#> [4] "Fisherton Street Estate" "Lisson Grove"            "Harley Street"
```

Hilber and Vermeulen (2016) find that house prices in England respond
more strongly to local earnings where planning is more restrictive.
Coverage varies a lot between councils:
[`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)
lists the datasets and how many records each one holds.

### 5. Is social housing filling the gap?

``` r

net <- ukh_social_net(by = "england")

par(mar = c(3.5, 4, 2.5, 1), las = 1)
barplot(net$net / 1000, names.arg = substr(net$year, 1, 4), border = NA, las = 2,
        col = ifelse(net$net < 0, "#c0504d", "#1f4e79"), ylab = "Thousand homes")
abline(h = 0)
title("New low-cost rented homes less sales and demolitions, England", adj = 0, font.main = 1)
```

![Bar chart of new low-cost rented homes in England less those sold or
demolished, for each financial year since 1997-98. The balance is
negative in every year to 2007-08, and positive in every year since then
but 2015-16.](reference/figures/README-social-1.png)

On MHCLG’s figures, England lost more of these homes than it gained in
every year from 1997-98 to 2007-08. Since then it has gained more than
it lost in every year but 2015-16: in 2024-25, 40,866 homes came in and
18,462 were sold or demolished.
[`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md)
narrows this to Right to Buy, and sets each year’s sales against the
homes paid for with the receipts.

### 6. Who is left without a home?

``` r

england <- ukh_homelessness(by = "england", from = 1998)
june <- england[england$quarter_end %in% c(as.Date(c("2005-06-30", "2010-06-30")), max(england$quarter_end)), ]
june[c("quarter_end", "ta_households")]
#>     quarter_end ta_households
#> 30   2005-06-30        100970
#> 50   2010-06-30         50400
#> 114  2026-06-30        136280

# The councils with the most households in temporary accommodation, per 1,000 households
ta <- ukh_homelessness()
ta$per_1000 <- round(1000 * ta$ta_households / ta$area_households, 1)
head(ta[order(-ta$per_1000), c("quarter_end", "la_name", "ta_households", "per_1000")], 5)
#>     quarter_end     la_name ta_households per_1000
#> 288  2026-06-30      Newham          7774     61.5
#> 296  2026-06-30 Westminster          5240     50.7
#> 275  2026-06-30     Hackney          3645     32.4
#> 295  2026-06-30  Wandsworth          4468     31.1
#> 285  2026-06-30     Lambeth          4194     30.5
```

The number of households in temporary accommodation in England has more
than doubled since 2010, and the five councils with the highest rates
are all in London.

## Functions

### Land Registry

| Function | Description |
|----|----|
| [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md) | House Price Index, average prices and sales volumes for one area |
| [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md) | One measure for several areas |
| [`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md) | Monthly sales volumes for one area |
| [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md) | All the areas, with their codes |
| [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md) | Individual sales in a year, by council, postcode, type of home and more |
| [`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md) | The same for several years |
| [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md) | Number of sales and prices by month, council or type of home |
| [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md) | Every sale at a postcode |
| [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md) | One sale by its number |
| [`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md) | The path of a downloaded yearly file, or of the complete one |
| [`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md) | The answer to your own linked data query |

### ONS

| Function | Description |
|----|----|
| [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md) | Private rents and their index, by bedrooms or type of home |

### Planning (England)

| Function | Description |
|----|----|
| [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md) | Records from planning.data.gov.uk, as a table or a map |
| [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md) | The datasets it has, and the number of records in each |

### Social housing and homelessness (England)

| Function | Description |
|----|----|
| [`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md) | New affordable homes by council, tenure, provider and funding |
| [`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md) | Starts and completions by programme, yearly, half-yearly or quarterly |
| [`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md) | Homes sold or demolished |
| [`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md) | New low-cost rented homes less sales and demolitions |
| [`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md) | Homes paid for by Right to Buy receipts |
| [`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md) | Right to Buy sales against replacements |
| [`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md) | Dwellings by tenure |
| [`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md) | Households on housing registers |
| [`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md) | Homelessness assessments and temporary accommodation, by quarter |

### Saved files

| Function | Description |
|----|----|
| [`ukh_cache_info()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_cache_info.md) | What is saved, and where |
| [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md) | Delete it |

Downloads are saved in `tools::R_user_dir("ukhousing", "cache")`. Once a
copy is a week old, the next call checks for a new release.
`refresh = TRUE` checks now, `options(ukhousing.cache_max_age = 30)`
waits longer, and `options(ukhousing.cache_dir = "path")` saves
elsewhere.

## References

- Chi, B., Dennett, A., Oléron-Evans, T. and Morphet, R. (2021). A new
  attribute-linked residential property price dataset for England and
  Wales, 2011-2019. *UCL Open Environment*, 2.
  [doi:10.14324/111.444/ucloe.000019](https://doi.org/10.14324/111.444/ucloe.000019).
  Links Price Paid Data to floor areas, to give prices per square metre.
- Hilber, C. A. L. and Vermeulen, W. (2016). The impact of supply
  constraints on house prices in England. *The Economic Journal*,
  126(591), 358-405.
  [doi:10.1111/ecoj.12213](https://doi.org/10.1111/ecoj.12213).

## Related packages

| Package | What it adds |
|----|----|
| [ons](https://github.com/charlescoverdale/ons) | Earnings, population and inflation from the Office for National Statistics |
| [boe](https://github.com/charlescoverdale/boe) | Mortgage rates and approvals from the Bank of England |
| [hmrc](https://github.com/charlescoverdale/hmrc) | Stamp duty receipts and property transactions from HM Revenue and Customs |
| [obr](https://github.com/charlescoverdale/obr) | Official forecasts for the economy and public finances |
| [inflateR](https://github.com/charlescoverdale/inflateR) | House prices in real terms |

## Licence

The package is under the MIT licence. The sources publish under the
[Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/),
and each function’s help page names its source. The addresses in Price
Paid Data are an exception: they include Royal Mail and Ordnance Survey
data, which may be used for personal or non-commercial purposes and to
show residential property prices, but not otherwise without permission.
See
[`?ukh_ppd`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).

Contains HM Land Registry data © Crown copyright and database right
2021. This data is licensed under the Open Government Licence v3.0.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/ukhousing/issues).

## Keywords

UK housing, house prices, Land Registry, House Price Index, price paid
data, private rents, planning, conservation areas, social housing, Right
to Buy, homelessness, MHCLG, ONS
