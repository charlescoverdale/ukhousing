# Changelog

## ukhousing (development version)

Every function was checked against the publishers’ own figures. Several
returned wrong or incomplete results without saying so. **Results
change.**

### Wrong results, now fixed

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
  [`ukh_hpi_compare()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi_compare.md)
  and
  [`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)
  returned only the last 12 months when called without `from`, and
  nothing for a `to` before that. They now return the whole series: from
  1968 for the UK, 1995 for most councils.

- `ukh_ppd(la = )` missed sales recorded under districts that have since
  been replaced. Somerset in 2022 came to 2,848 sales and is 11,745. A
  council now includes the districts it replaced, in every year since
  1995, and a message names them. For an old district alone, ask for it
  by name.

- `ukh_ppd(postcode = "E1")` also returned E10 to E18: 7,378 sales in
  2024, of which 787 are in E1. A full postcode without its space
  (`"SW1A1AA"`) found nothing.

- `ukh_ppd(la = )` found nothing for councils whose official name
  differs from Land Registry’s (“Bristol, City of”, “St. Helens”,
  “Telford and Wrekin”, “Rhondda Cynon Taf”), or for a GSS code. All
  English and Welsh councils are now found by either.

- [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  read `from = "01/02/2024"` as a day in the year 1, and gave no rows
  and no explanation when `from` and `to` left out the whole of `year`.
  Dates may now be days, months or years, and anything else is an error.
  This applies to every function with `from` and `to`.

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  matched names such as “Kent” and “Dorset” to a resilience forum, which
  has no planning records. Names now match planning authorities only.
  GSS codes for Barnsley and Sheffield work. “London” and other regions
  are an error, because the service holds records by authority.

- `ukh_planning(format = "sf")` failed for some datasets of more than
  500 records and left out pages it could not read.

- [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  gives `NA` for the GSS code of Northern Ireland’s rental market areas,
  not `"[z]"`.

### Other changes

- [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md)
  has a new column, `frequency`. In Northern Ireland and in the early
  years of other series, the figures for each month repeat a quarterly
  one.

- A failed download says why: no connection, refused, not found, or a
  web page in place of the file. Errors have classes
  (`ukhousing_connection`, `ukhousing_refused`, `ukhousing_not_found`,
  `ukhousing_layout`, `ukhousing_unknown_area`, all with
  `ukhousing_error`).
  [`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md)
  no longer hides them behind a search for part files that Land Registry
  does not publish.

- When GOV.UK cannot be reached, a saved copy is used with a warning
  that gives its date.

- [`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md)
  keeps its columns when there are no results, returns the answer to an
  `ASK` query, and passes on the reason when a query is rejected.

- Requests are spaced at two a second, and one that is told to wait more
  than 20 seconds fails instead of waiting. This needs httr2 1.2.2.

- [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)
  deletes only files that ukhousing saved. If you had pointed
  `options(ukhousing.cache_dir = )` at a folder with your own work in
  it, it deleted that too, subfolders included. The default folder was
  never affected.

- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  and
  [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md)
  stopped working in December 2026, when Land Registry closed the
  service they used. They now use its SPARQL service.

- The help pages have been rewritten from the publishers’ notes. They
  say what each series covers, when it starts and what to be careful
  with.
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  gives the limits on using the addresses in Price Paid Data.

### Social and affordable housing in England

New functions read MHCLG’s open data and live tables, for councils on
present boundaries:

- [`ukh_affordable_supply()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_supply.md):
  new affordable homes since 1991-92, and starts since 2015-16, by
  tenure, provider and funding.
- [`ukh_affordable_programme()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_affordable_programme.md):
  starts and completions by programme, yearly, half-yearly or quarterly
  (Table 1012).
- [`ukh_social_sales()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_sales.md):
  homes sold or demolished since 1980-81.
- [`ukh_social_net()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_social_net.md):
  new low-cost rented homes less sales and demolitions, for England
  since 1997-98 and for councils and regions since 2011-12.
- [`ukh_rtb_replacements()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_replacements.md)
  and
  [`ukh_rtb_ratio()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_rtb_ratio.md):
  homes paid for by Right to Buy receipts since 2012-13, and how they
  compare with sales.
- [`ukh_dwelling_stock()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_dwelling_stock.md):
  dwellings by tenure since 2010 (Table 100).
- [`ukh_waiting_list()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_waiting_list.md):
  households on housing registers since 1987 (Table 600).
- [`ukh_homelessness()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_homelessness.md):
  homelessness assessments and temporary accommodation by quarter since
  2019, and for England since 1998.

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

- [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
  now counts standard (category A) sales only by default, as Land
  Registry’s House Price Index does. It used to mix in category B sales
  (repossessions, buy-to-let and other sales to companies, and every
  “other” property type), about 17% of 2025 sales, which pulled medians
  down: in 2025, GBP 299,999 for category A against GBP 215,000 for
  category B. Pass `category = NULL` for the old behaviour.
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  gains the same `category` argument, defaulting to both.

- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  returned addresses with no price or date. It now returns every
  transaction at the postcode, with the same columns as
  [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md),
  from Land Registry’s transaction-record API. The postcode must be a
  full postcode; the space is optional.

- [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md)
  returned two rows of linked-data URIs joined with semicolons. It now
  returns one row with the same columns and codes as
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
  [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
  groups much faster.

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
that
[`ukh_epc_search()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md),
[`ukh_epc_certificate()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md),
[`ukh_epc_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md),
[`ukh_epc_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md),
[`ukh_epc_recommendations_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
and
[`ukh_epc_set_key()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
used. Its API and bulk downloads now redirect to the home page of the
replacement, the Get energy performance of buildings data service, so
every one of these functions failed in 0.1.0.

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
[`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
and
[`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md).

### Monthly series no longer go stale in the cache

[`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
[`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)
and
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
- [`ukh_transactions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_transactions.md)
  returns monthly transaction volumes for a region (extracts the
  `sales_volume` series from
  [`ukh_hpi()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_hpi.md),
  noting the ~5-month lag).
- [`ukh_ppd()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd.md)
  fetches individual property transactions from Price Paid Data,
  filtered by local authority, postcode, property type, tenure,
  new-build status, and date range.
- [`ukh_ppd_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_bulk.md)
  downloads yearly or complete Price Paid CSVs, with automatic fallback
  to split part files for larger years.
- [`ukh_ppd_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_summary.md)
  returns aggregated statistics (counts, median and mean prices) by
  month, property type, or local authority.
- [`ukh_ppd_years()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_years.md)
  fetches PPD across multiple years in one call and row-binds.
- [`ukh_ppd_transaction()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_transaction.md)
  looks up a single transaction by its GUID via the Land Registry
  linked-data REST API.
- [`ukh_ppd_address()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_ppd_address.md)
  looks up transactions by postcode via the address lookup endpoint,
  avoiding the full yearly download.

### Energy Performance Certificates (MHCLG)

- [`ukh_epc_set_key()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  stores EPC API credentials for the session.
- [`ukh_epc_search()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  queries certificates with filters (postcode, local authority, property
  type, energy rating, built form, date range). Pagination handled
  automatically via `search-after` tokens. Supports `type = "domestic"`
  (default), `"non-domestic"`, and `"display"`.
- [`ukh_epc_certificate()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  fetches a single certificate with all 90+ fields plus improvement
  recommendations.
- [`ukh_epc_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  returns the distribution of energy ratings (A-G) for a local
  authority.
- [`ukh_epc_bulk()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  downloads and extracts the per-LA bulk ZIP.
- [`ukh_epc_recommendations_summary()`](https://charlescoverdale.github.io/ukhousing/reference/ukhousing-defunct.md)
  aggregates improvement recommendations across a local authority.

### Planning data (Digital Land)

- [`ukh_planning()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning.md)
  queries planning.data.gov.uk for brownfield land, planning
  applications, local plans, conservation areas, listed buildings, and
  more. Supports `format = "sf"` to return simple features for
  GeoJSON-capable datasets (requires the `sf` package, declared in
  Suggests).
- [`ukh_planning_datasets()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_planning_datasets.md)
  lists all 100+ available datasets.

### ONS

- [`ukh_pipr()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_pipr.md)
  fetches the ONS Price Index of Private Rents (monthly, UK and
  regional, from January 2015) via the ONS Beta API.

### Advanced

- [`ukh_sparql()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_sparql.md)
  runs an arbitrary SPARQL query against the Land Registry endpoint
  (HPI + PPD) or the Open Data Communities endpoint (300+ MHCLG
  housing-market datasets).

### Helpers

- [`ukh_regions()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_regions.md)
  returns a lookup table of common UK HPI region slugs with their names,
  GSS codes, and tier.
- [`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)
  empties the local download cache.
- [`ukh_cache_info()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_cache_info.md)
  reports what is cached and how much space it uses.
