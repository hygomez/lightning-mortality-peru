# =============================================================================
# 01_rebuild_external_inputs_optional.R  -- Third-party inputs of scripts 12 to 15
#
# run_all.R does not call it. It fetches the files listed in data/external/MANIFEST.csv
# (skipping those already present), verifies their SHA-256 and builds:
#
#   data/processed/indeci_tormenta_electrica.csv   INDECI/SINPAD emergencies with
#       PELIGRO = "TORMENTA ELECTRICA", one row per emergency, all years in the file;
#   data/processed/indeci_otras_categorias.csv     emergencies of the other 21 hazard
#       categories, 2017-2024, one row per emergency;
#   data/processed/tabla_vida_oms_peru_2019.csv    WHO life table for Peru, 2019;
#   data/processed/vulnerabilidad_distrital.csv    district covariates from the 2017
#       National Census (housing, populated places, urban/rural population,
#       employment by branch) and the 2018 poverty map.
#
# REQUIRED ONCE after cloning: the first three files are NOT versioned (the INDECI files
# hold the district and date of each emergency, and the licence of the WHO data was
# not verified), so scripts 12 and 14 need this script to have been run. Their two
# sources (27 MB and 34 KB) download automatically. The last file IS versioned; it is
# rebuilt only when its 57 sources are present or downloadable, and otherwise the
# versioned copy is kept.
#
# All of these are public aggregate or event-level administrative data.
# =============================================================================
options(stringsAsFactors = FALSE, warn = 1)
source("R/functions.R")
ROOT <- repo_root(); setwd(ROOT); source("config/config.R")
ensure_packages(c("data.table", "readxl", "jsonlite", "digest", "zoo"))
suppressPackageStartupMessages({library(data.table); library(readxl)})
EXT <- PATHS$external
MAN <- fread(file.path(EXT, "MANIFEST.csv"))
manual <- function(u) !grepl("\\.(csv|xlsx|json)$|ghoapi", u) | grepl("gob.pe/institucion|/dataset/", u)
# The WHO API returns the same values with different row ids on every call, so its
# file is not byte-stable: its checksum is taken over the content (sex, age group,
# value), sorted. Every other file is hashed as it is.
file_hash <- function(f) {
  if (!grepl("who_gho_.*\\.json$", f)) return(digest::digest(f, algo = "sha256", file = TRUE))
  v <- jsonlite::fromJSON(f)$value
  digest::digest(paste(sort(sprintf("%s,%s,%.10f", v$Dim1, v$Dim2, v$NumericValue)), collapse = "\n"),
                 algo = "sha256", serialize = FALSE)
}
fetch <- function(M) {
  for (i in seq_len(nrow(M))) {
    f <- file.path(EXT, M$file[i]); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
    if (!file.exists(f)) {
      if (manual(M$url[i]))
        stop("Download by hand (the manifest gives a landing page, not a file): ", M$file[i], " <- ", M$url[i], call. = FALSE)
      download.file(URLencode(M$url[i]), f, mode = "wb", quiet = TRUE)
    }
    if (file_hash(f) != M$sha256[i])
      stop("Checksum differs from MANIFEST.csv (the source may have been updated): ", M$file[i], call. = FALSE)
  }
  cat(sprintf("External inputs: %d files verified against MANIFEST.csv\n", nrow(M)))
}

num <- function(x) suppressWarnings(as.numeric(gsub("[^0-9.]", "", x)))
xl <- function(f, ...) suppressMessages(as.data.table(read_excel(f, col_names = FALSE, col_types = "text", ...)))
norm <- function(x) { x <- toupper(iconv(x, to = "ASCII//TRANSLIT")); x <- gsub("[^A-Z0-9 ]", " ", x); trimws(gsub(" +", " ", x)) }

# --- 1. INDECI ----------------------------------------------------------------
fetch(MAN[startsWith(file, "indeci/BD_")])
x <- fread(file.path(EXT, "indeci/BD_2003-2025_EMERGENCIAS.csv"), sep = ";", encoding = "Latin-1", colClasses = "character")
setnames(x, c(1, 2, 3, 5, 6), c("codigo_sinpad", "fecha", "anio", "UBIGEO", "departamento"))
t <- x[PELIGRO == "TORMENTA ELECTRICA", .(codigo_sinpad, fecha_emergencia = fecha, anio = as.integer(anio), UBIGEO,
        departamento = toupper(iconv(departamento, "latin1", "ASCII//TRANSLIT")),
        fallecidos = as.integer(FALLECIDOS), lesionados = as.integer(LESIONADOS), desaparecidos = as.integer(DESAPARECIDOS))]
# Dates are DD/MM/YYYY up to 2024; the 2025 rows of the source use MM/DD/YY and are kept as text.
stopifnot(t[anio %between% c(2017, 2024), .N] == 379L, t[anio %between% c(2017, 2024), sum(fallecidos)] == 69L)
write_csv_utf8(t[order(anio, UBIGEO, codigo_sinpad)], PATHS$indeci)
# Emergencies of every other hazard category, 2017-2024, for the check of script 12 on
# deaths that the registry may have filed under a category that does not name lightning.
o <- x[PELIGRO != "TORMENTA ELECTRICA" & as.integer(anio) %between% c(2017, 2024),
       .(codigo_sinpad, fecha_emergencia = fecha, anio = as.integer(anio), UBIGEO,
         peligro = toupper(sub("^z", "", iconv(PELIGRO, "latin1", "ASCII//TRANSLIT"))), fallecidos = as.integer(FALLECIDOS))]
