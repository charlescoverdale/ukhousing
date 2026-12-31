# Changelog

## ukhousing (development version)

### The City of London

`"London, City of"` and `"London City"` gave the London region. They are
now the City of London, as `"City of London"` was. The counts of sales
in the help of
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
are from the file of 30 December 2026.

### Cut to eight functions

The package had 31 functions. It now does four things: house prices,
single sales, private rents and planning records. The rest is gone. Some
functions were a line of R around another one. Others read files that
the ministry rearranges at almost every release. Fewer functions can be
checked more thoroughly.

| Removed | Use instead |
|----|----|
| `ukh_transactions()` | [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md), column `sales_volume` |
| `ukh_ppd_years()` | `do.call(rbind, lapply(2021:2024, ukh_ppd, la = "Leeds"))` |
| `ukh_ppd_summary()` | `ukh_ppd(category = "A")`, then [`tapply()`](https://rdrr.io/r/base/tapply.html) or [`aggregate()`](https://rdrr.io/r/stats/aggregate.html) |
| `ukh_ppd_transaction()` | [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md), column `transaction_id` |
| `ukh_ppd_bulk()` | [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md), or the files on [GOV.UK](https://www.gov.uk/government/statistical-data-sets/price-paid-data-downloads) |
| `ukh_sparql()` | [Land Registry’s query page](https://landregistry.data.gov.uk/qonsole) |
| `ukh_planning_datasets()` | The [list of datasets](https://www.planning.data.gov.uk/dataset/) |
| `ukh_cache_info()` | `list.files(tools::R_user_dir("ukhousing", "cache"))` |
| `ukh_epc_*()`, six functions that only gave an error | The [new certificates service](https://get-energy-performance-data.communities.gov.uk/) |
| Nine functions for social housing and homelessness, which were never on CRAN | The ministry’s [live tables](https://www.gov.uk/government/collections/housing-statistics) |

These arguments are gone too:

| Removed | Use instead |
|----|----|
| [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md): `new_build`, `tenure`, `from`, `to` | Filter the columns `new_build`, `tenure` and `date` |
| [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md): `format` | `sf::st_as_sf(d, wkt = "geometry", crs = 4326)` for a map |

`property_type` in
[`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
now takes `"detached"`, `"semi"`, `"terraced"`, `"flat"` or `"other"`,
not the letters D, S, T, F and O. `la` in
[`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
takes a name or a GSS code, not the service’s own number.

The package now needs readxl and rlang, and no longer uses sf or
readODS.

### If you used a removed function

These faults are in version 0.2.1:

- `ukh_transactions()` returned only the last 12 months unless you gave
  `from`.
- `ukh_ppd_summary()` and `ukh_ppd_years()` missed sales recorded under
  districts that have since been replaced, as
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  did (see below).
- `ukh_ppd_summary()` mixed ordinary sales with repossessions, sales to
  companies and buy-to-lets. In 2025 the median is GBP 299,999 for
  ordinary sales and GBP 215,000 for the others.
- `ukh_ppd_transaction()` returned two rows for one sale, one of them
  nearly empty, with web addresses in place of codes.

### Corrections: results change

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  leaves out records that have ended. It mixed them with those in force:
  of 317 brownfield sites for Buckinghamshire, 117 had come off the
  register. If you counted or mapped its rows, do it again.

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  and
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  returned only the last 12 months when called without `from`, and
  nothing for a `to` before that. They now return the whole series: from
  1968 for the UK, 1995 for most councils.

- `ukh_ppd(la = )` missed sales recorded under districts that have since
  been replaced. Somerset in 2022 came to 2,848 sales and is 11,745. A
  council now includes the districts it replaced, in every year since
  1995, and a message names them. For an old district alone, ask for it
  by name.

- `ukh_ppd(postcode = "E1")` also returned E10 to E18: 7,378 sales in
  2024, of which 787 are in E1 (E1W included). A full postcode without
  its space (`"SW1A1AA"`) found nothing.

- `ukh_ppd(la = )` found nothing for councils whose official name
  differs from Land Registry’s (“Bristol, City of”, “St. Helens”,
  “Telford and Wrekin”, “Rhondda Cynon Taf”), or for a GSS code. All
  English and Welsh councils are now found by either. A name that is not
  a council is an error, with suggestions, before the download.

- [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  and
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  now say how incomplete recent numbers of sales are. The help spoke of
  the latest two months. In fact about a third of a month’s sales are
  still missing four months on, and nearly all sales of new homes.
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  gives a message for this year and the last.

- The help of
  [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  said that private rents were official statistics in development. They
  have been official statistics since 20 May 2026.

- `"UK"`, `"GB"`, `"Greater London"` and `"Hull"` are still not names in
  the index, but the error now suggests the right one.

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  did not say when there were more records than it returned: 500 of
  382,404 listed buildings, for example. A warning now gives the total,
  or “more than 10,000”, and says how to get the rest.

- `ukh_planning(la = )` matched names such as “Kent” and “Dorset” to a
  resilience forum, which has no planning records. Names now match
  planning authorities only. GSS codes for Barnsley and Sheffield work.
  “London” and other regions are an error, because the service holds
  records by authority.

- [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  gives `NA` for the GSS code of Northern Ireland’s rental market areas,
  not `"[z]"`.

### Other changes

- When a site is down or sends something else, a saved copy is used with
  a warning that gives its date.
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  and
  [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  used to fail once the copy was a week old. With no saved copy, one
  clear error says what happened.

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  has a new column, `frequency`. In Northern Ireland and in the early
  years of other series, the figures for each month repeat a quarterly
  one.

- `from` and `to` in
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  and
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  can be days, months or years. Anything else is an error:
  `"01/02/2024"` was read as a day in the year 1.

- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  asks a different Land Registry service. The sales and the columns are
  the same as in 0.2.2.

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  has the same first 13 columns whatever it finds.

- [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)
  deletes only files that ukhousing saved. If you had pointed
  `options(ukhousing.cache_dir = )` at a folder with your own work in
  it, it deleted that too, subfolders included. The default folder was
  never affected.

- The help pages have been rewritten from the publishers’ notes. They
  say what each series covers, when it starts and what to be careful
  with.
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  gives the limits on using the addresses in Price Paid Data.

## ukhousing 0.2.2

### Results that change

- `ukh_planning(la = )` returned records from every authority. The
  filter was sent as `organisation-entity`, a parameter the service
  ignores, so `la = "Westminster"` came back with St Albans conservation
  areas. `la` now takes a name (`"Westminster"`,
  `"Manchester City Council"`), a GSS code or an organisation entity
  number, is resolved through the planning.data.gov.uk organisation
  register, and is sent as `organisation_entity`. A name that matches no
  authority is an error with suggestions.

- `ukh_ppd_summary()` now counts standard (category A) sales only by
  default, as Land Registry’s House Price Index does. It used to mix in
  category B sales (repossessions, buy-to-let and other sales to
  companies, and every “other” property type), about 17% of 2025 sales,
  which pulled medians down: in 2025, GBP 299,999 for category A against
  GBP 215,000 for category B. Pass `category = NULL` for the old
  behaviour.
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  gains the same `category` argument, defaulting to both.

- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  returned addresses with no price or date. It now returns every
  transaction at the postcode, with the same columns as
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
  from Land Registry’s transaction-record API. The postcode must be a
  full postcode; the space is optional.

- `ukh_ppd_transaction()` returned two rows of linked-data URIs joined
  with semicolons. It now returns one row with the same columns and
  codes as
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md).
  The example ID, which did not exist, is replaced.

- `"west-midlands"` in
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  was labelled as the English region (E12000005) but is the metropolitan
  county (E11000005). The region is `"west-midlands-region"`.

### Fixes

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  failed with HTTP 422 at its default `limit = 1000`: the service
  accepts at most 500 records a request. It now pages through results
  500 at a time, up to the 10,000 records the service lets the API
  browse, and warns at that cap with the URL of the bulk download.

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  returned an empty data frame, with no warning, when the service
  reported an error with HTTP 200 (for example “This search took too
  long to complete”). Errors from the service are now errors, and a
  query that finds nothing warns. The `planning-application` dataset,
  which the docs used to list first, holds no records.

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  and
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  accept GSS codes and area names as documented. Both failed with HTTP
  400 before; only slugs worked.
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  now lists all 405 UK HPI areas with their slug, name and current GSS
  code, built from Land Registry’s own data. GSS codes retired in recent
  boundary changes (Sheffield E08000019 and eight others) still resolve.

- Five slugs in the old
  [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  table returned nothing: `"bristol-city-of"`, `"nottingham"`,
  `"plymouth"`, `"edinburgh"` and `"glasgow-city"`. The names resolve
  again (`"Bristol"` gives `"city-of-bristol"`), and so does
  `"King's Lynn and West Norfolk"`, whose apostrophe the slug normaliser
  used to strip.

- A region Land Registry does not recognise now fails with “did you
  mean” suggestions instead of a bare HTTP 400.

- Price Paid files no longer go stale in the cache. Land Registry
  republishes every yearly file each month as late registrations arrive
  (the 2025 file is still growing), but a cached file was used for ever.
  A cached yearly file more than `ukhousing.cache_max_age` days old
  (default 7) is now checked against Land Registry’s copy and downloaded
  again when the size differs. For the 5.5 GB complete file you get a
  warning instead.

- [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  keeps a parsed copy of each yearly file beside the CSV, so repeat
  calls take about 2.5 seconds instead of about 10. All text columns are
  now character even when a column is entirely empty.
  `ukh_ppd_summary()` groups much faster.

- The README and DESCRIPTION no longer describe the rents index as
  coming from the ONS Beta API, list planning applications among the
  planning data, or claim 441 local authorities.

## ukhousing 0.2.1

CRAN release: 2026-12-05

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  and
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  no longer return price, index and percentage-change columns that are
  entirely `NA`. Land Registry intermittently served the UK HPI download
  with Welsh column headers (“Pris cyfartalog Pob math o eiddo”) to
  requests that did not name a language, about four in ten after a
  Welsh-language request, and those headers matched none of the column
  patterns. Downloads now ask for English explicitly, and Welsh headers
  already in the cache are translated, so every user who hit this gets
  full data back without clearing the cache.

- A failed download no longer leaves an error page in the cache. httr2
  writes the response body to disk even on HTTP errors, so a 403 or 503
  from Land Registry used to leave a file that the next call read as
  data, which made
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  fail with “Could not find a date column” for the full cache lifetime.
  `ukh_download()` now downloads to a temporary file and moves it into
  the cache only on success.

## ukhousing 0.2.0

CRAN release: 2026-11-03

### Energy Performance Certificate functions are defunct

MHCLG retired the EPC Open Data service (`epc.opendatacommunities.org`)
that `ukh_epc_search()`, `ukh_epc_certificate()`, `ukh_epc_summary()`,
`ukh_epc_bulk()`, `ukh_epc_recommendations_summary()` and
`ukh_epc_set_key()` used. Its API and bulk downloads now redirect to the
home page of the replacement, the Get energy performance of buildings
data service, so every one of these functions failed in 0.1.0.

The replacement is not a drop-in: it needs a GOV.UK One Login account
and a bearer token, offers no per-local-authority bulk files and no
property type or built form filters, and returns far fewer fields from a
search. Rather than ship a thinner, credential-bound version, the six
functions now stop with an error that points to the new service:
<https://get-energy-performance-data.communities.gov.uk/>.

### `ukh_sparql()` no longer offers the Open Data Communities endpoint

MHCLG also retired Open Data Communities. `opendatacommunities.org` now
redirects to a site with no SPARQL service, so
`ukh_sparql(endpoint = "opendatacommunities")` returned an error. It now
says the endpoint has been retired. The Land Registry endpoint and
custom endpoint URLs work as before.

### `ukh_pipr()` returns data again, and current data

[`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
returned an empty data frame with a warning. The ONS stopped offering a
JSON download for the rental index on its Beta API, so the function fell
back to a metadata link that holds no observations. That API copy of the
series also stopped at January 2024.

The function now reads the ONS monthly workbook, Price Index of Private
Rents, UK: monthly price statistics, which runs to the latest month.
This is a richer source, and the output changes accordingly:

- About 350 areas (UK, countries, English regions and local authorities)
  instead of 15.
- New columns `gss_code`, `parent_region`, `monthly_change_pct`,
  `annual_change_pct` and `rental_price_gbp` (average monthly rent).
- A new `property` argument selects a bedroom count or property type. It
  comes before `refresh`, so pass `refresh` by name.
- The index is on the ONS base, January 2023 = 100.
- The workbook is read with , now in Suggests.

### `ukh_hpi()` percentage changes were always missing

Land Registry now labels the change columns “Percentage change (monthly)
All property types” and “Percentage change (yearly) All property types”,
which none of the package’s column patterns matched, so
`pct_change_monthly` and `pct_change_annual` were `NA` for every region
and month, and `ukh_hpi_compare(measure = "pct_change_annual")` returned
nothing but `NA`. First-time-buyer prices were missing for the same
reason (“First-time buyers” is now hyphenated). Both are mapped again.
Cash, mortgage and buyer-type prices remain `NA` for `"united-kingdom"`
because Land Registry does not publish those splits for the UK
aggregate.

### `ukh_ppd(la = )` matches the names people use

Land Registry records some districts with a prefix (“CITY OF
WESTMINSTER”, “CITY OF BRISTOL”, “THE VALE OF GLAMORGAN”), and `la` had
to match exactly, so the documented example
`ukh_ppd(2024, la = "Westminster")` returned no rows. `la` now ignores a
leading “City of” or “The” (except for the City of London, so `"London"`
does not quietly return the Square Mile alone). When nothing matches, a
warning suggests the closest district names. This also applies to
`ukh_ppd_summary()` and `ukh_ppd_years()`.

### Monthly series no longer go stale in the cache

[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
`ukh_transactions()` and
[`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
reused a cached download indefinitely, so a user who had called them
once never saw a later monthly release unless they passed
`refresh = TRUE`. A cached copy is now fetched again once it is more
than 7 days old; set `options(ukhousing.cache_max_age = <days>)` to
change this. Price Paid bulk downloads are unchanged and still only
re-fetched on request.

## ukhousing 0.1.0

CRAN release: 2026-04-21

- Initial CRAN release.

### Land Registry

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  fetches UK House Price Index data for 441+ regions (countries, English
  regions, counties, local authorities) from 1995 onwards. Includes
  average prices, index values, percentage changes, sales volumes, and
  breakdowns by property type and buyer type.
- [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  fetches one measure across multiple regions in a wide data frame.
- `ukh_transactions()` returns monthly transaction volumes for a region
  (extracts the `sales_volume` series from
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
  noting the ~5-month lag).
- [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  fetches individual property transactions from Price Paid Data,
  filtered by local authority, postcode, property type, tenure,
  new-build status, and date range.
- `ukh_ppd_bulk()` downloads yearly or complete Price Paid CSVs, with
  automatic fallback to split part files for larger years.
- `ukh_ppd_summary()` returns aggregated statistics (counts, median and
  mean prices) by month, property type, or local authority.
- `ukh_ppd_years()` fetches PPD across multiple years in one call and
  row-binds.
- `ukh_ppd_transaction()` looks up a single transaction by its GUID via
  the Land Registry linked-data REST API.
- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  looks up transactions by postcode via the address lookup endpoint,
  avoiding the full yearly download.

### Energy Performance Certificates (MHCLG)

- `ukh_epc_set_key()` stores EPC API credentials for the session.
- `ukh_epc_search()` queries certificates with filters (postcode, local
  authority, property type, energy rating, built form, date range).
  Pagination handled automatically via `search-after` tokens. Supports
  `type = "domestic"` (default), `"non-domestic"`, and `"display"`.
- `ukh_epc_certificate()` fetches a single certificate with all 90+
  fields plus improvement recommendations.
- `ukh_epc_summary()` returns the distribution of energy ratings (A-G)
  for a local authority.
- `ukh_epc_bulk()` downloads and extracts the per-LA bulk ZIP.
- `ukh_epc_recommendations_summary()` aggregates improvement
  recommendations across a local authority.

### Planning data (Digital Land)

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  queries planning.data.gov.uk for brownfield land, planning
  applications, local plans, conservation areas, listed buildings, and
  more. Supports `format = "sf"` to return simple features for
  GeoJSON-capable datasets (requires the `sf` package, declared in
  Suggests).
- `ukh_planning_datasets()` lists all 100+ available datasets.

### ONS

- [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  fetches the ONS Price Index of Private Rents (monthly, UK and
  regional, from January 2015) via the ONS Beta API.

### Advanced

- `ukh_sparql()` runs an arbitrary SPARQL query against the Land
  Registry endpoint (HPI + PPD) or the Open Data Communities endpoint
  (300+ MHCLG housing-market datasets).

### Helpers

- [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  returns a lookup table of common UK HPI region slugs with their names,
  GSS codes, and tier.
- [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)
  empties the local download cache.
- `ukh_cache_info()` reports what is cached and how much space it uses.
