# ItemSemanticLab 1.0.1

Corrections after an independent review of the 1.0.0 output, and checks of the item texts.

* The cutoff is always stated with the number of pairs that reach it, and the report warns when it keeps almost every pair or none, or when no cutoff is set (a ranking always has candidates).
* "Groups of near-redundant items" are now "groups of items connected at the cutoff", with the lowest similarity inside each group and the share of its pairs that reach the cutoff; only a group whose pairs all reach it is a candidate for redundancy.
* One rule (absolute value at or above the value chosen) decides which residual correlations are high in the table, the counts and the diagram; the diagram says when it uses the model with a second-order factor.
* "Points of uncertainty" now include the disagreement between two models, a cutoff that does not tell pairs apart and the warnings of the factor model.
* Checks of the item texts (duplicates, very short or long items, strange characters and negations) appear among the warnings.
* The semantic diagram in the style of a path diagram was removed: the network of the items shows the same information more readably and shared its parameters, so changing them altered both graphics. The diagram of the fitted factor model, which is a different graphic, stays, with the option for a second-order factor.
* The table of the models of the list no longer has the long free-text column (the model cards already say what each is useful for), so it fits on the screen.
* The matrix table shows at most 30 items by default (option "Items shown in the matrix table"), with a note when it is cut; the heat map and all the other results use every item.
* A new optional section, Semantic Factor Analysis, runs an exploratory factor analysis of the cosine matrix with the psych package (no responses and no Python): semantic loadings, eigenvalues, fit (KMO, RMSR, variance) and the congruence of Tucker between the semantic factors and the factors you defined. The number of factors is chosen by the user, because the retention rules designed for responses are not reliable with embeddings.
* A model of your own: the list of models has the option "Your own model (.gguf file)", with a box for the full path of the file and one for its text prefix. The module checks the file, does not download or delete anything, shows a card with warnings (not verified, architectures that may not load, memory, licence), adds a warning to the key findings and writes the path, size and SHA-256 of the file in the technical information.
* The axes (numbers and ticks) no longer appear in the network and in the diagram of the factor model: with the theme of jamovi they could come back, so every axis element is now removed one by one.
* **One icon route.** The ribbon icon comes only from `menuIcons:` in `jamovi/0000.yaml`
  (`jamovi/icons/itemsemanticlab.svg`). The `icon:` key, which jamovi does not read, and
  the file it pointed to, `jamovi/assets/itemsemanticlab-icon.png`, were removed, so the
  PNG is no longer packaged into the module. The duplicate `docs/logo/analysis-itemsemanticlab.svg`
  and the obsolete `docs/logo/0000.yaml-fragment.txt` were removed too, and `R/00jmv.R` is tracked
  like in the other modules of the suite.
* **Long calculations yield to jamovi.** The permutation tests (within and between factors,
  residual link), the factor model and the DIF regressions call jamovi's checkpoint, so a
  change in the options panel stops an out-of-date run instead of letting it finish; the
  handlers that turn errors into notices let jamovi's stop request through. The results do
  not change (the permutation draws come in the same order).
* The GPL header was added to the files that lacked it (the three `.yaml` of the analysis,
  `R/sfa.R` and the tests), and the README describes what the module does and how to install it.
* Files that are not part of the module were removed from the repository: the workflows and scripts used to convert the models and compute reference matrices (`.github/workflows/embeddings.yml`, `gguf-catalog.yml`, `gguf-r.yml` and their scripts in `data-raw/`), the brief of the packaging test (`docs/PRUEBA_EMPAQUETADO.md`), the manual test guide of the factor boxes and `CLAUDE.md`. They stay in the history of the repository.
* `citation("ItemSemanticLab")` cites the installed version and the Zenodo DOI of all the
  versions, with the author as in `DESCRIPTION`.
* A Method paragraph, ready to copy, is written from what the run did and added to the reproducibility record.

Repository reorganized as a Lab-suite module: the repository root is now the
module (documentation, metadata and folder layout follow MokkenLab, EGAnetLab,
PLSsemLab, FiabilityLab and AssumptionsLab).

