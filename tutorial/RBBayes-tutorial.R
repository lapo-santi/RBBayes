# RBBayes practicals: BT, BT-SBM and PL
# Setup and downloads: https://lapo-santi.github.io/RBBayes/tutorial.html
# Open RBBayes-tutorial.Rproj, install packages, then run sections in order.
# To display all output when sourcing: source('RBBayes-tutorial.R', echo = TRUE)

# ---- packages ----
library(RBBayes)
library(dplyr)
library(tidyr)
library(ggplot2)
has_coda <- requireNamespace("coda", quietly = TRUE)
has_bayesplot <- requireNamespace("bayesplot", quietly = TRUE)

# ---- atp-load ----
atp <- ATP_2000_2025[["2017"]]
top40 <- head(order(atp$players_df$last_rank), 40)
W <- atp$Y_ij[top40, top40]
atp_data <- as_bt_data(W, format = "matrix",
  item_labels = make.unique(atp$players_df$player_label[top40]))

# ---- atp-eda ----
N <- W + t(W)
tibble(players = nrow(W), matches = sum(W),
       pairs_that_met = sum(N[upper.tri(N)] > 0),
       possible_pairs = choose(nrow(W), 2)) |> knitr::kable()

# ---- atp-player-summary ----
atp_players <- summarise(atp_data) |> as_tibble()
atp_players |>
  select(item, matches, wins, win_rate) |>
  arrange(desc(matches)) |>
  slice_head(n = 6) |>
  knitr::kable(digits = 2)

# ---- atp-wins ----
ranked_players <- atp_players |>
  mutate(final_rank = atp$players_df$last_rank[top40][match(item, atp_data$item_labels)])
labelled_players <- ranked_players |>
  filter(item %in% c("Nadal R.", "del Potro J.M.", "Krajinovic F.")) |>
  mutate(label_x = if_else(item == "Krajinovic F.", wins + 7, wins + 1.2))

ggplot(ranked_players, aes(x = wins, y = final_rank)) +
  geom_point(aes(size = matches), colour = "#0072B2", alpha = 0.75, stroke = 0) +
  geom_segment(data = filter(labelled_players, item == "Krajinovic F."),
               aes(x = wins + 0.4, xend = label_x - 0.3, yend = final_rank),
               colour = "grey55", linewidth = 0.35) +
  geom_text(data = labelled_players, aes(x = label_x, label = item),
            hjust = 0, size = 4.4, colour = "#17374D") +
  scale_x_continuous(breaks = seq(0, 50, 10), limits = c(0, 51)) +
  scale_y_reverse(breaks = c(1, 10, 20, 30, 40)) +
  scale_radius(limits = c(0, max(ranked_players$matches)), range = c(0, 7),
               breaks = c(10, 20, 30, 40)) +
  labs(x = "Wins within the subset", y = "Final recorded 2017 ATP rank",
       size = "Matches played") +
  theme_minimal(base_size = 15) +
  theme(panel.grid.minor = element_blank(), legend.position = "bottom")

# ---- atp-observed ----
shown_players <- atp_players |>
  slice_max(win_rate, n = 20, with_ties = FALSE) |>
  pull(item)
shown_matches <- as_bt_data(
  atp_data$wins[shown_players, shown_players], format = "matrix",
  item_labels = shown_players
)
plot(shown_matches, format = "adjacency") +
  labs(title = NULL, subtitle = NULL) +
  theme(axis.text = element_text(size = 10, colour = "#222222"))

# ---- fit-bt ----
bt_fit <- fit_model(
  atp_data,
  bt_model(shape_lambda = 2),
  mcmc_control(iter = 8000, burnin = 4000, seed = 12)
)

# ---- bt-summary ----
print(summary(bt_fit, scale = "raw"))

# ---- bt-strength ----
bt_raw <- strength_summary(bt_fit, scale = "raw")
bt_mean_strength <- mean(bt_raw$mean)
bt_strength <- head(bt_raw, 12)
ggplot(bt_strength, aes(mean, reorder(item, mean))) +
  geom_vline(xintercept = bt_mean_strength, linetype = "dashed", colour = "grey50") +
  geom_errorbar(aes(xmin = lower, xmax = upper), width = 0) +
  geom_point(colour = "#0072B2", size = 2.4) +
  labs(x = "Player strength", y = NULL) +
  theme_minimal(base_size = 14)

# ---- bt-ranks ----
plot_rank_intervals(bt_fit, max_players = 12) +
  scale_x_continuous(breaks = c(1, seq(2, 40, by = 2))) +
  theme(axis.text.x = element_text(angle = 0))

# ---- bt-prob-stronger ----
plot_prob_stronger(bt_fit, max_items = 8) + labs(title = NULL, subtitle = NULL)

# ---- prior-setup ----
n_players <- atp_data$n_items

gned_prior <- gnedin_prior(gnedin_hyper = 0.5)
dp_prior <- dirichlet_process_prior(concentration = 1)

# ---- prior-K ----
gned_mean <- prior_mean_K(n_players, gned_prior)
gned_sd <- sqrt(prior_variance_K(n_players, gned_prior))

