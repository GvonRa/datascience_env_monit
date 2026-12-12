# Apply the Block 6 trend and change-point tests to each annual temperature series.
# Requires annual_temperature from alltowers_era5.R and the trend package.

if (!requireNamespace("trend", quietly = TRUE)) {
  stop("Package 'trend' is required. Install it with install.packages('trend').")
}

run_series_tests <- function(data, value_col, statistic_name) {
  data <- data[order(data$year), ]
  values <- data[[value_col]]
  years <- data$year

  if (length(values) < 3L || anyNA(values) || anyDuplicated(years)) {
    stop("Expected at least three complete, unique annual values for ",
         data$site_id[1], " / ", statistic_name, ".")
  }

  linear_fit <- stats::lm(values ~ years)
  linear_coef <- summary(linear_fit)$coefficients["years", ]
  mk_result <- trend::mk.test(values)
  sen_result <- trend::sens.slope(values)
  pettitt_result <- trend::pettitt.test(values)

  change_index <- as.integer(pettitt_result$estimate[1])
  if (is.na(change_index) || change_index < 1L ||
      change_index >= length(values)) {
    stop("Pettitt test returned an unusable change point for ",
         data$site_id[1], " / ", statistic_name, ".")
  }

  sen_slope <- unname(as.numeric(sen_result$estimates))
  interval_years <- max(years) - min(years)
  before <- seq_len(change_index)
  after <- seq.int(change_index + 1L, length(values))

  data.frame(
    site_id = data$site_id[1],
    statistic = statistic_name,
    n_years = length(values),
    linear_slope_C_per_decade = unname(linear_coef["Estimate"] * 10),
    linear_total_change_C = unname(linear_coef["Estimate"] * interval_years),
    linear_p_value = unname(linear_coef["Pr(>|t|)"]),
    mann_kendall_p_value = unname(mk_result$p.value),
    sen_slope_C_per_decade = sen_slope * 10,
    sen_total_change_C = sen_slope * interval_years,
    pettitt_p_value = unname(pettitt_result$p.value),
    pettitt_change_year = years[change_index],
    pettitt_step_C = mean(values[after]) - mean(values[before]),
    stringsAsFactors = FALSE
  )
}

series_tests <- list()
for (site in unique(annual_temperature$site_id)) {
  site_data <- annual_temperature[
    annual_temperature$site_id == site,
    , drop = FALSE
  ]
  series_tests[[length(series_tests) + 1L]] <- run_series_tests(
    site_data, "annual_mean_C", "Annual mean"
  )
  series_tests[[length(series_tests) + 1L]] <- run_series_tests(
    site_data, "annual_max_C", "Annual maximum of daily mean"
  )
}

trend_results <- dplyr::bind_rows(series_tests) |>
  dplyr::mutate(
    linear_significant = linear_p_value < 0.05,
    mann_kendall_significant = mann_kendall_p_value < 0.05,
    pettitt_significant = pettitt_p_value < 0.05
  ) |>
  dplyr::arrange(site_id, statistic)

write.csv(
  trend_results,
  file.path("data", "processed", "temperature_trend_tests.csv"),
  row.names = FALSE
)