## Changes visible to users

* First analysis: **Semantic Similarity** with a local embedding model (the link table can be hidden), with items compared with the
  rest of the scale, a cutoff set by the user, pairs within and between factors (permutation test),
  groups of near-redundant items, atypical items, shared words, and a dendrogram: factor boxes with the items ("Factors and Items") and
  linked to the texts of an editor for the item
  texts (one per line, as `id: text`), model section
  (list, description, download), item by item matrix, most similar pairs and heat map
  (the psychometric link is still to come; see `docs/DESIGN.md`).
* Teaching layer: a "Report content" section with "Key findings" (on by default),
  "About your choices" and "How to read each table" (off by default); an
  "Applied interpretation" in four questions (what happened, why, what it means,
  what to do now); citations in prose with the native references under the tables.
  Complete list in `docs/Bibliography.md`.
* Semantic diagram in the style of a path diagram: the factors as ellipses, the items
  under them and the similarity of the wording on the arrows and arcs, with an option
  to include a second-order factor. The width and colour of every line follow the cosine,
  and the arrows can compare each item with its factor or with the whole scale.
* Network of the items, in the style of a network plot: nodes placed by closeness in
  meaning, sized by their mean cosine and coloured by factor, with the pairs above the
  cutoff as lines whose width follows the cosine. With two or more factors you choose one
  network with all the items, one network for each factor, or both.
* Diagram of the fitted factor model (standardized loadings, factor correlations or a
  second-order factor) with the residual correlations as dashed arcs coloured by the
  similarity of the wording; plot of the similarity against the residual correlation of
  every pair; and plot of the similarities with one model against the other.
* "Plot Options" section, as in the other modules of the suite, for all the new graphics:
  plot title, layout of the network (by meaning, spring, circle, circle grouped by factor),
  node size, shape and opacity, point size, trend line, label size and colour, maximum line
  width, colour of the strongest lines, hiding of weak lines, values on the lines and their
  size and decimals, and the legend (visibility, position and title).
* Table "Models of the list and what each is useful for", on by default: languages, length
  recommended by the model card, vector dimension, size, licence and what each model is
  useful for, with the main and the second model marked. All the data come from the model
  cards.
* Requirements of jamovi: the graphics follow the palette chosen in jamovi (the colour variant for lines and points), every number of the tables is in a numeric column, the warnings of lavaan and MASS appear as notices, a reproducibility record with the equivalent R code ends the results, and the section labels use Title Case.
* When two models are compared, each one has its own card with its facts, advantages and points to take into account; the options of the graphics are in one column; and a maximum number of lines (30 by default) keeps the diagrams and the network readable.
* Comparison with a second model: the option "Compare with a second model" computes
  both matrices in the same run and reports the Spearman correlation between the
  similarities of the pairs, how many of the most similar pairs coincide and the
  agreement of each item.

## Internal changes

* Module icon and logo, in the visual line of the suite (MokkenLab,
  EGAnetLab, PLSsemLab): two similar items (amber) linked by a thick
  connector, and two distant items (blue) linked by dotted ones.
  `jamovi/assets/itemsemanticlab-icon.png` (256 x 256) is the module icon;
  `jamovi/icons/itemsemanticlab.svg` (74 x 44) is the ribbon menu icon;
  `docs/logo/` holds the SVG sources and the light and dark README logos.
  `jamovi/0000.yaml` is not in the repository yet: the `icon` and
  `menuIcons` fields to add are in `docs/logo/0000.yaml-fragment.txt`.
  *Correction (added after 1.0.1): jamovi does not read the `icon:` key, so the PNG
  never showed in jamovi; the ribbon icon that works is the `menuIcons:` one, and the
  PNG and the fragment were removed in 1.0.1.*

* Item texts moved to `data/`, and the model conversion and similarity
  scripts to `data-raw/`.
* The packaging test of edgemodelr inside a jamovi module is kept on the
  `packaging-test` branch (tag `packaging-test-v1`); its findings are in
  DEVELOPER_GUIDE.md §19.
