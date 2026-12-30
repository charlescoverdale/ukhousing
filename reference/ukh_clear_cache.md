# Delete the saved files

Deletes the files that ukhousing has downloaded and saved. The next call
to a function downloads its data again.

## Usage

``` r
ukh_clear_cache()
```

## Value

Nothing. A message says how many files were deleted.

## Details

Files are saved in `tools::R_user_dir("ukhousing", "cache")`, or in the
folder given by `options(ukhousing.cache_dir = )`. In a folder of your
own, only files with the names that ukhousing gives them are deleted.

## Examples

``` r
op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
ukh_clear_cache()
#> Deleted 0 saved files from /tmp/RtmpKCu5t7/ukhousing.
options(op)
```
