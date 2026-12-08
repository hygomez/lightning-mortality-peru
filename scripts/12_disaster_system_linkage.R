# =============================================================================
# 12_disaster_system_linkage.R  -- Lightning deaths in the disaster system (INDECI)
#                                   against vital registration (SINADEF)
#
# Links, death by death, the fatalities that INDECI/SINPAD attributes to emergencies
# with PELIGRO = "TORMENTA ELECTRICA" (2017-2024) to the validated SINADEF cohort.
#
# The two systems record different things. SINADEF: district of RESIDENCE and date
# of DEATH. INDECI: district and date of the EMERGENCY. An emergency with k
# fatalities contributes k deaths.
#
# Linkage rules (fixed before the analysis was run):
#   R1  same district (6-digit UBIGEO), |date difference| <= 1 day   (main rule)
#   R2  same district, <= 3 days        R3  same district, <= 7 days
#   R4  same province (4 digits), <= 1  R5  same province, <= 7 days (loosest)
# Matching is one to one, by increasing date difference, ties to the earlier
# emergency.
#
# Part B (added AFTER the analysis plan was fixed) looks up, in the complete SINADEF
# file, deaths of any cause registered in the district of each INDECI death that R1
# left unlinked. These are COINCIDENCES by district and date, not identifications:
# INDECI publishes no identity, age or sex. The same search is repeated with the
# dates shifted by -28 and +28 days as control windows.
#
# Also post hoc: the emergencies with deaths of the other 21 hazard categories are
# linked to the cohort with the main rule, with the same control windows, to see
# whether lightning deaths were filed under a category that does not name lightning.
#
# Every output is an aggregate: none carries a district-date pair.
# =============================================================================
options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages("data.table")
suppressPackageStartupMessages(library(data.table))
A1 <- ANALYSIS$start_year; A2 <- ANALYSIS$end_year
if (!file.exists(PATHS$indeci))
  stop("Missing ", PATHS$indeci, ": it is not versioned. Run scripts/01_rebuild_external_inputs_optional.R once.", call. = FALSE)
ind <- fread(PATHS$indeci, colClasses = list(character = c("UBIGEO", "fecha_emergencia")))
ind <- ind[anio %between% c(A1, A2)][, fecha := as.Date(fecha_emergencia, "%d/%m/%Y")]
stopifnot(!anyNA(ind$fecha))
I <- ind[fallecidos > 0][rep(seq_len(.N), fallecidos), .(ubigeo = UBIGEO, fecha)][, id_i := .I]   # one row per death
coh <- as.data.table(readRDS(PATHS$cohort_national))
S <- coh[, .(ubigeo = analysis_ubigeo, fecha = as.Date(analysis_date))][, id_s := .I]
S[, multi := .N > 1, by = .(ubigeo, fecha)]; S[is.na(ubigeo), multi := FALSE]
N_IND <- nrow(I); N_SIN <- nrow(S)
dep_nom <- unique(ind[, .(d2 = substr(UBIGEO, 1, 2), departamento)])[!grepl("PROVINCIAS", departamento)][, .SD[1], by = d2]
alt <- fread(PATHS$altitude, colClasses = list(character = "UBIGEO"))
dep_nom <- rbind(dep_nom, unique(alt[!substr(UBIGEO, 1, 2) %in% dep_nom$d2, .(d2 = substr(UBIGEO, 1, 2), departamento = DEPARTAMEN)])[, .SD[1], by = d2])
dep_nom[d2 == "15", departamento := "LIMA"]

enlazar <- function(nk, w) {
  a <- S[!is.na(ubigeo), .(id_s, key = substr(ubigeo, 1, nk), fs = fecha)]
  b <- I[, .(id_i, key = substr(ubigeo, 1, nk), fi = fecha)]
  p <- merge(a, b, by = "key", allow.cartesian = TRUE)[abs(as.integer(fs - fi)) <= w]
  p[, d := abs(as.integer(fs - fi))]; setorder(p, d, fi, id_s, id_i)
  us <- logical(nrow(S)); ui <- logical(nrow(I))
  for (r in seq_len(nrow(p))) { s <- p$id_s[r]; i <- p$id_i[r]; if (!us[s] && !ui[i]) { us[s] <- TRUE; ui[i] <- TRUE } }
  list(us = us, ui = ui)
}
reglas <- list(R1 = c(6, 1), R2 = c(6, 3), R3 = c(6, 7), R4 = c(4, 1), R5 = c(4, 7))
L <- lapply(reglas, function(r) enlazar(r[1], r[2]))
RES <- rbindlist(lapply(names(L), function(k) { l <- L[[k]]
  data.table(regla = k, territorio = ifelse(reglas[[k]][1] == 6, "district", "province"), ventana_dias = reglas[[k]][2],
             ambos = sum(l$us), solo_sinadef = sum(!l$us), solo_indeci = sum(!l$ui), sinadef_total = N_SIN, indeci_total = N_IND,
             pct_sinadef_en_indeci = 100 * mean(l$us), pct_indeci_en_sinadef = 100 * mean(l$ui)) }))
