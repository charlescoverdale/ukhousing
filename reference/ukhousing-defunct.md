# Defunct Energy Performance Certificate functions

These functions stopped working in ukhousing 0.2.0, because the housing
ministry closed the EPC Open Data service that they used. Certificates
are now at Get energy performance of buildings data
(<https://get-energy-performance-data.communities.gov.uk/>), which needs
a GOV.UK One Login account.

## Usage

``` r
ukh_epc_set_key(...)

ukh_epc_search(...)

ukh_epc_certificate(...)

ukh_epc_summary(...)

ukh_epc_bulk(...)

ukh_epc_recommendations_summary(...)
```

## Arguments

- ...:

  Ignored.

## Value

None. Each function signals an error.
