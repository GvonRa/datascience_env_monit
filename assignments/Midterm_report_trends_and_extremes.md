# Mid-term report: Trends and extremes in the climate of your flux towers

In Blocks 6 and 7, we showed you how to test whether a time series is stationary and how to estimate the probability of extremes. In this report you apply both to the climate of **your five flux towers**.

The report is worth **40 % of your final grade**. Hand in on ILIAS **before Friday 8 January 2027, 8:30**:

- the rendered HTML report,
- the link to your fork on GitHub with the report's source (`.qmd`, `.Rmd` or `.ipynb`) and every script it uses.

**Optional feedback:** post your research questions in the ILIAS forum by **Friday 18 December** and you will get short feedback before the break.

## Data: ERA5 weather in your FLUXNET zips

A trend test and a 10- to 50-year return period need several decades of annual values. Most of your towers have measured fluxes for only 5 to 20 years, some for fewer than 10. That is too short.

Your FLUXNET zips in `data/raw` also contain **ERA5 weather for 1981–2025** at each tower (`<SITE>_FLUXNET_ERA5_DD_1981-2025_...csv`, daily). ERA5 is a reanalysis: modelled past weather, constrained by observations worldwide, not measured at the tower. It gives you **45 years at all five towers**, so it is the main dataset for this report. You do not need to download anything.

| Column | Variable | Unit |
| --- | --- | --- |
| `TA_ERA` (`_DAY`, `_NIGHT`) | Air temperature: daily mean (daytime, night-time mean) | °C |
| `P_ERA` | Precipitation, daily sum | mm d⁻¹ |
| `VPD_ERA` | Vapour pressure deficit | hPa |
| `SW_IN_ERA`, `LW_IN_ERA` | Incoming shortwave and longwave radiation | W m⁻² |
| `WS_ERA` | Wind speed | m s⁻¹ |
| `PA_ERA` | Air pressure | kPa |

Read `-9999` as missing and use complete years only (drop the empty 2026 rows in some zips).

**Optional:** at a tower with **15 or more years** of flux data, you may also test an annual flux variable (for example GPP from `FLUXMET_YY`) for a trend. Do not use flux data for the extreme value analysis.

## Step 1: Research questions

Choose **1–2 variables** and **at least two annual statistics** (annual mean, maximum, minimum or sum). Write each research question in one sentence, with a hypothesis: the direction of change you expect, the physical or ecological reason, and why it matters at your towers.

Examples:

- *Have the annual mean and the annual maximum air temperature increased since 1981, and more at the high-latitude towers?*
- *Has the wettest day of the year become wetter, while annual precipitation stayed the same?*

## Step 2: Annual series

Compute one value per year (n = 45) for each tower, variable and statistic. Plot the series of all five towers with a smoothing line (moving average or LOESS), and check the lag-1 autocorrelation of each series.

## Step 3: Test for non-stationarity

Test the hypothesis that each annual series is **not stationary** with **at least two different methods**, for example one trend test and one jump test:

| Method | Tests | Magnitude to report |
| --- | --- | --- |
| Linear regression (t-test on slope) | linear trend | slope with 95 % CI |
| Mann-Kendall | monotonic trend, non-parametric | Sen's slope |
| Jump test (Pettitt, or t-test / Wilcoxon before vs after) | step change | year of jump, difference in means |
| Quantile regression | trend in low, median, high values | slopes of 10 %, 50 %, 90 % quantiles |

For each test, report the **significance** (p-value, α = 0.05) and the **magnitude with units** (per decade, and the total change 1981–2025). Collect the results in one table. Say whether the two methods agree, and what autocorrelation means for your p-values.

## Step 4: Extreme value analysis

Take **one** annual maximum (or minimum) series from Step 3 and:

1. compute empirical return periods with a plotting position (for example Weibull or Gringorten),
2. choose an extreme value distribution (for example GEV or Gumbel) and justify it,
3. fit it with **one** method: moments, L-moments or maximum likelihood,
4. check the fit: Q-Q or probability plot, return-level plot with your observations, and one goodness-of-fit measure,
5. give the **return levels for T = 10, 20 and 50 years** with 95 % confidence intervals.

Show the full diagnostics for one tower; for the others, a table of parameters and return levels is enough.

Then discuss: what does a 45-year record mean for the 50-year return level? And the analysis assumes stationarity: if Step 3 found a trend or jump in this series, what does that mean for your return levels?

## Step 5: The report

Write `reports/midterm_report.qmd` (or `.Rmd` / `.ipynb`) in your fork, with the same YAML header as in Block 5. It must render to HTML from a fresh clone. Sections:

1. **Introduction:** research questions and hypotheses
2. **Sites and data:** a table of your five towers (ID, ecosystem, location, elevation) and the ERA5 data
3. **Methods:** enough detail that a classmate could repeat your analysis
4. **Results:** figures and tables with captions that stand on their own
5. **Discussion:** answer your questions; name the two most important limitations (for example ERA5 is gridded, not measured at the tower)
6. **References:** FLUXNET site citations, Pastorello et al. (2020), *Scientific Data* 7, 225, and the methods and packages you used

## Tools

| Task | R | Python |
| --- | --- | --- |
| Mann-Kendall, Sen's slope, Pettitt | `trend` | `pymannkendall`, `pyhomogeneity` |
| Quantile regression | `quantreg` | `statsmodels` |
| GEV / Gumbel fit, return levels | `extRemes`, `ismev`, `fitdistrplus`, `lmom` | `scipy.stats`, `lmoments3` |

The R Markdown tutorial from Block 6 (`scripts/block6/`) is a good starting point.

Questions: ILIAS forum, or office hours on **Tuesday and Wednesday, 14:00–16:00**.
