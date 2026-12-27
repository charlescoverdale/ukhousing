.sparql_land_registry <- "https://landregistry.data.gov.uk/landregistry/query"

#' Run a SPARQL query
#'
#' Sends a SPARQL query to Land Registry's linked data service, or to another
#' endpoint, and returns the answer as a data frame. Use it for questions the other
#' functions do not cover. The service holds the UK House Price Index and Price
#' Paid Data. It needs no key.
#'
#' @param query A SPARQL `SELECT` or `ASK` query.
#' @param endpoint `"land-registry"` (default) or the address of another SPARQL
#'   endpoint.
#' @param timeout Seconds to wait for an answer.
#'
#' @return For `SELECT`, a data frame with a column for each variable and a row for
#'   each result. Every column is text, and a variable with no value is `NA`. A
#'   query that finds nothing gives no rows. For `ASK`, one row with the column
#'   `boolean`.
#'
#' @family helpers
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   # Westminster's index and average price in January 2020
#'   q <- '
#'   PREFIX ukhpi: <http://landregistry.data.gov.uk/def/ukhpi/>
#'   SELECT ?hpi ?avgPrice WHERE {
#'     <http://landregistry.data.gov.uk/data/ukhpi/region/city-of-westminster/month/2020-01>
#'       ukhpi:housePriceIndex ?hpi ;
#'       ukhpi:averagePrice    ?avgPrice .
#'   }'
#'   ukh_sparql(q)
#' })
#' options(op)
#' }
ukh_sparql <- function(query, endpoint = "land-registry", timeout = 60) {
  if (!is.character(query) || length(query) != 1L || is.na(query) || !nzchar(trimws(query))) {
    cli_abort("{.arg query} must be one SPARQL query, as text.", call = NULL)
  }
  if (!is.numeric(timeout) || length(timeout) != 1L || is.na(timeout) || timeout <= 0) {
    cli_abort("{.arg timeout} must be a number of seconds.", call = NULL)
  }
  if (identical(endpoint, "opendatacommunities")) {
    cli_abort("The Open Data Communities SPARQL endpoint has closed.", call = NULL)
  }
  if (!is.character(endpoint) || length(endpoint) != 1L || is.na(endpoint) ||
      !(endpoint == "land-registry" || grepl("^https?://", endpoint))) {
    cli_abort("{.arg endpoint} must be {.val land-registry} or the address of a SPARQL endpoint.",
              call = NULL)
  }
  url <- if (endpoint == "land-registry") .sparql_land_registry else endpoint

  req <- ukh_request(url, stall = ceiling(timeout))
  req <- httr2::req_headers(req, Accept = "application/sparql-results+json")
  req <- httr2::req_timeout(req, timeout)
  req <- httr2::req_body_form(req, query = query)
  what <- paste("the answer from", .host(url))
  resp <- ukh_perform(req, what, ok_status = 400L)
  if (httr2::resp_status(resp) == 400L) {
    said <- if (httr2::resp_has_body(resp)) .first_line(httr2::resp_body_string(resp)) else ""
    cli_abort(c("{(.host(url))} could not run the query.",
                "x" = if (nzchar(said) && !grepl("^\\s*<", said)) "{said}",
                "i" = "Check its syntax and prefixes."),
              class = c("ukhousing_http", "ukhousing_error"), call = NULL)
  }
  .sparql_table(ukh_json(resp, what), what)
}

.sparql_table <- function(body, what) {
  if (is.logical(body$boolean)) return(data.frame(boolean = body$boolean))
  if (is.null(body$results)) {
    cli_abort(c("Could not read {what}.",
                "x" = "It is not a table of results. Is the query a {.code SELECT}?"),
              class = c("ukhousing_http", "ukhousing_error"), call = NULL)
  }
  rows <- body$results$bindings
  vars <- as.character(unlist(body$head$vars))
  if (!length(vars)) vars <- unique(unlist(lapply(rows, names)))
  cols <- lapply(vars, function(v) {
    vapply(rows, function(b) as.character(b[[v]]$value %||% NA_character_), character(1L))
  })
  names(cols) <- vars
  as.data.frame(cols, stringsAsFactors = FALSE, optional = TRUE)
}
