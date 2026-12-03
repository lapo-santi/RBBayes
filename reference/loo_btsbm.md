# Run Pareto-smoothed importance-sampling LOO for a fit

Run Pareto-smoothed importance-sampling LOO for a fit

## Usage

``` r
loo_btsbm(fit, ...)
```

## Arguments

- fit:

  A `btsbm_fit` object.

- ...:

  Passed to [`loo::loo()`](https://mc-stan.org/loo/reference/loo.html).

## Value

A `loo` object.

## Examples

``` r
data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
# A short run illustrates the interface; use longer runs for inference.
fit <- fit_model(data, bt_sbm_model(),
                 mcmc_control(iter = 60, burnin = 30, seed = 1))
if (requireNamespace("loo", quietly = TRUE)) loo_btsbm(fit)
#> 
#> Computed from 30 by 1 log-likelihood matrix.
#> 
#>          Estimate SE
#> elpd_loo     -1.2 NA
#> p_loo         0.0 NA
#> looic         2.5 NA
#> ------
#> MCSE of elpd_loo is 0.0.
#> MCSE and ESS estimates assume independent draws (r_eff=1).
#> 
#> All Pareto k estimates are good (k < 0.32).
#> See help('pareto-k-diagnostic') for details.
```
