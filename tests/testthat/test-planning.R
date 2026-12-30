# The register of organisations is the one planning.data.gov.uk served on 27 December
# 2026. The records are made up: only their paging and layout matter.

# A dataset of `n` records, of which the service lets a user see 10,000.
planning <- function(n) function(req) {
  if (!grepl("/entity.json", req$url)) return(web(req))
  ask <- lapply(httr2::url_parse(req$url)$query[c("offset", "limit")], as.integer)
  ids <- seq_len(n)[seq_len(n) > ask$offset & seq_len(n) <= ask$offset + ask$limit]
  record <- function(i) c(list(entity = 7010000000 + i - 1, name = paste("Site", i), point = NULL),
                          if (i > 500) list(notes = list("late", "record")))
  reply_json(list(entities = lapply(ids, record), count = min(n, 10000), count_is_capped = n > 10000))
}

test_that("records are fetched in pages, and a warning says when there are more", {
  asked <- serve(planning(1200))
  expect_warning(d <- ukh_planning("tree"), "first 1,000 of 1,200")
  expect_length(asked(), 2)
  # Without this the service also sends the records that have ended
  expect_match(asked(), "period=current", fixed = TRUE)
  expect_equal(d$name, paste("Site", 1:1000))
  expect_equal(d$entity[1], "7010000000")
  expect_equal(d$notes[500:501], c(NA, "late;record"))
  expect_equal(names(d)[1:13], make.names(.planning_columns))
  expect_no_warning(d <- ukh_planning("tree", limit = Inf))
  expect_equal(nrow(d), 1200)
  serve(planning(12000))
  expect_warning(d <- ukh_planning("tree", limit = Inf), "first 10,000 of more than 10,000")
  expect_equal(nrow(d), 10000)
  serve(planning(0))
  expect_warning(none <- ukh_planning("tree"), "no current .*tree.* records")
  expect_equal(none, d[0, names(none)])
  for (x in list(0, "5", NA, 1:2)) expect_error(ukh_planning("tree", limit = x), "`limit` must be")
})

test_that("the service's own explanations reach the user", {
  serve(function(req) {
    detail <- list(list(msg = "Requested datasets do not exist: treee.", ctx = list(dataset_names = list("tree", "park"))))
    r <- reply_json(list(detail = detail))
    r$status_code <- 422L
    r
  })
  expect_error(ukh_planning("treee"), "Did you mean .*tree")
  serve(function(req) reply_json(list(detail = "This search took too long")))
  expect_error(ukh_planning("tree"), "took too long")
  serve(function(req) reply("<!DOCTYPE html><html>Moved</html>"))
  expect_error(ukh_planning("tree"), "was not data")
  for (x in list("", 1, NA_character_, c("a", "b"))) expect_error(ukh_planning(x), "`dataset` must be")
})

test_that("every English council has an organisation with its code or its name", {
  g <- jsonlite::fromJSON(fixture("planning_organisations.json"), simplifyVector = FALSE)$organisations[["local-authority"]]
  g <- Filter(function(o) is.null(o[["end-date"]]) || o[["end-date"]] == "", g)
  field <- function(name) vapply(g, function(o) o[[name]] %||% "", "")
  councils <- hpi_regions[grepl("^E0", hpi_regions$gss_code), ]
  expect_equal(nrow(councils), 295)
  by_code <- match(councils$gss_code, field("statistical-geography"))
  by_name <- match(.area_key(councils$name), .area_key(field("name")))
  expect_false(any(is.na(by_code) & is.na(by_name)))
  both <- !is.na(by_code) & !is.na(by_name)
  expect_equal(by_code[both], by_name[both])
  # The register is behind for these, which are found by name.
  expect_equal(councils$name[is.na(by_code)], c("Barnsley", "Sheffield"))
})

test_that("counties and parks are found, and other places are refused", {
  asked <- serve(function(req) {
    if (grepl("/entity.json", req$url)) planning(3)(req) else web(req)
  })
  expect_message(ukh_planning("tree", la = "Kent"), "Kent County Council")
  expect_match(asked()[2], "organisation_entity=[0-9]+")
  org <- function(x) quietly(.planning_org(x))$name
  expect_equal(org("Dorset"), "Dorset Council")
  expect_equal(org("Northumberland"), "Northumberland County Council")
  expect_equal(org("Peak District"), "Peak District National Park Authority")
  expect_equal(org("New Forest National Park"), "New Forest National Park Authority")
  expect_equal(org("City of London"), "City of London Corporation")
  expect_equal(org("Hull"), "Hull City Council")
  expect_equal(org("Kingston upon Hull"), "Hull City Council")
  expect_equal(org("E08000039"), "Sheffield City Council")
  expect_equal(org("Mendip"), "Mendip District Council")
  expect_error(org("Westminister"), "City of Westminster")
  for (x in c("London", "England", "North West", "Cardiff", "S12000036")) expect_error(org(x), "in England")
  expect_error(org(c("Kent", "Leeds")), "`la` must be")
})
