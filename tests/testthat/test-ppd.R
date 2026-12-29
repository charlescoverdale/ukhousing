# Counts in fixtures/pp-2024.csv and pp-2021.csv were made with Python's csv module.

test_that("filters agree with a count of the file", {
  serve()
  d <- quietly(ukh_ppd(2024))
  expect_equal(dim(d), c(241, 16))
  expect_equal(vapply(d[c("price", "date", "district")], function(v) class(v)[1], ""),
               c(price = "numeric", date = "Date", district = "character"))
  expect_equal(sum(is.na(d$postcode)), 3)
  n <- function(...) nrow(quietly(ukh_ppd(2024, ...)))
  expect_equal(n(category = "A"), 128)
  expect_equal(n(property_type = "detached"), 44)
  expect_equal(sort(quietly(ukh_ppd(2024, la = "Westminster", category = "A"))$price),
               c(6e5, 12e5, 27e5, 315e4, 375e4, 41e5, 525e4, 12e6))
})

test_that("a postcode district does not run into its neighbours", {
  serve()
  pc <- function(x) quietly(ukh_ppd(2024, postcode = x))$postcode
  expect_setequal(pc("E1"), c("E1 4AA", "E1 3AA", "E1 1AA", "E1 5AA", grep("^E1W ", pc("E"), value = TRUE)))
  expect_length(pc("E1"), 10)
  expect_length(pc("E1W"), 5)
  expect_length(pc("E"), 40)
  expect_equal(pc("E1 4"), "E1 4AA")
  expect_equal(pc("e14aa"), "E1 4AA")
  expect_setequal(pc(c("E1 4AA", "E1  3AA")), c("E1 4AA", "E1 3AA"))
  expect_true(all(startsWith(pc("E14"), "E14 ")))  # not sector 4 of E1
  for (x in list("E1*", "", "London", "1AA", NA_character_, 1, character(0))) {
    expect_error(ukh_ppd(2024, postcode = x), "`postcode`")
  }
})

test_that("a council includes the districts it replaced, and says so", {
  serve()
  expect_message(somerset <- ukh_ppd(2021, la = "Somerset"), "4 old districts.*MENDIP")
  expect_equal(c(table(somerset$district)),
               c(MENDIP = 6, SEDGEMOOR = 5, "SOMERSET WEST AND TAUNTON" = 2, "SOUTH SOMERSET" = 6))
  expect_equal(quietly(ukh_ppd(2021, la = "E06000066")), somerset)
  # An old name is that district alone, and North Somerset is another council.
  expect_equal(unique(quietly(ukh_ppd(2021, la = "Mendip"))$district), "MENDIP")
  expect_equal(unique(quietly(ukh_ppd(2021, la = "North Somerset"))$district), "NORTH SOMERSET")
  expect_warning(none <- quietly(ukh_ppd(2024, la = "Mendip")), "before it was replaced")
  expect_equal(none, quietly(ukh_ppd(2024))[0, ])
})

test_that("every council is found by its name, its code and Land Registry's name for it", {
  now <- ppd_districts[ppd_districts$current, ]
  expect_equal(nrow(now), 318)
  name <- hpi_regions$name[match(now$gss_code, hpi_regions$gss_code)]
  expect_equal(now$district[is.na(name)], "ISLES OF SCILLY")  # it has no House Price Index
  all_of <- function(code) ppd_districts$district[ppd_districts$gss_code == code]
  # One name for a council in the data, another in the index, and names it no longer has.
  for (x in list(c("Bristol, City of", "E06000023"), c("Bristol", "E06000023"), c("CITY OF BRISTOL", "E06000023"),
                 c("e06000023", "E06000023"), c("Telford and Wrekin", "E06000020"), c("WREKIN", "E06000020"),
                 c("Rhondda Cynon Taf", "W06000016"), c("RHONDDA CYNON TAFF", "W06000016"),
                 c("St. Helens", "E08000013"), c("Durham", "E06000047"), c("Isles of Scilly", "E06000053"),
                 c("Herefordshire, County of", "E06000019"), c("Sheffield", "E08000039"), c("E08000019", "E08000039"))) {
    expect_equal(.ppd_districts(x[1]), all_of(x[2]), info = x[1])
  }
  # Every other council has the same name in both.
  differ <- .area_key(name) != .area_key(now$district) & !is.na(name)
  expect_setequal(now$district[differ], c("WREKIN", "RHONDDA CYNON TAFF"))
  # From the lists of what replaced what in 1996 to 2023.
  has <- function(la, old) all(old %in% .ppd_districts(la))
  expect_true(has("Cumberland", c("ALLERDALE", "CARLISLE", "COPELAND")))
  expect_true(has("Brighton and Hove", c("BRIGHTON", "HOVE")))
})

