# Output codebook

## Main result tables

| File | Unit | Main fields |
|---|---|---|
| `01_mortality_by_altitude.csv` | Altitude stratum | deaths, person-years, rate, exact Poisson CI |
| `02_rate_ratios.csv` | Contrast | rate ratio and 95% CI |
| `03_density_and_mortality_to_flashes.csv` | Altitude stratum | area-weighted flash density, mortality, deaths per million climatological flashes |
| `04_negative_control_electrocution.csv` | Altitude stratum | lightning and non-atmospheric electrocution rates |
| `05_sex.csv` | Sex | death count |
| `06_age_by_sex.csv` | Age group × sex | death count |
| `07_monthly_distribution.csv` | Month | death count |
| `08_departments.csv` | Department | death count |
| `09_national_profile.csv` | Indicator | demographic and circumstance summary |
| `10_multiple_victim_events.csv` | District-date event | number of deaths |
| `11_district_rates_complete.csv` | District | crude and empirical-Bayes posterior rates |
| `12_highest_risk_districts.csv` | District | highest posterior rates among high-altitude districts with at least three deaths |
| `13_quasipoisson_models.csv` | Model term | beta, standard error, p value, rate ratio per doubling |
| `14_sensitivity_analysis.csv` | Scenario | high-altitude rate and rate ratio |
| `results_summary.csv` | Indicator | machine-readable values checked against the manuscript |

## Tables added in v2.0.0

| File | Unit | Main fields |
|---|---|---|
| `15_district_spatial_panel.csv` | District | coordinates, Pearson and deviance residuals, SMR. Input to the spatial analyses |
| `16_moran_i.csv` | Variable x weights | Moran's I and permutation p, Queen and KNN-8 |
| `16b_moran_r_vs_python.csv` | Variable x weights | cross-check against the reference Python run, when available |
| `17_conley_robust_se.csv` | Specification | spatially robust and cluster-robust standard errors |
| `18_lowland_subgroup_rule.csv` | Subgroup x department | the eleven-department rule, district counts |
| `19_lowland_subgroups_ci.csv` | Subgroup | deaths, rate, exact Poisson CI, density, MFR |
| `20_mfr_auditable_lod.csv` | Stratum / subgroup | raw-zero and detection-limit readings **side by side**, with censoring share and percent change |
| `21_lod_five_specifications.csv` | Specification x term | five treatments of censoring, with dispersion |
| `22_poisson_vs_negbin_aic.csv` | Model x family | AIC, theta, AIC advantage of the negative binomial |
| `23_conley_bandwidth_sensitivity.csv` | Model x bandwidth | MRR and CI at 100, 250, 500 km |
| `24_event_size_distribution.csv` | Victims per event | aggregate only, no dates or districts |
| `25_events_by_altitude.csv` | Above / below 3,500 m | aggregate event counts |
| `26_density_by_macroregion.csv` | Macroregion | area-weighted flash density |
| `27_terminal_checks.csv` | Assertion | value, expected value, tolerance, status |
| `28_subgroup_contrasts.csv` | Contrast | rate ratio, flash-density ratio, MFR ratio |

## Tables added in v2.1.0