write_csv_utf8(RES, file.path(PATHS$tables, "31_disaster_linkage_by_rule.csv"))

l <- L$R1
S[, `:=`(m = l$us, anio = year(fecha), d2 = substr(ubigeo, 1, 2))]; I[, `:=`(m = l$ui, anio = year(fecha), d2 = substr(ubigeo, 1, 2))]
cru <- function(by) { a <- S[, .(ambos = sum(m), solo_sinadef = sum(!m), sinadef_total = .N), by = by]
  b <- I[, .(solo_indeci = sum(!m), indeci_total = .N), by = by]
  o <- merge(a, b, by = by, all = TRUE); for (j in names(o)[-1]) set(o, which(is.na(o[[j]])), j, 0L)
  o[, pct_sinadef_en_indeci := ifelse(sinadef_total > 0, 100 * ambos / sinadef_total, NA)]
  o[, razon_indeci_sobre_sinadef := ifelse(sinadef_total > 0, indeci_total / sinadef_total, NA)][] }
AN <- cru("anio")
AN <- rbind(AN, data.table(anio = NA, ambos = sum(AN$ambos), solo_sinadef = sum(AN$solo_sinadef), sinadef_total = sum(AN$sinadef_total),
            solo_indeci = sum(AN$solo_indeci), indeci_total = sum(AN$indeci_total), pct_sinadef_en_indeci = 100 * sum(AN$ambos) / sum(AN$sinadef_total),
            razon_indeci_sobre_sinadef = sum(AN$indeci_total) / sum(AN$sinadef_total)))
AN[, periodo := fifelse(is.na(anio), sprintf("%d-%d", A1, A2), as.character(anio))][, anio := NULL]; setcolorder(AN, "periodo")
write_csv_utf8(AN, file.path(PATHS$tables, "32_disaster_linkage_by_year.csv"))
DE <- merge(cru("d2"), dep_nom, by = "d2", all.x = TRUE)[, departamento := fifelse(is.na(d2), "NO DISTRICT", departamento)][order(-sinadef_total, -indeci_total)]
DE[, d2 := NULL]; setcolorder(DE, "departamento")
stopifnot(sum(DE$sinadef_total) == N_SIN, sum(DE$indeci_total) == N_IND, !anyNA(DE$departamento))
write_csv_utf8(DE, file.path(PATHS$tables, "33_disaster_linkage_by_department.csv"))

# --- Conditions fixed in advance for a two-source capture-recapture estimate ------
m <- sum(l$us)
chap <- function(n1, n2, m) { N <- (n1 + 1) * (n2 + 1) / (m + 1) - 1
  v <- (n1 + 1) * (n2 + 1) * (n1 - m) * (n2 - m) / ((m + 1)^2 * (m + 2)); c(N, N - 1.96 * sqrt(v), N + 1.96 * sqrt(v)) }
