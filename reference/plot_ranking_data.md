# Plot how often items appear at each ranking position

This descriptive heatmap is useful before fitting a PL model. It shows
which items commonly appear near the top of observed rankings. It is not
adjusted for uncertainty or latent grouping.

## Usage

``` r
# S3 method for class 'btsbm_ranking_data'
plot(x, ..., format = "positions")

plot_ranking_positions(rankings)
```

## Arguments

- x, rankings:

  A `btsbm_ranking_data` object created by
  [`as_rankings()`](https://lapo-santi.github.io/RBBayes/reference/as_rankings.md).

- ...:

  Reserved for method extensions.

- format:

  `"positions"` plots item counts by reported rank position.

## Value

A ggplot object.

## Examples

``` r
plot(sushi_toy(n_rankings = 10), format = "positions")
```
