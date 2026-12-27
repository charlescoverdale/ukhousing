# The register of organisations is the one planning.data.gov.uk served on
# 27 December 2026. Records are made up: only their paging and layout matter.

org <- function(x) quietly(.planning_org(x))

# A dataset of `n` records, served page by page.
planning_web <- function(n) {
  function(req) {
    if (!grepl("/entity\\.", req$url)) return(.web(req))
    q <- httr2::url_parse(req$url)$query
    from <- as.integer(q$offset)
    ids <- seq_len(n)
    ids <- ids[ids > from & ids <= from + as.integer(q$limit)]
    if (grepl("geojson", req$url)) {
      feature <- function(i) list(
        type = "Feature",
        geometry = list(type = "Point", coordinates = c(-1, 53 + i / 1e4)),
        # `notes` is on the later records only, and `reference` looks like a number at first.
        properties = c(list(entity = i, reference = if (i <= 500) as.character(i) else paste0("A", i)),
                       if (i > 500) list(notes = "late"))
      )
      body <- list(type = "FeatureCollection", features = lapply(ids, feature))
    } else {
      body <- list(entities = lapply(ids, function(i) list(entity = i, name = paste("Site", i))))
    }
    .answer(charToRaw(jsonlite::toJSON(body, auto_unbox = TRUE)), type = "application/json")
  }
}

test_that("every council finds its own organisation, by name and by code", {
  serve_fixtures()
  register <- .planning_orgs()
  # Codes that the register has not updated: Barnsley and Sheffield.
  code <- lad_regions$gss_code
  code[code == "E08000038"] <- "E08000016"
  code[code == "E08000039"] <- "E08000019"
  for (i in seq_len(nrow(lad_regions))) {
    by_name <- org(lad_regions$la_name[i])
    expect_equal(by_name$group, "local-authority")
    expect_equal(by_name$gss_code, code[i])
    expect_equal(org(lad_regions$gss_code[i])$entity, by_name$entity)
  }
  expect_true(any(register$group == "local-resilience-forum" & register$name == "Kent"))
})

test_that("counties and parks are found, and forums of the same name are not", {
  serve_fixtures()
  expect_equal(org("Kent")$name, "Kent County Council")
  expect_equal(org("Dorset")$name, "Dorset Council")
  expect_equal(org("Northumberland")$group, "local-authority")
  expect_equal(org("Peak District National Park")$group, "national-park-authority")
  expect_equal(org("City of London")$gss_code, "E09000001")
  expect_equal(org("Hull")$gss_code, "E06000010")
  expect_equal(org(as.character(org("Leeds")$entity))$gss_code, "E08000035")
})

test_that("the organisation used is named, and one that has gone is explained", {
  serve_fixtures()
  expect_message(.planning_org("Westminster"), "Records supplied by .*Westminster")
  expect_message(old <- .planning_org("Mendip"), "was abolished on")
  expect_true(nzchar(old$end_date))
  for (x in c("London", "England", "North West", "Wales", "Cardiff")) {
    expect_error(quietly(ukh_planning("tree", la = x)), "not a planning authority|covers England only",
                 class = "ukhousing_unknown_area")
  }
  expect_error(org("Westminister"), "Did you mean .*Westminster")
  expect_error(org("99999999"), "entity number")
  expect_error(org("S12000036"), "covers England only")
  expect_error(org(c("Kent", "Leeds")), "one authority")
})

test_that("records are fetched in pages up to the limit", {
  asked <- serve_fixtures(planning_web(1200L))
  d <- quietly(ukh_planning("tree"))
  expect_equal(as.integer(d$entity), 1:1000)
  expect_length(asked(), 2L)
  expect_equal(nrow(quietly(ukh_planning("tree", limit = Inf))), 1200L)
  expect_equal(nrow(quietly(ukh_planning("tree", limit = 3))), 3L)
  expect_length(quietly(ukh_planning("tree", limit = 600, format = "raw")), 600L)
  expect_error(ukh_planning("tree", limit = 2.5), "whole number")
  expect_error(ukh_planning("tree", limit = 0), "whole number")
  expect_error(ukh_planning(""), "dataset")
})

test_that("map data longer than one page is joined", {
  skip_if_not_installed("sf")
  serve_fixtures(planning_web(1200L))
  m <- quietly(ukh_planning("tree", limit = Inf, format = "sf"))
  expect_s3_class(m, "sf")
  expect_equal(nrow(m), 1200L)
  expect_equal(as.integer(m$entity), 1:1200)
  # A column whose type or presence differs between pages survives as text.
  expect_equal(m$reference[c(1, 501, 1200)], c("1", "A501", "A1200"))
  expect_equal(sum(is.na(m$notes)), 500L)
  expect_equal(unname(sf::st_coordinates(m)[1200, "Y"]), 53.12)
  serve_fixtures(planning_web(0L))
  expect_warning(none <- quietly(ukh_planning("tree", format = "sf")), "no .*tree.* records")
  expect_s3_class(none, "sf")
  expect_equal(nrow(none), 0L)
})

test_that("a page that cannot be read is an error, not a shorter answer", {
  skip_if_not_installed("sf")
  whole <- planning_web(1200L)
  serve_fixtures(function(req) {
    if (grepl("offset=500", req$url)) {
      return(.answer(charToRaw('{"features":[{"type":"Feature","geometry":{"type":"Poi"}}]}'),
                     type = "application/json"))
    }
    whole(req)
  })
  expect_error(suppressWarnings(quietly(ukh_planning("tree", limit = Inf, format = "sf"))),
               class = "ukhousing_layout")
})

test_that("the most the service will return is reported", {
  serve_fixtures(planning_web(12000L))
  expect_warning(d <- quietly(ukh_planning("tree", limit = Inf)), "Stopped at 10,000")
  expect_equal(nrow(d), 10000L)
})

test_that("the service's explanations reach the user", {
  say <- function(status, body) function(req) {
    .answer(charToRaw(body), status = status, type = "application/json")
  }
  serve_fixtures(say(422L, '{"detail":[{"msg":"Requested datasets do not exist: treee."}]}'))
  expect_error(ukh_planning("treee"), "do not exist", class = "ukhousing_http")
  serve_fixtures(say(200L, '{"detail":"This search took too long"}'))
  expect_error(ukh_planning("tree"), "took too long", class = "ukhousing_http")
  serve_fixtures(say(200L, '{"datasets":[]}'))
  expect_error(ukh_planning_datasets(), class = "ukhousing_layout")
})
