.planning_base <- "https://www.planning.data.gov.uk"

#' Query planning.data.gov.uk
#'
#' Fetches records from the Digital Land planning data platform,
#' which hosts over 100 datasets on brownfield land, local plans,
#' conservation areas, listed buildings, flood risk zones, article 4
#' directions, tree preservation zones and more.
#'
#' Records are fetched 500 at a time. The service lets the API page through
#' the first 10,000 records of a search only; for more, filter by `la` or
#' download the whole dataset from
#' `https://files.planning.data.gov.uk/dataset/<dataset>.csv`.
#'
#' Some datasets are listed but hold few or no records yet; in particular
#' `"planning-application"` is empty. A query that finds nothing returns
#' an empty data frame with a warning.
#'
#' @param dataset Character. Dataset slug. Common values:
#'   `"brownfield-land"`, `"local-plan"`, `"conservation-area"`,
#'   `"listed-building"`, `"article-4-direction-area"`,
#'   `"tree-preservation-zone"`, `"flood-risk-zone"`. See
#'   [ukh_planning_datasets()] for the full list.
#' @param la Optional. The local planning authority: its name (e.g.
#'   `"Westminster"`, `"Manchester City Council"`), its GSS code (e.g.
#'   `"E09000033"`), or its planning.data.gov.uk organisation entity
#'   number. England only.
#' @param limit Integer. Maximum records to return. Default `1000`.
#' @param format Character. Response format. `"data.frame"` (default)
#'   returns tidy data. `"raw"` returns the parsed JSON records as a list.
#'   `"sf"` returns an \pkg{sf} object with geometries.
#'
#' @return A data frame (or list if `format = "raw"`, or sf object if
#'   `format = "sf"`).
#'
#' @family planning
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   bf <- ukh_planning("brownfield-land", limit = 100)
#'   head(bf)
#'
#'   # Conservation areas in Westminster
#'   ca <- ukh_planning("conservation-area", la = "Westminster")
#'   nrow(ca)
#' })
#' options(op)
#' }
ukh_planning <- function(dataset, la = NULL, limit = 1000L,
                        format = c("data.frame", "raw", "sf")) {
  format <- match.arg(format)
  if (!is.character(dataset) || length(dataset) != 1L || is.na(dataset)) {
    cli_abort("{.arg dataset} must be a single character string.")
  }
  if (!is.numeric(limit) || length(limit) != 1L || is.na(limit) || limit < 1L) {
    cli_abort("{.arg limit} must be a positive integer.")
  }
  if (format == "sf" && !requireNamespace("sf", quietly = TRUE)) {
    cli_abort(c(
      "The {.pkg sf} package is required for {.code format = \"sf\"}.",
      "i" = "Install it with {.code install.packages(\"sf\")}."
    ))
  }

  params <- list(dataset = dataset)
  org <- NULL
  if (!is.null(la)) {
    org <- .planning_org(la)
    params$organisation_entity <- org$entity
  }

  ext <- if (format == "sf") "geojson" else "json"
  url <- paste0(.planning_base, "/entity.", ext)
  limit <- min(as.numeric(limit), .Machine$integer.max)
  page_size <- 500
  pages <- list()
  got <- 0
  more <- TRUE
  while (more && got < limit) {
    if (got >= .planning_max_offset) {
      cap <- format(.planning_max_offset, big.mark = ",")
      bulk <- paste0("https://files.planning.data.gov.uk/dataset/", dataset, ".csv")
      cli_warn(c(
        "Stopped at {cap} records: planning.data.gov.uk lets the API browse no further.",
        "i" = "Filter with {.arg la}, or download the whole dataset from {.url {bulk}}."
      ))
      break
    }
    n <- min(page_size, limit - got)
    req <- httr2::req_url_query(ukh_request(url), !!!params,
                                limit = as.integer(n), offset = as.integer(got))
    req <- httr2::req_error(req, is_error = function(resp) FALSE)
    resp <- tryCatch(httr2::req_perform(req), error = function(e) {
      cli_abort(c("Failed to query planning.data.gov.uk.",
                  "x" = conditionMessage(e)), call = NULL)
    })
    body <- .planning_body(resp)
    items <- if (format == "sf") body$features else body$entities
    items <- items %||% list()
    pages[[length(pages) + 1L]] <- if (format == "sf") httr2::resp_body_string(resp) else items
    got <- got + length(items)
    more <- length(items) == n
  }

  if (got == 0) {
    where <- if (is.null(org)) "" else paste0(" for ", org$name)
    cli_warn(c(
      "planning.data.gov.uk returned no {.val {dataset}} records{where}.",
      "i" = "Some datasets hold few or no records yet; see {.fn ukh_planning_datasets}."
    ))
  }

  if (format == "sf") {
    parts <- lapply(pages, function(txt) {
      tryCatch(sf::st_read(txt, quiet = TRUE), error = function(e) data.frame())
    })
    parts <- parts[vapply(parts, nrow, integer(1L)) > 0L]
    if (length(parts) == 0L) {
      return(sf::st_sf(geometry = sf::st_sfc(crs = 4326)))
    }
    return(do.call(rbind, parts))
  }

  items <- do.call(c, pages)
  if (format == "raw") return(items)
  ukh_list_to_df(items)
}

.planning_max_offset <- 10000

