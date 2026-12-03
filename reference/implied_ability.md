# Compute implied item abilities from a fit

`implied_ability()` is retained as a compatibility alias for
[`posterior_strength()`](https://lapo-santi.github.io/RBBayes/reference/posterior_strength.md).
New code should use
[`posterior_strength()`](https://lapo-santi.github.io/RBBayes/reference/posterior_strength.md).

## Usage

``` r
implied_ability(fit, summary = c("draws", "mean"))
```

## Arguments

- fit:

  A simple BT/PL or item-SBM fit.

- summary:

  Either `"draws"` or `"mean"`.

## Value

A draws matrix or named posterior mean vector.

## Examples

``` r
data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
# A short run illustrates the interface; use longer runs for inference.
fit <- fit_model(data, bt_sbm_model(),
                 mcmc_control(iter = 60, burnin = 30, seed = 1))
implied_ability(fit)
#>            [,1]      [,2]
#>  [1,] 0.6353805 1.3646195
#>  [2,] 1.0000000 1.0000000
#>  [3,] 1.0000000 1.0000000
#>  [4,] 0.7890736 1.2109264
#>  [5,] 1.0000000 1.0000000
#>  [6,] 1.0000000 1.0000000
#>  [7,] 1.0000000 1.0000000
#>  [8,] 1.0000000 1.0000000
#>  [9,] 1.0000000 1.0000000
#> [10,] 1.2539196 0.7460804
#> [11,] 1.0000000 1.0000000
#> [12,] 1.5937663 0.4062337
#> [13,] 1.0000000 1.0000000
#> [14,] 1.0000000 1.0000000
#> [15,] 1.0000000 1.0000000
#> [16,] 1.0000000 1.0000000
#> [17,] 1.0000000 1.0000000
#> [18,] 1.0000000 1.0000000
#> [19,] 1.0000000 1.0000000
#> [20,] 1.0000000 1.0000000
#> [21,] 0.6378624 1.3621376
#> [22,] 1.0000000 1.0000000
#> [23,] 1.0000000 1.0000000
#> [24,] 1.2870273 0.7129727
#> [25,] 1.0000000 1.0000000
#> [26,] 1.0000000 1.0000000
#> [27,] 1.0000000 1.0000000
#> [28,] 1.0000000 1.0000000
#> [29,] 1.0000000 1.0000000
#> [30,] 1.0000000 1.0000000
```
