# Price Paid Data: individual property sales

Every sale of a home in England and Wales recorded in HM Land Registry's
Price Paid Data in one year, filtered by council, postcode, type of
property and so on. Price Paid Data starts in 1995.

## Usage

``` r
ukh_ppd(
  year = as.integer(format(Sys.Date(), "%Y")),
  la = NULL,
  postcode = NULL,
  property_type = NULL,
  new_build = NULL,
  tenure = NULL,
  category = NULL,
  from = NULL,
  to = NULL,
  refresh = FALSE
)
```

## Source

HM Land Registry, Price Paid Data.
<https://www.gov.uk/guidance/about-the-price-paid-data>

## Arguments

- year:

  Year of the sales, 1995 or later. The current year by default; Land
  Registry has no file for it until its first sales are published.

- la:

  Councils: names (`"Westminster"`, `"Somerset"`), GSS codes
  (`"E06000066"`) or old district names (`"Mendip"`). See the section on
  councils below.

- postcode:

  Postcodes, in full (`"E1 6AN"`) or in part: a sector (`"E1 6"`), a
  district (`"E1"`) or an area (`"E"`). A district does not run into its
  neighbours: `"E1"` finds E1 and E1W, not E10 to E18.

- property_type:

  `"detached"`, `"semi"`, `"terraced"`, `"flat"` or `"other"`, or the
  letters the data use (`"D"`, `"S"`, `"T"`, `"F"`, `"O"`).

- new_build:

  `TRUE` for newly built homes only, `FALSE` for others only.

- tenure:

  `"freehold"` or `"leasehold"`.

- category:

  `"A"` or `"standard"` for single homes sold at full value; `"B"` or
  `"additional"` for the rest: repossessions, buy-to-let purchases that
  can be identified by a mortgage, sales to companies and other bodies,
  and every property of type "other". `NULL`, the default, keeps both.
  Category B has been recorded only since October 2013. The House Price
  Index counts about the same sales as category A: 755,379 in 2024,
  against 764,804 in category A and 932,974 in both.

- from, to:

  First and last day of sale, as a date, month or year.

- refresh:

  `TRUE` to download the year again. Otherwise a saved copy more than
  `getOption("ukhousing.cache_max_age", 7)` days old is replaced only
  when the size of Land Registry's file has changed.

## Value

A data frame with a row for each sale and the columns of Land Registry's
file: `transaction_id`, `price` (GBP), `date` (of the transfer deed),
`postcode`, `property_type` (D, S, T, F or O), `new_build` (Y or N),
`tenure` (F freehold, L leasehold), `paon` (house name or number),
`saon` (flat), `street`, `locality`, `town`, `district`, `county`,
`category` (A or B) and `record_status`.

## Details

The first call for a year downloads the whole of England and Wales for
that year: 110 to 240 MB, 0.6 to 1.3 million sales, and about 1 GB of
memory while R reads it. Later calls read a saved copy in a few seconds.
For one postcode,
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
needs no download.

The latest two months are incomplete, because sales reach the data only
when they are registered, usually 2 weeks to 2 months later. Late
registrations are added to the file for the year of the sale.

## Councils and old districts

A record keeps the name its district had when the sale was registered.
Sales in Somerset registered until 2023 are under Mendip, Sedgemoor and
other districts that no longer exist, so looking for "SOMERSET" alone
would silently miss them. `la` therefore includes the districts a
council replaced, and says so in a message. The `district` column is
left as recorded. To get an old district alone, ask for it by name:
`la = "Mendip"`.

Which old district belongs to which council was worked out from the
postcodes sold in both periods (`data-raw/ppd_districts.R` in the GitHub
repository) and agrees with the Ministry of Housing's own list for all
375 English districts the two share. Nearly all old districts lie wholly
in one council. Five that were split between councils in 1996 to 1998
are given to the one with most of their sales: Boothferry (72 per cent
in the East Riding of Yorkshire), Glyndwr (77 per cent in Denbighshire),
Leominster (89 per cent in Herefordshire), Lliw Valley (70 per cent in
Swansea) and Taff-Ely (95 per cent in Rhondda Cynon Taf).

Names cannot show where a boundary moved but the districts stayed. That
matters most for York before April 1996: 39 per cent of the sales of
1995 in what is now York were recorded under Ryedale, Selby and
Harrogate. For Herefordshire (Malvern Hills) and Gloucester (Stroud) the
figure is 13 to 14 per cent.

## Using the data

Land Registry asks anyone who publishes Price Paid Data to add:
"Contains HM Land Registry data © Crown copyright and database right
2021. This data is licensed under the Open Government Licence v3.0."

That licence does not cover the address columns, from `postcode` and
`paon` to `county`, which rest on Royal Mail and Ordnance Survey data.
They may be used for personal or non-commercial purposes, and to show
residential property prices. For anything else, [Royal Mail's
permission](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads)
is needed.

## See also

Other price paid data:
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md),
[`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md),
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md),
[`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md),
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)

## Examples

``` r
if (FALSE) { # interactive()
# Flats sold in Westminster in 2024
wm <- ukh_ppd(2024, la = "Westminster", property_type = "flat", category = "A")
median(wm$price)
}
```
