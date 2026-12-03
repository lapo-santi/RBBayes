test_that("BT simulation preserves supplied item strengths and pair totals", {
  lambda <- c(A = 12, B = 6, C = 2, D = 1)
  edges <- simulate_data("bt", latent_strength = lambda, matches_per_pair = 9,
                         seed = 17, format = "edgelist")
  truth <- attr(edges, "truth")
  expect_equal(truth$true_strength, unname(lambda[truth$item]))
  expect_false("true_block" %in% names(truth))
  expect_identical(edges, simulate_data("bt", latent_strength = lambda,
                                       matches_per_pair = 9, seed = 17, format = "edgelist"))
  data <- as_bt_data(edges, format = "edgelist")
  expect_equal(data$n_items, 4)
  expect_true(all((data$wins + t(data$wins))[upper.tri(data$wins)] == 9))
  direct <- simulate_data("bt", latent_strength = lambda, matches_per_pair = 9, seed = 17)
  expect_equal(direct$wins, data$wins)
  mat <- simulate_data("bt", latent_strength = lambda, matches_per_pair = 9,
                       seed = 17, format = "matrix")
  expect_equal(unname(mat), unname(structure(data$wins, truth = truth)))
  expect_error(simulate_data("bt", latent_strength = 1), "at least two")
  expect_error(simulate_data("bt", latent_strength = c(1, -1)), "positive finite")
  expect_error(simulate_data("bt", n_blocks = 2), "only")
  expect_error(simulate_data("bt", players_per_block = 3), "only")
  expect_error(simulate_data("bt", matches_per_pair = 1.5), "positive integer")
})

test_that("BT-SBM simulation accepts unequal block sizes and preserves legacy draws", {
  edges <- simulate_data("bt-sbm", latent_strength = c(12, 6, 2, 1),
                         players_per_block = c(3, 4, 5, 8), seed = 101, format = "edgelist")
  expect_equal(as.integer(table(attr(edges, "truth")$true_block)), c(3, 4, 5, 8))
  expect_identical(edges, tennis_tiered_toy(latent_strength = c(12, 6, 2, 1),
                                           players_per_block = c(3, 4, 5, 8), seed = 101,
                                           format = "edgelist"))
  data <- simulate_data("bt-sbm", seed = 101)
  expect_equal(data$wins, tennis_tiered_toy(seed = 101)$wins)
  expect_named(attr(data, "truth"), c("item", "true_block", "true_strength"))
  expect_equal(data$n_items, 20)
  expect_error(simulate_data("bt-sbm", n_blocks = 2, latent_strength = c(1, 2, 3)), "one positive")
})

test_that("individual simulated matches recover the same wins for both models", {
  for (model in c("bt", "bt-sbm")) {
    matches <- simulate_data(model, matches_per_pair = 3, seed = 17,
                             format = "matches")
    direct <- simulate_data(model, matches_per_pair = 3, seed = 17)
    truth <- attr(matches, "truth")
    expect_named(matches, c("winner", "loser"))
    expect_identical(truth, attr(direct, "truth"))
    expect_equal(nrow(matches), sum(direct$wins))
    expect_equal(as_bt_data(matches, format = "matches",
                            item_labels = truth$item)$wins, direct$wins)
  }
})

test_that("both simulation models preserve sparse schedules across formats", {
  items <- LETTERS[1:4]
  schedule <- matrix(0L, 4, 4, dimnames = list(items, items))
  schedule["A", "B"] <- schedule["B", "A"] <- 100L
  schedule["B", "C"] <- schedule["C", "B"] <- 10L
  reordered <- schedule[rev(items), items]

  for (model in c("bt", "bt-sbm")) {
    args <- list(model = model, item_labels = items,
                 matches_per_pair = reordered, seed = 17)
    if (model == "bt") args$latent_strength <- c(484, 396, 99, 1)
    if (model == "bt-sbm") args$players_per_block <- 1L
    data <- do.call(simulate_data, args)
    expect_equal(data$wins + t(data$wins), schedule[data$item_labels, data$item_labels])

    for (format in c("edgelist", "matrix", "matches")) {
      raw <- do.call(simulate_data, c(args, list(format = format)))
      expect_identical(attr(raw, "truth"), attr(data, "truth"))
      restored <- as_bt_data(raw, format = format, item_labels = data$item_labels)
      attr(restored$wins, "truth") <- NULL
      expect_equal(restored$wins, data$wins)
    }

    args$matches_per_pair <- unname(schedule)
    expect_identical(do.call(simulate_data, args), data)

    args$matches_per_pair[1, 2] <- 0L
    expect_error(do.call(simulate_data, args), "symmetric with a zero diagonal")
    args$matches_per_pair <- schedule[1:3, 1:3]
    expect_error(do.call(simulate_data, args), "one row and column per item")
    args$matches_per_pair <- schedule
    colnames(args$matches_per_pair) <- NULL
    expect_error(do.call(simulate_data, args), "Both axes")
  }
})