dp_mean <- prior_mean_K(n_players, dp_prior)
dp_sd <- sqrt(prior_variance_K(n_players, dp_prior))

# ---- prior-K-table ----
tibble(
  prior = c("Gnedin", "Dirichlet process"),
  mean_K = c(gned_mean, dp_mean),
  sd_K = c(gned_sd, dp_sd)
) |> knitr::kable(digits = 2)

# ---- prior-K-histogram ----
prior_counts <- tibble(
  Gnedin = prior_sample_K(n_players, gned_prior, draws = 20000, seed = 21),
  `Dirichlet process` = prior_sample_K(n_players, dp_prior, draws = 20000, seed = 22)
) |>
  pivot_longer(everything(), names_to = "prior", values_to = "K") |>
  mutate(prior = factor(prior, levels = c("Gnedin", "Dirichlet process"))) |>
  count(prior, K) |>
  group_by(prior) |>
  mutate(probability = n / sum(n)) |>
  ungroup()

ggplot(prior_counts, aes(x = K, y = probability, fill = prior)) +
  geom_col(width = 0.9, show.legend = FALSE) +
  facet_wrap(vars(prior), nrow = 1) +
  scale_x_continuous(breaks = c(1, 10, 20, 30, 40), limits = c(0, 41)) +
  scale_y_continuous(labels = scales::label_percent()) +
  scale_fill_manual(values = c("Gnedin" = "#0072B2", "Dirichlet process" = "#009E73")) +
  labs(x = "Number of occupied blocks, K", y = "Prior probability") +
  theme_minimal(base_size = 14) +
  theme(panel.grid.minor = element_blank())

# ---- fit-sbm ----
sbm_model <- bt_sbm_model(
  shape_lambda = 2,
  item_clustering = gned_prior
)
sbm_fit <- fit_model(atp_data, sbm_model,
  mcmc_control(iter = 8000, burnin = 4000, seed = 1))

# ---- K-table ----
k_mass <- posterior_K_table(sbm_fit)
ggplot(k_mass, aes(K, probability)) +
  geom_col(fill = "#0072B2", width = 0.8) +
  scale_x_continuous(breaks = c(1:6, seq(10, n_players, by = 5))) +
  scale_y_continuous(labels = scales::label_percent()) +
  labs(x = "Number of occupied blocks, K", y = "Posterior probability") +
  theme_minimal(base_size = 15) +
  theme(panel.grid.minor = element_blank())

# ---- x-hat ----
set.seed(200)
x_hat <- partition_point_estimate(sbm_fit)
table(x_hat)

# ---- ordered-adjacency ----
plot(sbm_fit, format = "adjacency", z_hat = x_hat,
     clean_display_labels = FALSE)

# ---- sbm-prob-stronger ----
plot_prob_stronger(sbm_fit, show_values = FALSE) +
  labs(title = NULL, subtitle = NULL) +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5, size = 8),
        axis.text.y = element_text(size = 8))

# ---- sbm-co-clustering ----
set.seed(200)  # Match the block estimate shown earlier.
plot_posterior_similarity(sbm_fit, show_values = FALSE) +
  labs(title = NULL, subtitle = NULL, fill = "Pr(same block)") +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5, size = 8),
        axis.text.y = element_text(size = 8))

# ---- sbm-ranks ----
plot_rank_intervals(sbm_fit, max_players = 12) +
  scale_x_continuous(breaks = c(1, seq(5, 40, by = 5))) +
  labs(x = "Posterior midrank among all players (1 = strongest)") +
  theme(axis.text.x = element_text(angle = 0))

# ---- pl-data ----
sushi_ranks <- BayesMallows::sushi_rankings
set.seed(3)
selected <- sample.int(nrow(sushi_ranks), 250)
ordered_items <- t(apply(sushi_ranks[selected, ], 1, order))

sushi <- as_rankings(ordered_items[, 1:5],
  item_count = ncol(sushi_ranks), item_labels = colnames(sushi_ranks))
positions <- as_tibble(sushi)

# ---- pl-positions ----
plot(sushi, format = "positions")

# ---- pl-explore ----
choice_rates <- positions |>
  group_by(item) |>
  summarise(
    `Ranked first` = sum(position == 1) / sushi$n_rankings,
    `In the top five` = n() / sushi$n_rankings,
    .groups = "drop"
  ) |>
  mutate(item = reorder(item, `Ranked first`)) |>
  pivot_longer(-item, names_to = "event", values_to = "proportion")

ggplot(choice_rates, aes(proportion, item, colour = event)) +
  geom_line(aes(group = item), colour = "grey75") +
  geom_point(size = 3) +
  scale_colour_manual(values = c("Ranked first" = "#0072B2", "In the top five" = "#D55E00")) +
  scale_x_continuous(labels = scales::label_percent()) +
  labs(x = "Percentage of assessors", y = NULL, colour = NULL) +
  theme_minimal(base_size = 14) +
  theme(legend.position = "top")

# ---- pl-fit ----
pl_spec <- pl_model(shape_lambda = 2,
                    identifiability = pl_identifiability("none"))
