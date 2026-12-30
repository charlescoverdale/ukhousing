#' Planning records for England
#'
#' Records from planning.data.gov.uk, the government's collection of planning data
#' from councils and national bodies: conservation areas, brownfield land, listed
#' buildings, tree preservation zones, flood risk zones and others.
#'
#' Coverage varies. Many datasets hold only the councils that have supplied them so
#' far, and the site warns that its data may not cover all of England. No records for
#' a council does not mean that it has none. Records that have ended, such as sites
#' taken off a brownfield register, are left out. The file on the page of each dataset
#' has them too. The conservation areas also contain some
#' duplicates, which the site says it is working on.
#'
#' For a map, the \pkg{sf} package reads the shapes. Use `geometry` for areas and
#' `point` for datasets that hold points only, such as `"brownfield-land"`:
#' `sf::st_as_sf(d, wkt = "geometry", crs = 4326)`. It stops at a record that has none,
#' so leave those out first: `d <- d[which(d$geometry != ""), ]`.
#'
#' @param dataset Name of the dataset, such as `"conservation-area"`,
#'   `"brownfield-land"`, `"listed-building"`, `"article-4-direction-area"`,
#'   `"tree-preservation-zone"` or `"flood-risk-zone"`. They are listed at
#'   <https://www.planning.data.gov.uk/dataset/>. Follow a link: the name is the last
#'   part of the address.
#' @param la One planning authority: the name (`"Westminster"`, `"Kent"`,
#'   `"Peak District"`) or GSS code (`"E09000033"`) of a council, county or national
#'   park. It means the authority that supplied the record, not the place: the
#'   records of a county council do not include those of its districts, and records
#'   from national bodies, such as listed buildings, are not under any council.
#' @param limit The most records to return: 1,000 by default, and no more than the
#'   10,000 that the service allows. A warning says when there are more.
#'
#' @return A data frame with a row for each record and a column for each field, all
#'   of them text. The first 13 are always there: `entry.date`, `start.date`,
#'   `end.date`, `entity` (the record's number), `name`, `dataset`, `typology`,
#'   `reference`, `prefix`, `organisation.entity`, `geometry`, `point` and
#'   `quality`. The others depend on the dataset. If there is nothing, a warning and
#'   no rows.
#'
#' @source Ministry of Housing, Communities and Local Government, Planning Data. If you
#'   publish the records, the page of each dataset gives the credit to print.
#'   \url{https://www.planning.data.gov.uk/}
#'
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = tempdir())
#' try({
#'   areas <- ukh_planning("conservation-area", la = "Westminster")
#'   head(areas[c("name", "designation.date")])
#' })
#' options(op)
#' }
ukh_planning <- function(dataset, la = NULL, limit = 1000) {
  .text(dataset, "dataset", "the name of one dataset")
  if (!is.numeric(limit) || length(limit) != 1 || is.na(limit) || limit < 1) {
    cli_abort("{.arg limit} must be a number from 1 to 10,000.", call = NULL)
  }
  limit <- min(floor(limit), 10000)
  query <- list(dataset = dataset, period = "current")
  from <- ""
  if (!is.null(la)) {
    org <- .planning_org(la)
    cli_inform(c("i" = "Records supplied by {org$name}."))
    query$organisation_entity <- org$entity
    from <- paste(" from", org$name)
  }

  what <- paste0("\"", dataset, "\" from planning.data.gov.uk")
  items <- list()
  repeat {
    query$limit <- min(500, limit - length(items))
    query$offset <- length(items)
    page <- .get_json("https://www.planning.data.gov.uk/entity.json", what, query = query, pass = 422)
    if (is.null(page$entities) || is.null(page$count)) .planning_refused(page, dataset, what)
    items <- c(items, page$entities)
    if (length(items) >= min(limit, page$count) || !length(page$entities)) break
  }

  n <- length(items)
  if (n == 0) {
    all <- paste0("https://files.planning.data.gov.uk/dataset/", dataset, ".csv")
    cli_warn(c("planning.data.gov.uk has no current {.val {dataset}} records{from}.",
               "i" = "Many datasets are incomplete, so there may be some that it does not hold.",
               "i" = "Any that have ended are in {.url {all}}."))
  } else if (page$count > n || isTRUE(page$count_is_capped)) {
    total <- paste(if (isTRUE(page$count_is_capped)) "more than", format(page$count, big.mark = ","))
    all <- paste0("https://files.planning.data.gov.uk/dataset/", dataset, ".csv")
    cli_warn(c("These are the first {format(n, big.mark = ',')} of {trimws(total)} {.val {dataset}} records{from}.",
               "i" = "Raise {.arg limit} (up to 10,000), choose one council with {.arg la} if councils supply them, or download them all, with those that have ended, from {.url {all}}."))
  }
  .planning_table(items)
}

