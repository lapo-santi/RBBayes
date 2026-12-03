# RBBayes

[![R-CMD-check](https://github.com/lapo-santi/RBBayes/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/lapo-santi/RBBayes/actions/workflows/R-CMD-check.yaml)

RBBayes fits Bayesian Bradley–Terry models for paired comparisons and
Plackett–Luce models for complete and top-`m` rankings. It supports latent item
blocks, mixtures of rankings, and joint clustering of rankings and items.

## Installation

Once RBBayes is released on CRAN, use the prebuilt package on macOS or Windows.
Compatible binaries include the compiled C++ code, so you can skip the build tools.

```r
install.packages("RBBayes", type = "binary")
```

On Linux, CRAN typically supplies the source package. With the system build
tools installed, use `install.packages("RBBayes")`.

### Developer installation

Before the CRAN release, or to test unreleased changes, use the GitHub source
build. Follow the [developer setup guide](https://lapo-santi.github.io/RBBayes/tutorial.html#developer-build-from-source)
for the compiler tools.

```r
install.packages("remotes")
remotes::install_github("lapo-santi/RBBayes", upgrade = "never")
```

To edit the C++ code, clone the repository, edit the files in `src/`, then run
`remotes::install_local(".", upgrade = "never")` from the repository root in R.

## Minimal example

```r
library(RBBayes)

wins <- ATP_2000_2025$`2017`$Y_ij
pairwise <- as_bt_data(wins)

fit <- fit_model(
  pairwise,
  bt_sbm_model(
    shape_lambda = 4, rate_lambda = exp(digamma(4)),
    item_clustering = gnedin_prior(gnedin_hyper = 0.8)
  ),
  mcmc_control(iter = 500, burnin = 250, seed = 1)
)

posterior_K_table(fit)
plot_ordered_adjacency(fit)
plot_assignment_probabilities(fit)
```

## Plackett--Luce ranking example

```r
library(RBBayes)

# Synthetic teaching data with Sushi Preference Dataset-style item labels.
# It contains no rows from the original, non-redistributable benchmark.
rankings <- sushi_toy(n_rankings = 40, rank_length = 5)

fit_pl <- fit_model(
  rankings,
  pl_sbm_model(
    shape_lambda = 1, rate_lambda = 1,
    item_clustering = gnedin_prior(gnedin_hyper = 0.5)
  ),
  mcmc_control(iter = 600, burnin = 300, seed = 1)
)

posterior_strength(fit_pl, summary = "mean")
posterior_similarity(fit_pl, target = "item")
```

## Read a fitted model with plots

The same plotting vocabulary works across the modern BT and PL interfaces.
It separates three practical questions: which items are strong, which items
behave alike, and whether the sampler has settled down.

```r
# For ranking data, first inspect which items tend to occur near the top.
plot(rankings, format = "positions")

# Summarise item strength with an uncertainty interval.
plot_strength_summary(fit_pl)

# Reveal item groups suggested by the posterior (PL--SBM and BT--SBM).
plot_posterior_similarity(fit_pl, target = "item")

# Inspect saved Markov-chain quantities before drawing conclusions.
plot_mcmc_traces(fit_pl)
```

For an introduction that explains each picture in context, start with
`vignette("getting-started", package = "RBBayes")` for paired comparisons or
`vignette("pl-ranking-models", package = "RBBayes")` for rankings.

`item_clustering` can also use `dirichlet_process_prior()`,
`pitman_yor_prior()`, or `finite_partition(max_clusters = ...)`. See
`?clustering_prior` for the common parameterisation.

See `vignette("pl-ranking-models", package = "RBBayes")` for the ranking-data
format, model scope, references, and the original Sushi benchmark's licence.
See `vignette("toy-data-gallery", package = "RBBayes")` for reproducible tennis,
Eurovision-inspired, Sushi-inspired, and joint-clustering examples.
See [IMPLEMENTATION_STATUS.md](https://github.com/lapo-santi/RBBayes/blob/main/IMPLEMENTATION_STATUS.md) for the current model
matrix and the remaining PLuce-porting work.

## Documentation

Start with the [Tutorial page](https://lapo-santi.github.io/RBBayes/tutorial.html)
for the course files, worked examples and step-by-step R/RStudio setup.
It includes build tools, package installation and working-directory instructions.

- The hands-on tutorial is installed inside the package's `tutorial/` folder.
  Installation does not open it or copy it into your project, and this file
  is separate from the registered package vignettes. Read the finished HTML:

  ```r
  browseURL(system.file("tutorial", "RBBayes-tutorial.html",
                        package = "RBBayes", mustWork = TRUE))
  ```

  To work through the code in RStudio, copy the source into the folder shown
  by `getwd()` and open it. An existing student copy is preserved:

  ```r
  source_file <- system.file("tutorial", "RBBayes-tutorial.Rmd",
                             package = "RBBayes", mustWork = TRUE)
  if (!file.exists("RBBayes-tutorial.Rmd")) {
    stopifnot(file.copy(source_file, "RBBayes-tutorial.Rmd"))
  }
  file.edit("RBBayes-tutorial.Rmd")
  ```

- Package website: https://lapo-santi.github.io/RBBayes
- Function reference: https://lapo-santi.github.io/RBBayes/reference/index.html
- Getting started vignette: https://lapo-santi.github.io/RBBayes/articles/getting-started.html

## coda and bayesplot integration

```r
fit <- fit_model(tennis_tiered_toy(), bt_model(),
                 mcmc_control(iter = 1000, burnin = 500, seed = 1))
chain <- coda::as.mcmc(fit)
coda::effectiveSize(chain)
bayesplot::mcmc_intervals(fit, regex_pars = "rel_strength")

fit2 <- fit_model(fit$data, fit$model,
                  mcmc_control(iter = 1000, burnin = 500, seed = 2))
chains <- as_mcmc_chains(list(fit, fit2))
coda::gelman.diag(chains, autoburnin = FALSE, multivariate = FALSE)
bayesplot::mcmc_trace(as_draws_array(list(fit, fit2)),
                     pars = colnames(as.matrix(fit))[1:2])
```

By default, `rel_strength[<item>]` is that item's strength divided by the
arithmetic mean across items in each draw, except for BT–SBM: there, divide
by the mean across occupied blocks before assigning strengths to players.
Each block contributes once, regardless of size; the player mean can differ
from one. Normalisation precedes posterior averaging. BT–SBM fits also retain
normalised block vectors in `draws$block_strength`, alongside the raw
Gamma-scale vectors in `draws$latent_strength`.
`posterior_strength(fit, scale = "share")` retains the sum-to-one convention.
Use `as.matrix(fit, normalise = FALSE)` for strengths on the stored scale (`lambda[<item>]`). Occupied-group counts are included when
available. Mixtures and joint latent block models currently export group-count
traces only. Variable-length block strengths and arbitrary allocation labels
are excluded. Arrays retain separate iteration, chain and parameter dimensions.
`coda` and `bayesplot` are optional dependencies.

## Edge-list input and configurable teaching data

```r
edges <- simulate_data(
  model = "bt-sbm",
  n_blocks = 3, latent_strength = c(25, 5, 1),
  players_per_block = c(3, 4, 5), format = "edgelist", seed = 101
)
pairwise <- as_bt_data(edges, format = "edgelist")
pairwise$wins[1:4, 1:4]

# Standard BT: supply one strength per item, without defining blocks.
individual <- simulate_data("bt", latent_strength = c(A = 8, B = 3, C = 1), seed = 1)
summarise(individual)
plot(individual, format = "winrate")
plot(individual, format = "adjacency", reorder = TRUE)

# For one outcome per row, use format = "matches".
# Custom column names and a full, ordered item universe can be supplied:
# as_bt_data(matches, format = "matches", winner = "winner_id", loser = "loser_id",
#            item_labels = all_player_ids)

dirichlet_process_K_var(n = 20, concentration = 1)
```

The fitter takes the validated object returned by `as_bt_data()`. Matrix input
remains supported. `format = "edgelist"` reads the standard `count` column;
use `count` only to select a different column name. Repeated directed edges
are added, and self-comparisons are rejected. `format = "matches"` records one
win per row. Existing calls using `count = "count"` remain valid.

## Acknowledgements

We acknowledge the `speedyBBT` package by Rowland Seymour, Christine Stawitz
and Heather Turner as an inspiration for RBBayes. This acknowledgement concerns
inspiration rather than code adapted from `speedyBBT`.
See [speedyBBT](https://github.com/rowlandseymour/speedyBBT).
