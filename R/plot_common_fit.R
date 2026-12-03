# Beginner-oriented plots for the common BTSBM fit interface.
#
# The older plotting functions remain available for the legacy sampler output.
# These functions accept a btsbm_fit object directly and avoid exposing
# internal MCMC labels as though they were stable scientific quantities.

.require_ggplot2 <- function() {
  if (!requireNamespace("ggplot2", quietly = TRUE)) {
    stop("Package 'ggplot2' is required for plotting.", call. = FALSE)
  }
}

#' Plot posterior item strengths and their uncertainty
#'
#' This forest plot answers a first analysis question: which items appear
#' stronger, and how uncertain is that ordering? Overlapping intervals mean
#' that the data do not cleanly distinguish the corresponding strengths.
#'
#' @param fit A simple BT/PL or item-SBM btsbm_fit object.
#' @param credible_mass Width of the central posterior interval, in (0, 1).
#'
#' @return A ggplot object.
#' @export
#' @examples
#' data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
#' # A short run illustrates the interface; use longer runs for inference.
#' fit <- fit_model(data, bt_sbm_model(),
#'                  mcmc_control(iter = 60, burnin = 30, seed = 1))
#' plot_strength_summary(fit)
plot_strength_summary <- function(fit, credible_mass = 0.9) {
  .require_ggplot2()
  summary_data <- strength_summary(fit, credible_mass = credible_mass)
  summary_data$item <- factor(summary_data$item, levels = rev(summary_data$item))
  reference <- if (.uses_block_mean(fit)) "occupied-block mean" else "item mean"

  ggplot2::ggplot(summary_data, ggplot2::aes(x = .data$mean, y = .data$item)) +
    ggplot2::geom_vline(xintercept = 1, linetype = "dashed", colour = "#7F7F7F") +
    ggplot2::geom_errorbar(
      ggplot2::aes(xmin = .data$lower, xmax = .data$upper),
      width = 0, linewidth = 0.5, colour = "#4D4D4D"
    ) +
    ggplot2::geom_point(size = 2.2, colour = "#0072B2") +
    ggplot2::labs(
      x = paste0("Relative strength (", reference, " = 1)"),
      y = NULL,
      title = "Posterior item strengths",
      subtitle = paste0("Posterior means and ", round(credible_mass * 100),
                        "% credible intervals; dashed line = ", reference, " (1)"),
      caption = "A larger strength indicates a more preferred item (PL) or a stronger competitor (BT)."
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
}

#' Plot the posterior similarity of items or rankings
#'
#' Cell \eqn{(i, j)} shows \eqn{\Pr(x_i = x_j \mid y)}, the proportion of
#' all retained draws in which the two entities share a latent group. Draws
#' are not filtered by their number of occupied groups. The plot is
#' label-invariant, which makes it safer to interpret than raw MCMC labels.
#'
#' For item partitions, rows are ordered by the point estimate of the partition
#' (blocks outlined, block 1 strongest). Values below one inside an outlined
#' block do not mean the items move to another block: in a given draw the
#' block may simply be split into finer sub-blocks. Use [block_stability()] to
#' see whether the missing mass goes to splitting or to merging.
#'
#' @param fit A btsbm_fit object containing an item or ranking partition.
#' @param target Whether to plot latent groups of "item" or "ranking".
#' @param order_rows Whether to reorder rows and columns for display.
#' @param show_blocks Outline the blocks of the point estimate (items only).
#' @param show_values Print probabilities in cells; defaults to `TRUE` for at
#'   most 20 entities.
#' @param digits Number of decimal places for cell labels, from 0 to 6.
#'
#' @return A ggplot object.
#' @export
#' @examples
#' data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
#' # A short run illustrates the interface; use longer runs for inference.
#' fit <- fit_model(data, bt_sbm_model(),
#'                  mcmc_control(iter = 60, burnin = 30, seed = 1))
#' plot_posterior_similarity(fit)
plot_posterior_similarity <- function(fit, target = c("item", "ranking"),
                                      order_rows = TRUE, show_blocks = TRUE,
                                      show_values = NULL, digits = 2L) {
  .require_ggplot2()
  if (!inherits(fit, "btsbm_fit")) {
    stop("'fit' must be a btsbm_fit object.", call. = FALSE)
  }
  target <- match.arg(target)
  if (length(digits) != 1L || !is.numeric(digits) || !is.finite(digits) ||
      digits != floor(digits) || digits < 0 || digits > 6) {
    stop("`digits` must be an integer from 0 to 6.", call. = FALSE)
  }
  similarity <- posterior_similarity(fit, target = target)
  labels <- if (target == "item") fit$data$item_labels else fit$data$ranking_labels
  display_order <- seq_along(labels)
  z_hat <- NULL
  if (target == "item" && !is.null(fit$draws$item_cluster)) {
    z_hat <- partition_point_estimate(fit)
  }
  if (isTRUE(order_rows) && length(labels) > 1L) {
    if (!is.null(z_hat)) {
      display_order <- order(z_hat, -.item_strength_mean(fit))
    } else {
      dissimilarity_matrix <- 1 - similarity
      dissimilarity_matrix[dissimilarity_matrix < 0] <- 0
      diag(dissimilarity_matrix) <- 0
      dissimilarity <- stats::as.dist(dissimilarity_matrix)
      display_order <- stats::hclust(dissimilarity, method = "average")$order
    }
  }
  similarity <- similarity[display_order, display_order, drop = FALSE]
  labels <- labels[display_order]
  n <- length(labels)
  if (is.null(show_values)) show_values <- n <= 20L
  plot_data <- expand.grid(
    row = seq_along(labels), column = seq_along(labels),
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  plot_data$probability <- as.vector(similarity)
  plot_data$row_label <- factor(labels[plot_data$row], levels = rev(labels))
  plot_data$column_label <- factor(labels[plot_data$column], levels = labels)

  p <- ggplot2::ggplot(
    plot_data, ggplot2::aes(x = .data$column_label, y = .data$row_label)
  ) +
    ggplot2::geom_tile(ggplot2::aes(fill = .data$probability), colour = "white", linewidth = 0.15) +
    ggplot2::scale_fill_gradient(low = "#F7FBFF", high = "#08519C", limits = c(0, 1)) +
    ggplot2::coord_fixed() +
    ggplot2::labs(
      x = NULL,
      y = NULL,
      fill = "Probability",
      title = paste("Posterior similarity of", if (target == "item") "items" else "rankings"),
      subtitle = if (!is.null(z_hat) && isTRUE(show_blocks)) {
        "Pr(same block | y); outlines show the point estimate of the partition"
      } else "Probability of belonging to the same latent group"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
      panel.grid = ggplot2::element_blank()
    )
  if (isTRUE(show_values)) {
    # Longer labels need smaller text in a dense matrix.
    text_size <- if (n >= 15L) 2.3 * min(1, 4 / (digits + 2)) else 2.3
    p <- p + ggplot2::geom_text(
      ggplot2::aes(label = sprintf(paste0("%.", digits, "f"), .data$probability),
                   colour = .data$probability > 0.6),
      size = text_size, show.legend = FALSE
    ) + ggplot2::scale_colour_manual(values = c(`FALSE` = "grey20", `TRUE` = "white"))
  }
  if (!is.null(z_hat) && isTRUE(show_blocks) && isTRUE(order_rows)) {
    runs <- rle(as.integer(z_hat[display_order]))
    ends <- cumsum(runs$lengths)
    starts <- ends - runs$lengths + 1
    boxes <- data.frame(xmin = starts - 0.5, xmax = ends + 0.5,
                        ymin = n - ends + 0.5, ymax = n - starts + 1.5)
    p <- p + ggplot2::geom_rect(
      data = boxes, inherit.aes = FALSE,
      ggplot2::aes(xmin = .data$xmin, xmax = .data$xmax, ymin = .data$ymin, ymax = .data$ymax),
      fill = NA, colour = "#D55E00", linewidth = 0.8
    )
  }
  p
}

#' Plot saved MCMC traces
#'
#' Trace plots make it possible to see whether saved MCMC draws move around a
#' stable region. They are a first diagnostic, not a proof of convergence.
#'
#' @param fit A btsbm_fit object.
#' @param quantities Optional character vector of trace names to show.
#'
#' @return A ggplot object.
#' @export
#' @examples
#' data <- as_bt_data(matrix(c(0, 3, 2, 0), 2, 2))
#' # A short run illustrates the interface; use longer runs for inference.
#' fit <- fit_model(data, bt_sbm_model(),
#'                  mcmc_control(iter = 60, burnin = 30, seed = 1))
#' plot_mcmc_traces(fit)
plot_mcmc_traces <- function(fit, quantities = NULL) {
  .require_ggplot2()
  if (!inherits(fit, "btsbm_fit")) {
    stop("'fit' must be a btsbm_fit object.", call. = FALSE)
  }
  traces <- .fit_diagnostic_traces(fit)
  if (!is.null(quantities)) {
    missing_quantities <- setdiff(quantities, names(traces))
    if (length(missing_quantities)) {
      stop("No trace named: ", paste(missing_quantities, collapse = ", "), ".", call. = FALSE)
    }
    traces <- traces[quantities]
  }
  if (!length(traces)) {
    stop("This fit has no scalar traces to plot.", call. = FALSE)
  }
  trace_data <- do.call(rbind, lapply(names(traces), function(quantity) {
    data.frame(
      saved_draw = seq_along(traces[[quantity]]),
      value = as.numeric(traces[[quantity]]),
      quantity = quantity,
      stringsAsFactors = FALSE
    )
  }))
  trace_data$quantity <- factor(trace_data$quantity, levels = names(traces))

  ggplot2::ggplot(trace_data, ggplot2::aes(x = .data$saved_draw, y = .data$value)) +
    ggplot2::geom_line(linewidth = 0.35, colour = "#0072B2") +
    ggplot2::facet_wrap(~quantity, scales = "free_y", ncol = 1) +
    ggplot2::labs(
      x = "Saved MCMC draw",
      y = NULL,
      title = "MCMC traces",
      caption = "Look for sustained movement without long-term drift or a stuck trace."
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
}

#' Plot how often items appear at each ranking position
#'
#' This descriptive heatmap is useful before fitting a PL model. It shows which
#' items commonly appear near the top of observed rankings. It is not adjusted
#' for uncertainty or latent grouping.
#'
#' @param x,rankings A `btsbm_ranking_data` object created by [as_rankings()].
#' @param ... Reserved for method extensions.
#' @param format `"positions"` plots item counts by reported rank position.
#'
#' @return A ggplot object.
#' @name plot_ranking_data
#' @importFrom graphics plot
#' @export
#' @examples
#' plot(sushi_toy(n_rankings = 10), format = "positions")
plot.btsbm_ranking_data <- function(x, ..., format = "positions") {
  match.arg(format, "positions")
  .require_ggplot2()
  ranking_matrix <- x$rankings
  count_matrix <- matrix(
    0L, nrow = x$n_items, ncol = ncol(ranking_matrix),
    dimnames = list(x$item_labels, paste0("Position ", seq_len(ncol(ranking_matrix))))
  )
  for (position in seq_len(ncol(ranking_matrix))) {
    count_matrix[, position] <- tabulate(
      ranking_matrix[, position], nbins = x$n_items
    )
  }
  plot_data <- expand.grid(
    item = x$item_labels,
    position = colnames(count_matrix),
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  plot_data$count <- as.vector(count_matrix)
  item_order <- names(sort(rowSums(count_matrix * rev(seq_len(ncol(count_matrix)))),
                           decreasing = TRUE))
  plot_data$item <- factor(plot_data$item, levels = rev(item_order))
  plot_data$position <- factor(plot_data$position, levels = colnames(count_matrix))

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$position, y = .data$item)) +
    ggplot2::geom_tile(ggplot2::aes(fill = .data$count), colour = "white", linewidth = 0.15) +
    ggplot2::scale_fill_gradient(low = "#F7FBFF", high = "#238B45") +
    ggplot2::labs(
      x = "Reported rank position",
      y = NULL,
      fill = "Rankings",
      title = "Observed ranking positions",
      subtitle = "Darker cells indicate items that appeared more often in that position"
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(panel.grid = ggplot2::element_blank())
}

#' @rdname plot_ranking_data
#' @export
plot_ranking_positions <- function(rankings) {
  if (!inherits(rankings, "btsbm_ranking_data")) {
    stop("'rankings' must be created by as_rankings().", call. = FALSE)
  }
  plot(rankings, format = "positions")
}

#' Plot observed paired comparisons
#'
#' The adjacency heatmap shows observed win counts, with winners on the rows
#' and losers on the columns. The win-rate plot orders items by their observed
#' overall win rate and draws a reference line at 0.5.
#'
#' @param x Validated pairwise data from [as_bt_data()], or a `btsbm_fit`
#'   whose observed data determine the available formats.
#' @param format `"adjacency"` (default for pairwise data) or `"winrate"`.
#'   Fits with ranking data also support `"positions"`.
#' @param pairwise Validated pairwise data or a BT fit, for the compatibility
#'   function `plot_pairwise_outcomes()`.
#' @param reorder Logical. For adjacency plots, TRUE orders both axes by decreasing observed
#'   overall win rate (total wins divided by total comparisons). Ties retain
#'   input order; items with no comparisons are placed last. FALSE (the default)
#'   preserves the input item order.
#' @param z_hat Optional item partition for a block-ordered adjacency plot of
#'   a fitted BT--SBM. See [plot_ordered_adjacency()].
#' @param ... Additional arguments for [plot_ordered_adjacency()] when
#'   `z_hat` is supplied.
#'
#' @return A ggplot object.
#' @name plot_pairwise_data
#' @export
#' @examples
#' plot(tennis_toy(), format = "adjacency", reorder = TRUE)
#' plot(tennis_toy(), format = "winrate")
plot.btsbm_pairwise_data <- function(x, ..., format = c("adjacency", "winrate"),
                                    reorder = FALSE) {
  format <- match.arg(format)
  .require_ggplot2()
  if (format == "winrate") {
    return(
      ggplot2::ggplot(summarise(x), ggplot2::aes(
        x = .data$win_rate, y = stats::reorder(.data$item, .data$win_rate)
      )) +
        ggplot2::geom_point(colour = "#0072B2", size = 2, na.rm = TRUE) +
        ggplot2::geom_vline(xintercept = 0.5, linetype = "dashed", colour = "grey50") +
        ggplot2::labs(x = "Overall win rate", y = NULL,
                      title = "Overall win rate of each player") +
        ggplot2::theme_minimal()
    )
  }
  if (!is.logical(reorder) || length(reorder) != 1L || is.na(reorder)) {
    stop("`reorder` must be TRUE or FALSE.", call. = FALSE)
  }
  labels <- x$item_labels
  if (reorder) {
    win_rate <- summarise(x)$win_rate
    labels <- labels[order(-win_rate, na.last = TRUE)]
  }
  plot_data <- expand.grid(
    winner = labels, loser = labels,
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  plot_data$wins <- as.vector(x$wins[labels, labels, drop = FALSE])
  plot_data$winner <- factor(plot_data$winner, levels = rev(labels))
  plot_data$loser <- factor(plot_data$loser, levels = labels)

  ggplot2::ggplot(plot_data, ggplot2::aes(x = .data$loser, y = .data$winner)) +
    ggplot2::geom_tile(ggplot2::aes(fill = .data$wins), colour = "white", linewidth = 0.15) +
    ggplot2::scale_fill_gradient(low = "#FFF7EC", high = "#D7301F") +
    ggplot2::coord_fixed() +
    ggplot2::labs(
      x = "Loser",
      y = "Winner",
      fill = "Wins",
      title = "Observed pairwise outcomes",
      subtitle = if (reorder) "Both axes ordered by decreasing observed win rate" else
        "Original item order; rows record wins over the column item"
    ) +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(
      axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
      panel.grid = ggplot2::element_blank()
    )
}

#' @rdname plot_pairwise_data
#' @export
plot.btsbm_fit <- function(x, ..., format = NULL, z_hat = NULL) {
  if (!is.null(z_hat)) {
    match.arg(format, "adjacency")
    return(plot_ordered_adjacency(x, z_hat = z_hat, ...))
  }
  plot(x$data, ..., format = format)
}

#' @rdname plot_pairwise_data
#' @export
plot_pairwise_outcomes <- function(pairwise, reorder = FALSE, ...) {
  UseMethod("plot_pairwise_outcomes")
}

#' @rdname plot_pairwise_data
#' @export
plot_pairwise_outcomes.default <- function(pairwise, reorder = FALSE, ...) {
  stop("'pairwise' must be created by as_bt_data(), or be a fitted BT model.", call. = FALSE)
}

#' @rdname plot_pairwise_data
#' @export
plot_pairwise_outcomes.btsbm_fit <- function(pairwise, reorder = FALSE, ...) {
  if (pairwise$model$likelihood != "bt") {
    stop("A fitted model must use the BT likelihood to plot pairwise outcomes.", call. = FALSE)
  }
  plot_pairwise_outcomes(pairwise$data, reorder = reorder, ...)
}

#' @rdname plot_pairwise_data
#' @export
plot_pairwise_outcomes.btsbm_pairwise_data <- function(pairwise, reorder = FALSE, ...) {
  plot(pairwise, format = "adjacency", reorder = reorder)
}