# Say why the service did not answer. It explains itself in `detail`.
.planning_refused <- function(page, dataset, what) {
  said <- if (length(page$detail)) page$detail else "The answer was not a list of records."
  if (is.list(said)) {
    names <- unlist(said[[1]]$ctx$dataset_names)
    if (length(names) && !dataset %in% names) {
      .no_match(dataset, "dataset", names, "All the names are at {.url https://www.planning.data.gov.uk/dataset/}.")
    }
    said <- unlist(said[[1]]$msg)
  }
  cli_abort(c("Could not download {what}.", "x" = "{said}"), call = NULL)
}

# One column for each field, as text. These are in every record.
.planning_columns <- c("entry-date", "start-date", "end-date", "entity", "name", "dataset", "typology",
                       "reference", "prefix", "organisation-entity", "geometry", "point", "quality")

.planning_table <- function(items) {
  columns <- unique(c(.planning_columns, unlist(lapply(items, names))))
  text <- function(v) {
    v <- unlist(v)
    if (is.null(v)) return(NA_character_)
    paste(if (is.numeric(v)) format(v, scientific = FALSE, trim = TRUE, digits = 15) else v, collapse = ";")
  }
  out <- lapply(columns, function(v) vapply(items, function(item) text(item[[v]]), ""))
  as.data.frame(stats::setNames(out, make.names(columns)))
}

# The number and name of a planning authority, from the service's register. Councils
# come before national parks of the same name, and before councils that are gone.
.planning_org <- function(la) {
  .text(la, "la", "the name or GSS code of one planning authority")
  what <- "the list of organisations on planning.data.gov.uk"
  path <- .fetch("planning_organisations.json", "https://www.planning.data.gov.uk/organisation.json", what,
                 starts = "^\\s*\\{")
  groups <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE)$organisations, error = function(e) NULL)
  orgs <- do.call(c, unname(groups[c("local-authority", "national-park-authority", "development-corporation")]))
  field <- function(name) vapply(orgs, function(o) as.character(o[[name]] %||% ""), "")
  orgs <- data.frame(entity = field("entity"), name = field("name"),
                     code = field("statistical-geography"), end = field("end-date"))
  if (!nrow(orgs) || !all(nzchar(orgs$entity) & nzchar(orgs$name))) .changed(what, "It is not laid out as it was.")
  orgs <- orgs[order(orgs$end != ""), ]

  # The register has some old codes, and some names of its own ("Hull"), so an area is
  # looked for by both.
  area <- hpi_regions[.area_row(la), ]
  if (!area$tier %in% c("la", "county")) area <- area[0, ]
  keys <- .area_key(c(la, area$name))
  hit <- which(orgs$code %in% c(toupper(trimws(la)), area$gss_code) |
                 .area_key(orgs$name) %in% c(keys, paste(keys, "national park")))
  if (!length(hit)) {
    .no_match(la, "la", orgs$name[orgs$end == ""],
              "It takes one council, county or national park in England. For a region, ask for each council.")
  }
  orgs[hit[1], ]
}
