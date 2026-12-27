# Inspect the local ukhousing cache

Where the saved files are, how many there are and how much space they
take. Price Paid files are much the largest.

## Usage

``` r
ukh_cache_info()
```

## Value

A list with elements `dir`, `n_files`, `size_bytes`, `size_human`, and
`files` (a data frame).

## See also

Other configuration:
[`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md)

## Examples

``` r
# \donttest{
op <- options(ukhousing.cache_dir = file.path(tempdir(), "ukhousing"))
try({
  ukh_cache_info()
})
#> $dir
#> [1] "/tmp/RtmpMhJgpz/ukhousing"
#> 
#> $n_files
#> [1] 0
#> 
#> $size_bytes
#> [1] 0
#> 
#> $size_human
#> [1] "0 B"
#> 
#> $files
#> [1] name       size_bytes modified  
#> <0 rows> (or 0-length row.names)
#> 
options(op)
# }
```
