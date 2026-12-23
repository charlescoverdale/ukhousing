test_that(".ppd_type_code maps names to letters", {
  expect_equal(.ppd_type_code("detached"), "D")
  expect_equal(.ppd_type_code("flat"), "F")
  expect_equal(.ppd_type_code("D"), "D")
  expect_equal(.ppd_type_code("FLAT"), "F")
})

test_that(".ppd_type_code rejects unknown types", {
  expect_error(.ppd_type_code("bungalow"))
  expect_error(.ppd_type_code(""))
})

test_that(".ppd_type_label maps letters back to names", {
  expect_equal(.ppd_type_label("D"), "detached")
  expect_equal(.ppd_type_label("F"), "flat")
  expect_equal(.ppd_type_label(c("D", "S", "T", "F", "O")),
               c("detached", "semi", "terraced", "flat", "other"))
})

test_that("ukh_ppd rejects invalid year", {
  expect_error(ukh_ppd(1900))
  expect_error(ukh_ppd(3000))
  expect_error(ukh_ppd("2024"))
  expect_error(ukh_ppd(c(2020, 2021)))
})

test_that("ukh_ppd_bulk builds the expected filename", {
  op <- options(ukhousing.cache_dir = tempfile("ukh_cache_"))
  on.exit(options(op))
  # Do not actually download; test URL construction by checking
  # the cache path that would be produced.
  dir.create(getOption("ukhousing.cache_dir"), recursive = TRUE)
  fake <- file.path(getOption("ukhousing.cache_dir"), "pp-2024.csv")
  file.create(fake)
  expect_equal(normalizePath(ukh_ppd_bulk(2024)), normalizePath(fake))
})

test_that(".summarise_by computes stats per group", {
  price <- c(100, 200, 300, 400, 500)
  key <- c("A", "A", "B", "B", "B")
  out <- .summarise_by(price, key, "grp")
  expect_equal(out$n, c(2L, 3L))
  expect_equal(out$median_price, c(150, 400))
  expect_equal(out$mean_price, c(150, 400))
  expect_equal(out$total_value, c(300, 1200))
  expect_equal(names(out)[1], "grp")
})

test_that("ukh_ppd live fetch and filter works", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("UKHOUSING_LIVE_TESTS")),
              "Set UKHOUSING_LIVE_TESTS=1 to run live PPD tests (150MB download).")
  df <- ukh_ppd(2024, la = "Westminster", property_type = "flat", category = "A")
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
  expect_true(all(toupper(df$district) == "CITY OF WESTMINSTER"))
  expect_true(all(df$category == "A"))
})

test_that(".ppd_district_key matches common names to Land Registry districts", {
  key <- .ppd_district_key
  expect_true(key("Westminster") %in% key("CITY OF WESTMINSTER"))
  expect_true(key(" vale  of glamorgan ") %in% key("THE VALE OF GLAMORGAN"))
  expect_true(key("Bristol") %in% key("CITY OF BRISTOL"))
  expect_true(key("City of London") %in% key("CITY OF LONDON"))
  expect_false(key("London") %in% key("CITY OF LONDON"))
  expect_false(key("Barnet") %in% key("CITY OF WESTMINSTER"))
})

test_that(".ppd_category_code accepts letters and words", {
  expect_equal(.ppd_category_code("A"), "A")
  expect_equal(.ppd_category_code("standard"), "A")
  expect_equal(.ppd_category_code("b"), "B")
  expect_equal(.ppd_category_code("Additional"), "B")
  expect_error(.ppd_category_code("C"), "standard")
  expect_error(.ppd_category_code(c("A", "B")))
})

test_that(".ppd_read parses a Price Paid file and caches the result", {
  dir <- withr::local_tempdir()
  csv <- file.path(dir, "pp-2099.csv")
  writeLines(c(
    '"{A}","635000","2025-05-14 00:00","LN11 8GN","D","N","F","2","","KENWICK VIEW","","LOUTH","EAST LINDSEY","LINCOLNSHIRE","A","A"',
    '"{B}","120000","2025-01-24 00:00","M22 9PS","S","N","F","36","","WYNYARD ROAD","","MANCHESTER","MANCHESTER","GREATER MANCHESTER","B","A"'
  ), csv)
  df <- .ppd_read(csv)
  expect_named(df, .ppd_cols)
  expect_equal(df$price, c(635000, 120000))
  expect_equal(df$date, as.Date(c("2025-05-14", "2025-01-24")))
  expect_true(is.character(df$saon))
  rds <- file.path(dir, "pp-2099.rds")
  expect_true(file.exists(rds))
  expect_identical(.ppd_read(csv), df)
})

