# The files in the cache folder that this package wrote. The default folder
# is the package's own. A folder set with options(ukhousing.cache_dir = )
# may also hold the user's work, so there only files with the names this
# package gives them count. Names that a user might also choose are checked
# against the first line of the file.
.ukh_cache_files <- function(dir) {
  files <- list.files(dir, full.names = TRUE)
  own <- tools::R_user_dir("ukhousing", "cache")
  if (normalizePath(dir, mustWork = FALSE) == normalizePath(own, mustWork = FALSE)) {
    return(files)
  }
  pattern <- paste0(
    "^(hpi_.+\\.csv|pp-(complete|",
    "[0-9]{4}(-part[0-9]+)?)\\.(csv|rds)|pipr\\.xlsx|",
    "planning_organisations\\.json|(homelessness_(england|",
    "index|[0-9]{6})|rtb_(replacements|sales)|",
    "social_(affordable_supply|sales|programme(_mi)?)|",
    "dwelling_stock|waiting_list)\\.rds|ukh_dl_[0-9a-f]+)$"
  )
  files <- files[grepl(pattern, basename(files)) & !dir.exists(files)]
  check <- grepl("^hpi_", basename(files))
  ours <- vapply(files[check], function(f) {
    head <- tryCatch(readLines(f, n = 1L, warn = FALSE), error = function(e) "")
    length(head) == 1L && grepl('^.*"?URI"?,', head)
  }, logical(1L))
  c(files[!check], files[check][ours])
}

# How many other files and folders are in the cache folder.
.ukh_cache_others <- function(dir) {
  length(setdiff(list.files(dir), basename(.ukh_cache_files(dir))))
}

#' Clear the ukhousing cache
#'
#' Deletes all locally cached UK housing data files. The next call to
#' any data function will re-download fresh data.
#'
#' In a folder set with `options(ukhousing.cache_dir = )`, only files that
#' ukhousing downloaded are deleted. Anything else there is left alone.
#'
#' @return Invisibly returns `NULL`.
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
#' try({
#'   ukh_clear_cache()
#' })
#' options(op)
#' }
ukh_clear_cache <- function() {
  d <- ukh_cache_dir()
  files <- .ukh_cache_files(d)
  others <- .ukh_cache_others(d)
  n <- length(files)
  if (n > 0L) {
    unlink(files, recursive = TRUE)
  }
  cli_inform("Removed {n} cached file{?s} from {.path {d}}.")
  if (others > 0L) {
    cli_inform("Left {others} other file{?s} or folder{?s} there alone.")
  }
  invisible(NULL)
}

#' Inspect the local ukhousing cache
#'
#' Returns information about the local cache: where it lives, how many
#' files it contains, and how much disk space they take. Useful when
#' debugging stale results or deciding whether to call [ukh_clear_cache()].
#'
#' @return A list with elements `dir`, `n_files`, `size_bytes`,
#'   `size_human`, and `files` (a data frame).
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
#' try({
#'   ukh_cache_info()
#' })
#' options(op)
#' }
ukh_cache_info <- function() {
  d <- ukh_cache_dir()
  empty_files <- data.frame(
    name = character(0L),
    size_bytes = numeric(0L),
    modified = as.POSIXct(character(0L)),
    stringsAsFactors = FALSE
  )
  paths <- .ukh_cache_files(d)
  if (length(paths) == 0L) {
    return(list(dir = d, n_files = 0L, size_bytes = 0,
                size_human = "0 B", files = empty_files))
  }
  info <- file.info(paths)
  files <- data.frame(
    name = basename(paths),
    size_bytes = info$size,
    modified = info$mtime,
    stringsAsFactors = FALSE
  )
  files <- files[order(-files$size_bytes), , drop = FALSE]
  rownames(files) <- NULL
  total <- sum(files$size_bytes)
  list(dir = d, n_files = nrow(files), size_bytes = total,
       size_human = format_bytes(total), files = files)
}
