# =============================================================================
# 10_grid_cell_diagnostics.R  -- Grid-cell diagnostics of the flash-density grid
#
# Reproduces, from inputs distributed in this repository, six descriptive figures
# that the manuscript reports about the mismatch between the 0.1-degree LIS/OTD
# grid and the district polygons (Methods 2.5 and Limitations):
#
#   - districts containing at least one grid-cell centre, and containing none;
#   - districts smaller than one 0.1-degree cell;
#   - variance of district flash density in small versus large districts of the
#     high-Andean stratum.
#
# Up to v2.0.0 these figures came from a Python diagnostic that read the raster and
# was never part of the pipeline. None of them depends on the raster VALUES: they
# depend only on the GEOMETRY of the grid, which is declared below, and on the
# district polygons. The raster itself is therefore not needed.
#
# Nothing here is an input to another script: the figures are descriptive.
# =============================================================================

options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages(c("data.table", "sf"))
suppressPackageStartupMessages({library(data.table); library(sf)})

A1 <- ANALYSIS$start_year; A2 <- ANALYSIS$end_year

# Geometry of the climatological grid as cropped to Peru: 0.1-degree cells whose
# edges fall on multiples of 0.1 degree (origin 0, 0), 140 x 190 cells covering
# longitude -82 to -68 and latitude -19 to 0. Cell centres are therefore at
# -81.95, -81.85, ... and -18.95, -18.85, ...
GRID_RES  <- 0.1
GRID_XMIN <- -82; GRID_XMAX <- -68
GRID_YMIN <- -19; GRID_YMAX <- 0

# Area of a 0.1-degree cell at a given latitude (km2), and the single threshold
# used for the variance comparison: the median cell area over Peruvian districts.
cell_area_km2 <- function(lat) (GRID_RES * 110.574) * (GRID_RES * 111.320 * cos(lat * pi / 180))
CELL_KM2_MEDIAN <- 120.5

alt <- fread(PATHS$altitude,   colClasses = list(character = "UBIGEO"))
pob <- fread(PATHS$population, colClasses = list(character = "UBIGEO"))
den <- fread(PATHS$density,    colClasses = list(character = "UBIGEO"))

# Same district panel as the models: 1,891 districts.
pyd <- pob[anio %between% c(A1, A2), .(py = sum(poblacion, na.rm = TRUE)), by = UBIGEO]
M <- merge(alt[, .(UBIGEO, altitud)], pyd, by = "UBIGEO")
M <- merge(M, den[, .(UBIGEO, densidad, area_km2)], by = "UBIGEO")
M <- M[!is.na(altitud) & py > 0 & !is.na(densidad) & altitud > 0]
M[, estrato := altitude_stratum(altitud, ANALYSIS$altitude_breaks, ANALYSIS$altitude_labels)]

# Planar geometry in longitude/latitude, which is the centre-in-polygon semantics
# under which the published district densities were extracted.
suppressMessages(sf_use_s2(FALSE))
g <- st_read(PATHS$districts_gpkg, quiet = TRUE)
g$UBIGEO <- substr(as.character(g$UBIGEO), 1, 6)
g <- st_make_valid(g[g$UBIGEO %in% M$UBIGEO, "UBIGEO"])

xs <- seq(GRID_XMIN + GRID_RES/2, GRID_XMAX - GRID_RES/2, by = GRID_RES)
ys <- seq(GRID_YMIN + GRID_RES/2, GRID_YMAX - GRID_RES/2, by = GRID_RES)
centres <- st_as_sf(expand.grid(x = xs, y = ys), coords = c("x", "y"), crs = st_crs(g))
hits <- suppressMessages(st_intersects(g, centres))
cells <- data.table(UBIGEO = g$UBIGEO, n_cells = lengths(hits))

lat <- suppressWarnings(st_coordinates(st_centroid(st_geometry(g)))[, 2])
cells[, cell_km2 := cell_area_km2(lat)]
M <- merge(M, cells, by = "UBIGEO")
stopifnot(nrow(M) == nrow(cells))

n <- nrow(M)
with_centre <- M[n_cells > 0, .N]
no_centre   <- M[n_cells == 0, .N]
smaller     <- M[area_km2 < cell_km2, .N]
H <- M[estrato == ">3500"]
var_small <- H[area_km2 <  CELL_KM2_MEDIAN, var(densidad)]
var_large <- H[area_km2 >= CELL_KM2_MEDIAN, var(densidad)]

OUT <- data.table(
  indicator = c("districts", "districts_with_cell_centre", "districts_without_cell_centre",
                "pct_districts_without_cell_centre", "districts_smaller_than_cell",
                "pct_districts_smaller_than_cell", "high_andean_small_districts",
                "high_andean_large_districts", "high_andean_density_variance_small",
                "high_andean_density_variance_large", "variance_ratio_large_over_small"),
  value = c(n, with_centre, no_centre, round(100 * no_centre / n, 4), smaller,
            round(100 * smaller / n, 4), H[area_km2 < CELL_KM2_MEDIAN, .N],
            H[area_km2 >= CELL_KM2_MEDIAN, .N], round(var_small, 4), round(var_large, 4),
            round(var_large / var_small, 4)),
  description = c(
    "Districts in the analysis panel",
    "Districts containing at least one 0.1-degree grid-cell centre",
    "Districts containing no grid-cell centre",
    "Percentage of districts containing no grid-cell centre",
    "Districts whose area is smaller than one 0.1-degree cell at their latitude",
    "Percentage of districts smaller than one cell",
    "High-Andean districts (>3500 m) smaller than 120.5 km2",
    "High-Andean districts (>3500 m) of 120.5 km2 or more",
    "Variance of district flash density, high-Andean districts smaller than 120.5 km2",
    "Variance of district flash density, high-Andean districts of 120.5 km2 or more",
    "Variance ratio, large over small high-Andean districts"))
write_csv_utf8(OUT, file.path(PATHS$tables, "29_grid_cell_diagnostics.csv"))

cat(sprintf("Grid-cell diagnostics: %d districts; %d with a cell centre, %d without (%.1f %%); %d smaller than a cell (%.1f %%).\n",
            n, with_centre, no_centre, 100 * no_centre / n, smaller, 100 * smaller / n))
cat(sprintf("High-Andean density variance: %.2f (small, n = %d) versus %.2f (large, n = %d).\n",
            var_small, H[area_km2 < CELL_KM2_MEDIAN, .N], var_large, H[area_km2 >= CELL_KM2_MEDIAN, .N]))
