# Land Registry (landregistry.data.gov.uk) intermittently refuses GitHub
# Actions runners with HTTP 403 across the whole host, while the same
# requests from elsewhere return 200. On 2026-12-20 two of three live-data
# runs were refused outright and the third was refused by the
# transaction-record API only.
#
# On CI only, probe each Land Registry service once per run and skip its
# live tests when it refuses this runner. Anything else (a moved file, a
# renamed column, a 404, a parse failure) still fails the test, and the
# nightly health check runs them all from a home connection.

.lr_probe_urls <- c(
  hpi = paste0(
    "https://landregistry.data.gov.uk/app/ukhpi/download/new.csv?location=",
    "http%3A%2F%2Flandregistry.data.gov.uk%2Fid%2Fregion%2Funited-kingdom",
    "&lang=en&from=2025-01-01&to=2025-01-01"
  ),
  sparql = "https://landregistry.data.gov.uk/landregistry/query?query=ASK%20%7B%7D",
  ppi = paste0(
    "https://landregistry.data.gov.uk/data/ppi/transaction-record.json",
    "?transactionId=42C129E4-C259-60A9-E063-4804A8C0C25D"
  )
)

.lr_ci_status <- new.env(parent = emptyenv())

skip_if_land_registry_refuses_ci <- function(service = c("hpi", "sparql", "ppi")) {
  service <- match.arg(service)
  if (!isTRUE(as.logical(Sys.getenv("CI", "false")))) return(invisible())
  if (is.null(.lr_ci_status[[service]])) {
    req <- httr2::request(.lr_probe_urls[[service]])
    req <- httr2::req_user_agent(
      req, "ukhousing R package (https://github.com/charlescoverdale/ukhousing)"
    )
    req <- httr2::req_error(req, is_error = function(resp) FALSE)
    resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
    .lr_ci_status[[service]] <- if (is.null(resp)) NA_integer_ else httr2::resp_status(resp)
  }
  if (identical(.lr_ci_status[[service]], 403L)) {
    skip(paste0("Land Registry (", service, ") refused this CI runner with HTTP 403"))
  }
  invisible()
}
