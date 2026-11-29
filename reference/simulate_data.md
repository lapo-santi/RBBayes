# Simulate Bradley–Terry paired comparisons

Generate synthetic paired comparisons from a standard Bradley–Terry
model (`model = "bt"`) or a model with shared block strengths
(`model = "bt-sbm"`). The schedule fixes the number of matches per pair.
Given item strengths, pair counts are independent binomial draws, with
probability lambda_i / (lambda_i + lambda_j) that item i wins.

## Usage

``` r
simulate_data(
  model = c("bt", "bt-sbm"),
  latent_strength = NULL,
  n_blocks = NULL,
  players_per_block = 5L,
  matches_per_pair = 20L,
  item_labels = NULL,
  seed = NULL,
  format = c("data", "edgelist", "matrix", "matches")
)
```

## Arguments

- model:

  Either `"bt"` (default) or `"bt-sbm"`.

- latent_strength:

  Positive generating strengths. Defaults to 20 distinct log-spaced item
  strengths from 12 to 1 for BT, or `c(12, 6, 2, 1)` for BT–SBM.

- n_blocks:

  Number of generating blocks, for BT–SBM only. If NULL, inferred from
  the length of `latent_strength`.

- players_per_block:

  Positive integer block sizes for BT–SBM: a scalar repeats one size, or
  a vector specifies each size separately.

- matches_per_pair:

  A positive integer for a common match count, or a square, symmetric
  matrix of non-negative integer counts, one row and column per item.
  Use zeros on the diagonal and for unplayed pairs. An unnamed matrix
  follows the item order before shuffling. A named matrix must label
  both axes with the item names and is aligned by those names.

- item_labels:

  Optional unique item names. BT uses names on `latent_strength` when
  available, otherwise `"Item 1"`, etc. BT–SBM retains the fictional
  tennis names used by
  [`tennis_tiered_toy()`](https://lapo-santi.github.io/RBBayes/reference/tennis_tiered_toy.md).

- seed:

  Integer random seed, or NULL to use the current random state.

- format:

  Output representation: validated `"data"` (default), an aggregated
  `"edgelist"`, a win-count `"matrix"`, or `"matches"` with one
  winner/loser outcome per row. Pass the same format to
  [`as_bt_data()`](https://lapo-santi.github.io/RBBayes/reference/as_bt_data.md)
  to convert any of the three raw representations.

## Value

Synthetic data in the requested representation. The `"truth"` attribute
records generating item strengths, and block memberships for BT–SBM.
Edge lists include both directions and zero counts. Match rows are
grouped by winner and loser. To retain the simulated item order when
converting match rows, pass `attr(matches, "truth")$item` as
`item_labels`.

## Details

For BT, `latent_strength` supplies one fixed positive strength per item,
aligned with `item_labels` before the output order is shuffled. For
BT–SBM, it supplies one strength per generating block; memberships are
randomly assigned to item names subject to the requested block sizes.
These supplied strengths are not drawn from the Gamma prior used later
for model fitting.

## Examples

``` r
edges <- simulate_data("bt", latent_strength = c(A = 8, B = 3, C = 1),
                       matches_per_pair = 10, seed = 1, format = "edgelist")
as_bt_data(edges, format = "edgelist")
#> <btsbm_pairwise_data> 3 items and 30 wins
lambda <- c(A = 484, B = 396, C = 99, D = 1)
schedule <- matrix(0L, 4, 4, dimnames = list(names(lambda), names(lambda)))
schedule[cbind(1:3, 2:4)] <- 100L  # Only A–B, B–C and C–D play.
schedule <- schedule + t(schedule)
simulate_data("bt", latent_strength = lambda, matches_per_pair = schedule, seed = 1)
#> <btsbm_pairwise_data> 4 items and 300 wins
simulate_data("bt-sbm", latent_strength = c(8, 3, 1),
              players_per_block = c(2, 3, 4), seed = 1)
#> <btsbm_pairwise_data> 9 items and 720 wins
```
