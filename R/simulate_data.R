#' Simulate Bradley--Terry paired comparisons
#'
#' Generate synthetic paired comparisons from a standard Bradley--Terry model
#' (`model = "bt"`) or a model with shared block strengths
#' (`model = "bt-sbm"`). The schedule fixes the number of matches per pair.
#' Given item strengths, pair counts are independent binomial draws, with
#' probability lambda_i / (lambda_i + lambda_j) that item i wins.
#'
#' For BT, `latent_strength` supplies one fixed positive strength per item,
#' aligned with `item_labels` before the output order is shuffled. For BT--SBM,
#' it supplies one strength per generating block; memberships are randomly
#' assigned to item names subject to the requested block sizes. These supplied
#' strengths are not drawn from the Gamma prior used later for model fitting.
#'
#' @param model Either `"bt"` (default) or `"bt-sbm"`.
#' @param latent_strength Positive generating strengths. Defaults to 20 distinct
#'   log-spaced item strengths from 12 to 1 for BT, or `c(12, 6, 2, 1)` for BT--SBM.
#' @param n_blocks Number of generating blocks, for BT--SBM only. If NULL,
#'   inferred from the length of `latent_strength`.
#' @param players_per_block Positive integer block sizes for BT--SBM: a scalar
#'   repeats one size, or a vector specifies each size separately.
#' @param matches_per_pair A positive integer for a common match count, or a
#'   square, symmetric matrix of non-negative integer counts, one row and column
#'   per item. Use zeros on the diagonal and for unplayed pairs. An unnamed
#'   matrix follows the item order before shuffling. A named matrix must label
#'   both axes with the item names and is aligned by those names.
#' @param item_labels Optional unique item names. BT uses names on
#'   `latent_strength` when available, otherwise `"Item 1"`, etc. BT--SBM
#'   retains the fictional tennis names used by [tennis_tiered_toy()].
#' @param seed Integer random seed, or NULL to use the current random state.
#' @param format Output representation: validated `"data"` (default), an
#'   aggregated `"edgelist"`, a win-count `"matrix"`, or `"matches"` with
#'   one winner/loser outcome per row. Pass the same format to [as_bt_data()]
#'   to convert any of the three raw representations.
#' @return Synthetic data in the requested representation. The `"truth"`
#'   attribute records generating item strengths, and block memberships for
#'   BT--SBM. Edge lists include both directions and zero counts. Match rows
#'   are grouped by winner and loser. To retain the simulated item order when
#'   converting match rows, pass `attr(matches, "truth")$item` as `item_labels`.
#' @export
#' @examples
#' edges <- simulate_data("bt", latent_strength = c(A = 8, B = 3, C = 1),
#'                        matches_per_pair = 10, seed = 1, format = "edgelist")
#' as_bt_data(edges, format = "edgelist")
#' lambda <- c(A = 484, B = 396, C = 99, D = 1)
#' schedule <- matrix(0L, 4, 4, dimnames = list(names(lambda), names(lambda)))
#' schedule[cbind(1:3, 2:4)] <- 100L  # Only A–B, B–C and C–D play.
#' schedule <- schedule + t(schedule)
#' simulate_data("bt", latent_strength = lambda, matches_per_pair = schedule, seed = 1)
#' simulate_data("bt-sbm", latent_strength = c(8, 3, 1),
#'               players_per_block = c(2, 3, 4), seed = 1)
simulate_data <- function(model = c("bt", "bt-sbm"), latent_strength = NULL,
                          n_blocks = NULL, players_per_block = 5L,
                          matches_per_pair = 20L, item_labels = NULL,
                          seed = NULL, format = c("data", "edgelist", "matrix", "matches")) {
  model <- match.arg(model)
  format <- match.arg(format)
  if (is.null(latent_strength)) {
    latent_strength <- if (model == "bt") exp(seq(log(12), 0, length.out = 20L)) else c(12, 6, 2, 1)
  }
  if (!is.null(seed) && (!is.numeric(seed) || length(seed) != 1L ||
                         !is.finite(seed) || seed != floor(seed))) {
    stop("`seed` must be NULL or one integer.", call. = FALSE)
  }
  if (model == "bt-sbm") {
    if (is.null(n_blocks)) n_blocks <- length(latent_strength)
    # Reuse the established generator to preserve its seeded simulations.
    data <- tennis_tiered_toy(
      n_blocks = n_blocks, latent_strength = latent_strength,
      players_per_block = players_per_block, matches_per_pair = matches_per_pair,
      item_labels = item_labels, seed = seed,
      format = if (format == "edgelist") "edgelist" else "data"
    )
    if (format == "edgelist") return(data)
    truth <- attr(data, "truth")
    attr(data, "truth") <- data.frame(item = data$item_labels,
                                       true_block = truth$item_cluster,
                                       true_strength = truth$item_strength)
    if (format == "data") return(data)
    if (format == "matches") return(.bt_simulated_matches(data, attr(data, "truth")))
    wins <- data$wins
    attr(wins, "truth") <- attr(data, "truth")
    return(wins)
  }
  if (!is.null(n_blocks) || !missing(players_per_block)) {
    stop("`n_blocks` and `players_per_block` apply only to `model = 'bt-sbm'`.", call. = FALSE)
  }
  if (!is.numeric(latent_strength) || length(latent_strength) < 2L ||
      any(!is.finite(latent_strength)) || any(latent_strength <= 0)) {
    stop("For BT, `latent_strength` must give a positive finite strength for each of at least two items.", call. = FALSE)
  }
  n_items <- length(latent_strength)
  if (is.null(item_labels)) item_labels <- names(latent_strength)
  if (is.null(item_labels)) item_labels <- paste("Item", seq_len(n_items))
  if (!is.character(item_labels) || length(item_labels) != n_items ||
      anyNA(item_labels) || anyDuplicated(item_labels) || any(!nzchar(item_labels))) {
    stop("`item_labels` must give one unique non-empty name per item.", call. = FALSE)
  }
  schedule <- .bt_match_schedule(matches_per_pair, item_labels)
  if (!is.null(seed)) set.seed(seed)
  wins <- .bt_simulate_wins(latent_strength, schedule)
  item_order <- sample.int(n_items)
  labels <- item_labels[item_order]
  wins <- wins[item_order, item_order, drop = FALSE]
  data <- as_bt_data(wins, item_labels = labels)
  truth <- data.frame(item = labels, true_strength = unname(latent_strength[item_order]))
  if (format == "matches") return(.bt_simulated_matches(data, truth))
  if (format == "edgelist") {
    index <- which(row(wins) != col(wins), arr.ind = TRUE)
    index <- index[order(index[, 1], index[, 2]), , drop = FALSE]
    data <- data.frame(winner = labels[index[, 1]], loser = labels[index[, 2]],
                        count = as.numeric(wins[index]))
  } else if (format == "matrix") {
    data <- data$wins
  }
  attr(data, "truth") <- truth
  data
}

