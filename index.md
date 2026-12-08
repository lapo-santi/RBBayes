## Overview

**RBBayes** fits Bayesian Bradley–Terry (BT) models for paired
comparisons and Plackett–Luce (PL) models for complete and top-`m`
rankings. It supports latent item blocks, mixtures of rankings, and
joint clustering of rankings and items.

The package provides:

1.  Validated pairwise and ranking data objects

2.  Explicit BT, PL, prior, and MCMC-control constructors

3.  A common
    [`fit_model()`](https://lapo-santi.github.io/RBBayes/reference/fit_model.md)
    entry point and `btsbm_fit` result

4.  Fit-level uncertainty summaries, diagnostics, and visualizations

Applications include, among the others, **sports analytics**,
**psychometrics**, and **ranking problems** with hidden group structure.

------------------------------------------------------------------------

### Quick Links

Download the Quarto source or compiled slides from the
[Tutorial](https://lapo-santi.github.io/RBBayes/tutorial.md).

For a complete overview of all functions, see the 👉 [Function
Reference](https://lapo-santi.github.io/RBBayes/reference/index.html)
For a step-by-step example using tennis data, visit the 👉 [Getting
Started
Vignette](https://lapo-santi.github.io/RBBayes/articles/getting-started.html)

------------------------------------------------------------------------

## When to Use RBBayes

Use the BT models when outcomes can be summarized as pairwise
preferences (`i` beats `j`). Below are a few illustrative examples:

| Domain                   | Example                              |
|:-------------------------|:-------------------------------------|
| ⚽ Sports & games        | Player `i` beats player `j`          |
| 🔍 Information retrieval | Document `i` preferred to `j`        |
| 🧠 Psychometrics         | Stimulus `i` chosen over `j`         |
| 🧪 A/B testing           | Variant `i` performs better than `j` |

The data can contain one binary result per comparison or aggregated
non-negative win counts. This page uses sports terminology for the
pairwise workflow; the ranking vignette presents the corresponding PL
workflow using the same data–model–fit architecture.

## Required Inputs

To fit the model, first create one validated pairwise-data object:

### `wins`: pairwise interaction matrix

*It is as a directed weighted/binary adjacency matrix.*

- Square matrix (`n × n`), where `wins[i, j]` = number of times player
  *i* beats *j*
- Diagonal must be 0 (`wins[i, i] = 0`)
- For each unordered pair `{i,j}`: ( n\_{ij} = w\_{ij} + w\_{ji} )

------------------------------------------------------------------------

### Examples

**(A) Aggregated counts**

``` r

# items: A, B, C, D
# w[i, j] = number of times i beat j
wins <- matrix(
c( 0, 3, 0, 2,
1, 0, 4, 0,
2, 0, 0, 1,
0, 1, 3, 0 ),
nrow = 4, byrow = TRUE,
dimnames = list(c("A","B","C","D"), c("A","B","C","D"))
)
```

**(B) Binary outcomes**

``` r

# one comparison per pair observed (0/1 wins)
# w[i, j] is binary
binary_wins <- matrix(
c( 0, 1, 0, 1,
0, 0, 1, 0,
1, 0, 0, 0,
0, 1, 1, 0 ),
nrow = 4, byrow = TRUE,
dimnames = list(c("A","B","C","D"), c("A","B","C","D"))
)
```

⚠️ The matrix must **not** be symmetric!

------------------------------------------------------------------------

## Installation

Once RBBayes is released on CRAN, install the prebuilt package on macOS
or Windows. Compatible binaries include the compiled C++ code.

``` r

install.packages("RBBayes", type = "binary")
```

On Linux, use `install.packages("RBBayes")` with the system build tools
installed.

### Developer installation

The GitHub installation compiles the C++ code. Install the build tools
for your operating system before running the R commands below.

- **macOS.** Run `xcode-select --install` in Terminal.
- **Windows.** Install [Rtools for your R
  version](https://cran.r-project.org/bin/windows/Rtools/), then restart
  RStudio.
- **Linux.** Install the C/C++ build tools and R development headers. On
  Debian and Ubuntu, install `build-essential` and `r-base-dev`.

``` r

install.packages("remotes")
remotes::install_github("lapo-santi/RBBayes", upgrade = "never")
```

To edit the C++ code, clone the repository, edit `src/`, then run
`remotes::install_local(".", upgrade = "never")` from the repository
root.

------------------------------------------------------------------------

## Minimal Example

Let’s fit the BT–SBM with a Gnedin prior on 2017 ATP season data:

``` r

# prepare the 2017 season
wins <- ATP_2000_2025$`2017`$Y_ij
pairwise <- as_bt_data(wins)

# specify and fit the model
fit <- fit_model(
  pairwise,
  bt_sbm_model(
    latent_strength = latent_strength(shape = 4, rate = exp(digamma(4))),
    item_clustering = gnedin_prior(gnedin_hyperparameter = 0.8)
  ),
  mcmc_control(iter = 500, burnin = 250, seed = 1)
)

# keep uncertainty in K and block membership visible
pretty_table_K_distribution(fit, p_min = 0)
plot_block_adjacency(fit)
plot_assignment_probabilities(fit)
```

Together, these outputs show posterior uncertainty in the number of
blocks, the observed win-rate matrix reordered by a representative block
partition, and assignment uncertainty conditional on a chosen number of
blocks.

------------------------------------------------------------------------

## Workflow at a Glance

1.  **Prepare data** with `as_bt_data(wins)`

2.  **Inspect prior** using
    [`gnedin_K_mean()`](https://lapo-santi.github.io/RBBayes/reference/gnedin_K_mean.html)
    and
    [`gnedin_K_var()`](https://lapo-santi.github.io/RBBayes/reference/gnedin_K_var.html)

3.  **Specify a model** with
    [`bt_model()`](https://lapo-santi.github.io/RBBayes/reference/bt_model.md)
    or
    [`bt_sbm_model()`](https://lapo-santi.github.io/RBBayes/reference/bt_sbm_model.md)

4.  **Fit the model** with
    [`fit_model()`](https://lapo-santi.github.io/RBBayes/reference/fit_btsbm.html)

5.  **Report block uncertainty** with
    [`pretty_table_K_distribution()`](https://lapo-santi.github.io/RBBayes/reference/pretty_table_K_distribution.md),
    [`plot_block_adjacency()`](https://lapo-santi.github.io/RBBayes/reference/plot_block_adjacency.md),
    and
    [`plot_assignment_probabilities()`](https://lapo-santi.github.io/RBBayes/reference/plot_assignment_probabilities.md)

------------------------------------------------------------------------

## Learn More

👉 [Function
Reference](https://lapo-santi.github.io/RBBayes/reference/index.html)

👉 [Getting Started
Vignette](https://lapo-santi.github.io/RBBayes/articles/getting-started.html)

------------------------------------------------------------------------

## Citation

Santi, L., & Friel, N. (2026). *The Bradley–Terry stochastic block
model.* *The Annals of Applied Statistics*, 20(2), 1766–1787.

------------------------------------------------------------------------