c2v <- 100 * mean(L$R5$ui)
dg <- S[!is.na(d2), .(a = sum(m), b = sum(!m)), by = d2][a + b >= 20]
set.seed(20260825L)   # same seed as the permutation tests in 06_spatial_diagnostics.R
p_dep <- fisher.test(as.matrix(dg[, .(a, b)]), simulate.p.value = TRUE, B = 99999)$p.value
p_anio <- fisher.test(as.matrix(S[, .(a = sum(m), b = sum(!m)), by = anio][, .(a, b)]), simulate.p.value = TRUE, B = 99999)$p.value
tm <- S[, .(a = sum(m), b = sum(!m)), by = multi][order(multi)]
p_tam <- fisher.test(as.matrix(tm[, .(a, b)]))$p.value
ch1 <- chap(N_SIN, N_IND, m); m5 <- sum(L$R5$us); ch5 <- chap(N_SIN, N_IND, m5)
CR <- data.table(
  indicator = c("linked_R1", "condition1_linked_at_least_20", "pct_indeci_found_in_sinadef_R5", "condition2_at_least_80pct",
                "departments_tested", "p_homogeneity_departments", "p_homogeneity_years", "condition3_both_p_at_least_0.05",
                "sinadef_single_victim_total", "sinadef_single_victim_linked", "sinadef_multiple_victim_total", "sinadef_multiple_victim_linked",
                "pct_single_victim_linked", "pct_multiple_victim_linked", "p_event_size", "condition4_p_at_least_0.05", "defensible",
                "chapman_R1_N", "chapman_R1_lower", "chapman_R1_upper", "linked_R5", "chapman_R5_N", "chapman_R5_lower", "chapman_R5_upper"),
  value = c(m, m >= 20, c2v, c2v >= 80, nrow(dg), p_dep, p_anio, p_dep >= .05 & p_anio >= .05,
            tm[multi == FALSE, a + b], tm[multi == FALSE, a], tm[multi == TRUE, a + b], tm[multi == TRUE, a],
            100 * tm[multi == FALSE, a / (a + b)], 100 * tm[multi == TRUE, a / (a + b)],
            p_tam, p_tam >= .05, m >= 20 & c2v >= 80 & p_dep >= .05 & p_anio >= .05 & p_tam >= .05, ch1, m5, ch5))
write_csv_utf8(CR, file.path(PATHS$tables, "34_capture_recapture_conditions.csv"))

# --- Part B (post hoc): the INDECI deaths that R1 leaves unlinked ---------------------
sin <- as.data.table(readRDS(PATHS$mortality))
ubc <- safe_col(sin, c("ubigeo_inei", "UBIGEO", "ubigeo"), TRUE); fc <- safe_col(sin, c("fecha", "FECHA", "FECHA.FALLECIMIENTO"), TRUE)
tx <- grep("^DEBIDO", names(sin), value = TRUE, ignore.case = TRUE); cx <- grep("CAUSA.*CIE|CIE.*CAUSA", names(sin), value = TRUE)
sin <- sin[, .(id = ID_PERSONA, ubigeo = trimws(as.character(get(ubc))), fecha = as_date_safe(get(fc)),
               cie = toupper(do.call(paste, mget(cx))), txt = toupper(do.call(paste, mget(tx))))]
sin <- sin[year(fecha) %between% c(A1 - 1, A2 + 1) & !is.na(ubigeo)]
sin[, rayo := grepl("RAYO|FULGUR|ATMOSF|TORMENTA", txt) | grepl("(^| )(X33|T750|T75\\.0)", cie)]
sin[, elec := !rayo & (grepl("ELECTR|DESCARGA", txt) | grepl("(^| )(W8[5-7]|T754|T75\\.4)", cie))]
sin[, quem := !rayo & !elec & (grepl("QUEMADUR", txt) | grepl("(^| )T(2[0-9]|3[01])", cie))]
sin[, ext := grepl("(^| )[STVWXY][0-9]", cie)]
sin[, clase := fifelse(id %in% coh$ID_PERSONA, "A validated cohort, date difference above 1 day",
               fifelse(rayo, "B lightning mentioned, outside the cohort",
               fifelse(elec, "C electrocution, no mention of lightning",
               fifelse(quem, "D burn, no mention of electricity",
               fifelse(ext, "E other external cause", "F non-external causes only")))))]
