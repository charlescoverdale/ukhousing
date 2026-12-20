test_that("ukh_planning validates dataset arg", {
  expect_error(ukh_planning(dataset = NULL))
  expect_error(ukh_planning(dataset = 123))
  expect_error(ukh_planning(dataset = c("a", "b")))
})

test_that("ukh_planning validates limit", {
  expect_error(ukh_planning("planning-application", limit = 0))
  expect_error(ukh_planning("planning-application", limit = "10"))
})

test_that("ukh_planning live query", {
  skip_on_cran()
  skip_if_offline()
  df <- ukh_planning("brownfield-land", limit = 10)
  expect_s3_class(df, "data.frame")
})

test_that("ukh_planning_datasets returns a data frame", {
  skip_on_cran()
  skip_if_offline()
  df <- ukh_planning_datasets()
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
})

# A small organisation register in the shape planning.data.gov.uk serves.
local_fake_orgs <- function(env = parent.frame()) {
  dir <- withr::local_tempdir("ukh_orgs_", .local_envir = env)
  withr::local_options(ukhousing.cache_dir = dir, .local_envir = env)
  org <- function(entity, name, gss, end = "") {
    list(entity = entity, name = name, `statistical-geography` = gss,
         `end-date` = end)
  }
  reg <- list(organisations = list(
    `local-authority` = list(
      org(387, "City of Westminster", "E09000033"),
      org(207, "Manchester City Council", "E08000003"),
      org(147, "Greater Manchester Combined Authority", "E47000001"),
      org(185, "Hull City Council", "E06000010"),
      org(203, "City of London Corporation", "E09000001"),
      org(45, "Buckinghamshire County Council", "E10000002", "2020-03-31"),
      org(67, "Buckinghamshire Council", "E06000060")
    ),
    `national-park-authority` = list(
      org(400, "Dartmoor National Park Authority", "E26000001")
    )
  ))
  jsonlite::write_json(reg, file.path(dir, "planning_organisations.json"),
                       auto_unbox = TRUE)
  invisible(dir)
}

test_that(".planning_org resolves names, GSS codes and entity numbers", {
  local_fake_orgs()
  expect_equal(.planning_org("Westminster")$entity, 387)
  expect_equal(.planning_org("Westminster City Council")$entity, 387)
  expect_equal(.planning_org("E09000033")$entity, 387)
  expect_equal(.planning_org(387)$entity, 387)
  expect_equal(.planning_org("Manchester")$entity, 207)
  expect_equal(.planning_org("Greater Manchester")$entity, 147)
  expect_equal(.planning_org("City of London")$entity, 203)
  expect_equal(.planning_org("Dartmoor National Park Authority")$entity, 400)
})

test_that(".planning_org reaches names the register spells differently", {
  local_fake_orgs()
  # "Kingston upon Hull" is the ONS name; the register says "Hull City
  # Council". The UK HPI table links the two through the GSS code.
  expect_equal(.planning_org("Kingston upon Hull")$entity, 185)
})

test_that(".planning_org prefers the current authority", {
  local_fake_orgs()
  expect_equal(.planning_org("Buckinghamshire")$entity, 67)
})

test_that(".planning_org rejects unknown authorities", {
  local_fake_orgs()
  expect_error(.planning_org("Westminister"), "City of Westminster")
  expect_error(.planning_org("Cardiff"), "England only")
  expect_error(.planning_org("E99999999"), "GSS code")
  expect_error(.planning_org(999999), "entity number")
  expect_error(.planning_org(c("a", "b")))
})

test_that("ukh_planning sends the organisation filter the API reads", {
  local_fake_orgs()
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req$url
    httr2::response(200, headers = list("content-type" = "application/json"),
                    body = charToRaw('{"entities":[{"entity":1,"organisation-entity":387}]}'))
  })
  df <- ukh_planning("conservation-area", la = "Westminster", limit = 10)
  expect_match(seen, "organisation_entity=387", fixed = TRUE)
  expect_equal(nrow(df), 1L)
})

test_that("ukh_planning pages through results 500 at a time", {
  offsets <- integer(0)
  httr2::local_mocked_responses(function(req) {
    q <- httr2::url_parse(req$url)$query
    offsets <<- c(offsets, as.integer(q$offset))
    n <- if (as.integer(q$offset) < 1000L) as.integer(q$limit) else 3L
    ents <- paste0('{"entity":', seq_len(n), '}', collapse = ",")
    httr2::response(200, headers = list("content-type" = "application/json"),
                    body = charToRaw(paste0('{"entities":[', ents, ']}')))
  })
  df <- ukh_planning("brownfield-land", limit = 5000)
  expect_equal(offsets, c(0L, 500L, 1000L))
  expect_equal(nrow(df), 1003L)
})

test_that("ukh_planning turns error bodies into errors", {
  httr2::local_mocked_responses(function(req) {
    httr2::response(200, headers = list("content-type" = "application/json"),
                    body = charToRaw('{"detail":"This search took too long to complete."}'))
  })
  expect_error(ukh_planning("brownfield-land", limit = 10), "took too long")
})

test_that("ukh_planning reports unknown datasets", {
  httr2::local_mocked_responses(function(req) {
    httr2::response(422, headers = list("content-type" = "application/json"),
                    body = charToRaw('{"detail":[{"msg":"Requested datasets do not exist: nope."}]}'))
  })
  expect_error(ukh_planning("nope", limit = 10), "do not exist")
})

test_that("ukh_planning warns when a query finds nothing", {
  httr2::local_mocked_responses(function(req) {
    httr2::response(200, headers = list("content-type" = "application/json"),
                    body = charToRaw('{"entities":[],"links":{}}'))
  })
  expect_warning(df <- ukh_planning("planning-application", limit = 10), "no")
  expect_equal(nrow(df), 0L)
})

test_that("ukh_planning filters by local authority live", {
  skip_on_cran()
  skip_if_offline()
  df <- ukh_planning("conservation-area", la = "Westminster")
  expect_true(nrow(df) > 0)
  expect_true(all(df$organisation.entity == "387"))
})

test_that("ukh_planning's default limit is accepted live", {
  skip_on_cran()
  skip_if_offline()
  df <- ukh_planning("brownfield-land")
  expect_equal(nrow(df), 1000L)
})
