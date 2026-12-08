# Data and documentation licensing

No individual-level SINADEF mortality records are distributed in this repository.

Where legally permitted, the authors release original documentation and derived non-identifying aggregate tables under the Creative Commons Attribution 4.0 International license (CC BY 4.0).

Original source datasets retain the licenses, attribution requirements, and access conditions established by their providers. Users must obtain those source datasets directly and comply with their terms. In particular, the repository does not relicense SINADEF, INEI, administrative-boundary, digital-elevation, or NASA lightning-climatology source data.

The same applies to the sources added in version 2.1.0: the INDECI/SINPAD emergency registry (Open Data Commons Attribution License), the 2017 National Census and the 2018 poverty map of INEI, and the World Health Organization life tables. The INDECI and WHO files are not distributed here; `scripts/01_rebuild_external_inputs_optional.R` builds them from their sources. `data/processed/vulnerabilidad_distrital.csv` is a derived district file compiled by the authors from INEI publications, and must be attributed to INEI as the source of the data. All source files are listed in `data/external/MANIFEST.csv`.