test_that(".ppd_read rebuilds the parsed copy when the CSV is newer", {
  dir <- withr::local_tempdir()
  csv <- file.path(dir, "pp-2099.csv")
  writeLines('"{A}","1","2025-05-14 00:00","X","D","N","F","2","","S","","T","D","C","A","A"', csv)
  .ppd_read(csv)
  Sys.setFileTime(file.path(dir, "pp-2099.rds"), Sys.time() - 3600)
  writeLines('"{A}","2","2025-05-14 00:00","X","D","N","F","2","","S","","T","D","C","A","A"', csv)
  expect_equal(.ppd_read(csv)$price, 2)
})

test_that(".ppd_cache_outdated compares sizes once the cache is old", {
  dir <- withr::local_tempdir()
  f <- file.path(dir, "pp-2099.csv")
  writeLines("abc", f)  # 4 bytes
  withr::local_options(ukhousing.cache_max_age = 7)
  expect_false(.ppd_cache_outdated("https://example.test/pp-2099.csv", f))

  withr::local_options(ukhousing.cache_max_age = 0)
  len <- "4"
  httr2::local_mocked_responses(function(req) {
    httr2::response(200, headers = list("content-length" = len))
  })
  expect_false(.ppd_cache_outdated("https://example.test/pp-2099.csv", f))
  len <- "999"
  expect_true(.ppd_cache_outdated("https://example.test/pp-2099.csv", f))
})

test_that(".ppd_cache_outdated keeps the cache when the server is unreachable", {
  dir <- withr::local_tempdir()
  f <- file.path(dir, "pp-2099.csv")
  writeLines("abc", f)
  withr::local_options(ukhousing.cache_max_age = 0)
  httr2::local_mocked_responses(function(req) stop("offline"))
  expect_false(.ppd_cache_outdated("https://example.test/pp-2099.csv", f))
})

# One Price Paid record as ukh_sparql() returns it from Land Registry's
# SPARQL service (a real record at E1 6AN).
sparql_row <- function(id = "47844C80-9E76-8986-E050-A8C063056488") {
  lr <- "http://landregistry.data.gov.uk/"
  data.frame(
    tx = paste0(lr, "data/ppi/transaction/", id, "/current"),
    id = id,
    price = "55000",
    date = "2017-01-12",
    ptype = paste0(lr, "def/common/otherPropertyType"),
    newbuild = "false",
    estate = paste0(lr, "def/common/leasehold"),
    cat = paste0(lr, "def/ppi/additionalPricePaidTransaction"),
    status = paste0(lr, "def/ppi/add"),
    paon = "GROUND FLOOR AND BASEMENT, 14",
    saon = NA_character_,
    street = "BRUSHFIELD STREET",
    locality = NA_character_,
    town = "LONDON",
    district = "CITY OF LONDON",
    county = "GREATER LONDON",
    postcode = "E1 6AN",
    stringsAsFactors = FALSE
  )
}

# Serve SPARQL JSON for a set of rows like sparql_row().
sparql_response <- function(rows) {
  vars <- names(sparql_row())
  bindings <- lapply(seq_len(nrow(rows)), function(i) {
    b <- lapply(vars, function(v) {
      if (is.na(rows[[v]][i])) NULL else list(type = "literal", value = rows[[v]][i])
    })
    names(b) <- vars
    b[!vapply(b, is.null, logical(1L))]
  })
  body <- list(head = list(vars = vars), results = list(bindings = bindings))
  httr2::response(200, headers = list("content-type" = "application/sparql-results+json"),
                  body = charToRaw(jsonlite::toJSON(body, auto_unbox = TRUE)))
}

sent_query <- function(req) utils::URLdecode(unclass(req$body$data$query))

