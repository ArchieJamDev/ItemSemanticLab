# ItemSemanticLab 0.1.0 (in development)

Repository reorganized as a Lab-suite module: the repository root is now the
module (documentation, metadata and folder layout follow MokkenLab, EGAnetLab,
PLSsemLab, FiabilityLab and AssumptionsLab).

## Changes visible to users

* None yet: the analyses are under construction (see `docs/DESIGN.md`).

## Internal changes

* Item texts moved to `data/`, and the model conversion and similarity
  scripts to `data-raw/`.
* The packaging test of edgemodelr inside a jamovi module is kept on the
  `packaging-test` branch (tag `packaging-test-v1`); its findings are in
  DEVELOPER_GUIDE.md §19.
