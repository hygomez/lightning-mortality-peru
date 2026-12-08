# Version 2.2.0 - check of the other hazard categories of the disaster registry

Additive release. **No previously published figure changes.** The validated cohort is
that of 2.0.0 (593 national deaths), the comparison with the disaster registry keeps
the 69 deaths of the electrical-storm emergencies as its main analysis, and tables 01
to 46 are identical to those of 2.1.0.

## Added

- **Other hazard categories** (`scripts/12_disaster_system_linkage.R`, tables 47 and
  48). "Tormenta electrica" is the only category of the INDECI/SINPAD registry that
  names lightning, and the published file has no free text from which the reason of
  each death could be read. As a check, the deaths of the emergencies of the other 21
  categories (984 deaths, 2017-2024) were linked to the cohort deaths that the main
  rule had left unlinked, with the same rule (same district, one day, one to one), and
  again with the emergency dates shifted 28 days earlier and later. Five deaths filed
  under "lluvia intensa" coincide with cohort deaths, against 1 and 0 in the control
  windows; no other category has any coincidence. Counting them, the deaths in both
  systems go from 30 to 35 and the disaster registry from 69 to 74 deaths, 11.6% to
  12.5% of the 593 of the death registry. This analysis was added after the plan had
  been fixed. The coincidences are by district and date, not identifications.
  Aggregates only: no district-date pair of either registry is published.
- **The analysis plan** (`docs/criterios.md`, in Spanish) for tables 31 to 46, as it was
  fixed on 2026-12-07 in the authors' working repository before those analyses were
  run. It was added to this public repository afterwards; the timestamp of the
  original commit is available from the authors on request.
- **Input.** `data/processed/indeci_otras_categorias.csv` is built by
  `scripts/01_rebuild_external_inputs_optional.R` from the INDECI source file already
  listed in `data/external/MANIFEST.csv`. It is **not versioned**. Run the rebuild
  script again after updating from 2.1.0; no new download is needed if the source file
  is already present.

## Changed

- The manuscript figure files are renumbered by order of first mention in the article:
  `Fig3` (disaster registry by department) and `Fig4` (altitude gradient in the three
  models) were `Fig5` and `Fig6`; `Fig5` (age and sex) and `Fig6` (seasonality) were
  `Fig3` and `Fig4`. In `Fig2` the vertical axes now extend to cover the tallest bar.
  No number changes.
- The version DOIs of 2.1.0 are recorded in `README.md`,
  `docs/PUBLICATION_IDENTIFIERS.md` and `metadata/publication_identifiers.csv`.

## How far the verification went

The release was run end to end in a fresh clone of the repository: the rebuild script
and then `scripts/run_all.R`. All 65 quality-control checks passed and the 49 output
tables were byte-identical to those of the working copy; tables 01 to 46 did not
change with respect to 2.1.0. The same two limits apply as in 2.1.0:

- The restricted SINADEF inputs are not in the repository, so they were linked into
  the clone from the authors' local copy. Without authorised access to those records
  the pipeline cannot be run from the public repository alone.
- The third-party source files were linked from an earlier download and verified
  against their SHA-256 rather than downloaded again.

## Unchanged

Individual-level SINADEF records are not distributed, and the district-date line list
of multiple-victim events remains excluded from the repository and from the public
aggregate package.
