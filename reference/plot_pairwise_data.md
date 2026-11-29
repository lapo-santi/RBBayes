# Plot observed paired comparisons

The adjacency heatmap shows observed win counts, with winners on the
rows and losers on the columns. The win-rate plot orders items by their
observed overall win rate and draws a reference line at 0.5.

## Usage

``` r
# S3 method for class 'btsbm_pairwise_data'
plot(x, ..., format = c("adjacency", "winrate"), reorder = FALSE)

# S3 method for class 'btsbm_fit'
plot(x, ..., format = NULL, z_hat = NULL)

plot_pairwise_outcomes(pairwise, reorder = FALSE, ...)

# Default S3 method
plot_pairwise_outcomes(pairwise, reorder = FALSE, ...)

# S3 method for class 'btsbm_fit'
plot_pairwise_outcomes(pairwise, reorder = FALSE, ...)

# S3 method for class 'btsbm_pairwise_data'
plot_pairwise_outcomes(pairwise, reorder = FALSE, ...)
```

## Arguments

- x:

  Validated pairwise data from
  [`as_bt_data()`](https://lapo-santi.github.io/RBBayes/reference/as_bt_data.md),
  or a `btsbm_fit` whose observed data determine the available formats.

- ...:

  Additional arguments for
  [`plot_ordered_adjacency()`](https://lapo-santi.github.io/RBBayes/reference/plot_ordered_adjacency.md)
  when `z_hat` is supplied.

- format:

  `"adjacency"` (default for pairwise data) or `"winrate"`. Fits with
  ranking data also support `"positions"`.

- reorder:

  Logical. For adjacency plots, TRUE orders both axes by decreasing
  observed overall win rate (total wins divided by total comparisons).
  Ties retain input order; items with no comparisons are placed last.
  FALSE (the default) preserves the input item order.

- z_hat:

  Optional item partition for a block-ordered adjacency plot of a fitted
  BT–SBM. See
  [`plot_ordered_adjacency()`](https://lapo-santi.github.io/RBBayes/reference/plot_ordered_adjacency.md).

- pairwise:

  Validated pairwise data or a BT fit, for the compatibility function
  `plot_pairwise_outcomes()`.

## Value

A ggplot object.

## Examples

``` r
plot(tennis_toy(), format = "adjacency", reorder = TRUE)

plot(tennis_toy(), format = "winrate")
```
