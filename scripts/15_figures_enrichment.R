# =============================================================================
# 15_figures_enrichment.R  -- Manuscript figures 5 and 6
#
#   Fig5  Deaths recorded by the disaster system (INDECI) as a percentage of the
#         lightning deaths in vital registration (SINADEF), by department.
#   Fig6  Rate ratio per doubling of altitude in the three models, with Conley 95 %
#         intervals, and the range of the adjusted estimate across the sensitivity
#         analyses.
#
# Same conventions as 09_figures_manuscript.R: no caption inside the image, width
# 174 mm, TIFF at 1200 dpi (LZW) and EPS. A 600 dpi PNG is written as well.
# =============================================================================
options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages("data.table")
suppressPackageStartupMessages(library(data.table))
OUT <- file.path(PATHS$figures, "manuscript"); dir.create(OUT, recursive = TRUE, showWarnings = FALSE)
MM <- function(mm) mm / 25.4; ANCHO_MAX_MM <- 174; AZUL <- "#1F77B4"; NARANJA <- "#FF7F0E"
render <- function(base, ancho_mm, alto_mm, dibujar) {
  w <- MM(ancho_mm); h <- MM(alto_mm)
  tiff(file.path(OUT, paste0(base, ".tif")), width = w, height = h, units = "in", res = 1200, compression = "lzw", type = "cairo", bg = "white")
  dibujar(); dev.off()
  png(file.path(OUT, paste0(base, ".png")), width = w, height = h, units = "in", res = 600, type = "cairo", bg = "white")
  dibujar(); dev.off()
  setEPS(); postscript(file.path(OUT, paste0(base, ".eps")), width = w, height = h, paper = "special", horizontal = FALSE, onefile = FALSE)
  dibujar(); dev.off()
  cat(sprintf("  %s.tif / .png / .eps  (%.0f x %.0f mm)\n", base, ancho_mm, alto_mm))
}

# --- Figure 5 -------------------------------------------------------------------
MIN_SINADEF <- 5L       # departments with fewer registered deaths are not drawn: the percentage is unstable
DE <- fread(file.path(PATHS$tables, "33_disaster_linkage_by_department.csv"))
NAT <- fread(file.path(PATHS$tables, "32_disaster_linkage_by_year.csv"))[grepl("-", periodo)]
F5 <- DE[sinadef_total >= MIN_SINADEF & departamento != "NO DISTRICT"][order(sinadef_total)]
F5[, pct := 100 * indeci_total / sinadef_total]
nombre <- function(x) { x <- tools::toTitleCase(tolower(x)); x <- sub(" De ", " de ", x)
  x <- sub("^Apurimac$", "Apurímac", x); x <- sub("^Huanuco$", "Huánuco", x); x <- sub("^Ancash$", "Áncash", x); sub("^Junin$", "Junín", x) }
fig5 <- function() {
  par(mar = c(4.0, 7.4, 0.5, 4.6), mgp = c(2.6, 0.6, 0), cex.axis = 0.75, cex.lab = 0.85, tcl = -0.25, las = 1, yaxs = "i", bty = "l")
  xmax <- max(F5$pct) * 1.12
  b <- barplot(F5$pct, horiz = TRUE, names.arg = nombre(F5$departamento), xlim = c(0, xmax), col = AZUL, border = "black", space = 0.45,
               xlab = "Deaths in INDECI as a percentage of deaths in SINADEF", axes = FALSE)
  grid(nx = NULL, ny = NA, col = "grey88", lty = 1, lwd = 0.5)
  barplot(F5$pct, horiz = TRUE, col = AZUL, border = "black", space = 0.45, axes = FALSE, add = TRUE, names.arg = NA)
  axis(1, lwd = 0.7, lwd.ticks = 0.7)
  nat <- 100 * NAT$indeci_total / NAT$sinadef_total
  abline(v = nat, lty = 2, lwd = 0.9, col = NARANJA)
  text(F5$pct, b, sprintf("%d / %d", F5$indeci_total, F5$sinadef_total), pos = 4, offset = 0.3, cex = 0.7, xpd = TRUE)
  # The label sits beside the line at the height of a department with no INDECI deaths, where the row is empty.
  text(nat, b[which(F5$pct == 0)[1]], sprintf("National %.1f%%", nat), pos = 4, offset = 0.3, cex = 0.7, col = NARANJA)
}
cat("Figure 5: disaster-system capture by department\n"); render("Fig5", ANCHO_MAX_MM, 110, fig5)

# --- Figure 6 -------------------------------------------------------------------
SQ <- fread(file.path(PATHS$tables, "39_vulnerability_model_sequence.csv"))
RG <- fread(file.path(PATHS$tables, "43_vulnerability_attenuation_range.csv")); rg <- setNames(RG$value, RG$indicator)
F6 <- SQ[grepl("^M0:|^M1:|^M3:", model)]; stopifnot(nrow(F6) == 3L)
etq <- c("Altitude only", "Altitude + flash density", "Altitude + flash density\n+ district vulnerability")
fig6 <- function() {
  par(mar = c(4.0, 11.2, 0.5, 6.4), mgp = c(2.6, 0.6, 0), cex.axis = 0.75, cex.lab = 0.85, tcl = -0.25, las = 1, bty = "l")
  y <- c(4, 3, 2); ys <- 1
  plot(NA, xlim = c(1, 30), ylim = c(0.5, 4.5), log = "x", axes = FALSE, xlab = "Mortality rate ratio per doubling of altitude (95% CI)", ylab = "")
  abline(v = c(2, 5, 10, 20), col = "grey88", lwd = 0.5); abline(v = 1, lty = 2, lwd = 0.9)
  axis(1, at = c(1, 2, 5, 10, 20), lwd = 0.7, lwd.ticks = 0.7)
  segments(F6$CI95_lower, y, F6$CI95_upper, y, lwd = 1.3)
  points(F6$rate_ratio, y, pch = 22, bg = AZUL, col = "black", cex = 1.5)
  rect(rg["RR_M3_min_all_sensitivities_except_S4"], ys - 0.13, rg["RR_M3_max_all_sensitivities_except_S4"], ys + 0.13, col = NARANJA, border = "black", lwd = 0.7)
  axis(2, at = c(y, ys), labels = c(etq, "Range of adjusted estimates\nin sensitivity analyses"), tick = FALSE, cex.axis = 0.75, line = -0.4)
  txt <- c(sprintf("%.2f (%.2f–%.2f)", F6$rate_ratio, F6$CI95_lower, F6$CI95_upper),
           sprintf("%.2f–%.2f", rg["RR_M3_min_all_sensitivities_except_S4"], rg["RR_M3_max_all_sensitivities_except_S4"]))
  mtext(txt, side = 4, at = c(y, ys), line = 0.4, cex = 0.7, las = 1)
}
cat("Figure 6: altitude gradient before and after adjustment\n"); render("Fig6", ANCHO_MAX_MM, 80, fig6)
