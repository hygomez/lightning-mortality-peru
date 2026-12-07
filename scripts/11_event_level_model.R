# =============================================================================
# 11_event_level_model.R  -- Event-level sensitivity of Model 1
#
# The manuscript reports that re-estimating Model 1 with distinct district-date
# EVENTS as the outcome, instead of deaths, leaves the rate ratio per doubling of
# altitude almost unchanged (6.81 with deaths, 6.76 with events).
#
# The event counts come from the district-date line list of multi-victim events,
# which is restricted: a district-date pair with two or three deaths is a
# quasi-identifier, so the list is never published. That made the figure
# impossible to verify outside the team.
#
# This script publishes the model result together with the two SUFFICIENT
# STATISTICS of the outcome. For a log-linear Poisson model with an offset, the
# estimate depends on the outcome only through
#
#     sum(events)   and   sum(events * log(altitude)),
#
# so these two numbers, plus the public district panel (altitude and
# person-years), are enough to recompute the coefficient exactly. They are national
# totals: they carry no district, no date and no event size.
# =============================================================================

options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages("data.table")
suppressPackageStartupMessages(library(data.table))

A1 <- ANALYSIS$start_year; A2 <- ANALYSIS$end_year; LN2 <- log(2)

alt <- fread(PATHS$altitude,   colClasses = list(character = "UBIGEO"))
pob <- fread(PATHS$population, colClasses = list(character = "UBIGEO"))
den <- fread(PATHS$density,    colClasses = list(character = "UBIGEO"))
geo <- as.data.table(readRDS(PATHS$cohort_geographic))
if (!"analysis_year" %in% names(geo)) geo[, analysis_year := year_of(analysis_date)]
geo <- geo[analysis_year %between% c(A1, A2)]

pyd <- pob[anio %between% c(A1, A2), .(person_years = sum(poblacion, na.rm = TRUE)), by = UBIGEO]
nd  <- geo[, .(deaths = .N), by = .(UBIGEO = analysis_ubigeo)]
# One event = one distinct district-date pair, whatever the number of victims.
ne  <- unique(geo[!is.na(analysis_ubigeo) & !is.na(analysis_date), .(analysis_ubigeo, analysis_date)])[
         , .(events = .N), by = .(UBIGEO = analysis_ubigeo)]

# Same district panel as Model 1 in 02_run_analysis.R.
M <- merge(alt[, .(UBIGEO, altitud)], pyd, by = "UBIGEO")
M <- merge(M, den[, .(UBIGEO, densidad)], by = "UBIGEO")
M <- merge(M, nd, by = "UBIGEO", all.x = TRUE); M[is.na(deaths), deaths := 0L]
M <- merge(M, ne, by = "UBIGEO", all.x = TRUE); M[is.na(events), events := 0L]
M <- M[!is.na(densidad) & altitud > 0 & person_years > 0]

fit <- function(y) {
  m <- glm(y ~ log(altitud) + offset(log(person_years/1e6)), family = quasipoisson(), data = M)
  z <- summary(m)
  data.table(beta = unname(coef(m)[2]), SE = z$coefficients[2, 2],
             rate_ratio_per_doubling = exp(unname(coef(m)[2]) * LN2), dispersion_phi = z$dispersion)
}
OUT <- rbind(
  cbind(data.table(outcome = "deaths", districts = nrow(M), total = sum(M$deaths),
                   sum_outcome_x_log_altitude = sum(M$deaths * log(M$altitud))), fit(M$deaths)),
  cbind(data.table(outcome = "events", districts = nrow(M), total = sum(M$events),
                   sum_outcome_x_log_altitude = sum(M$events * log(M$altitud))), fit(M$events)))
write_csv_utf8(OUT, file.path(PATHS$tables, "30_event_level_model.csv"))

cat(sprintf("Event-level Model 1: MRR per doubling of altitude %.3f with deaths (n = %d), %.3f with events (n = %d).\n",
            OUT$rate_ratio_per_doubling[1], OUT$total[1], OUT$rate_ratio_per_doubling[2], OUT$total[2]))