sin <- sin[!(id %in% coh$ID_PERSONA[l$us])]            # cohort deaths already linked under R1 cannot be reused
solo <- I[m == FALSE, .(id_i, ubigeo, fecha)]
CLASES <- sort(unique(sin$clase)); NADA <- "G no death registered in the district"
clasificar <- function(antes, despues, desfase = 0) {  # one to one, by class priority and date proximity
  cand <- merge(solo[, .(id_i, ubigeo, fi = fecha + desfase)], sin[, .(id, ubigeo, fs = fecha, clase)], by = "ubigeo", allow.cartesian = TRUE)
  cand <- cand[fs >= fi - antes & fs <= fi + despues][, d := abs(as.integer(fs - fi))]
  setorder(cand, clase, d, id_i); res <- setNames(rep(NADA, nrow(solo)), solo$id_i); usados <- character()
  for (r in seq_len(nrow(cand))) { k <- as.character(cand$id_i[r])
    if (res[k] == NADA && !(cand$id[r] %in% usados)) { res[k] <- cand$clase[r]; usados <- c(usados, cand$id[r]) } }
  as.data.table(table(clase = factor(res, c(CLASES, NADA))))
}
vent <- list("days -1 to +1" = c(1, 1), "days -1 to +3" = c(1, 3), "days -1 to +7" = c(1, 7), "days -1 to +30" = c(1, 30))
T1 <- rbindlist(lapply(names(vent), function(v) { w <- vent[[v]]
  a <- clasificar(w[1], w[2]); b <- clasificar(w[1], w[2], -28); c2 <- clasificar(w[1], w[2], 28)
  data.table(ventana = v, clase = a$clase, n = a$N, n_control_minus_28d = b$N, n_control_plus_28d = c2$N) }))
write_csv_utf8(T1, file.path(PATHS$tables, "35_indeci_only_deaths_by_window.csv"))
g <- function(v, cl, col = "n") T1[ventana == v & grepl(paste0("^(", cl, ")"), clase), sum(get(col))]
W7 <- "days -1 to +7"
SUM <- data.table(
  category = c("indeci_only_R1", "no_death_lower_bound_days_-1_to_+30", "no_death_upper_bound_days_-1_to_+7",
               "other_certification_lower_bound_electrocution_days_-1_to_+1", "other_certification_upper_bound_electrocution_or_burn_days_-1_to_+7",
               "other_certification_upper_bound_in_control_minus_28d", "other_certification_upper_bound_in_control_plus_28d",
               "in_validated_cohort_date_difference_2_to_7_days", "lightning_mentioned_outside_cohort_days_-1_to_+7",
               "indeterminate_other_external_days_-1_to_+7", "indeterminate_non_external_days_-1_to_+7", "indeterminate_total_days_-1_to_+7",
               "indeterminate_total_in_control_minus_28d", "indeterminate_total_in_control_plus_28d"),
  n = c(nrow(solo), g("days -1 to +30", "G"), g(W7, "G"), g("days -1 to +1", "C"), g(W7, "C|D"),
        g(W7, "C|D", "n_control_minus_28d"), g(W7, "C|D", "n_control_plus_28d"), g(W7, "A"), g(W7, "B"),
        g(W7, "E"), g(W7, "F"), g(W7, "E|F"), g(W7, "E|F", "n_control_minus_28d"), g(W7, "E|F", "n_control_plus_28d")))
write_csv_utf8(SUM, file.path(PATHS$tables, "36_indeci_only_deaths_summary.csv"))
bin <- function(x, n) { ci <- binom.test(x, n)$conf.int; c(100 * x / n, 100 * ci) }
esc <- function(etq, hallados, perdidos) { z <- bin(hallados, hallados + perdidos)
  data.table(scenario = etq, in_cohort = hallados, certified_otherwise = perdidos, sensitivity_pct = z[1], CI95_lower = z[2], CI95_upper = z[3]) }
SENS <- rbind(
  esc("optimistic: linkage +-7 days; missed = electrocution, days -1 to +1", sum(L$R3$us), g("days -1 to +1", "C")),
  esc("central: linkage +-7 days; missed = electrocution or burn, days -1 to +7", sum(L$R3$us), g(W7, "C|D")),
  esc("pessimistic: linkage +-1 day; missed = any coincident death, days -1 to +7", m, g(W7, "C|D|E|F")))
write_csv_utf8(SENS, file.path(PATHS$tables, "37_case_definition_sensitivity.csv"))

# --- Other hazard categories (added after the plan was fixed) -----------------------
# The registry has no free text, so the reason of each death cannot be read. Check:
# link, with the main rule (same district, +-1 day, one to one), the deaths of the
# emergencies of the other 21 categories to the cohort deaths that R1 left unlinked.
# COINCIDENCES by district and date, not identifications. Controls: the same linkage
# with the dates of the emergencies shifted by -28 and +28 days.
if (!file.exists(PATHS$indeci_other))
  stop("Missing ", PATHS$indeci_other, ": it is not versioned. Run scripts/01_rebuild_external_inputs_optional.R once.", call. = FALSE)
