.planning_base <- "https://www.planning.data.gov.uk"

#' Planning data for England
#'
#' Records from planning.data.gov.uk, the government's collection of planning and
#' housing data from local planning authorities and national bodies: brownfield
#' land, conservation areas, listed buildings, article 4 directions, tree
#' preservation zones, flood risk zones and others.
#'
#' Coverage depends on the dataset. Some are complete for England; others hold
#' only the authorities that have supplied them so far, so no records for a
#' council does not mean that it has none. About half of the datasets listed hold
#' nothing yet, `"planning-application"` among them.
#'
#' The service lets a search run through its first 10,000 records only. For more,
#' choose one authority with `la` or download the whole dataset from
#' `https://files.planning.data.gov.uk/dataset/<dataset>.csv`.
#'
#' @param dataset Name of the dataset, such as `"brownfield-land"`,
#'   `"conservation-area"`, `"listed-building"`, `"article-4-direction-area"`,
#'   `"tree-preservation-zone"` or `"flood-risk-zone"`.
#'   [ukh_planning_datasets()] lists them all.
#' @param la One authority whose records to return: its name (`"Westminster"`,
#'   `"Manchester City Council"`, `"Peak District"`), GSS code (`"E09000033"`) or
#'   entity number on planning.data.gov.uk. This is the authority that supplied the
#'   record, not the place: the records of a county council do not include those of
#'   its districts, and records from national bodies such as Historic England
#'   (listed buildings) are not under any council.
#' @param limit The most records to return, 1,000 by default. `Inf` for as many as
#'   the service allows.
#' @param format `"data.frame"` (default), `"raw"` for a list of the records as
#'   the service sends them, or `"sf"` for an \pkg{sf} object with the boundaries
#'   or points.
#'
#' @return With `format = "data.frame"`, a data frame with a row for each record
#'   and a column for each field, all of them text. The fields depend on the
#'   dataset. A search that finds nothing gives a warning and no rows. With
#'   `format = "sf"`, \pkg{sf} decides the type of each column.
#'
#' @source Ministry of Housing, Communities and Local Government, Planning Data.
#'   \url{https://www.planning.data.gov.uk/}
#'
#' @family planning
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   bf <- ukh_planning("brownfield-land", limit = 100)
#'   head(bf[c("name", "reference", "point")])
#'
#'   # Conservation areas supplied by Westminster
#'   ca <- ukh_planning("conservation-area", la = "Westminster")
#'   nrow(ca)
#' })
#' options(op)
#' }
ukh_planning <- function(dataset, la = NULL, limit = 1000L,
                        format = c("data.frame", "raw", "sf")) {
  format <- match.arg(format)
  if (!is.character(dataset) || length(dataset) != 1L || is.na(dataset) || !nzchar(dataset)) {
    cli_abort("{.arg dataset} must be the name of one dataset.", call = NULL)
  }
  .whole(limit, "limit")
  if (format == "sf" && !requireNamespace("sf", quietly = TRUE)) {
    cli_abort(c(
      "The {.pkg sf} package is required for {.code format = \"sf\"}.",
      "i" = "Install it with {.code install.packages(\"sf\")}."
    ), call = NULL)
  }

  params <- list(dataset = dataset)
  org <- NULL
  if (!is.null(la)) {
    org <- .planning_org(la)
    params$organisation_entity <- org$entity
  }

  ext <- if (format == "sf") "geojson" else "json"
  url <- paste0(.planning_base, "/entity.", ext)
  what <- paste0("\"", dataset, "\" from planning.data.gov.uk")
  page_size <- 500
  pages <- list()
  got <- 0
  more <- TRUE
  while (more && got < limit) {
    if (got >= .planning_max_offset) {
      cap <- format(.planning_max_offset, big.mark = ",")
      bulk <- paste0("https://files.planning.data.gov.uk/dataset/", dataset, ".csv")
      cli_warn(c(
        "Stopped at {cap} records, the most that planning.data.gov.uk returns for one search.",
        "i" = "Choose one authority with {.arg la}, or download the whole dataset from {.url {bulk}}."
      ))
      break
    }
    n <- min(page_size, limit - got)
    req <- httr2::req_url_query(ukh_request(url), !!!params,
                                limit = as.integer(n), offset = as.integer(got))
    # 400 and 422 come with an explanation, which .planning_body() reports.
    resp <- ukh_perform(req, what, ok_status = c(400L, 422L))
    body <- .planning_body(resp, what)
    items <- (if (format == "sf") body$features else body$entities) %||% list()
    if (format == "sf") {
      if (length(items)) pages[[length(pages) + 1L]] <- .read_geojson(resp, what)
    } else {
      pages[[length(pages) + 1L]] <- items
    }
    got <- got + length(items)
    more <- length(items) == n
  }

  if (got == 0) {
    where <- if (is.null(org)) "" else paste0(" from ", org$name)
    cli_warn(c(
      "planning.data.gov.uk has no {.val {dataset}} records{where}.",
      "i" = "Many datasets are incomplete. {.fn ukh_planning_datasets} shows how many records each one holds."
    ))
  }

  if (format == "sf") return(.bind_sf(pages))
  items <- do.call(c, pages)
  if (format == "raw") return(items %||% list())
  ukh_list_to_df(items)
}

