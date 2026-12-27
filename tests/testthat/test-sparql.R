sparql_json <- function(body) function(req) {
  .answer(charToRaw(body), type = "application/sparql-results+json")
}

test_that("a table of results keeps its columns, with or without rows", {
  serve_fixtures(sparql_json(paste0(
    '{"head":{"vars":["a","b c"]},"results":{"bindings":[',
    '{"a":{"type":"literal","value":"1"}},',
    '{"a":{"type":"literal","value":"2"},"b c":{"type":"uri","value":"http://x/y"}}]}}'
  )))
  d <- ukh_sparql("SELECT ...")
  expect_equal(d, data.frame(a = c("1", "2"), "b c" = c(NA, "http://x/y"), check.names = FALSE))
  serve_fixtures(sparql_json('{"head":{"vars":["a","b"]},"results":{"bindings":[]}}'))
  none <- ukh_sparql("SELECT ...")
  expect_named(none, c("a", "b"))
  expect_equal(nrow(none), 0L)
})

test_that("ASK gives a logical", {
  serve_fixtures(sparql_json('{"head":{},"boolean":true}'))
  expect_equal(ukh_sparql("ASK { ?s ?p ?o }"), data.frame(boolean = TRUE))
})

test_that("a query the endpoint rejects gives its reason", {
  serve_fixtures(function(req) {
    .answer(charToRaw("Parse error: Encountered \" <VAR1> \"\nmore"), status = 400L, type = "text/plain")
  })
  expect_error(ukh_sparql("SELECT"), "Parse error", class = "ukhousing_http")
  serve_fixtures(sparql_json('{"@graph":[]}'))
  expect_error(ukh_sparql("CONSTRUCT ..."), "SELECT", class = "ukhousing_http")
})

test_that("the arguments are checked", {
  for (q in list("", NULL, c("a", "b"), 123, NA_character_)) expect_error(ukh_sparql(q), "query")
  expect_error(ukh_sparql("ASK {}", endpoint = "opendatacommunities"), "closed")
  expect_error(ukh_sparql("ASK {}", endpoint = "nonsense"), "endpoint")
  expect_error(ukh_sparql("ASK {}", timeout = 0), "timeout")
})

# One sale as Land Registry's endpoint returns it.
sale <- list(
  tx = "http://landregistry.data.gov.uk/data/ppi/transaction/47844C80-9E76-8986-E050-A8C063056488/current",
  id = "47844C80-9E76-8986-E050-A8C063056488", price = "55000", date = "2017-01-12",
  ptype = "http://landregistry.data.gov.uk/def/common/otherPropertyType",
  newbuild = "false", estate = "http://landregistry.data.gov.uk/def/common/leasehold",
  cat = "http://landregistry.data.gov.uk/def/ppi/additionalPricePaidTransaction",
  status = "http://landregistry.data.gov.uk/def/ppi/add",
  paon = "GROUND FLOOR AND BASEMENT, 12", street = "PUMA COURT", town = "LONDON",
  district = "CITY OF LONDON", county = "GREATER LONDON", postcode = "E1 6AN"
)

serve_sales <- function(rows, env = parent.frame()) {
  asked <- character(0)
  serve_fixtures(function(req) {
    asked <<- c(asked, utils::URLdecode(as.character(unclass(req$body$data$query))))
    vars <- c(names(sale), "saon", "locality")
    body <- list(head = list(vars = vars), results = list(bindings = lapply(rows(asked), function(r) {
      lapply(r, function(v) list(type = "literal", value = v))
    })))
    .answer(charToRaw(jsonlite::toJSON(body, auto_unbox = TRUE)), type = "application/sparql-results+json")
  }, env = env)
  function() asked
}

test_that("a sale looked up by postcode or number has the bulk file's columns and codes", {
  asked <- serve_sales(function(q) list(sale))
  d <- ukh_ppd_address("e16an")
  expect_match(asked(), 'lrc:postcode "E1 6AN"', fixed = TRUE)
  expect_named(d, .ppd_cols)
  expect_equal(d$transaction_id, "{47844C80-9E76-8986-E050-A8C063056488}")
  expect_equal(d$price, 55000)
  expect_equal(d$date, as.Date("2017-01-12"))
  expect_equal(unlist(d[c("property_type", "new_build", "tenure", "category", "record_status")],
                      use.names = FALSE), c("O", "N", "L", "B", "A"))
  expect_true(is.na(d$saon))
  asked <- serve_sales(function(q) list(sale))
  expect_equal(ukh_ppd_transaction("{47844c80-9e76-8986-e050-a8c063056488}"), d)
  expect_match(asked(), '"47844C80-9E76-8986-E050-A8C063056488"', fixed = TRUE)
})

test_that("a postcode or number that is not one never reaches the endpoint", {
  asked <- serve_sales(function(q) list())
  for (x in list("SW1A", "", NULL, c("E1 6AN", "E1 7AA"), 'E1 6AN" }')) {
    expect_error(ukh_ppd_address(x), "postcode")
  }
  for (x in list('x" } DROP', "", NULL, c("a", "b"), "47844C80")) {
    expect_error(ukh_ppd_transaction(x), "transaction")
  }
  expect_length(asked(), 0L)
  none <- ukh_ppd_address("E1 6AN")
  expect_equal(nrow(none), 0L)
  expect_named(none, .ppd_cols)
})

test_that("many sales are fetched page by page, one row each", {
  asked <- serve_sales(function(q) {
    offset <- as.integer(sub(".*OFFSET ([0-9]+).*", "\\1", q[length(q)]))
    lapply(seq_len(if (offset < 4L) 2L else 1L), function(i) {
      n <- sprintf("47844C80-9E76-8986-E050-%012d", offset + i)
      utils::modifyList(sale, list(id = n, tx = paste0("http://x/transaction/", n)))
    })
  })
  d <- .ppd_sparql_records('?addr lrc:postcode "E1 6AN" .', page_size = 2L)
  expect_length(asked(), 3L)
  expect_equal(nrow(d), 5L)
  # A sale with two values for a field comes back as two rows. The first is kept.
  twice <- list(sale, utils::modifyList(sale, list(paon = "14")))
  serve_sales(function(q) twice)
  expect_equal(ukh_ppd_address("E1 6AN")$paon, sale$paon)
})
