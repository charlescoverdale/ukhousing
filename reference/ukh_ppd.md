# Price Paid Data: sales in a year

The property sales of one year in England and Wales, from HM Land
Registry's Price Paid Data. Choose a council, a postcode or a type of
property, or leave these out for every sale. The data start in 1995.

## Usage

``` r
ukh_ppd(
  year = as.integer(format(Sys.Date(), "%Y")),
  la = NULL,
  postcode = NULL,
  property_type = NULL,
  category = NULL,
  refresh = FALSE
)
```

## Source

HM Land Registry, Price Paid Data.
<https://www.gov.uk/guidance/about-the-price-paid-data>

## Arguments

- year:

  Year of the sales, from 1995. The current year by default; Land
  Registry has no file for it until its first sales are published.

- la:

  Councils: names (`"Westminster"`, `"Somerset"`), GSS codes
  (`"E06000066"`) or names of old districts (`"Mendip"`). For a county
  or for London, leave it out and use the `county` column.

- postcode:

  Postcodes, in full (`"E1 6AN"`) or in part: a sector (`"E1 6"`), a
  district (`"E1"`) or an area (`"E"`). `"E1"` finds E1 and E1W, not E10
  to E18.

- property_type:

  `"detached"`, `"semi"`, `"terraced"`, `"flat"` or `"other"`.

- category:

  `"A"` for a single home sold for value; `"B"` for the rest:
  repossessions, buy-to-let purchases that can be identified by a
  mortgage, sales to companies and other bodies, and every property of
  type "other". Both by default. Category B has been recorded only since
  October 2013, so use `category = "A"` to compare years before and
  after that. The House Price Index counts about the same sales as
  category A: 755,379 in 2024, against 764,804 in category A and 932,974
  in both.

- refresh:

  `TRUE` to download again. Otherwise a saved copy is used for a week,
  or for `getOption("ukhousing.cache_max_age")` days if you set that.

## Value

A data frame with a row for each sale and the columns of Land Registry's
file: `transaction_id`, `price` (GBP), `date` (of the transfer deed),
`postcode`, `property_type` (D, S, T, F or O), `new_build` (Y or N),
`tenure` (F freehold, L leasehold), `paon` (house name or number),
`saon` (flat), `street`, `locality`, `town`, `district`, `county`,
`category` (A or B) and `record_status`. If nothing matches, a warning
and no rows.

## Details

Most sales are of homes. Land, shops and other property have the type
`"other"`. The data leave out Right to Buy sales at a discount, gifts,
compulsory purchases and leases of seven years or less.

The first call for a year downloads the whole of England and Wales for
that year: 110 to 240 MB, 0.6 to 1.4 million sales, and up to about 1 GB
of memory while R reads it. Later calls read the saved copy, which takes
about 10 seconds. For one postcode,
[`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
needs no download.

## Recent sales are missing

A sale reaches the data only when it is registered, and that can take a
year or more. On 30 December 2026 the file had 52,022 sales for August
2026, against 86,343 for August 2025. Most of that gap is sales that
were not registered yet, not a fall in the market. New homes take
longest: 2,597 for February 2026, against 5,087 a year earlier. Both
grow with each monthly file. So do not compare numbers of sales in the
last year or so with earlier ones. Late sales are added to the file for
the year of the sale. A message reminds you when you ask for this year
or the last.

## Councils and old districts

A sale keeps the name its district had when it was registered. Sales in
Somerset registered until 2023 are under Mendip, Sedgemoor and other
districts that no longer exist, so looking for "SOMERSET" alone would
silently miss them. `la` therefore includes the districts a council
replaced, and says so in a message. The `district` column is left as
recorded. For an old district alone, ask for it by name:
`la = "Mendip"`.

Which old district belongs to which council was worked out from the
postcodes sold in both periods (`data-raw/ppd_districts.R` in the GitHub
repository). Nearly all old districts lie wholly in one council. Five
that were split between councils in 1996 to 1998 are given to the one
with most of their sales: Boothferry (72 per cent in the East Riding of
Yorkshire), Glyndwr (77 per cent in Denbighshire), Leominster (89 per
cent in Herefordshire), Lliw Valley (70 per cent in Swansea) and
Taff-Ely (95 per cent in Rhondda Cynon Taf).

Names cannot show where a boundary moved but the districts stayed. That
matters most for York before April 1996: 39 per cent of the sales of
1995 in what is now York were recorded under Ryedale, Selby and
Harrogate. For Herefordshire (Malvern Hills) and Gloucester (Stroud) the
figure is 13 to 14 per cent.

## Using the data

If you use or publish Price Paid Data, Land Registry requires: "Contains
HM Land Registry data © Crown copyright and database right 2021. This
data is licensed under the Open Government Licence v3.0."

That licence does not cover the address columns (`postcode`, and `paon`
to `county`), which rest on Royal Mail and Ordnance Survey data. They
may be used for personal or non-commercial purposes, and to show
residential property prices. For anything else, [Royal Mail's
permission](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads)
is needed.

## Examples

``` r
if (FALSE) { # interactive()
# Flats sold in Westminster in 2024
flats <- ukh_ppd(2024, la = "Westminster", property_type = "flat", category = "A")
median(flats$price)

# Several years: join the results
somerset <- do.call(rbind, lapply(2021:2022, ukh_ppd, la = "Somerset"))
}
```
