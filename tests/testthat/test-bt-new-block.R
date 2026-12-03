test_that("a new block integrates against the normalised Gamma density", {
  wins <- 4
  waiting_time <- 2.3
  shape <- 2.5
  rate <- 1.7
  reference <- stats::integrate(function(strength) {
    strength^wins * exp(-waiting_time * strength) *
      stats::dgamma(strength, shape = shape, rate = rate)
  }, 0, Inf, rel.tol = 1e-10)$value

  expect_equal(exp(RBBayes:::.new_cluster_integral_log(
    wins, waiting_time, shape, rate)), reference)
  expect_equal(RBBayes:::.new_cluster_integral_log(0, 0, shape, rate), 0)
})

test_that("without comparisons, the BT-SBM samples the partition prior", {
  data <- as_bt_data(matrix(0, 2, 2), format = "matrix")
  model <- bt_sbm_model(shape_lambda = 2, rate_lambda = 3,
                       item_clustering = dirichlet_process_prior(concentration = 1))
  fit <- fit_model(data, model, mcmc_control(iter = 1500, burnin = 100, seed = 41))

  # Under the DP with concentration one, player two joins a new block with
  # probability one half. The omitted Gamma factor would reduce this to 0.1.
  expect_lt(abs(mean(fit$draws$n_item_clusters == 2) - 0.5), 0.06)
})