ot <- fread(PATHS$indeci_other, colClasses = list(character = c("UBIGEO", "fecha_emergencia")))[, fecha := as.Date(fecha_emergencia, "%d/%m/%Y")]
stopifnot(!anyNA(ot$fecha), ot[, all(anio %between% c(A1, A2))])
uno_a_uno <- function(a, b, shift = 0L) {   # a: cohort deaths (id_s, ubigeo, fecha); b: registry deaths (id_i, ubigeo, fecha, peligro)
  p <- merge(a[, .(id_s, ubigeo, fs = fecha)], b[, .(id_i, ubigeo, fi = fecha + shift, peligro)], by = "ubigeo", allow.cartesian = TRUE)
  p <- p[abs(as.integer(fs - fi)) <= 1L]; if (!nrow(p)) return(p[, .(n = .N), by = peligro])
  p[, d := abs(as.integer(fs - fi))]; setorder(p, d, fi, id_s, id_i); us <- ui <- character(0); keep <- logical(nrow(p))
  for (r in seq_len(nrow(p))) { s <- as.character(p$id_s[r]); i <- as.character(p$id_i[r])
    if (!(s %in% us) && !(i %in% ui)) { us <- c(us, s); ui <- c(ui, i); keep[r] <- TRUE } }
  p[keep, .(n = .N), by = peligro] }
IO <- ot[fallecidos > 0][rep(seq_len(.N), fallecidos), .(ubigeo = UBIGEO, fecha, peligro)][, id_i := .I]
libres <- S[!is.na(ubigeo) & !m, .(id_s, ubigeo, fecha)]; todas <- S[!is.na(ubigeo), .(id_s, ubigeo, fecha)]
IT <- I[, .(id_i, ubigeo, fecha, peligro = "TORMENTA ELECTRICA")]
cnt <- function(z, k) { o <- z$n[match(k, z$peligro)]; o[is.na(o)] <- 0L; as.integer(o) }
OC <- ot[, .(emergencies = .N, emergencies_with_deaths = sum(fallecidos > 0), deaths = sum(fallecidos)), by = .(hazard_category = peligro)]
OC[, `:=`(cohort_deaths_coinciding = cnt(uno_a_uno(libres, IO), hazard_category), control_minus_28d = cnt(uno_a_uno(libres, IO, -28L), hazard_category),
          control_plus_28d = cnt(uno_a_uno(libres, IO, 28L), hazard_category), cohort_deaths_eligible = "not linked to an electrical-storm emergency under R1")]
OC <- rbind(data.table(hazard_category = "TORMENTA ELECTRICA", emergencies = nrow(ind), emergencies_with_deaths = ind[fallecidos > 0, .N], deaths = N_IND,
                       cohort_deaths_coinciding = cnt(uno_a_uno(todas, IT), "TORMENTA ELECTRICA"), control_minus_28d = cnt(uno_a_uno(todas, IT, -28L), "TORMENTA ELECTRICA"),
                       control_plus_28d = cnt(uno_a_uno(todas, IT, 28L), "TORMENTA ELECTRICA"), cohort_deaths_eligible = "all"),
            OC[order(-cohort_deaths_coinciding, -deaths, hazard_category)])
stopifnot(OC[1, cohort_deaths_coinciding] == m, nrow(OC) == 22L)
write_csv_utf8(OC, file.path(PATHS$tables, "47_other_hazard_categories_check.csv"))
ex <- OC[-1][cohort_deaths_coinciding > pmax(control_minus_28d, control_plus_28d), sum(cohort_deaths_coinciding)]
OS <- data.table(definition = c("main: electrical-storm emergencies", "sensitivity: plus the coincident deaths of other categories"),
                 ambos = c(m, m + ex), solo_sinadef = c(N_SIN - m, N_SIN - m - ex), solo_indeci = sum(!l$ui), sinadef_total = N_SIN, indeci_total = c(N_IND, N_IND + ex))
OS[, `:=`(pct_sinadef_en_indeci = 100 * ambos / sinadef_total, razon_indeci_sobre_sinadef_pct = 100 * indeci_total / sinadef_total)]
write_csv_utf8(OS, file.path(PATHS$tables, "48_disaster_linkage_other_categories_sensitivity.csv"))

cat(sprintf("Disaster-system linkage (R1): %d in both, %d SINADEF only, %d INDECI only; capture-recapture defensible: %s.\n",
            m, sum(!l$us), sum(!l$ui), ifelse(CR[indicator == "defensible", value] == 1, "yes", "no")))
