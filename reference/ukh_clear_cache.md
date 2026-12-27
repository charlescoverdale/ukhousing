# Clear the ukhousing cache

Deletes the files that ukhousing has saved. The next call to a function
downloads its data again.

## Usage

``` r
ukh_clear_cache()
```

## Value

Invisibly returns `NULL`.

## Details

In a folder set with `options(ukhousing.cache_dir = )`, only files that
ukhousing downloaded are deleted. Anything else there is left alone.

## See also

Other configuration:
[`ukh_cache_info()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_cache_info.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
try({
  ukh_clear_cache()
})
#> Removed 0 cached files from /tmp/Rtmp06HtCY/ukhousing.
options(op)
# }
```