.planning_max_offset <- 10000

# Parse an answer, turning the service's explanations into errors. It reports some
# failures with HTTP 200 ("This search took too long ...") and others with 400 or
# 422, and a `detail` that is a sentence or a list of messages.
.planning_body <- function(resp, what) {
  body <- ukh_json(resp, what)
  detail <- body$detail
  if (!is.null(detail) || httr2::resp_status(resp) >= 400L) {
    said <- if (is.character(detail)) detail else
      if (is.list(detail)) {
        paste(vapply(detail, function(d) as.character(d$msg %||% ""), character(1L)), collapse = " ")
      } else ""
    cli_abort(c(
      "Could not fetch {what}.",
      "x" = if (nzchar(said)) "{said}",
      "i" = if (grepl("do not exist", said)) "{.fn ukh_planning_datasets} lists the datasets."
    ), class = c("ukhousing_http", "ukhousing_error"), call = NULL)
  }
  body
}

# One page of map data as an sf object.
.read_geojson <- function(resp, what) {
  file <- tempfile(fileext = ".geojson")
  on.exit(unlink(file), add = TRUE)
  writeBin(httr2::resp_body_raw(resp), file)
  tryCatch(
    sf::st_read(file, quiet = TRUE, stringsAsFactors = FALSE),
    error = function(e) {
      cli_abort(c("Could not read the map data for {what}.",
                  "x" = "{(.first_line(conditionMessage(e)))}"),
                class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
    }
  )
}

# Join pages of map data. The type of a column is guessed page by page, and a field
# that is blank on every record of a page is not on the page at all, so the
# columns have to be made to agree first.
.bind_sf <- function(pages) {
  if (!length(pages)) return(sf::st_sf(geometry = sf::st_sfc(crs = 4326)))
  data <- lapply(pages, sf::st_drop_geometry)
  cols <- unique(unlist(lapply(data, names)))
  same <- vapply(cols, function(v) {
    types <- lapply(data, function(d) if (v %in% names(d) && !all(is.na(d[[v]]))) class(d[[v]]))
    length(unique(Filter(Negate(is.null), types))) <= 1L &&
      all(vapply(data, function(d) v %in% names(d), logical(1L)))
  }, logical(1L))
  data <- lapply(data, function(d) {
    for (v in cols) {
      if (is.null(d[[v]])) d[[v]] <- rep(NA_character_, nrow(d))
      if (!same[[v]]) d[[v]] <- as.character(d[[v]])
    }
    d[cols]
  })
  shapes <- do.call(c, lapply(pages, sf::st_geometry))
  sf::st_sf(do.call(rbind, data), geometry = shapes)
}

# Resolve `la` (entity number, GSS code or name) to an organisation on
# planning.data.gov.uk. Names are looked for only among planning authorities: the
# register also has resilience forums called "Dorset" and "Kent". They are matched
# without "Council", "City of", "London Borough of" and the like. Names the
# register does not use ("Kingston upon Hull" for "Hull City Council") are matched
# through the GSS code of the area with that name. A current organisation is
# preferred to one that has been abolished.
.planning_org <- function(la) {
  if (length(la) != 1L || is.na(la) || !(is.character(la) || is.numeric(la))) {
    cli_abort("{.arg la} must be the name, GSS code or entity number of one authority.", call = NULL)
  }
  orgs <- .planning_orgs()
  x <- trimws(as.character(la))
  if (grepl("^[0-9]+$", x)) {
    hit <- orgs[orgs$entity == as.numeric(x), , drop = FALSE]
    if (nrow(hit)) return(.org_report(hit, x))
    cli_abort("No organisation on planning.data.gov.uk has entity number {.val {x}}.",
              class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
  }

  orgs <- orgs[orgs$group %in% c("local-authority", "national-park-authority",
                                 "development-corporation"), , drop = FALSE]
  code <- toupper(x)
  if (grepl("^[A-Z][0-9]{8}$", code)) {
    hit <- .org_by_code(orgs, code)
    if (nrow(hit)) return(.org_report(hit, x))
    cli_abort(c("No planning authority on planning.data.gov.uk has the GSS code {.val {code}}.",
                "i" = "It covers England only."),
              class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
  }

  key <- .org_key(x)
  hit <- orgs[nzchar(key) & .org_key(orgs$name) == key, , drop = FALSE]
  if (nrow(hit)) return(.org_report(hit, x))

  area <- match(.region_key(x), .region_key(hpi_regions$name))
  if (!is.na(area)) {
    # The register gives the Greater London Authority the code of the region.
    region <- grepl("^E(12|92)", hpi_regions$gss_code[area])
    hit <- .org_by_code(orgs, hpi_regions$gss_code[area])
    if (nrow(hit) && !region) return(.org_report(hit, x))
    cli_abort(c("{.val {x}} is not a planning authority in England.",
                "i" = "planning.data.gov.uk holds records by authority. Ask for each council."),
              class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
  }

  near <- .suggest(.org_key(x), .org_key(orgs$name[orgs$end_date == ""]))
  near <- orgs$name[match(near, .org_key(orgs$name))]
  cli_abort(c(
    "No planning authority is called {.val {x}}.",
    "i" = if (length(near)) "Did you mean {.val {near}}?",
    "i" = "planning.data.gov.uk covers England only."
  ), class = c("ukhousing_unknown_area", "ukhousing_error"), call = NULL)
}

# Rows of the register with a GSS code. The register can be behind the ONS or ahead
# of it: Sheffield is still under the code it had before 2025.
.org_by_code <- function(orgs, code) {
  hit <- orgs[orgs$gss_code == code, , drop = FALSE]
  if (nrow(hit)) return(hit)
  before <- lad_successors$old_code[lad_successors$gss_code == code]
  # One old code is a council whose code changed. Several are districts merged.
  if (length(before) != 1L) before <- NULL
  after <- setdiff(.lad_current(code), code)
  orgs[orgs$gss_code %in% c(before, after), , drop = FALSE]
}

# The organisation chosen, with a message unless it was named in full.
.org_report <- function(hit, x) {
  # Northumberland is a council and a national park.
  hit <- hit[order(hit$group != "local-authority", hit$end_date != "", -hit$entity), ,
             drop = FALSE][1L, , drop = FALSE]
  if (nzchar(hit$end_date)) {
    cli_inform(c("i" = "{hit$name} was abolished on {hit$end_date}. These are the records it supplied."))
  } else if (!identical(tolower(x), tolower(hit$name))) {
    cli_inform(c("i" = "Records supplied by {hit$name}."))
  }
  hit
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
  k <- sub(paste0(" (combined county authority|",
                  "mayoral combined authority|combined authority|national park authority|",
                  "national park)$"), "", k)
  k <- sub("^city of london corporation$", "city of london", k)
  keep <- k == "city of london"
  k[!keep] <- sub("^(london borough of|royal borough of|city of|the|council of the|county of|borough of) ",
                  "", k[!keep])
  k[!keep] <- sub(" (city of|county of)$", "", k[!keep])
  k
}

# The register of organisations, saved for a week like the data.
.planning_orgs <- function() {
  path <- file.path(ukh_cache_dir(), "planning_organisations.json")
  what <- "the register of organisations on planning.data.gov.uk"
  if (ukh_cache_stale(path)) {
    ukh_download(paste0(.planning_base, "/organisation.json"), path, what = what)
  }
  groups <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE)$organisations,
                     error = function(e) NULL)
  if (!length(groups)) {
    unlink(path)
    cli_abort("Could not read {what}.", class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  rows <- lapply(names(groups), function(g) lapply(groups[[g]], function(o) data.frame(
    group = g,
    entity = as.numeric(o$entity %||% NA),
    name = o$name %||% NA_character_,
    gss_code = o[["statistical-geography"]] %||% "",
    end_date = o[["end-date"]] %||% "",
    stringsAsFactors = FALSE
  )))
  out <- do.call(rbind, unlist(rows, recursive = FALSE))
  out[!is.na(out$entity) & !is.na(out$name), , drop = FALSE]
}

#' Datasets on planning.data.gov.uk
#'
#' Lists every dataset that [ukh_planning()] can fetch and how many records it
#' holds.
#'
#' @return A data frame with a row for each dataset. All columns are text. The
#'   useful ones are `dataset` (the name to give [ukh_planning()]), `name`,
#'   `typology`, `entity.count` (records held) and `phase`.
#'
#' @family planning
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   ds <- ukh_planning_datasets()
#'   ds$records <- as.numeric(ds$entity.count)
#'   head(ds[order(-ds$records), c("dataset", "records")])
#' })
#' options(op)
#' }
ukh_planning_datasets <- function() {
  what <- "the list of datasets on planning.data.gov.uk"
  body <- ukh_json(ukh_perform(ukh_request(paste0(.planning_base, "/dataset.json")), what), what)
  if (!length(body$datasets)) {
    cli_abort("Could not read {what}.", class = c("ukhousing_layout", "ukhousing_error"), call = NULL)
  }
  ukh_list_to_df(body$datasets)
}
