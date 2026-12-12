# Fit Gumbel distributions by maximum likelihood to annual daily-mean temperature maxima.
# Requires annual_temperature from alltowers_era5.R.

# Gumbel method-of-moments estimates for annual maxima.
fit_gumbel <- function(values) {
  if (length(values) < 3L || any(!is.finite(values)) || stats::sd(values) == 0) {
    stop("Gumbel fitting requires at least three finite, variable observations.")
  }

  beta <- stats::sd(values) * sqrt(6) / pi
  mu <- mean(values) - 0.5772156649 * beta
  list(mu = unname(mu), beta = unname(beta))
}

gumbel_quantile <- function(probability, mu, beta) {
  mu - beta * log(-log(probability))
}

gumbel_return_level <- function(return_period, mu, beta) {
  probability <- 1 - 1 / return_period
  gumbel_quantile(probability, mu, beta)
}

gumbel_ks_statistic <- function(values, mu, beta) {
  ordered <- sort(values)
  n <- length(ordered)
  fitted_cdf <- exp(-exp(-(ordered - mu) / beta))
  indices <- seq_len(n)
  max(
    max(indices / n - fitted_cdf),
    max(fitted_cdf - (indices - 1) / n)
  )
}

bootstrap_reps <- 1000L
return_periods <- c(10, 20, 50)
return_period_grid <- seq(2, 50, length.out = 100)
set.seed(406)

site_ids <- sort(unique(annual_temperature$site_id))
eva_results <- vector("list", length(site_ids))
names(eva_results) <- site_ids

for (site in site_ids) {
  values <- annual_temperature$annual_max_C[
    annual_temperature$site_id == site
  ]
  years <- annual_temperature$year[
    annual_temperature$site_id == site
  ]
  ordering <- order(years)
  values <- values[ordering]
  years <- years[ordering]

  fitted <- fit_gumbel(values)
  observed_ks <- gumbel_ks_statistic(values, fitted$mu, fitted$beta)
  bootstrap_parameters <- matrix(NA_real_, nrow = bootstrap_reps, ncol = 2L)
  bootstrap_levels <- matrix(
    NA_real_, nrow = bootstrap_reps, ncol = length(return_periods)
  )
  bootstrap_grid <- matrix(
    NA_real_, nrow = bootstrap_reps, ncol = length(return_period_grid)
  )
  bootstrap_ks <- rep(NA_real_, bootstrap_reps)

  for (iteration in seq_len(bootstrap_reps)) {
    probabilities <- pmin(
      pmax(stats::runif(length(values)), 1e-12),
      1 - 1e-12
    )
    simulated <- gumbel_quantile(probabilities, fitted$mu, fitted$beta)
    bootstrap_fit <- fit_gumbel(simulated)
    bootstrap_parameters[iteration, ] <- c(bootstrap_fit$mu, bootstrap_fit$beta)
    bootstrap_levels[iteration, ] <- gumbel_return_level(
      return_periods, bootstrap_fit$mu, bootstrap_fit$beta
    )
    bootstrap_grid[iteration, ] <- gumbel_return_level(
      return_period_grid, bootstrap_fit$mu, bootstrap_fit$beta
    )
    bootstrap_ks[iteration] <- gumbel_ks_statistic(
      simulated, bootstrap_fit$mu, bootstrap_fit$beta
    )
  }

  level_estimates <- gumbel_return_level(
    return_periods, fitted$mu, fitted$beta
  )
  level_intervals <- apply(
    bootstrap_levels, 2, stats::quantile,
    probs = c(0.025, 0.975), names = FALSE
  )
  grid_intervals <- apply(
    bootstrap_grid, 2, stats::quantile,
    probs = c(0.025, 0.975), names = FALSE
  )
  empirical_rank <- rank(values, ties.method = "average")
  empirical_period <- (length(values) + 1) /
    (length(values) + 1 - empirical_rank)
  plotting_probability <- seq_along(values) / (length(values) + 1)

  eva_results[[site]] <- list(
    site_id = site,
    n_years = length(values),
    first_year = min(years),
    last_year = max(years),
    mu = fitted$mu,
    beta = fitted$beta,
    ks_statistic = observed_ks,
    ks_bootstrap_p = (1 + sum(bootstrap_ks >= observed_ks)) /
      (bootstrap_reps + 1),
    empirical = data.frame(
      year = years,
      annual_max_C = values,
      rank = empirical_rank,
      return_period = empirical_period,
      plotting_probability = plotting_probability
    ),
    return_levels = data.frame(
      site_id = site,
      return_period_years = return_periods,
      return_level_C = level_estimates,
      lower_95_CI_C = level_intervals[1, ],
      upper_95_CI_C = level_intervals[2, ]
    ),
    return_curve = data.frame(
      return_period_years = return_period_grid,
      return_level_C = gumbel_return_level(
        return_period_grid, fitted$mu, fitted$beta
      ),
      lower_95_CI_C = grid_intervals[1, ],
      upper_95_CI_C = grid_intervals[2, ]
    ),
    qq = data.frame(
      theoretical_C = gumbel_quantile(
        plotting_probability, fitted$mu, fitted$beta
      ),
      observed_C = sort(values)
    )
  )
}

eva_summary <- dplyr::bind_rows(lapply(eva_results, function(result) {
  data.frame(
    site_id = result$site_id,
    n_years = result$n_years,
    first_year = result$first_year,
    last_year = result$last_year,
    mu_C = result$mu,
    beta_C = result$beta,
    ks_D = result$ks_statistic,
    ks_bootstrap_p = result$ks_bootstrap_p
  )
}))

return_level_table <- dplyr::bind_rows(
  lapply(eva_results, `[[`, "return_levels")
)

us_ro5_eva <- eva_results[["US-Ro5"]]

write.csv(
  eva_summary,
  file.path("data", "processed", "gumbel_parameters_and_fit.csv"),
  row.names = FALSE
)
write.csv(
  return_level_table,
  file.path("data", "processed", "gumbel_return_levels.csv"),
  row.names = FALSE
)
