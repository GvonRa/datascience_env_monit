# Build annual temperature series from the ERA5 daily files inside FLUXNET ZIPs.
# Run from the project root (or source this from the mid-term QMD).

zip_files <- list.files(
  file.path("data", "raw"),
  pattern = "FLUXNET.*\\.zip$",
  full.names = TRUE
)

if (length(zip_files) != 5L) {
  stop("Expected five FLUXNET ZIP files in data/raw; found ", length(zip_files), ".")
}

era5_daily <- dplyr::bind_rows(lapply(zip_files, function(zip_file) {
  members <- utils::unzip(zip_file, list = TRUE)$Name
  era5_file <- members[grepl("FLUXNET_ERA5_DD_.*\\.csv$", members)]

  if (length(era5_file) != 1L) {
    stop("Expected one ERA5 daily file in: ", basename(zip_file))
  }

  data <- read.csv(
    unz(zip_file, era5_file),
    na.strings = c("-9999", "-9999.0"),
    stringsAsFactors = FALSE
  )
  if (!all(c("TIMESTAMP", "TA_ERA") %in% names(data))) {
    stop("Missing TIMESTAMP or TA_ERA in: ", basename(zip_file))
  }

  data$site_id <- sub(
    ".*_([A-Z]{2}-[A-Za-z0-9]{3})_FLUXNET_.*",
    "\\1",
    basename(zip_file)
  )
  data$date <- as.Date(as.character(data$TIMESTAMP), format = "%Y%m%d")
  data
}))

analysis_start <- as.Date("1981-01-01")
analysis_end <- as.Date("2024-12-31")
era5_daily <- era5_daily |>
  dplyr::filter(date >= analysis_start, date <= analysis_end) |>
  dplyr::mutate(year = as.integer(format(date, "%Y")))

annual_series_all <- era5_daily |>
  dplyr::group_by(site_id, year) |>
  dplyr::summarise(
    n_rows = dplyr::n(),
    n_days = dplyr::n_distinct(date),
    n_valid = sum(!is.na(TA_ERA)),
    expected_days = as.integer(
      as.Date(paste0(dplyr::first(year) + 1L, "-01-01")) -
        as.Date(paste0(dplyr::first(year), "-01-01"))
    ),
    annual_mean_C = mean(TA_ERA, na.rm = TRUE),
    annual_max_C = max(TA_ERA, na.rm = TRUE),
    .groups = "drop"
  ) |>
  dplyr::mutate(
    complete = n_rows == expected_days &
      n_days == expected_days &
      n_valid == expected_days
  )

annual_temperature <- annual_series_all |>
  dplyr::filter(complete) |>
  dplyr::select(site_id, year, n_days, annual_mean_C, annual_max_C)

if (nrow(annual_temperature) != 5L * 44L) {
  warning(
    "Expected 220 complete site-years for 1981-2024, found ",
    nrow(annual_temperature),
    ". Check annual_series_all for incomplete years."
  )
}

coverage <- annual_temperature |>
  dplyr::group_by(site_id) |>
  dplyr::summarise(
    first_year = min(year),
    last_year = max(year),
    n_years = dplyr::n(),
    .groups = "drop"
  )

out_dir <- file.path("data", "processed")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(
  annual_temperature,
  file.path(out_dir, "annual_temperature.csv"),
  row.names = FALSE
)

print(coverage)