.bt_match_schedule <- function(matches_per_pair, item_labels) {
  if (!is.matrix(matches_per_pair)) {
    if (!is.numeric(matches_per_pair) || length(matches_per_pair) != 1L ||
        !is.finite(matches_per_pair) || matches_per_pair < 1 ||
        matches_per_pair != floor(matches_per_pair)) {
      stop("`matches_per_pair` must be one positive integer or a match-count matrix.",
           call. = FALSE)
    }
    return(matches_per_pair)
  }

  n_items <- length(item_labels)
  if (any(dim(matches_per_pair) != n_items) || !is.numeric(matches_per_pair) ||
      any(!is.finite(matches_per_pair)) || any(matches_per_pair < 0) ||
      any(matches_per_pair != floor(matches_per_pair))) {
    stop("The `matches_per_pair` matrix must have one row and column per item and contain non-negative integer counts.",
         call. = FALSE)
  }
  if (!is.null(rownames(matches_per_pair)) || !is.null(colnames(matches_per_pair))) {
    if (!setequal(rownames(matches_per_pair), item_labels) ||
        !setequal(colnames(matches_per_pair), item_labels)) {
      stop("Both axes of a named `matches_per_pair` matrix must match the item labels.",
           call. = FALSE)
    }
    matches_per_pair <- matches_per_pair[item_labels, item_labels, drop = FALSE]
  }
  if (any(diag(matches_per_pair) != 0) || any(matches_per_pair != t(matches_per_pair))) {
    stop("The `matches_per_pair` matrix must be symmetric with a zero diagonal.",
         call. = FALSE)
  }
  matches_per_pair
}

.bt_simulate_wins <- function(strength, schedule) {
  n_items <- length(strength)
  pair_specific <- is.matrix(schedule)
  wins <- matrix(0, n_items, n_items)
  for (i in seq_len(n_items - 1L)) {
    for (j in (i + 1L):n_items) {
      n_matches <- if (pair_specific) schedule[i, j] else schedule
      if (n_matches == 0) next
      probability <- strength[i] / (strength[i] + strength[j])
      wins[i, j] <- stats::rbinom(1L, n_matches, probability)
      wins[j, i] <- n_matches - wins[i, j]
    }
  }
  wins
}

.bt_simulated_matches <- function(data, truth) {
  wins <- data$wins
  pairs <- which(wins > 0, arr.ind = TRUE)
  counts <- wins[pairs]
  matches <- data.frame(
    winner = rep.int(data$item_labels[pairs[, 1L]], counts),
    loser = rep.int(data$item_labels[pairs[, 2L]], counts)
  )
  attr(matches, "truth") <- truth
  matches
}
