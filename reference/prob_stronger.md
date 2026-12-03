# Posterior probability that one item is stronger than another

Computes \\\Pr(\lambda_i \> \lambda_j \mid y)\\ for every pair of items,
as the proportion of saved draws in which item \\i\\'s strength exceeds
item \\j\\'s. The comparison is unaffected by how strengths are
normalised. In a block model, two items in the same block have exactly
equal strength; that probability, \\\Pr(z_i = z_j \mid y)\\, is returned
in the `prob_equal` attribute, so that \\\Pr(\lambda_i \> \lambda_j) +
\Pr(\lambda_j \> \lambda_i) + \Pr(\lambda_i = \lambda_j) = 1\\.

## Usage

``` r
prob_stronger(fit)
```

## Arguments

- fit:

  A simple BT/PL or item-block `btsbm_fit`.

## Value

A square matrix with rows and columns named by item; entry `[i, j]` is
\\\Pr(\lambda_i \> \lambda_j \mid y)\\. Items are ordered by decreasing
posterior mean strength.

## Examples

``` r
# \donttest{
data <- tennis_tiered_toy(seed = 1)
fit <- fit_model(data, bt_model(shape_lambda = 2),
                 mcmc_control(iter = 400, burnin = 200, seed = 1))
round(prob_stronger(fit)[1:4, 1:4], 2)
#>           Dan Moss Alex Vale Cara Reed Jack Ford
#> Dan Moss        NA      0.55      0.64      0.72
#> Alex Vale     0.45        NA      0.52      0.60
#> Cara Reed     0.36      0.48        NA      0.55
#> Jack Ford     0.28      0.41      0.45        NA
# }
```