# Parse an entity response, turning the service's error bodies into errors.
# It reports some failures with HTTP 200 ("This search took too long ...")
# and others as 4xx with a `detail` string or a list of messages.
.planning_body <- function(resp) {
  status <- httr2::resp_status(resp)
  body <- tryCatch(httr2::resp_body_json(resp, check_type = FALSE),
                   error = function(e) NULL)
  detail <- body$detail
  if (!is.null(detail) || status >= 400L) {
    msg <- if (is.character(detail)) detail else
      if (is.list(detail)) paste(vapply(detail, function(d) d$msg %||% "", character(1L)),
                                 collapse = " ") else ""
    cli_abort(c(
      "planning.data.gov.uk returned an error (HTTP {status}).",
      "x" = if (nzchar(msg)) msg
    ), call = NULL)
  }
  body
}

# Resolve `la` (organisation entity number, GSS code or name) to a
# planning.data.gov.uk organisation. Names are matched ignoring "Council",
# "City of", "London Borough of" and the like; names the register does not
# use ("Kingston upon Hull" for "Hull City Council") are matched through the
# GSS code of the UK HPI area with that name. Current organisations win
# over ones that have been abolished.
.planning_org <- function(la) {
  if (length(la) != 1L || is.na(la) || !(is.character(la) || is.numeric(la))) {
    cli_abort("{.arg la} must be a single name, GSS code or organisation entity number.")
  }
  orgs <- .planning_orgs()
  pick <- function(rows) {
    rows <- rows[order(rows$end_date != "", -rows$entity), , drop = FALSE]
    rows[1L, , drop = FALSE]
  }
  x <- trimws(as.character(la))

  if (grepl("^[0-9]+$", x)) {
    hit <- orgs[orgs$entity == as.numeric(x), , drop = FALSE]
    if (nrow(hit)) return(hit)
    cli_abort("No planning.data.gov.uk organisation has entity number {.val {x}}.")
  }
  gss <- toupper(x)
  if (grepl("^[EWSNK][0-9]{8}$", gss)) {
    hit <- orgs[orgs$gss_code == gss, , drop = FALSE]
    if (nrow(hit)) return(pick(hit))
    cli_abort("No planning.data.gov.uk organisation has GSS code {.val {gss}}.")
  }

  key <- .org_key(x)
  hit <- orgs[.org_key(orgs$name) == key, , drop = FALSE]
  if (nrow(hit)) return(pick(hit))

  region <- match(.region_key(x), .region_key(hpi_regions$name))
  if (!is.na(region)) {
    hit <- orgs[orgs$gss_code == hpi_regions$gss_code[region], , drop = FALSE]
    if (nrow(hit)) return(pick(hit))
  }

  near <- agrepl(x, orgs$name, ignore.case = TRUE, max.distance = 0.2) & orgs$end_date == ""
  near <- utils::head(orgs$name[near], 5L)
  cli_abort(c(
    "No planning authority matches {.val {x}}.",
    "i" = if (length(near)) "Did you mean {.val {near}}?",
    "i" = "planning.data.gov.uk covers England only."
  ))
}

.org_key <- function(x) {
  k <- tolower(trimws(x))
  k <- gsub("&", " and ", k, fixed = TRUE)
  k <- gsub("['\u2019]", "", k)
  k <- gsub("[^a-z0-9]+", " ", k)
  k <- trimws(k)
  k <- sub(paste0(" (metropolitan borough|metropolitan district|royal borough|",
                  "london borough|county borough|borough|district|city and district|",
                  "city|county|town)? ?council$"), "", k)
  k <- sub(" (corporation|combined authority)$", "", k)
  keep <- grepl("^city of london", k)
  k[!keep] <- sub("^(london borough of|royal borough of|city of|the|council of the|county of|borough of) ",
                  "", k[!keep])
  k
}

# The organisation register (local authorities, national park authorities,
# development corporations, ...), cached like the monthly series.
.planning_orgs <- function() {
  path <- file.path(ukh_cache_dir(), "planning_organisations.json")
  if (ukh_cache_stale(path)) {
    ukh_download(paste0(.planning_base, "/organisation.json"), path)
  }
  groups <- jsonlite::fromJSON(path, simplifyVector = FALSE)$organisations
  rows <- lapply(groups, function(g) lapply(g, function(o) data.frame(
    entity = as.numeric(o$entity %||% NA),
    name = o$name %||% NA_character_,
    gss_code = o[["statistical-geography"]] %||% "",
    end_date = o[["end-date"]] %||% "",
    stringsAsFactors = FALSE
  )))
  out <- do.call(rbind, unlist(rows, recursive = FALSE))
  out[!is.na(out$entity) & !is.na(out$name), , drop = FALSE]
}

#' List available planning datasets
#'
#' Returns a data frame of datasets hosted by planning.data.gov.uk,
#' with their slugs, names, and descriptions.
#'
#' @return A data frame with one row per dataset, including `dataset`
#'   (the slug to pass to [ukh_planning()]), `name`, `typology`,
#'   `entity.count` (records held) and `phase`.
#'
#' @family planning
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   ds <- ukh_planning_datasets()
#'   head(ds)
#' })
#' options(op)
#' }
ukh_planning_datasets <- function() {
  url <- paste0(.planning_base, "/dataset.json")
  req <- ukh_request(url)
  resp <- tryCatch(httr2::req_perform(req), error = function(e) {
    cli_abort(c("Failed to query planning.data.gov.uk.",
                "x" = conditionMessage(e)))
  })
  if (httr2::resp_status(resp) >= 400L) {
    cli_abort("planning.data.gov.uk returned HTTP {httr2::resp_status(resp)}.")
  }
  body <- httr2::resp_body_json(resp)
  items <- body$datasets %||% body %||% list()
  ukh_list_to_df(items)
}
