# Version 2.1.0 - comparison with disaster reporting, district vulnerability, burden

Additive release. **No previously published figure changes.** The case definition, the
manual adjudication and the validated cohort are those of 2.0.0: 593 national deaths,
591 with district and altitude, 510 above 3,500 m. The public tables 01 to 28 are
identical to the 2.0.0 outputs, and quality control passes the same 65 checks.

## Added

- **Comparison with the disaster registry** (`scripts/12_disaster_system_linkage.R`,
  tables 31 to 37). Death-by-death linkage of the INDECI/SINPAD "tormenta electrica"
  fatalities to the validated SINADEF cohort by district and date, under five rules;
  cross-tabulations by year and by department; the four conditions fixed in advance
  for a two-source capture-recapture estimate, three of which fail, so that no total
  is estimated; and a post hoc classification of the deaths recorded only in the
  disaster registry, with control windows. Aggregates only: no district-date pair of
  either registry is published.
- **District vulnerability** (`scripts/13_vulnerability_adjustment.R`, tables 38 to
  44). The altitude models refitted with housing and settlement covariates of the 2017
  National Census, with Conley standard errors, attenuation of the altitude
  coefficient with a province-cluster bootstrap, and the sensitivity analyses.
- **Burden** (`scripts/14_burden_yll_excess_deaths.R`, tables 45 and 46). Years of
  life lost by altitude stratum (WHO life table for Peru, 2019) and excess deaths above
  3,500 m against the rate below that elevation and against the national rate.
- **Figures 5 and 6** (`scripts/15_figures_enrichment.R`): deaths in the disaster
  registry as a percentage of those in the death registry, by department; and the
  rate ratio per doubling of altitude in the three nested models.
- **Descriptive tables 29 and 30** (`scripts/10_grid_cell_diagnostics.R`,
  `scripts/11_event_level_model.R`): grid-cell diagnostics and the event-level model,
  so that every figure of the manuscript is traceable to a script.
- **Inputs.** `data/processed/vulnerabilidad_distrital.csv` (district covariates of
  the 2017 National Census and the 2018 poverty map) is versioned. The INDECI
  emergency file and the WHO life table are **not versioned**:
  `scripts/01_rebuild_external_inputs_optional.R` builds them from their sources and
  must be run once after cloning (two downloads, 27 MB and 34 KB). All 60 third-party
  source files are listed, with URL, size and SHA-256, in `data/external/MANIFEST.csv`.

All new scripts run from `scripts/run_all.R`. The analysis plan for tables 31 to 46 was
fixed before the analyses were run; the departures from it are recorded in the
manuscript.

## How far the verification went

The release was run end to end in a fresh clone of the repository: the rebuild script
and then `scripts/run_all.R`. All 65 quality-control checks passed and the 47 output
tables were byte-identical to those of the working copy. Two limits apply:

- The restricted SINADEF inputs are not in the repository, so they were linked into
  the clone from the authors' local copy. Without authorised access to those records
  the pipeline cannot be run from the public repository alone.
- The third-party source files of more than 20 MB, and the other census files, were
  linked from an earlier download and verified against their SHA-256 rather than
  downloaded again. Only the WHO life table was downloaded from scratch in that test.

## Unchanged

Individual-level SINADEF records are not distributed, and the district-date line list
of multiple-victim events remains excluded from the repository and from the public
aggregate package.
