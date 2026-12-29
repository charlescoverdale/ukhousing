
<!-- README.md is made from README.Rmd by data-raw/readme.R. Edit README.Rmd. -->

# ukhousing

<!-- badges: start -->

[![CRAN
status](https://www.r-pkg.org/badges/version/ukhousing)](https://CRAN.R-project.org/package=ukhousing)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/ukhousing)](https://cran.r-project.org/package=ukhousing)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/ukhousing)](https://CRAN.R-project.org/package=ukhousing)
[![R-CMD-check](https://github.com/charlescoverdale/ukhousing/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/charlescoverdale/ukhousing/actions/workflows/R-CMD-check.yaml)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

Download UK house prices, individual property sales, private rents and
planning records from their official sources into R.

## The UK has world-class housing data. It is also a mess.

Most homes sold in England and Wales since 1995 are on the public
record, with their price and address. House prices go back to 1968.
Rents, conservation areas and listed buildings are free as well, and
none of it needs a password.

The catch is that the data are scattered across publishers, each with
its own format and quirks:

- **HM Land Registry’s Price Paid Data** come as large CSV files with no
  header row, 110 to 240 MB for each year
- **The UK House Price Index** gives the last 12 months unless told
  otherwise
- **ONS private rents** come as a workbook at an address that changes
  each month
- **planning.data.gov.uk** has 113 datasets, and warns that they may not
  cover all of England yet

Then councils themselves keep changing. Cumberland became a council in
April 2023, and sales registered before that are filed under three
districts that no longer exist, in a county called Cumbria. Look for
“CUMBERLAND” in the 2022 file and you find 1,222 sales. With the
districts it replaced there were 5,688.

`ukhousing` puts all of this behind a few functions. It finds the
current file, saves it, adds the sales of abolished districts to today’s
councils, and returns a data frame.

## How is this different from what already exists?

You can download the files yourself. For one council and one year that
looks like this:

``` r
# Without ukhousing
url <- "https://price-paid-data.publicdata.landregistry.gov.uk/pp-2022.csv"
download.file(url, "pp-2022.csv")                  # about 190 MB
raw <- read.csv("pp-2022.csv", header = FALSE)     # 16 columns, no names
cumberland <- raw[raw$V13 %in% c("CUMBERLAND", "ALLERDALE", "CARLISLE", "COPELAND"), ]
# ... name the columns, turn the dates into dates, repeat for each year ...

# With ukhousing
cumberland <- ukh_ppd(2022, la = "Cumberland")
```

[uklr](https://github.com/kvasilopoulos/uklr) by Kostas Vasilopoulos
also reads Land Registry data. It asks Land Registry’s query service for
the price index, for sales by postcode, and for the number of
applications to the register, which `ukhousing` does not have. It left
CRAN in March 2026 and is available from GitHub. `ukhousing` reads the
whole file of sales for a year, so you can take a council, a type of
home or the entire country, and adds rents and planning.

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

## Examples

Who can afford a home? Each example adds a piece to the answer.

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

<img src="man/figures/README-prices-1.png" alt="Line chart of the average house price in London, Bristol, Manchester and Sunderland since 1995"  />

In January 1995 the average home in London cost 2.3 times as much as one
in Sunderland. By October 2026 it cost 3.6 times as much.

### 2. What does that buy?

An average hides what was sold. Price Paid Data lists single sales, so
you can split them by type of home:

``` r
# D detached, S semi-detached, T terraced, F flat. Category A leaves out
# repossessions, sales to companies and buy-to-lets known from their mortgage.
manchester <- ukh_ppd(2024, la = "Manchester", category = "A")
sunderland <- ukh_ppd(2024, la = "Sunderland", category = "A")

rbind(Manchester = tapply(manchester$price, manchester$property_type, median),
      Sunderland = tapply(sunderland$price, sunderland$property_type, median))[, c("D", "S", "T", "F")]
#>                 D      S      T      F
#> Manchester 408500 282000 230000 250000
#> Sunderland 278000 157500 118000  73625
```

These are medians, in pounds. A typical flat in Manchester cost more
than a typical semi-detached house in Sunderland: GBP 250,000 against
GBP 157,500.

The first call for a year downloads its file. After that a year takes
seconds. For one postcode, `ukh_ppd_address("E1 6AN")` finds the sales
since 1995 without that download.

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

Planning rules are data too. In a conservation area, for example,
demolishing a building of 115 cubic metres or more [generally needs
planning
permission](https://www.planningportal.co.uk/permission/responsibilities/other-permissions-you-may-require/conservation-areas).
The shapes come as text that the
[sf](https://CRAN.R-project.org/package=sf) package turns into a map:

``` r
areas <- ukh_planning("conservation-area", la = "Westminster")
nrow(areas)
#> [1] 56
head(areas$name)
#> [1] "Regent's Park"           "Maida Vale"              "Queens Park Estate"     
#> [4] "Fisherton Street Estate" "Lisson Grove"            "Harley Street"

shapes <- sf::st_as_sf(areas, wkt = "geometry", crs = 4326)
shapes <- sf::st_transform(shapes, 27700)  # the British National Grid, in metres
par(mar = c(0.5, 0.5, 2.5, 0.5))
plot(sf::st_geometry(shapes), col = "#1f4e7966", border = "#1f4e79")
title("Conservation areas in Westminster", adj = 0, font.main = 1)
```

<img src="man/figures/README-planning-1.png" alt="Map of the conservation areas in Westminster"  />

Westminster’s 56 conservation areas cover 17.0 square kilometres. Hilber
and Vermeulen (2016) find that house prices in England respond more
strongly to local earnings where planning is more restrictive.

Coverage varies a lot between councils, so an empty answer does not mean
that a place has no such areas.

## Functions

| Source | What it covers | From |
|----|----|----|
| [HM Land Registry](https://landregistry.data.gov.uk/) | House Price Index: 405 countries, regions, counties and councils in the UK | 1968 to 2005, by area |
|  | Price Paid Data: single sales in England and Wales | 1995 |
| [ONS](https://www.ons.gov.uk/economy/inflationandpriceindices/datasets/priceindexofprivaterentsukmonthlypricestatistics) | Private rents in the UK, by council | 2015 |
| [planning.data.gov.uk](https://www.planning.data.gov.uk/) | Planning records in England | Varies |

### House prices

| Function | Description |
|----|----|
| `ukh_hpi()` | House Price Index, average prices and number of sales for one area |
| `ukh_hpi_compare()` | One measure for several areas |
| `ukh_regions()` | All the areas, with their codes |

### Single sales

| Function | Description |
|----|----|
| `ukh_ppd()` | The sales in a year, by council, postcode or type of home |
| `ukh_ppd_address()` | The sales at one postcode since 1995 |

### Rents and planning

| Function | Description |
|----|----|
| `ukh_pipr()` | Private rents and their index, by bedrooms or type of home |
| `ukh_planning()` | Conservation areas, listed buildings, brownfield land and other planning records |

### Saved files

| Function            | Description                            |
|---------------------|----------------------------------------|
| `ukh_clear_cache()` | Delete the files the package has saved |

### Good to know

- **Saved files.** Downloads are kept in
  `tools::R_user_dir("ukhousing", "cache")`. Once a copy is a week old,
  the next call checks for a new release. `refresh = TRUE` checks now,
  `options(ukhousing.cache_max_age = 30)` waits longer, and
  `options(ukhousing.cache_dir = "path")` saves elsewhere
- **When a site is down,** you get the saved copy and a warning with its
  date
- **Recent numbers of sales are far too low.** A sale is in the data
  only once it is registered. Four months on, when a month’s number
  first comes out, about a third of its sales are still missing. Eight
  months on it is about a fifth. New homes take longer still. So don’t
  compare the last year with the one before. Recent prices are revised
  for the same reason
- **An average price is not the mean price paid.** The House Price Index
  allows for the mix of homes sold. `ukh_ppd()` gives the prices
  themselves
- **Several years of sales:**
  `do.call(rbind, lapply(2021:2024, ukh_ppd, la = "Leeds"))`. Reading a
  year takes up to about 1 GB of memory
- **Planning records** stop at 10,000 for each call, which is the
  service’s limit. A warning says when there are more, and where to
  download them all

## Academic references

- Chi, B., Dennett, A., Oléron-Evans, T. and Morphet, R. (2021). A new
  attribute-linked residential property price dataset for England and
  Wales, 2011-2019. *UCL Open Environment*, 2.
  [doi:10.14324/111.444/ucloe.000019](https://doi.org/10.14324/111.444/ucloe.000019).
  Links Price Paid Data to floor areas from energy certificates, to give
  prices per square metre. A guide to what the sales records can be
  joined to.
- Hilber, C. A. L. and Vermeulen, W. (2016). The impact of supply
  constraints on house prices in England. *The Economic Journal*,
  126(591), 358-405.
  [doi:10.1111/ecoj.12213](https://doi.org/10.1111/ecoj.12213). Measures
  what limits on building do to prices, across 353 planning authorities
  from 1974 to 2008.

## Related packages

| Package | What it adds |
|----|----|
| [ons](https://github.com/charlescoverdale/ons) | Earnings, population and inflation from the Office for National Statistics |
| [boe](https://github.com/charlescoverdale/boe) | Mortgage rates and approvals from the Bank of England |
| [hmrc](https://github.com/charlescoverdale/hmrc) | Stamp duty receipts and property transactions from HM Revenue and Customs |
| [obr](https://github.com/charlescoverdale/obr) | Official forecasts for the economy and public finances |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Adjustment for inflation, to put house prices in real terms |
| [sf](https://CRAN.R-project.org/package=sf) | Maps of the planning records |

## Licence

The package is under the MIT licence. The sources publish under the
[Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/),
and each function’s help page names its source. The addresses in Price
Paid Data are an exception: they include Royal Mail and Ordnance Survey
data, which may be used for personal or non-commercial purposes and to
show residential property prices, but not otherwise without permission.
See `?ukh_ppd`.

Contains HM Land Registry data © Crown copyright and database right
2021. This data is licensed under the Open Government Licence v3.0.

The map of conservation areas: © Historic England 2026. Contains
Ordnance Survey data © Crown copyright and database right 2026. The
Historic England GIS Data contained in this material was obtained on 29
December 2026. The most publicly available up to date Historic England
GIS Data can be obtained from
[HistoricEngland.org.uk](https://historicengland.org.uk/).

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/ukhousing/issues).

## Keywords

UK housing, house prices, Land Registry, House Price Index, price paid
data, private rents, ONS, planning, conservation areas, listed
buildings, brownfield land