stopifnot(uniqueN(o$peligro) == 21L, !anyNA(o$fallecidos), nrow(o) == 63497L, sum(o$fallecidos) == 984L)
write_csv_utf8(o[order(anio, UBIGEO, codigo_sinpad)], PATHS$indeci_other)

# --- 2. WHO life table ----------------------------------------------------------
fetch(MAN[startsWith(file, "oms/")])
lt <- as.data.table(jsonlite::fromJSON(file.path(EXT, "oms/who_gho_ex_PER_2019.json"))$value)[, .(sexo = Dim1, g = Dim2, ex = NumericValue)]
lt[, edad_inicio := fifelse(grepl("PLUS", g), 85, as.numeric(sub("AGEGROUP_YEARS([0-9]+).*", "\\1", g)))]
lt <- dcast(lt, edad_inicio ~ sexo, value.var = "ex"); setnames(lt, c("edad_inicio", "ex_ambos", "ex_mujeres", "ex_hombres"))
stopifnot(nrow(lt) == 19L); write_csv_utf8(lt, PATHS$life_table)
cat("Rebuilt: indeci_tormenta_electrica.csv, indeci_otras_categorias.csv, tabla_vida_oms_peru_2019.csv\n")

# --- 3. District covariates ----------------------------------------------------
VM <- MAN[!startsWith(file, "indeci/") & !startsWith(file, "oms/")]
if (any(manual(VM$url) & !file.exists(file.path(EXT, VM$file)))) {
  cat("vulnerabilidad_distrital.csv: sources that need a manual download are absent; the versioned copy is kept.\n")
} else {
fetch(VM)
leer <- function(f, cols, nombres) { a <- xl(file.path(EXT, "censo2017_vivienda", f)); a <- a[grepl("^[0-9]{6}$", ...1)]
  o <- a[, c(1, cols), with = FALSE]; setnames(o, c("UBIGEO", nombres)); for (n in nombres) o[, (n) := as.numeric(get(n))]; o[] }
par <- leer("c0103.xlsx", c(5, 6, 8), c("viv_paredes", "pared_noble", "pared_adobe_tapia"))
tec <- leer("c0105.xlsx", c(5, 10), c("viv_techos", "techo_precario"))
ele <- leer("c0204.xlsx", c(5, 8), c("viv_alumbrado", "sin_alumbrado"))
ref <- xl(file.path(EXT, "censo2017_vivienda/c0103.xlsx"))[grepl("^[0-9]{6}$", ...1), 1:4]
setnames(ref, c("UBIGEO", "d", "p", "n")); ref[, `:=`(kd = norm(d), kp = norm(p), kn = norm(n))]
ref[grepl("CALLAO", kd), `:=`(kd = "CALLAO", kp = "CALLAO")]
stopifnot(nrow(ref) == 1874L)
# Populated places (one sheet per department; 6-digit rows are districts, 4-digit rows are places;
# province rows also carry a 4-digit code and are dropped by their label).
cc <- rbindlist(lapply(list.files(file.path(EXT, "censo2017_ccpp"), "\\.xlsx$", full.names = TRUE), function(f) {
  a <- xl(f)[, 1:5]; setnames(a, c("cod", "nombre", "region", "alt", "pob"))
  a[, dist := fifelse(grepl("^[0-9]{6}$", cod), cod, NA_character_)][, dist := zoo::na.locf(dist, na.rm = FALSE)]
  a[grepl("^[0-9]{4}$", cod) & !is.na(dist) & !grepl("^PROVINCIA ", nombre), .(UBIGEO = dist, pob = num(pob))] }))
stopifnot(nrow(cc) == 94922L)
cp <- cc[, .(n_ccpp = .N, tam_medio_ccpp = mean(pob, na.rm = TRUE),
             pob_ccpp = sum(pob, na.rm = TRUE), pob_ccpp_menor_2000 = sum(pob[pob < 2000], na.rm = TRUE)), by = UBIGEO]
# The population and employment tables carry names, not codes. They are matched to the housing annex by
# normalised department, province and district name; five spellings that differ between publications of
# the same census are mapped explicitly (each is the only unmatched district of its province).
ALIAS <- c("SAN FRANCISCO DE DAGUAS" = "S FRANCISCO DE DAGUAS", "SAN FRANCISCO DEL YESO" = "SAN FRANCISCO DE YESO",
           "CRNL GREGORIO ALBARRACIN LANCHIPA" = "CORONEL GREGORIO ALBARRACIN LANCHIPA", "SANTA CRUZ DE TOLED" = "SANTA CRUZ DE TOLEDO")
empalmar <- function(D) {
  D[, `:=`(kd = norm(sub("^DEPARTAMENTO( DE)? ", "", dep)), kp = norm(sub("^PROVINCIA( DE)? ", "", prov)), kn = norm(dist))]
  D[lima == TRUE, kd := "LIMA"]; D[callao == TRUE, `:=`(kd = "CALLAO", kp = "CALLAO")]
  D[kn %in% names(ALIAS), kn := ALIAS[kn]]; D[kn == "SAN PEDRO DE LARAOS" & kp == "HUAROCHIRI", kn := "LARAOS"]
  M <- merge(D, ref[, .(UBIGEO, kd, kp, kn)], by = c("kd", "kp", "kn"), all.x = TRUE)
  if (M[is.na(UBIGEO), .N]) { print(M[is.na(UBIGEO), .(kd, kp, kn)]); print(ref[!UBIGEO %in% M$UBIGEO, .(UBIGEO, kd, kp, kn)]); stop("unmatched districts") }
  stopifnot(uniqueN(M$UBIGEO) == 1874L, nrow(M) == 1874L); M }
bloques <- function(a) { a <- a[!is.na(l)]; a[, l := trimws(l)]
  a[, dep := fifelse(grepl("^DEPARTAMENTO |^PROV\\. CONST", l), l, NA_character_)][, dep := zoo::na.locf(dep, na.rm = FALSE)]
  a[, prov := fifelse(grepl("^PROVINCIA |^PROV\\. CONST", l), l, NA_character_)][, prov := zoo::na.locf(prov, na.rm = FALSE)]; a }
# Urban and rural population (Resultados Definitivos, Cuadro 1; urban = populated places of 2,000 or more).
a <- xl(file.path(EXT, "censo2017_poblacion/Lib1544_00TOMO_01.xlsx"), sheet = "POB1")[, c(1, 2, 5, 8)]; setnames(a, c("l", "tot", "urb", "rur"))
a <- bloques(a)[grepl("^DISTRITO ", l)]
n0 <- function(z) { v <- suppressWarnings(as.numeric(trimws(z))); fifelse(is.na(v), 0, v) }
RU <- empalmar(a[, .(dep, prov, dist = sub("^DISTRITO ", "", l), pob_censada = n0(tot), pob_urbana = n0(urb), pob_rural = n0(rur),
                     lima = grepl("LIMA", dep), callao = grepl("CALLAO", dep) | grepl("CALLAO", prov))])
stopifnot(RU[, all(pob_censada == pob_urbana + pob_rural)], sum(RU$pob_censada) == 29381884, sum(RU$pob_urbana) == 23311893)
# Employed population by branch (Cuadro 11 of each departmental volume).
uno <- function(f) { h <- NA
  for (s in excel_sheets(f)) { z <- xl(f, sheet = s, n_max = 1); if (nrow(z) && grepl("CUADRO N. 11:", z[[1]][1])) { h <- s; break } }
  if (is.na(h)) stop("no Cuadro 11 in ", f)
  a <- xl(f, sheet = h)[, 1:2]; setnames(a, c("l", "t")); a <- bloques(a)
  a[, b := cumsum(grepl("^(DEPARTAMENTO|PROVINCIA|DISTRITO|URBANA|RURAL|Hombres|Mujeres|PROV\\.)", l))]
  d <- a[, .(cab = l[1], total = t[1], agro = { k <- which(grepl("^Agricultura, ganader", l)); if (length(k)) t[k[1]] else "0" },
             dep = dep[1], prov = prov[1]), by = b][grepl("^DISTRITO ", cab)]
  d[, .(dep, prov, dist = sub("^DISTRITO ", "", cab), pea_ocupada = num(total), pea_agro = fifelse(is.na(num(agro)), 0, num(agro)),
        lima = grepl("Lib162[01]", f), callao = grepl("Lib1612", f))] }
AG <- empalmar(rbindlist(lapply(list.files(file.path(EXT, "censo2017_pea"), "\\.xlsx$", full.names = TRUE), uno)))
stopifnot(sum(AG$pea_ocupada) == 12305718, sum(AG$pea_agro) == 2344298)
# Poverty map 2018: only the 95 % interval is published; its midpoint is stored.
pz <- xl(file.path(EXT, "pobreza2018/Anexo_Estadistico_MapaPobreza2018.xlsx"), sheet = "Anexo1")
pz <- pz[grepl("^[0-9]{6}$", ...1), .(UBIGEO = ...1, pobreza_ic_inf = as.numeric(...6), pobreza_ic_sup = as.numeric(...7))]
V <- Reduce(function(x, y) merge(x, y, by = "UBIGEO", all.x = TRUE),
            list(ref[, .(UBIGEO, departamento = d, provincia = p, distrito = n)], par, tec, ele, cp,
                 RU[, .(UBIGEO, pob_censada, pob_urbana, pob_rural)], AG[, .(UBIGEO, pea_ocupada, pea_agro)], pz))
stopifnot(nrow(V) == 1874L)
write_csv_utf8(V[order(UBIGEO)], PATHS$vulnerability)
cat("Rebuilt: vulnerabilidad_distrital.csv\n")
}
