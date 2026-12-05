# CRAN submission comments: ukhousing 0.2.1

## Reason for this submission

Bug-fix release, with two fixes to the UK House Price Index functions:

* HM Land Registry intermittently serves the UK HPI download with Welsh
  column headers to requests that do not name a language. `ukh_hpi()`
  and `ukh_hpi_compare()` in ukhousing 0.2.0 then return price, index
  and percentage-change columns that are entirely `NA`. Downloads now ask
  for English, and Welsh headers already in the cache are translated.
* A failed download (for example HTTP 403 or 503) left the error page in
  the cache, where later calls read it as data until the cache expired.

It comes five weeks after 0.2.0 because both fixes change results users
see. Details in NEWS.md.

## R CMD check results

0 errors | 0 warnings | 1 note (`R CMD check --as-cran --run-donttest`
with the remote incoming checks, R 4.5.2, macOS):

* Examples with elapsed time over 5 s: the `\donttest{}` examples for
  `ukh_ppd_years()`, `ukh_ppd()`, `ukh_ppd_bulk()`, `ukh_ppd_summary()`
  and `ukh_pipr()` download Land Registry price paid data and an ONS
  workbook. The longest, `ukh_ppd_years()`, fetches and combines five
  years of transactions: 2.5 to 3.5 minutes elapsed here, of which about
  a minute is CPU. These examples are unchanged since 0.2.0.

The check machine also printed a note about itself rather than the
package: "Skipping checking HTML validation" (its HTML Tidy is too old).

Tests that need the network are skipped on CRAN, and network examples
are wrapped in `try()` inside `\donttest{}`.

## Downstream dependencies

None on CRAN.
