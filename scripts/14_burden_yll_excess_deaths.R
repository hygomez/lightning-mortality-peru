# =============================================================================
# 14_burden_yll_excess_deaths.R  -- Years of life lost and excess deaths
#
# Years of life lost: for each death, the remaining life expectancy at the exact age
# at death from the WHO life table for Peru, 2019, by sex (the last year before the
# COVID-19 pandemic). e(x) is interpolated linearly between the starting ages of the
# abridged table and held constant from age 85. No discounting, no age weighting.
#
# Excess deaths above 3,500 m: observed minus person-years of the stratum times a
# reference rate. MAIN reference: the rate of the districts below 3,500 m. The
# national rate is reported as secondary: it includes the deaths of the stratum
# itself (86 % of its numerator), so using it as the comparator is circular and
# understates the excess. Two intervals: exact Poisson on the observed count with
# the reference fixed, and a normal approximation that adds the Poisson variance of
# the reference rate.
# =============================================================================
options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages("data.table")
suppressPackageStartupMessages(library(data.table))
if (!file.exists(PATHS$life_table))
  stop("Missing ", PATHS$life_table, ": it is not versioned. Run scripts/01_rebuild_external_inputs_optional.R once.", call. = FALSE)
lt <- fread(PATHS$life_table)
eF <- approxfun(lt$edad_inicio, lt$ex_mujeres, rule = 2); eM <- approxfun(lt$edad_inicio, lt$ex_hombres, rule = 2)
eB <- approxfun(lt$edad_inicio, lt$ex_ambos, rule = 2)
n <- as.data.table(readRDS(PATHS$cohort_national))[, .(sexo = SEXO, edad = edad_anios, estrato)]
stopifnot(!anyNA(n$edad), all(n$sexo %in% c("F", "M")))
n[, yll := fifelse(sexo == "F", eF(edad), eM(edad))][, yll_b := eB(edad)]
T1 <- fread(file.path(PATHS$tables, "01_mortality_by_altitude.csv"))
py <- T1[estrato %in% ANALYSIS$altitude_labels, .(estrato, py = person_years, deaths_table = deaths)]
A <- n[!is.na(estrato), .(deaths = .N, yll = sum(yll), yll_both_sexes_table = sum(yll_b), mean_age = mean(edad)), by = estrato]
A <- merge(A, py, by = "estrato"); stopifnot(all(A$deaths == A$deaths_table)); A <- A[match(ANALYSIS$altitude_labels, estrato)]
tot <- data.table(estrato = "All geocoded", deaths = sum(A$deaths), yll = sum(A$yll), yll_both_sexes_table = sum(A$yll_both_sexes_table),
                  mean_age = n[!is.na(estrato), mean(edad)], py = sum(A$py), deaths_table = sum(A$deaths))
nat <- data.table(estrato = "National (including deaths without district)", deaths = nrow(n), yll = sum(n$yll), yll_both_sexes_table = sum(n$yll_b),
                  mean_age = mean(n$edad), py = NA_real_, deaths_table = NA_integer_)
A <- rbind(A, tot, nat)
A[, `:=`(yll_per_death = yll / deaths, yll_per_million_py = yll / py * 1e6, pct_of_geocoded_yll = 100 * yll / tot$yll)][, deaths_table := NULL]
setnames(A, "py", "person_years")
write_csv_utf8(A, file.path(PATHS$tables, "45_years_of_life_lost.csv"))

H <- py[estrato == ">3500"]; O <- H$deaths_table; PY <- H$py; D <- sum(py$deaths_table); PYT <- sum(py$py)
ci <- poisson.test(O)$conf.int
cf <- function(etq, rol, d_ref, py_ref) { tasa <- d_ref / py_ref; E <- PY * tasa; ee <- sqrt(O + PY^2 * d_ref / py_ref^2)
  cir <- poisson.test(d_ref, py_ref)$conf.int * 1e6
  data.table(reference = etq, role = rol, reference_deaths = d_ref, reference_person_years = py_ref, reference_rate_per_million = tasa * 1e6,
             reference_rate_lower = cir[1], reference_rate_upper = cir[2], observed = O, expected = E, excess = O - E,
             excess_lower_fixed_reference = ci[1] - E, excess_upper_fixed_reference = ci[2] - E,
             excess_lower_uncertain_reference = O - E - 1.96 * ee, excess_upper_uncertain_reference = O - E + 1.96 * ee,
             pct_of_stratum = 100 * (O - E) / O, pct_of_all_geocoded = 100 * (O - E) / D, stratum_person_years = PY,
             pct_reference_deaths_from_stratum = ifelse(d_ref == D, 100 * O / D, 0)) }
CF <- rbind(cf("districts below 3,500 m", "main", D - O, PYT - PY), cf("national rate (includes the stratum)", "secondary", D, PYT))
write_csv_utf8(CF, file.path(PATHS$tables, "46_excess_deaths_counterfactual.csv"))
cat(sprintf("Burden: %.0f years of life lost (%.1f per death); excess deaths above 3,500 m %.0f against the rate below 3,500 m.\n",
            nat$yll, nat$yll / nat$deaths, CF$excess[1]))
