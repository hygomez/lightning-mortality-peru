options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT)

# Orden de dependencias (v2.0.0):
#   01 cohorte -> 02 analisis principal -> 03 mapa
#   06 diagnostico espacial   (usa la cohorte y las proyecciones)
#   07 especificaciones       (produce 20_mfr_auditable_lod.csv)
#   09 figuras del manuscrito (CONSUME la tabla 20, por eso va despues de 07)
#   08 comprobaciones terminales
#   10 diagnostico celda-poligono (tabla 29) y 11 modelo a nivel de evento (tabla 30)
#   12 a 15 enriquecimiento    (tablas 31 a 46, figuras 5 y 6; 13 lee la tabla 15 y la 23)
#   04 control de calidad     (exige que las figuras ya existan)
#   05 exportacion publica
source("scripts/01_build_validated_cohort.R")
source("scripts/02_run_analysis.R")
tryCatch(source("scripts/03_make_district_map.R"),
         error = function(e) message("Map warning: ", conditionMessage(e)))
source("scripts/06_spatial_diagnostics.R")
source("scripts/07_sensitivity_specifications.R")
source("scripts/09_figures_manuscript.R")
source("scripts/08_terminal_checks.R")
# Added after v2.0.0: two descriptive tables that the manuscript cites and that no
# script in the pipeline produced (tables 29 and 30). They run before the quality
# control so that its table-coverage check sees them.
source("scripts/10_grid_cell_diagnostics.R")
source("scripts/11_event_level_model.R")
# Enrichment analyses (tables 31 to 46, manuscript figures 5 and 6): comparison with
# the disaster-reporting system, adjustment for district vulnerability, years of life
# lost and excess deaths. Their public inputs are versioned in data/processed/;
# 01_rebuild_external_inputs_optional.R rebuilds them from the original sources.
source("scripts/12_disaster_system_linkage.R")
source("scripts/13_vulnerability_adjustment.R")
source("scripts/14_burden_yll_excess_deaths.R")
source("scripts/15_figures_enrichment.R")
source("scripts/04_quality_control.R")
source("scripts/05_export_public_release.R")

# Nothing in the repository should go unexercised. Nine defects found on
# 2026-09-01 shared one cause: run_all.R ran 58 % of the executable files, and
# what it did not run had never been executed at all -- including the script that
# builds the public package and the one that seals the environment. See REP-017.
#
# The three steps below close that gap. They run last because they describe or
# verify the run rather than produce it: the tests are independent of the data,
# and the metadata and lockfile must reflect the repository in its final state.
source("tests/test_case_definition.R")
source("scripts/90_finalize_metadata.R")
source("scripts/99_freeze_environment.R")

cat("\nCOMPLETE: numerical QC passed and the public aggregate release was created.\n")