test_that(".ppd_from_sparql returns the bulk file's columns and codes", {
  df <- .ppd_from_sparql(sparql_row())
  expect_named(df, .ppd_cols)
  expect_equal(df$transaction_id, "{47844C80-9E76-8986-E050-A8C063056488}")
  expect_equal(df$price, 55000)
  expect_equal(df$date, as.Date("2017-01-12"))
  expect_equal(df$property_type, "O")
  expect_equal(df$new_build, "N")
  expect_equal(df$tenure, "L")
  expect_equal(df$category, "B")
  expect_equal(df$record_status, "A")
  expect_true(is.na(df$saon))
  expect_named(.ppd_from_sparql(data.frame()), .ppd_cols)
})

test_that(".ppd_from_sparql keeps one row per record", {
  rows <- sparql_row()[c(1, 1), ]
  rows$paon[2] <- "14"
  df <- .ppd_from_sparql(rows)
  expect_equal(nrow(df), 1L)
  expect_equal(df$paon, "GROUND FLOOR AND BASEMENT, 14")
})

test_that(".ppd_uri_code tells semi-detached from detached", {
  map <- c(detached = "D", semi = "S", terraced = "T", flat = "F", other = "O")
  code <- function(x) .ppd_uri_code(list(`_about` = paste0("http://x/def/common/", x)), map)
  expect_equal(code("detached"), "D")
  expect_equal(code("semi-detached"), "S")
  expect_equal(code("flat-maisonette"), "F")
  expect_equal(.ppd_uri_code("http://x/def/common/terraced", map), "T")
  expect_true(is.na(.ppd_uri_code(NULL, map)))
  expect_true(is.na(.ppd_uri_code(NA_character_, map)))
})

test_that(".ppd_sparql_records pages until a short page", {
  offsets <- integer(0)
  httr2::local_mocked_responses(function(req) {
    q <- sent_query(req)
    offset <- as.integer(sub(".*OFFSET ([0-9]+).*", "\\1", q))
    offsets <<- c(offsets, offset)
    n <- if (offset < 4L) 2L else 1L
    rows <- do.call(rbind, lapply(seq_len(n), function(i) {
      sparql_row(paste0("ID-", offset, "-", i))
    }))
    sparql_response(rows)
  })
  df <- .ppd_sparql_records('?addr lrc:postcode "E1 6AN" .', page_size = 2L)
  expect_equal(offsets, c(0L, 2L, 4L))
  expect_equal(nrow(df), 5L)
  expect_false(anyDuplicated(df$transaction_id) > 0)
})

test_that("ukh_ppd_address validates and normalises the postcode", {
  expect_error(ukh_ppd_address("SW1A"), "not a full UK postcode")
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- sent_query(req)
    sparql_response(sparql_row()[0, ])
  })
  expect_equal(nrow(ukh_ppd_address("e16an")), 0L)
  expect_match(seen, 'lrc:postcode "E1 6AN"', fixed = TRUE)
  expect_match(seen, "ppi:TransactionRecord", fixed = TRUE)
})

test_that("ukh_ppd_transaction strips braces and rejects non-IDs", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- sent_query(req)
    sparql_response(sparql_row())
  })
  df <- ukh_ppd_transaction("{47844c80-9e76-8986-e050-a8c063056488}")
  expect_equal(nrow(df), 1L)
  expect_match(seen, '"47844C80-9E76-8986-E050-A8C063056488"^^ppi:TransactionIdDatatype',
               fixed = TRUE)
  expect_error(ukh_ppd_transaction('x" } DROP'), "not a Price Paid transaction ID")
})

test_that("ukh_ppd_address returns priced transactions live", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("sparql")
  df <- ukh_ppd_address("E1 6AN")
  expect_named(df, .ppd_cols)
  expect_true(nrow(df) > 0)
  expect_false(anyNA(df$price))
  expect_s3_class(df$date, "Date")
})

test_that("ukh_ppd_transaction returns one tidy row live", {
  skip_on_cran()
  skip_if_offline()
  skip_if_land_registry_refuses_ci("sparql")
  df <- ukh_ppd_transaction("{42C129E4-C259-60A9-E063-4804A8C0C25D}")
  expect_equal(nrow(df), 1L)
  expect_equal(df$price, 635000)
  expect_equal(df$date, as.Date("2025-05-14"))
  expect_equal(df$category, "A")
})