test_that("arguments are checked before anything is downloaded", {
  asked <- serve()
  for (x in list(1994, 2024.5, "2024", 2020:2021, NA, NULL)) expect_error(ukh_ppd(x), "`year` must be")
  expect_error(ukh_ppd(2024, la = "Westminister"), "City of Westminster")
  expect_error(ukh_ppd(2024, la = "Kent"), "county")
  expect_error(ukh_ppd(2024, la = 1), "`la` must be")
  expect_error(ukh_ppd(2024, property_type = "bungalow"), "`property_type` must be one of")
  expect_error(ukh_ppd(2024, category = "C"), "`category` must be one of")
  expect_length(asked(), 0)
})

test_that("a year not published yet is explained, and a file with new columns is refused", {
  serve()
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  expect_error(quietly(ukh_ppd(this_year)), "may not be published yet")
  file <- readLines(fixture("pp-2024.csv"))
  serve(function(req) reply(paste(sub("^(\"[^\"]*\",\"[^\"]*\",)", "\\1\"new\",", file), collapse = "\n")))
  expect_error(quietly(ukh_ppd(2024)), "Could not read the Price Paid file")
})

test_that("this year and the last come with a message that sales are missing", {
  serve(function(req) reply_file("pp-2024.csv"))
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  expect_message(ukh_ppd(this_year), "are not in the data yet")
  expect_message(ukh_ppd(this_year - 1), "are not in the data yet")
  said <- character(0)
  withCallingHandlers(ukh_ppd(2021), message = function(m) said <<- c(said, conditionMessage(m)))
  expect_false(any(grepl("not in the data yet", said)))
})

# Two sales as Land Registry's service returns them, the first of them twice.
sale <- function(...) {
  x <- list(
    transaction_id = "47844C80-9E76-8986-E050-A8C063056488", price = "55000", date = "2017-01-12",
    postcode = "E1 6AN", property_type = "http://landregistry.data.gov.uk/def/common/otherPropertyType",
    new_build = "false", tenure = "http://landregistry.data.gov.uk/def/common/leasehold",
    paon = "12", street = "PUMA COURT", town = "LONDON", district = "CITY OF LONDON", county = "GREATER LONDON",
    category = "http://landregistry.data.gov.uk/def/ppi/additionalPricePaidTransaction",
    record_status = "http://landregistry.data.gov.uk/def/ppi/add"
  )
  lapply(utils::modifyList(x, list(...)), function(v) list(value = v))
}
older <- sale(transaction_id = "00000000-9E76-8986-E050-A8C063056488", date = "1999-05-01", new_build = "true",
              property_type = "http://landregistry.data.gov.uk/def/common/semi-detached",
              category = "http://landregistry.data.gov.uk/def/ppi/standardPricePaidTransaction")
answer <- function(...) reply_json(list(head = list(vars = .ppd_columns), results = list(bindings = list(...))))

test_that("the sales at a postcode have the columns and codes of the yearly file", {
  asked <- NULL
  serve(function(req) {
    asked <<- utils::URLdecode(as.character(req$body$data$query))
    answer(sale(), sale(paon = "14"), older)
  })
  d <- ukh_ppd_address("e16an")
  expect_match(asked, "lrc:postcode \"E1 6AN\"", fixed = TRUE)
  expect_equal(d$date, as.Date(c("1999-05-01", "2017-01-12")))
  expect_equal(d$transaction_id[2], "{47844C80-9E76-8986-E050-A8C063056488}")
  expect_equal(unlist(d[1, c("property_type", "new_build", "tenure", "category", "record_status")], use.names = FALSE),
               c("S", "Y", "L", "A", "A"))
  expect_equal(unlist(d[2, c("property_type", "new_build", "tenure", "category", "paon", "saon")], use.names = FALSE),
               c("O", "N", "L", "B", "12", NA))
  serve(function(req) answer())
  none <- ukh_ppd_address("SW1A 1AA")
  expect_equal(none, d[0, ])
  serve()
  expect_equal(vapply(none, typeof, ""), vapply(quietly(ukh_ppd(2024)), typeof, ""))
  for (x in list("SW1A", "", 1, c("E1 6AN", "E1 7AA"), "E1 6AN\" }")) expect_error(ukh_ppd_address(x), "`postcode` must be")
  serve(function(req) reply_json(list(head = list(vars = "x"))))
  expect_error(ukh_ppd_address("E1 6AN"), "not a table of sales")
})
