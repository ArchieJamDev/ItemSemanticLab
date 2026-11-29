# ItemSemanticLab 1.0.0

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

* Item texts moved to `data/`, and the model conversion and similarity
  scripts to `data-raw/`.
* The packaging test of edgemodelr inside a jamovi module is kept on the
  `packaging-test` branch (tag `packaging-test-v1`); its findings are in
  DEVELOPER_GUIDE.md §19.
