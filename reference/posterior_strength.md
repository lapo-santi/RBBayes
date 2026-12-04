# Summarise posterior item strengths

Normalisation is applied separately to each retained draw before any
posterior averaging. With the default reporting scale, a value of 2
means twice the arithmetic mean item strength in that draw for a
standard BT/PL model. For BT–SBM the reference is instead the arithmetic
mean of the occupied block strengths: normalise the block vector first,
then map it to players. Every occupied block contributes once,
irrespective of its size; unused label slots are excluded. The average
over players need not be one. Write \\\theta_i\\ for the resulting
relative item strength. The BT win probability against a hypothetical
item whose strength is the chosen reference mean is
\\\theta_i/(1+\theta_i)\\; thus \\\theta_i\\ is the odds against that
reference item in a draw. This is not an average win probability over
the observed opponents.

## Usage

``` r
posterior_strength(
  fit,
  summary = c("draws", "mean"),
  scale = c("relative", "share", "raw", "geometric")
)
```

## Arguments

- fit:

  A simple BT/PL or item-SBM fit.

- summary:

  Either `"draws"` or `"mean"`.

- scale:

  `"relative"` (default, arithmetic mean one), `"share"` (item shares
  summing to one), `"raw"` (stored strengths), or `"geometric"`
  (geometric mean one). For BT–SBM, `"relative"` and `"geometric"`
  centre over occupied blocks before mapping to players.

## Value

A draws matrix or named posterior mean vector.

## Examples

``` r
data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
# A short run illustrates the interface; use longer runs for inference.
fit <- fit_model(data, bt_sbm_model(),
                 mcmc_control(iter = 60, burnin = 30, seed = 1))
posterior_strength(fit)
#>            [,1]      [,2]
#>  [1,] 0.5857050 1.4142950
#>  [2,] 1.0000000 1.0000000
#>  [3,] 1.0000000 1.0000000
#>  [4,] 1.2706244 0.7293756
#>  [5,] 1.0000000 1.0000000
#>  [6,] 1.0000000 1.0000000
#>  [7,] 1.0000000 1.0000000
#>  [8,] 0.3010621 1.6989379
#>  [9,] 1.0000000 1.0000000
#> [10,] 1.0000000 1.0000000
#> [11,] 1.0000000 1.0000000
#> [12,] 1.0000000 1.0000000
#> [13,] 0.9607880 1.0392120
#> [14,] 1.0000000 1.0000000
#> [15,] 1.0000000 1.0000000
#> [16,] 1.0000000 1.0000000
#> [17,] 0.4744375 1.5255625
#> [18,] 1.0000000 1.0000000
#> [19,] 1.0000000 1.0000000
#> [20,] 1.0000000 1.0000000
#> [21,] 1.0000000 1.0000000
#> [22,] 1.0000000 1.0000000
#> [23,] 1.0000000 1.0000000
#> [24,] 1.0000000 1.0000000
#> [25,] 1.0000000 1.0000000
#> [26,] 1.1645769 0.8354231
#> [27,] 1.0000000 1.0000000
#> [28,] 1.0000000 1.0000000
#> [29,] 1.0000000 1.0000000
#> [30,] 1.1558808 0.8441192
```