test_that("explicit data formats distinguish aggregated counts and individual matches", {
  edges <- data.frame(winner = c("A", "B"), loser = c("B", "A"), count = c(7, 3))
  aggregate <- as_bt_data(edges, format = "edgelist")
  expect_equal(aggregate$wins["A", "B"], 7)
  expect_warning(matches <- as_bt_data(edges, format = "matches"), "ignores")
  expect_equal(matches$wins["A", "B"], 1)
  expect_no_warning(as_bt_data(edges[, 1:2], format = "matches"))
  expect_equal(as_bt_data(edges)$wins["A", "B"], 1) # Legacy default is preserved.
  expect_identical(as_bt_data(edges, count = "count"), aggregate)
  renamed <- edges
  names(renamed) <- c("win", "lose", "frequency")
  expect_identical(as_bt_data(renamed, format = "edgelist", winner = "win",
                              loser = "lose", count = "frequency"), aggregate)
  expect_error(as_bt_data(edges, format = "matrix"), "matrix")
  expect_warning(from_matrix <- as_bt_data(aggregate$wins, format = "edgelist"),
                 "format = 'matrix'")
  expect_identical(from_matrix, aggregate)
  expect_warning(as_bt_data(as.data.frame(aggregate$wins), format = "edgelist"),
                 "format = 'matrix'")
  expect_error(as_bt_data(edges, format = "matches", count = "count"), "omit")
  expect_error(as_bt_data(edges[, 1:2], format = "edgelist"), "existing")
})

test_that("pairwise plotting dispatches on class and reorders without changing counts", {
  wins <- matrix(c(0, 1, 0, 5, 0, 3, 2, 0, 0), 3, byrow = TRUE)
  data <- as_bt_data(wins, item_labels = c("A", "B", "C"))
  original <- plot(data, format = "adjacency")
  sorted <- plot(data, format = "adjacency", reorder = TRUE)
  expect_equal(plot_pairwise_outcomes(data, reorder = TRUE)$data, sorted$data)
  winrate <- plot(data, format = "winrate")
  expect_s3_class(winrate, "ggplot")
  expect_equal(winrate$data, summarise(data))
  expect_equal(levels(rlang::eval_tidy(winrate$mapping$y, winrate$data)),
               c("A", "C", "B"))
  expect_error(plot(data, format = "positions"), "adjacency")
  expect_equal(levels(original$data$loser), c("A", "B", "C"))
  expect_equal(levels(sorted$data$loser), c("B", "C", "A"))
  for (i in data$item_labels) for (j in data$item_labels) {
    cell <- sorted$data$winner == i & sorted$data$loser == j
    expect_equal(sorted$data$wins[cell], data$wins[i, j])
  }
  fit <- fit_model(data, bt_model(), mcmc_control(iter = 12, burnin = 6, seed = 1))
  expect_equal(plot(fit, format = "adjacency", reorder = TRUE)$data, sorted$data)
  expect_equal(plot(fit, format = "winrate")$data, winrate$data)
  sparse <- matrix(0, 4, 4)
  sparse[1:3, 1:3] <- wins
  sparse <- as_bt_data(sparse, item_labels = c("A", "B", "C", "Unplayed"))
  expect_equal(levels(plot_pairwise_outcomes(sparse, reorder = TRUE)$data$loser),
               c("B", "C", "A", "Unplayed"))
  tied <- as_bt_data(matrix(c(0, 2, 2, 0), 2), item_labels = c("Second", "First"))
  expect_equal(levels(plot_pairwise_outcomes(tied, reorder = TRUE)$data$loser),
               c("Second", "First"))
  expect_error(plot_pairwise_outcomes(data, reorder = NA), "TRUE or FALSE")
  expect_error(plot_pairwise_outcomes(wins), "as_bt_data")
})
