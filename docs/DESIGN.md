# ItemSemanticLab: design decisions

This document records what the module does, why, and what it deliberately does not do.
The architecture is in [`ARCHITECTURE.md`](../ARCHITECTURE.md), the rules of the code in
[`CODE_STYLE.md`](../CODE_STYLE.md), and the changes in [`NEWS.md`](../NEWS.md).

## Purpose

To show how much the items of a scale resemble each other in meaning, to the point of
affecting its psychometrics: the residual correlations of a confirmatory factor analysis
(local dependence) and the differential item functioning (DIF). The similarity within one
scale is the main analysis; comparing two language versions of a scale is a secondary use
of the same similarity.

The similarity is the cosine between the embeddings of the item texts. The embeddings are
computed on the user's computer with edgemodelr and a GGUF model: no Python, no API key,
and no text leaves the computer. For that reason the module needs the desktop version of
jamovi and cannot run in jamovi cloud; the interface says so before a model is chosen.

## Principles

- **Teach, not only compute.** Every result says what happened, why, what it means and
  what to do next: a guide before each table, key findings, an explanation of the user's
  choices, an applied interpretation and native references.
- **Description, not diagnosis.** The cosine measures the wording of the items, never the
  answers of the respondents. The module never recommends deleting an item.
- **Say what is uncertain.** The key findings list the points of uncertainty (one model
  only, disagreement between models, a cutoff that does not tell the pairs apart,
  warnings of the factor model, checks of the item texts, a model file of the user).
- **One language mechanism.** jamovi's own (`.()` and `jamovi/i18n/es.po`); the yaml is
  in English only.
- **Reproducible.** A record with versions, seed and the equivalent R code, and a Method
  paragraph ready to copy.

## Panel of options

- **Semantic Model:** the included model (multilingual-e5-small) or a model file of the
  user, an optional second model to compare with, the user's file (jamovi's File option) and
  one text prefix. "Activate calculations" comes after this box.
- **Data:** the factor boxes ("Factors and Items") with the response variables, the editor
  of the item texts (`name: text`, one per line), a grouping variable for DIF, the number
  of pairs to list, the cutoff, and the *Activate calculations* button.
- **Psychometric Link:** residual correlations, DIF, the diagram of the fitted model, the
  graphic of similarity against residuals, and the scale of the items.
- **Semantic Factor Analysis:** optional, with the number of factors chosen by the user.
- **Plot Options:** title, layout, nodes, points, labels, lines and legend, shared by the
  graphics that use them.
- **Report Content:** which guides, key findings, interpretation and record to show.

## Decisions

### Items and texts
- The texts are written in the module's editor. A line `name: text` is linked to the
  variable of that name; a line without a name takes the next unlinked variable by
  position. With no variables the module works on the texts alone (no psychometric link).
- The factors are the user's: the boxes define which items belong together.

### Similarity and groups
- **The cutoff is the user's.** The module imposes none (0 means not set). The report
  always states how many pairs reach it, and warns when it keeps almost every pair or none.
- **Groups are connected components** of the pairs at or above the cutoff, with the
  lowest similarity inside and the share of pairs at the cutoff; only a group whose pairs
  all reach the cutoff is marked as a candidate for redundancy.
- **Within against between factors** is tested by permuting the factor labels of the items.
- **Atypical items** are those with a z of the mean similarity below -2, from 10 items.
- The matrix table shows at most 30 items by default so that it fits on a page; the
  heat map and all the other results use every item.

### Models
- Four multilingual GGUF models (Q8_0), hosted in the repository
  `ItemSemanticLab-models` and checked with their SHA-256 (catalog in `inst/models.csv`).
- A model file of the user can be used as the main or the second model. The module does
  not verify it, warns about it with jamovi notices, and records its path, size and
  SHA-256.
- Two models are compared by the Spearman correlation of the order of the pairs, because
  the values of the cosine are not comparable between models.
- The calculation starts with the button; the results are shown again without it while
  the embeddings they need are in memory, so only the options that call a model need it.

### Psychometric link
- The factor model is fitted with lavaan (WLSMV for ordinal items, MLR for continuous
  ones); the residual correlations are the Bentler ones. One rule (absolute value at or
  above the value chosen) decides which are high everywhere in the report.
- The association between similarity and residual is a Mantel-type permutation test in
  which the **items** are shuffled, because the pairs share items.
- DIF by ordinal logistic regression (Zumbo, 1999) with the change in Nagelkerke's
  R-squared as the effect size and Holm's adjustment.

### Semantic factor analysis
- An exploratory factor analysis of the cosine matrix with psych (minimum residual,
  oblimin), compared with the factors of the user by Tucker's congruence.
- **No automatic number of factors.** The retention rules designed for responses were not
  reliable with embeddings in our tests (a parallel analysis on the same 70 items gave
  from 1 to 19 factors depending on the model and the reference).
- With the small models of the list the recovery of a known structure was weak, so the
  section is presented as exploratory.
- A cosine matrix has one general component that holds most of its variance (all the items of a scale
  speak about the same topic). The option to center on the mean item removes it before the analysis; it
  helped with some models and not with others, so it is off by default.

### Graphics
- Colours come from jamovi's theme and palette; the plot data go through `image$state`.
- The diagram of the fitted model grows with the number of items and alternates the height of the values
  of its arrows when there are many.
- The network and the diagram of the fitted model have no axes (their coordinates mean
  nothing); the scatter plots, the dendrogram and the heat map keep theirs.
- A cap on the number of lines (30 by default) keeps the network readable.

## Technical decisions

- The module is built with jamovi-compiler's `--mirror` option because edgemodelr is not in
  jamovi's frozen copy of CRAN; see DEVELOPER_GUIDE.md §19 for the packaging findings.
- jamovi's engine does not pass `LOCALAPPDATA`: it is rebuilt from `USERPROFILE` before
  `tools::R_user_dir()` finds the cache folder.
- Everything that depends on the data is computed in `.run()`, because `.init()` receives
  a data set without rows.
- Nothing is downloaded: the included model is stored in `inst/models` in pieces, joined
  into a temporary file of the process, checked with SHA-256 and renamed.
- Long calculations call jamovi's checkpoint, and the handlers that turn errors into
  notices let jamovi's stop request through.

## Not done, and ideas for later

- A workflow for an original and its translation that crosses the similarity with DIF.
- Stability of the groups and of the structure by bootstrap, a restricted permutation and
  a sensitivity analysis of the cutoff.
- A study that validates the similarity against the judgement of experts.
- Support for more models, and larger ones, if the library that runs them allows it.
- A `.jmo` for macOS and Linux; the module passes its tests and an end-to-end check with
  real models on both systems, but its installation inside jamovi has not been tested.