pl_fit <- fit_model(sushi, pl_spec,
                    mcmc_control(iter = 2000, burnin = 1000, seed = 4))

# ---- pl-summary ----
print(summary(pl_fit, scale = "raw"))

# ---- pl-first-choice ----
shares <- posterior_strength(pl_fit, scale = "share")
first_observed <- tabulate(sushi$rankings[, 1], nbins = sushi$n_items) / sushi$n_rankings
first_choice <- tibble(
  item = sushi$item_labels,
  predicted = colMeans(shares),
  lower = apply(shares, 2, quantile, 0.05),
  upper = apply(shares, 2, quantile, 0.95),
  observed = first_observed
)

ggplot(first_choice, aes(predicted, reorder(item, predicted))) +
  geom_errorbar(aes(xmin = lower, xmax = upper), width = 0) +
  geom_point(aes(colour = "Fitted probability"), size = 3) +
  geom_point(aes(x = observed, colour = "Observed proportion"), shape = 4,
             size = 3, stroke = 1.2) +
  scale_colour_manual(values = c("Fitted probability" = "#0072B2",
                                  "Observed proportion" = "#D55E00")) +
  scale_x_continuous(labels = scales::label_percent()) +
  labs(x = "First choice", y = NULL, colour = NULL) +
  theme_minimal(base_size = 14) +
  theme(legend.position = "top")

# ---- pl-profile-counts ----
tuna_items <- c("tuna", "fatty tuna", "tuna roll")
profile_counts <- positions |>
  group_by(ranking) |>
  summarise(count = sum(item %in% tuna_items), .groups = "drop")

# ---- pl-predictive ----
set.seed(400)
tuna_ids <- match(tuna_items, sushi$item_labels)
replicated_variance <- replicate(300, {
  q <- shares[sample.int(nrow(shares), 1), ]
  counts <- replicate(sushi$n_rankings, {
    ranking <- sample.int(sushi$n_items, sushi$rank_length, prob = q)
    sum(ranking %in% tuna_ids)
  })
  var(counts)
})
observed_variance <- var(profile_counts$count)

# ---- pl-predictive-plot ----
ggplot(tibble(variance = replicated_variance), aes(variance)) +
  geom_histogram(bins = 25, fill = "#0072B2", colour = "white") +
  geom_vline(xintercept = observed_variance, colour = "#D55E00", linewidth = 1) +
  labs(x = "Variance of top-five tuna counts", y = "Replicated datasets") +
  theme_minimal(base_size = 14)

# ---- simulate ----
W_sim <- simulate_data(
  model = "bt", latent_strength = c(4, 2, 1),
  item_labels = c("Rowan", "Ellis", "Frankie"),
  matches_per_pair = 10, seed = 101, format = "matrix"
)
W_sim

# ---- bt-coda ----
if (has_coda) {
  top_players <- bt_raw |>
    slice_head(n = 4) |>                       # Four largest posterior means.
    transmute(parameter = paste0("lambda[", item, "]")) |>
    pull(parameter)                            # Names used by coda/bayesplot.
  chain <- coda::as.mcmc(bt_fit, normalise = FALSE)
  round(coda::effectiveSize(chain)[top_players])
}

# ---- bt-two-chains ----
if (has_coda) {
  bt_fit2 <- fit_model(atp_data, bt_fit$model,
                       mcmc_control(iter = 8000, burnin = 4000, seed = 112))
  chains <- as_mcmc_chains(list(bt_fit, bt_fit2), normalise = FALSE)
  coda::gelman.diag(chains[, top_players], autoburnin = FALSE, multivariate = FALSE)
}

# ---- assign-K4 ----
if (4L %in% k_mass$K) {
  plot_assignment_probabilities(sbm_fit, k_show = 4,
    order_ids = bt_strength$item, clean_display_labels = FALSE,
    show_values = TRUE) +
    labs(fill = "Pr(xᵢ = k | W, N, K = 4)")
}

# ---- run-settings ----
fits <- list(BT = bt_fit, BT_SBM = sbm_fit, PL = pl_fit)
if (has_coda) fits <- append(fits, list(BT_2 = bt_fit2), after = 1)
run_settings <- bind_rows(lapply(names(fits), function(name) { # One row per main fit.
  fit <- fits[[name]]
  tibble(model = name, iterations = fit$control$iter, burn_in = fit$control$burnin,
         retained = nrow(as.matrix(fit)), seed = fit$control$seed)
}))
knitr::kable(run_settings)

# ---- bt-bayesplot ----
if (has_bayesplot) {
  top_players <- bt_raw |>
    slice_head(n = 4) |>                       # Select the same four player parameters.
    transmute(parameter = paste0("lambda[", item, "]")) |>
    pull(parameter)
  print(bayesplot::mcmc_trace(as.array(bt_fit, normalise = FALSE), pars = top_players[1:2]))
  print(bayesplot::mcmc_intervals(as.array(bt_fit, normalise = FALSE), pars = top_players, prob = 0.5, prob_outer = 0.95))
}

# ---- session ----
sessionInfo()