| File | Unit | Main fields |
|---|---|---|
| `29_grid_cell_diagnostics.csv` | Indicator | districts with and without a 0.1-degree cell centre, districts smaller than a cell, variance of density |
| `30_event_level_model.csv` | Model | Model 1 with district-date events as the outcome, with its sufficient statistics |
| `31_disaster_linkage_by_rule.csv` | Linkage rule | deaths in both systems, SINADEF only, INDECI only, for five rules (district or province; 1, 3 or 7 days) |
| `32_disaster_linkage_by_year.csv` | Year | the same counts under the main rule, and INDECI deaths over SINADEF deaths |
| `33_disaster_linkage_by_department.csv` | Department | the same counts under the main rule |
| `34_capture_recapture_conditions.csv` | Indicator | the four conditions fixed in advance, their observed values, and the Chapman estimator, which is **not defensible** because three conditions fail |
| `35_indeci_only_deaths_by_window.csv` | Window x class | post hoc classification of the INDECI-only deaths by coincident SINADEF death, with counts in control windows shifted 28 days |
| `36_indeci_only_deaths_summary.csv` | Category | lower and upper bounds read from table 35 |
| `37_case_definition_sensitivity.csv` | Scenario | sensitivity of the case definition under three sets of assumptions, exact binomial CI |
| `38_vulnerability_vif.csv` | Model x term | variance inflation factors |
| `39_vulnerability_model_sequence.csv` | Model | altitude MRR per doubling, Conley CI, dispersion, attenuation |
| `40_vulnerability_coefficients.csv` | Model x covariate | rate ratio per standard deviation, expected sign, verdict |
| `41_vulnerability_attenuation.csv` | Comparison | attenuation of the altitude coefficient with province-cluster bootstrap CI |
| `42_vulnerability_sensitivity.csv` | Analysis | altitude MRR before and after adjustment, and attenuation, in each sensitivity analysis |
| `43_vulnerability_attenuation_range.csv` | Indicator | range of attenuation and of the adjusted MRR across sensitivity analyses |
| `44_vulnerability_descriptives.csv` | Covariate | mean, SD, means above and below 3,500 m, correlation with log altitude |
| `45_years_of_life_lost.csv` | Altitude stratum | deaths, years of life lost (WHO life table, Peru, 2019), per death and per million person-years |
| `46_excess_deaths_counterfactual.csv` | Reference rate | expected and excess deaths above 3,500 m, with CI |

Tables 31 to 37 contain aggregates only: no district-date pair of either registry is published.

## Censoring of flash density

`densidad` is zero for **190 of 1,891 districts**. Zero does not mean "no
lightning": the LIS/OTD product does not distinguish absence from below-detection,
and both arrive as zero.

- `LOD_FLASH_DENSITY = 0.412787` (`config/config.R`) is the smallest non-zero value
  the product represents for the climatological period, i.e. the effective
  **detection limit**.
- The **main specification** imputes censored districts at that limit.
- `20_mfr_auditable_lod.csv` publishes **both** readings side by side
  (`dens_raw`/`MFR_raw` against `dens_lod`/`MFR_lod`) plus the percent change, so
  the sensitivity can be audited without re-running anything.
- Effect: negligible across altitude strata (-0.02 % to -0.46 %); material in one
  subgroup only, the Pacific coast (-21.63 %), where 52.7 % of districts are
  censored.

## Stratum labels

The lowest stratum is labelled **`lowland (<500 m)`**, not `0-500`. In v1.0.0 the
old label was read as "the coast", which it is not: the stratum is dominated by the
Amazon lowlands (87 % of its area). Figures are unchanged; only the label. Use
`LOWLAND_LABEL` in code rather than the literal string.

## Key definitions

- `person_years`: sum of annual district populations for 2017-2024.
- `rate_per_million`: deaths per 1,000,000 person-years.
- `area_weighted_density`: total climatological flashes divided by total district area within an altitude stratum.
- `mortality_per_million_flashes`: annualized deaths per 1,000,000 climatological flashes. This is not clinical lethality.
- `posterior_rate`: empirical-Bayes gamma-Poisson district mortality estimate.
- `probability_above_84`: posterior probability that the district rate exceeds 84 deaths per million; this is a literature comparison, not a clinical threshold.

## Repository manifest

`repository_manifest.csv` lists every tracked file with its size and md5, and is
generated by `scripts/90_finalize_metadata.R`. Three files are deliberately absent
from it, because a manifest cannot seal what changes after it is written:
`repository_manifest.csv` itself, and `renv.lock` and `session-info.txt`, which
`scripts/99_freeze_environment.R` writes at the end of the run. The exclusion is
declared in the script rather than left implicit.

## Tables added in v2.2.0

| File | Unit | Main fields |
|---|---|---|
| `47_other_hazard_categories_check.csv` | Hazard category of the INDECI registry | emergencies, emergencies with deaths and deaths, 2017-2024; cohort deaths coinciding by district and date (same district, one day, one to one) and the same count with the emergency dates shifted 28 days. Post hoc. Coincidences, not identifications |
| `48_disaster_linkage_other_categories_sensitivity.csv` | Definition | the cross-tabulation of the main rule with the electrical-storm emergencies alone and with the coincident deaths of other categories added |
