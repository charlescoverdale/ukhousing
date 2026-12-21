# Inspect the local ukhousing cache

Returns information about the local cache: where it lives, how many
files it contains, and how much disk space they take. Useful when
debugging stale results or deciding whether to call
[`ukh_clear_cache()`](https://charlescoverdale.github.io/ukhousing/reference/ukh_clear_cache.md).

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
op <- options(ukhousing.cache_dir = tempdir())
try({
  ukh_cache_info()
})
#> $dir
#> [1] "/tmp/RtmpE03GSF"
#> 
#> $n_files
#> [1] 4
#> 
#> $size_bytes
#> [1] 529565
#> 
#> $size_human
#> [1] "517.2 KB"
#> 
#> $files
#>                                     name size_bytes            modified
#> 1           social_affordable_supply.rds     518819 2026-12-21 18:20:54
#> 2 bslib-212b6d9daf40e18d5f9f1b3279be9899       4096 2026-12-21 18:20:49
#> 3                                downlit       4096 2026-12-21 18:20:51
#> 4                   social_programme.rds       2554 2026-12-21 18:20:52
#> 
options(op)
# }
```
