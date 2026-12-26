# ItemSemanticLab (development version)

## Report Content: one option, Help, for the fixed texts

* **Help** (*Ayudas* in Spanish; `showGuides`, off by default) turns on or off, all together, the
  texts that do not change with the data, which will move to jamovi's help panel: *What this
  analysis does*, *About your choices*, the "How to read ..." guides and four fixed notes under the
  tables (what the semantic consistency, the omega of the semantic factors and the pole contrast
  are, and how small the differences between definitions usually are), which were always shown.
* **Removed: the separate option "About your choices"** (`showChoicesGuide`); Help includes it. An
  analysis saved with it opens without it; an R call that passes `showChoicesGuide` to `semsim()`
  must use `showGuides`.
* The box is called *Contenido del reporte* in Spanish (it was *Contenido del Informe*).
* **Unchanged:** the notes with numbers or names of items and factors, the warnings that appear
  only when the run calls for them, and the keys of codes in tables and captions.

# ItemSemanticLab 1.10.0 (released 2026-12-20, DOI 10.5281/zenodo.25456032)

* Version 1.10.0 (`DESCRIPTION`, `jamovi/0000.yaml`, `.zenodo.json`), so that the practice data
  and the analyses ready to run come inside the module. The analyses of the module give the
  same results as in 1.9.1.
* `CITATION.cff` and README cite 1.10.0 with its DOI, 10.5281/zenodo.25456032. 1.9.1 keeps its own DOI,
  10.5281/zenodo.25428684.

## Practice data in the Data Library

* **AOT-SJT, a real situational judgement test to practise with:** the 16 scenarios of the
  Actively Open-minded Thinking SJT (Erceg, Vrhovnik, Galić & Ružojčić, 2025, *Judgment and
  Decision Making*, CC BY 4.0), three options each with the authors' points as levels
  `low`/`mid`/`high` and the facet of each scenario (`data/itemsemanticlab_aot_sjt.csv`).
* **Analyses ready to run in the Data Library:** `ItemSemanticLab_BFI-25.omv` (the BFI responses
  with factor boxes, item texts, definitions and reversed items) and `ItemSemanticLab_AOT-SJT.omv`
  (situational judgement items with scenarios, facet definitions and Semantic Factors already
  declared). Open them and press *Activate calculations*. Written with jamovi's own `.omv` writer
  by `data-raw/make_example_omv.py`.
* **The same texts as plain files** in `docs/examples/`, one per box, written by
  `data-raw/make_example_boxes.R`; the definitions were written for the module.
* Test `tests/testthat/test-examples.R`: every dataset of `0000.yaml` exists and is described, the
  `.omv` files hold the texts, and the module reads every box without a notice.

# ItemSemanticLab 1.9.1 (released 2026-12-19, DOI 10.5281/zenodo.25428684)

* `CITATION.cff` and README cite 1.9.1 with its DOI, 10.5281/zenodo.25428684 (`.zenodo.json`
  already said 1.9.1). 1.9.0 keeps its own DOI, 10.5281/zenodo.25425891.
* The link table of situational judgement items shows the factors declared in *Semantic
  Factors* (it said "(none)" for every scenario) and a note says where they come from; boxes
  whose name is no definition are left out there too, as in the scenario table.

# ItemSemanticLab 1.9.0 (released 2026-12-19, DOI 10.5281/zenodo.25425891)

* `CITATION.cff`, `.zenodo.json` and README cite 1.9.0 with its DOI, 10.5281/zenodo.25425891.
  1.8.0 keeps its own DOI, 10.5281/zenodo.25400753.

## Semantic factors, without data

* **New panel *Semantic Factors*** (*Factores semánticos*), inside *Semantic Model*,
  for situational judgement items without response data. The list on the left has the
  identifiers of the scenarios of the item editor and there is one box on the right for each
  construct definition, named as it; the user drags each scenario to its factor, as in the
  blocks of the model builder of jamovi's linear regression (option `scenFactors`).
* The list and the boxes follow the editors (jamovi/js/items-editor.js): a new definition adds
  its box, a deleted one takes it away, a renamed definition keeps its scenarios when the
  number of definitions does not change, identifiers no longer in the editor are taken out.
  The domain anchor and second-order lines get no box; scenarios without an identifier are not
  listed (their automatic number depends on the language of jamovi).
* **A scenario can be in more than one factor.** Its own definition is then, for each text, the
  closest of its factors, and only the other definitions count as contamination of its options.
* Notices name the scenarios in no box, identifiers that are not scenarios of the editor and
  boxes whose name is no definition. **With data**, the variables of the factor boxes say the
  factor of each scenario and the panel is ignored with a notice. With nothing declared the
  results are those of 1.8.0.
* Help page, es.po/es.json, tests (R and a Node test of the panel script that mimics the
  context jamovi gives to jus 3.0 modules: `node tests/js/scen-factors.js`).

# ItemSemanticLab 1.8.0 (released 2026-12-18, DOI 10.5281/zenodo.25400753)

* `CITATION.cff`, `.zenodo.json` and README cite 1.8.0 with its DOI, 10.5281/zenodo.25400753.
  1.7.0 keeps its own DOI, 10.5281/zenodo.25397334.
* README brought up to date with the release: badges for the version, the DOI, the minimum
  jamovi (28.14), the CI check and the included offline models; 1.8.0, 1.7.0 and 1.5.0 in the
  install table; no empty tables listed among the integrated warnings (English and Spanish).

## Semantic consistency

* **The logic of `psych::alpha()` applied to the texts** (option *Semantic consistency* in
  Report content, on by default; shown for factors with three items or more). The table
  *Semantic consistency of the factors* gives, for each factor, the formula of the standardized
  alpha with the mean similarity of its items; *Semantic consistency of each item* gives the
  similarity of each item with the rest of its factor (psych's r.drop), the consistency without
  it and the change. The values match `psych::alpha()` run on the same matrix.
* **Always on the cosines centered on the mean item:** with raw cosines every factor gets 0.96
  or more. No sign is changed for the items declared reversed (the embeddings compare the topic,
  not the direction). The note under the table says how many items the matrix was centered on
  and that the result describes the wording, not the reliability of the answers; there are no
  intervals and no fixed cut.
* **Balance with the coverage:** with construct definitions, the table of the factors shows how
  many facets of each definition are covered, and each item lists the facets that would be left
  without a close item if it were removed. An item whose removal raises the consistency but
  loses a facet is marked, so that nobody raises the consistency by narrowing the construct.
* **Not an expected alpha:** no correlation or alpha "estimated" from the texts is shown. The
  evaluation before this version found that no calibration of the cosines of
  multilingual-e5-small recovers the empirical alpha of `psych::bfi` (mean error 0.17).
* Hidden for situational judgement items (their options do not form a scale); second-order
  constructs are not computed. Key findings, the method paragraph and the reproducibility code
  (with `psych::alpha()`) include it.

## Descriptive omega in the semantic factor analysis

* **A new table, *Descriptive omega of the semantic factors*,** under the congruence: for each
  semantic factor, the items whose highest loading is on it, the one-factor omega of their
  loadings (McDonald, 1999) and the factor of yours matched to it, as semanticfa reports it in
  its diagnostics. Absolute loadings; fewer than three items, or a loading of 1 or more, give no
  omega. The note says that it is descriptive, rises with the number of items, is not the
  hierarchical omega and does not estimate the reliability of the answers; without centering on
  the mean item a second note says that it also holds what all the texts share.

# ItemSemanticLab 1.7.0 (released 2026-12-18, DOI 10.5281/zenodo.25397334)

* `CITATION.cff`, `.zenodo.json` and README cite 1.7.0 with its DOI, 10.5281/zenodo.25397334.
  1.6.0 was not released on its own: its changes are part of 1.7.0.

## Second-order definitions (general constructs)

* **A general construct above some factors, in a box of its own:** under the construct
  definitions, the box *Second-Order Definitions* takes one general construct per line. A line
  `Stability > Agreeableness, Conscientiousness, Neuroticism: definition` declares a general
  construct, the factors it groups (the names of the factor boxes, separated by commas or
  semicolons) and, after the colon, its definition. Several general constructs can be declared,
  and factors may stay outside all of them. Without factors, the names after `>` are the names
  of the free definitions. The first-order definitions are read exactly as before. The general
  definition is an anchor of its own, compared with the definitions, the items and its facets.
  A line of the box that does not declare a general construct is named in a notice and left
  out; lines with `>` written in the box of the definitions are still read.
* **Nothing is guessed:** names that are not factors (or definitions), a general construct under
  another one (only two levels are read), a general construct with the name of a factor, two
  generals with the same name, a factor under two generals and a general with fewer than two
  constructs are reported in a notice, and the second-order part is left out until it is fixed.
* **Four tables of their own** (option *Second-order definitions*, on by default; shown only when
  a general construct is declared): *Second-order definitions* (mean cosine with the definitions
  under it and with the others, cosine with the centre of its definitions), *Cosine of each
  general definition with the first-order definitions* (and, with two or more generals, the
  closest general), *Items against their construct and their general construct* (items closer
  to the general definition than to their own, or closer to another general), and *Coverage of
  the general definitions* (each facet with its closest item inside and outside its constructs).
  Every rule is relative, one cosine against another, never a fixed value.
* **Network:** each general construct is a white box in italics among the anchors of its
  constructs, joined to them by solid lines.
* **Factor model of the answers:** with *Second-order factor in that diagram*, the declared
  general constructs become the second-order factors (one per general, over its factors only;
  the factors outside them stay correlated). Without declared generals the diagram keeps one
  general factor over every factor, as before. A hierarchy that is not identified (a single
  general with two factors) is said in a note and the diagram shows the model without it.
* **Reversed items** keep their marks: items closer to the general are counted apart for each
  direction.
* **Situational judgement items:** the general of each scenario is the general its principal construct is
  under. Like the domain anchor, it is a declared comparison and never competes with the
  definitions: the closest definition and the difference with the second do not change.
  *Scenarios* gains *General construct*, *Cosine with the general* and *Own minus general*,
  with a note for the scenarios closer to the general than to their principal construct;
  *Response options* gains the cosine of each option with the general, with a note for the
  options closer to it. The note says that this is a reading of content, which does not show a
  hierarchical structure in the answers. Key findings and the R code include it.
* The texts speak of content: the similarity of the texts cannot show that the answers have a
  hierarchical structure (second-order, bifactor or correlated factors).

## No empty tables

* A result with nothing to show is hidden: a table without rows, a plot without its data, a
  text without content, and the guide of results that are all hidden. Before the items are
  written, with a problem in the link (only the link table, which explains it, is shown) and
  before the calculation (the pairs, the groups and the plots wait for the button; the matrix
  and the item summary still show the items), the results come back as soon as there is
  something to show.
* Without factors or without the data of the items, the tables that need them are no longer
  shown with an empty row: *Similarity within and between factors*, the residual correlations,
  differential item functioning and the semantic factor analysis are hidden, and a note of the
  model status says what they need (the comparison within and between factors only when some
  factor was declared). A real failure (a factor model that cannot be fitted, groups too
  small, too few items) still keeps its table with the reason.

## What jamovi asked of the sibling modules

Lessons of jamovi's reviews of EGAnetLab, MokkenLab, AssumptionsLab, PLSsemLab and FiabilityLab,
applied before ItemSemanticLab's next review. Results do not change and no option is renamed,
so saved analyses open as before.

* **Guides as native Text:** the introduction, *About your choices* and every *How to read*
  guide are Text results (Markdown) titled "Guide: ...", without HTML or inline styles. They
  stay off by default.
* **Visibility in the results definition:** the tables of the definitions, of the second-order
  definitions and of the membership judgement follow their options in `semsim.r.yaml`; R only
  hides them when the definitions make them not applicable.
* **Shorter option titles** that fit the panel (*Situational judgement items*,
  *Check option order against levels*, *Center on the mean item*, *Semantic factors (0 = as
  defined)*, *Fitted model diagram*, *Similarity vs. residual plot*), and variable boxes in
  Title Case (*Negatively Worded Items (Reversed)*, *Grouping Variable (Optional)*).
* **Model size** in a numeric column, *Size (MB)*.
* **Module description** under 500 characters, ending with the link to the manual.
* Internal: `lavaan` is no longer checked with `requireNamespace()` (it is in Imports);
  `.run()` is split into named steps; `tools/add_menu_icons.R` adds the menu icon to a `.jmo`
  built with jmvtools; one unused catalogue entry removed; `tests/testthat/test-audit.R` has
  one regression test per finding (the saved state of a 70-item run is 0.4 MB).

## Situational judgement items: the name of the option

* **"Scenario mode" is now called *Situational judgement items*** (Spanish: *Ítems de juicio
  situacional*), the usual name of these items (SJT), in the panel, the notices, the guides,
  the help, the README and the Spanish translation. The internal option name stays
  `scenarioMode`, so saved analyses open as before, and the markers `ESCENARIO:` /
  `SCENARIO:` are read as before. The pre-registered `docs/VALIDATION_PLAN.md` keeps its
  original wording.
* **Documentation:** the README (English and Spanish summary), the module description, the
  description of the package and the citation metadata (`CITATION.cff`, `.zenodo.json`) now
  name situational judgement tests (SJT) and second-order definitions; the README has a section
  on how to write situational judgement items.

# ItemSemanticLab 1.6.0 (not released; included in 1.7.0)

## Scenario mode (situational judgement items)

* **New check box *Scenario mode* under the item texts** (off by default, option
  `scenarioMode`): the same editor is read as blocks, one per scenario: an identifier on the
  first line, `SCENARIO:` (also `ESCENARIO:`, `SITUATION:`, `SITUACIÓN:` or `STEM:`, in any
  capitals, with or without the accent) with the scenario proper, and the response options as
  `A [low]: text`, with the level declared for each option in the principal construct (`low`,
  `mid`, `high`, or a number such as `-5`, `0`, `+10`). The factor box of the scenario says its
  principal construct, as in item mode. The level is always the user's declaration; the module
  never invents it. The definitions and their facets are the same as in item mode.
* **Domain anchor:** a line of the definitions named `Domain:` or `Dominio:` (reserved name)
  describes the setting the scenarios share. It is not a construct: each scenario is compared
  with it (*Domain minus own*, the domain saturation).
* **Four tables of their own**, while the tables of the items are hidden: *Scenarios* (cosine
  with the own definition, closest definition and difference with the second, domain), *Response
  options* (closest facet, closest other definition, possible contamination), *Order and balance
  of the options* (number of options on which each figure rests, unbalanced elaboration by length
  and closeness to the facets) and *Similarity between the options*. Key findings, the Method
  paragraph, the reproducibility record and its R code describe scenario mode.
* **Optional order check, off by default** (*Check the order of the options against the declared
  levels*, `scenCheckOrder`): a contrast of poles built from the scenario's own options declared
  high and low, where an option is never compared with itself; the order is *coherent* when no
  option of lower level is closer to the high pole, or farther from the low pole, than one of
  higher level; Spearman's correlation only with four or more options with a contrast (with
  fewer, the number of possible orders is given); options of different level that are almost the
  same text are not judged; the share of scenarios with a coherent order. The texts speak of
  coherence of content, never of validity or of the real level of an option.
* **Validation fixed in advance** (`docs/VALIDATION_PLAN.md`, committed before running;
  `validation/scenario_order.R`): with the public IPIP Big-Five markers the order check did not
  meet the agreed criterion (median Spearman 0.89 and permutation p = 0.002, but only 60 % of
  the scenarios with a positive correlation, against 70 % required), so it is off by default.
  With the Modified Mercalli scale, where the level is written in the text, it followed the level
  in every scenario.
* **Stress cases** of the user's specification (`tests/testthat/test-scenarios.R`, documented in
  `docs/STRESS_TESTS.md`): nothing stops except a result that would mislead (an empty scenario
  with options stops only that scenario); missing identifiers, options without a level, equal or
  mixed levels, copies of an option, a missing marker, repeated identifiers or letters,
  typographic quotes and invisible characters end in results and a notice that names the
  scenario and the option.
* Negatively worded items, the membership judgement (NLI), the psychometric link and the semantic
  factor analysis do not apply in scenario mode, and a notice says so when they are on. With
  scenario mode off, everything is as in 1.5.0. Help (`jamovi/docs/semsim.md`), an optional
  guide (off by default) and Spanish translations in *usted*.

# ItemSemanticLab 1.5.0 (released 2026-12-17, DOI 10.5281/zenodo.25345570)

## Construct definitions without factors (free anchors)

* **Definitions without assigning items to factors:** until now the definitions were linked to
  the factor boxes, so with the item texts alone (no variables) or a single factor box they were
  left out with a notice. Now, when no item is assigned to a factor (no variables in the factor
  boxes, or one box that holds every item and more than one definition), each line of the
  definitions editor is a free anchor, named by what comes before its colon (`Definition 1`,
  `Definition 2`... without a name).
* **Similarity of each item with the definitions:** the cosine with every definition, the
  *Closest definition*, its cosine and the *Difference with the second*. Items whose difference is
  under 0.01 (the mark of a narrow coverage) are named in a note as without a clear closest
  definition.
* **Construct definitions table:** *Closest items* counts the items that land clearly on each
  definition. A note says that, without the factor of each item, the confusion matrix, the
  candidates for misassignment, the coverage and the membership judgement (NLI) are not computed.
  The discrimination between the definitions and the checks of length and language still apply.
* **Network:** each definition has dotted lines to the items that land clearly on it. The key
  findings list the items by closest definition, and the R code of the reproducibility record
  computes the closest definition and the difference.
* **Network, all modes:** the boxes of the definitions are moved to the closest free place, so that
  they no longer overlap each other or hide items; the items never move.
* **Network legend:** the colour keys of the factors are large circles with the outline of the items
  (they took the small default size), so the colour of each factor can be told apart, also in the
  dark theme.
* The notes on very close definitions speak of definitions, not factors, when there are no factors.
* Apart from the placement of the boxes, with items assigned to two or more factors everything is as
  in 1.4.0.

## Citation

* `CITATION.cff`, `.zenodo.json` and README cite 1.5.0 with its DOI, 10.5281/zenodo.25345570.
  1.4.0 was not released on its own: its changes are part of 1.5.0. 1.3.1, the version
  submitted to the jamovi Library, keeps its DOI, 10.5281/zenodo.25280663.

# ItemSemanticLab 1.4.0

## Negatively worded items (reversed), declared by the user

* **New lists under the item texts:** *Items* fills itself with the names of the items (the
  variables of the factors or, without variables, the names that start the lines of the editor),
  and the reversed ones are moved to *Negatively worded items (reversed)* (option `negItems`,
  native jamovi lists as in the model terms of jmv's ANCOVA). None by default, and then every
  result is as in 1.3.1. Without variables, when some lines have a name and others not, a notice
  gives the lines without a name; a chosen item that is no longer an item is ignored with a
  notice. The
  module never decides by itself which items are reversed, and no score is recoded: the
  declaration changes how some results are read, never a cosine.
* **Pairs and groups:** a *Direction* column says whether the two items of a pair go the same way
  or in opposite ways; a pair of opposite direction is similar in topic, not a candidate for
  redundancy, and a group that joins both directions is marked *No: opposite directions*.
* **Definitions:** the confusion matrix counts positively worded and reversed items apart, and the
  reversed candidates for misassignment are marked (a negation moves an item away from its
  definition in the embeddings). A facet whose only close items are reversed is marked *Covered
  only by reversed items*, and a reversed closest item shows *(R)*.
* **Membership judgement (NLI):** a reversed item that contradicts its own definition is read as
  expected and not flagged; one that implies its own definition is flagged as the real alarm, and
  one that implies a facet and contradicts another is flagged too. The new option *High
  entailment from* (0.50 by default) sets when an item implies its definition; it also sets the
  mark for words shared with the hypothesis, which used a fixed 0.50. Reversed items are left out of
  *Another definition is more probable*, of the share of items whose own definition is the most
  probable and of the agreement with the embeddings, since neither probability chooses a
  definition for a negative item. Items not declared reversed that contradict their own definition
  are named, with the hint to declare them. A new table, *Negatively worded items in the
  judgement (NLI)*, gives for each reversed item its probabilities with its own definition, the
  other definition it contradicts most and a reading in words.
* **Semantic factor analysis:** a semantic factor made mostly of reversed items of several factors
  is noted (it may gather the negative wording).
* **Report:** a note under the item summary always says which items were declared (or *none*); the
  key findings, the applied interpretation, the Method paragraph, the reproducibility record and its
  R code say it too. The negation check of the texts names only the negations not declared.
  New *Reversed* columns appear in the link, item summary, item-definition, misassignment,
  loadings and NLI tables only when something is declared. Guides, *About your choices*, the help
  (`jamovi/docs/semsim.md`) and `docs/MODEL.md` explain the rules and the test with the public
  BFI-25 that decided them. Spanish translations in *usted*.


## Mistakes in the item texts and the definitions

* **Stress tests of the two editors** (`tests/testthat/test-text-stress.R`, documented in
  `docs/STRESS_TESTS.md`): more than 40 mistakes a user can make when typing or pasting the
  item texts and the construct definitions. Every one ends either in results or in a message
  that names what is wrong; none ends in an error of R.
* **Pasted text is cleaned first:** old Mac line breaks (CR alone) and the Unicode line
  separators now separate lines (before, the whole editor became one line); the byte-order
  mark, zero-width characters and no-break spaces copied from Word, PDF files or web pages no
  longer hide a name; text that is not valid UTF-8 is read as Windows-1252.
* **Names in other capitals** (`a06` for `A06`) are linked, as long as no two variables differ
  only in capitals.
* **Copies (cut and paste):** a line or a definition pasted twice, a block pasted twice and two
  items or two factors with the same text (apart from capitals, spaces or punctuation) are
  named in a message. A pair of items with the same text is marked "Same text" in the table of
  pairs, and the findings and the interpretation say first that its cosine of 1 is the copy,
  not a finding.
* **Clearer messages:** a name with no text (`a06:`) is reported instead of becoming the text of
  another item; a numbered list (`1. text`) gets a hint about the numbers; an item longer than
  the model reads (more than 300 words) is named; a definition written for a factor box
  without items is left out with its own note instead of dropping every definition; factor
  boxes with the same name, or with no name (now called by their position, `Factor 2`), are
  reported.
* **Large scales:** the permutation test within and between factors adds the cosines by
  columns (the same result, about six times faster: 1000 items in about 10 s instead of 60 s),
  and the network skips the separation of the nodes above 200 items (from about 150 s to 2 s).

## Documentation

* **README rewritten around what the module does now**, not version by version: one embedding
  model included (multilingual-e5-small) and the NLI model included, the construct anchors,
  item-definition similarity, semantic confusion matrix, candidates for misassignment, coverage of
  facets, discrimination, integrated warnings, the membership judgement (off by default), the
  optional *Guide: ...* texts (off by default) and the reproducibility record; the history moves to
  the table of versions and this file. The Spanish summary follows the same order. The abstract
  of `CITATION.cff` and the description in `.zenodo.json` name both included models and the
  comparison with the definitions. The analysis does not change.

# ItemSemanticLab 1.3.1 (released 2026-12-16, DOI 10.5281/zenodo.25280663)

1.3.1 is the version for the jamovi Library. It has everything in 1.3.0 plus the changes
below, which arrived after the v1.3.0 release was tagged, so that the archived release, the
citation and the submitted commit are the same code. The analysis computes the same results as 1.3.0.

## Module description and catalogues

* **The module's description names both included models**: the description of the module and
  of the analysis (`jamovi/0000.yaml`) and of the package (`DESCRIPTION`) now say that the
  membership judgement uses a natural language inference model included in the module. The
  model catalogues (`inst/models.csv`, `inst/nli-models.csv`) give `size_mb` in decimal
  megabytes (96.4), as the help does; they said 92.0, the size in MiB. Two Spanish messages
  about the model file of your own, which no longer exists, are removed from the catalogue.

* **Menu entry as in the other modules of the suite**: `jamovi/semsim.a.yaml` declares
  `menuSubgroup` (*Similarity*), `menuTitle` and `description`, so the compiled module keeps
  the subgroup and the description of the analysis; `R/semsim.h.R` is regenerated to match.

## Documentation

* **README** brought up to date with 1.3.0 and 1.3.1: the teaching guides (optional, off by default,
  headed *Guide: ...*), the NLI model in the table of models (96.4 MB plus its head), the
  changes after jamovi's review of 1.0.5, a table of the versions and the Spanish summary.
  The front page of the help panel (`jamovi/docs/index.md`) names the construct definitions,
  the membership judgement, both included models and the guides. README and help front page
  give the menu path with the *Similarity* heading and present 1.3.1 as the version sent to
  the jamovi Library.
* **Citation**: `CITATION.cff` and README cite 1.3.1 with its DOI, 10.5281/zenodo.25280663;
  1.3.0 keeps its own DOI, 10.5281/zenodo.25278823.

# ItemSemanticLab 1.3.0 (released 2026-12-16, DOI 10.5281/zenodo.25278823)

## Teaching guides back in the results, optional

* **How to read each table** (off by default, in *Report Content*): a short guide before each
  table and plot (what it shows, how it works, what values to expect and the most common
  misreading), 16 of them, including new ones for the construct definitions and the membership
  judgement, and *What this analysis does* at the top. jamovi accepted on 2026-12-16 that the
  guidance stays in the results while it is clearly separated from the reportable output, until
  its help panel is available.
* **About your choices** (off by default): each decision as it is set now (model, prefix, cutoff,
  link of the texts, factors, seed) and when another choice would fit better.
* **Separated by their title:** every teaching block starts with its own title, *Guide: ...*
  (*Guía: ...* in Spanish), and has a grey bar on its left. Whether the guides go into the
  report is the user's choice: both options are off by default and can be ticked.
* Spanish translations of all the guides, addressing the reader as *usted* like the other
  modules of the suite.

## Membership judgement by natural language inference

* **Membership judgement (NLI)**, a new optional section under the construct
  definitions, off by default. A natural language inference model reads each item as the premise
  and a sentence built from a definition as the hypothesis, and gives the probabilities of
  entailment, neutral and contradiction. It is a second reading of the definitions, pair by pair,
  next to the embeddings: it can tell an item from its negation, which the embeddings place very
  close, but it gives no matrix, network or factors.
* **Model included, nothing downloaded:** multilingual MiniLMv2 with 12 layers, fine-tuned on
  MultiNLI and XNLI (`MoritzLaurer/multilingual-MiniLMv2-L12-mnli-xnli`, MIT licence, about 100
  languages). Its encoder runs in edgemodelr as one GGUF file of 96 MB (CLS pooling; layers in Q8_0 and
  token table in Q5_0, like the embedding model; checked with SHA-256 before the first use) and
  its classification head is applied in R. On 393 test pairs the probabilities of the Q8_0
  encoder differ from those of the original model by 0.007 on average, with the same most
  probable label for 99 % of them; the Q5_0 token table moves them by 0.012 on average more,
  with the same label for 98.4 % of 250 public pairs (docs/MODEL.md).
* **Hypothesis:** each facet of the definition (default), the whole definition,
  or the sentence "This item measures {factor}." in the language of the items (English or
  Spanish). With facets (the same cut as the coverage),
  each facet is read on its own and the facet that the item implies most stands for the
  definition; **Facets per definition** keeps the facets closest to the item in the embeddings
  (2 by default, the same number for every definition), a new **Facet** column gives the own
  facet, and a contradiction with any facet judged is flagged. In the test with the BFI-25 and
  definitions of four facets, the own factor came first for 17 of 25 items with facets and for
  9 with the whole definition (docs/MODEL.md).
* **Prefilter:** each item is judged against the definition of its own factor and, by default,
  the two closest other definitions in the embeddings (0 judges all of them), so that a scale
  with many factors stays fast.
* **Table** (one row per item): entailment, neutral and contradiction with the own definition,
  the most probable other definition and its entailment, the margin, and a column that marks a
  contradiction with the own definition (from 0.50, adjustable), another definition that is more
  probable, and words shared with the hypothesis.
* **Key findings:** the share of items whose most probable definition is their own, the items
  that contradict their own definition (candidates for reversed wording or misassignment), those
  for which another definition is more probable, and how often NLI and the embeddings choose the
  same closest definition. A point of uncertainty names the items whose high entailment may come
  from shared words.
* **Computation:** after the "Activate calculations" button, in batches of 16 pairs sorted by
  length, with a progress bar and jamovi's checkpoint between batches; the result is kept with the
  file and only recomputed when the texts, the definitions, the models or the NLI options change.
* **Method paragraph and reproducibility code** include the judgement (model, hypothesis,
  number of pairs, prefilter, cut).
* **Cautions.** Under the table, short notes that depend on the run (**Cautions under the
  table**, on by default): marked items to read before deciding, items that share words with
  their hypothesis, hypotheses in another language than the items, and low entailments overall
  that point to the wording of the hypotheses. The help panel has a new *Cautions With the
  Membership Judgement (NLI)*: textual membership, not validity; evidence about content, not a
  certification; small models confuse shared vocabulary with entailment; the result depends on
  the wording of the hypothesis; the language must match; polarity is not guaranteed; review
  the marked items before deciding.
* References: Bowman et al. (2015), Williams et al. (2018), Conneau et al. (2018), Wang et al.
  (2021), Laurer et al. (2024) and Yin et al. (2019).

## Fixed texts only in the help panel

jamovi accepts in the results only short notes written from the data of the user, the Method
paragraph written from the run, and the keys of codes; general guidance on the method or on how
to read the output goes in the help panel, not even as an option that is off.

* **Removed: Reading notes under the tables** (`showReadingNotes`). The 19 fixed notes that it
  turned on (how to read the cosine matrix, the item-definition similarity, the confusion matrix,
  the coverage, the discrimination between definitions, the NLI table, the fit reference of Hu &
  Bentler, the residual rule, the atypical flag, shared words, the permutation test, the four
  tables of the semantic factor analysis, the groups, the link table and the status table) and
  the fixed sentences of three plot captions (similarity and residual, network, dendrogram) are
  in the help panel; the dendrogram has no caption now.
* **Removed: Information about the included model** (`showModelsInfo`) and its table, which was
  the same with any data. The facts of the model (languages, recommended length, dimension, file
  size, licence) are in the help panel under *Model Status*; the model used is in the status
  table and in the reproducibility record.
* **Unchanged:** notes with numbers or names of items and factors, warnings that appear only when
  the data call for them, the **Cautions under the table** of the NLI (all depend on the run),
  keys of codes in tables and captions, key findings, applied interpretation, Method paragraph
  and reproducibility record. An analysis saved with one of the removed options opens without
  it; an R call that passes `showReadingNotes` or `showModelsInfo` to `semsim()` must drop them.
* The help panel gains the few sentences that were only in the results (SRMR of .08 or less,
  2000 permutations, RMSR, numbering of the semantic factors, the dendrogram branches that mix
  factors, the model facts); Spanish translations of the removed texts are dropped.

## The included model in one file of 96 MB

* **One file instead of three pieces.** The jamovi Library accepts a bundled model as one GGUF
  file of less than 100 MB. multilingual-e5-small is now
  `inst/models/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf` (96.4 MB, SHA-256 `c254f5a5…76d47e8`):
  the twelve transformer layers stay in Q8_0, as before, and only the token table (250,037 tokens
  × 384 dimensions, three quarters of the file) is quantised to Q5_0. It was derived from the
  Q8_0 file of earlier versions with llama.cpp's `llama-quantize --token-embedding-type q5_0`.
* **Nothing is joined or copied.** The module checks the SHA-256 of the file before its first use
  in each session and loads it where the module is installed; the copy of 126 MB that earlier
  versions joined into the cache folder is deleted. The status table says *Ready (verified now)*.
* **Results move in the third decimal.** Against the Q8_0 file, on 144 public item texts in
  English, Spanish and German, the cosines between items correlate at least 0.999 and none
  changes by more than 0.004; the closest item or factor changed only where two values were
  almost tied. An analysis saved with an earlier version shows its results after pressing
  "Activate calculations" again.
* `docs/MODEL.md` (new section *The file included*, in English and Spanish),
  `docs/THIRD_PARTY.md`, the help panel, README and the developer documents describe the file,
  its origin, the command that makes it and how much it changes the results.

## Only the included model

* **"Your own model (.gguf file)" is removed.** The jamovi Library asked for it: a model file
  chosen by the user is saved inside the `.omv` and loaded in native code. The analysis now
  always uses the model included in the module, multilingual-e5-small, and the **Model** list
  has that model only.
* **"Compare with a second model" is removed with it**, since a second model is only possible
  with a model file of the user. The tables *Agreement between the two models* (overall and
  item by item), the plot *One model against the other* and its check box, and the sentences
  about the two models in the key findings, the points of uncertainty, the Method paragraph
  and the reproducibility code go too.
* **Fewer notices.** The five warnings shown with a model file of the user (not tested by the
  module, GGUF made for embeddings, large file, not comparable with another model, the
  `.omv` grows by the size of the file) and the point of uncertainty about it are gone.
* **One prefix, one model.** **Text prefix** now applies only to the included model (empty
  uses its own prefix, `query: `); it was shared by the main model and the user's model.
* **Model values that are no longer offered are not migrated.** "Your own model" (`custom`,
  until 1.2.0) and the models removed in 1.0.5 (`minilm`, `labse`, `bgem3`) were only in
  versions published in this repository, never in the jamovi Library. The code that rewrote
  those saved values inside jmvcore's private fields, and its notice, are removed (the review
  of 1.0.5 asked for it): such an analysis now stops with jmvcore's message about the **Model**
  option; choose the included model and press "Activate calculations". The choice of a second
  model is ignored.
* Help panel, README, `docs/MODEL.md`, `docs/DESIGN.md`, the Spanish catalogue and the
  end-to-end check (which no longer downloads a second model) follow the change.

## Fixes

* **Two plots now redraw when their options change.** jamovi only draws a plot again when an
  option of its `clearWith` changes. *Order the heat map by clusters* and the factor boxes are
  now in the `clearWith` of the heat map, so ticking the box reorders it at once; *Cutoff* and
  *Cutoff value* are in that of *Similarity and residual correlation of the pairs*, so the
  candidate pairs it names and highlights are always those of the table. The similarity
  matrices, kept with the file so that results come back without the button, moved from the
  state of the heat map to that of the *Model status* table, which is cleared only by the model
  and the prefix: changing the order of the heat map no longer asks for "Activate calculations".
  Every other plot was checked against its state and its drawing function.
* **No folder of the computer in the results.** The *Equivalent R code* names the model files
  as `path/to/<file>` (also the NLI model and its head), with a comment that says where the file
  comes from and how to check it with its SHA-256; the full path showed the user's account name
  and only worked on that computer.
* **`R/semsim.h.R` is exactly what the jamovi compiler writes.** The hand-written fallbacks for
  an older jmvcore (Color option, Text result) are gone; `DESCRIPTION` asks for
  `jmvcore (>= 28.3)` instead, and the continuous integration installs jmvcore from jamovi's
  repository and fails if the committed header differs from the generated one.

* **Coverage of the definitions**: only the factors that have a definition are the reference.
  Items of a factor without a definition (for instance a variable that groups every item, or
  items left out of the constructs) were counted among "the other factors", so one of them
  could be the closest item to a facet and mark it *No close item of its factor* although the
  items of its own factor were not farther than those of the other constructs. The table needs
  now two factors with a definition and items; the reproducibility code applies the same rule.

* **Model status** lists only the models used, the size of each file and whether it is ready;
  the folder column is gone. Sizes are in decimal megabytes with three decimals (96.439 MB), the same unit as the
  help and the option lists, and *Included model* shows the size of the installed file under
  *File size* instead of *Download size*, since nothing is downloaded.
## Coverage of the definitions

* **Covered narrowly**: a covered facet whose margin is under 0.01 is marked *Covered narrowly*
  in the table, listed in a note (factor, facet and margin) and in the key findings. Its closest
  item of the factor and its closest item of the other factors nearly tie, so a change in one
  item or another model can uncover it. The cut is a difference of cosines of the model (about a
  tenth of the spread of facet-item cosines with multilingual-e5-small). The note and the
  finding appear only when some facet is covered narrowly. The reproducibility code lists them.

# ItemSemanticLab 1.2.0 (released 2026-12-14, DOI 10.5281/zenodo.25200919)

## Coverage, discrimination and checks of the construct definitions

* **Coverage of the definitions** (new table, Report content, on by default): each definition
  is cut into facets at the full stops that end a sentence and at the semicolons; nothing else
  is cut, so the user decides the facets. For each facet: the closest item of its own factor,
  the closest item of the other factors, their cosines and the margin. A facet is marked *No
  close item of its factor* when the margin is below zero, the same rule as the candidates for
  misassignment, seen from the definition. The items of the other factors are the reference
  because a fixed cosine cannot say "close" for every model. Needs items in two or more factors.
* **Discrimination between the definitions** (new table, on by default): the cosine of every
  pair of definitions, closest first; a pair at or above **Very close from cosine** (0.90 by
  default) is marked *Very close*. The default was calibrated with multilingual-e5-small:
  definitions of constructs known to overlap scored 0.89 to 0.92, distinct ones 0.81 to 0.89.
* **Checks of each definition** (new *Check* column and notes of the table of definitions):
  very short (under 8 words), very long (over 80 words), very unequal lengths (the longest
  three or more times the shortest) and the language of each definition when it differs from
  the one of the items. They depend on the texts, so they are always shown.
* **Key findings** list the facets without a close item and the very close pairs; the
  **points of uncertainty** repeat the checks of length and language that apply.
* **Help panel:** new *Cautions With the Construct Definitions* (semantic closeness does not
  replace expert judgment or response evidence; very short or very long definitions distort
  the comparison; the definitions must be in the language of the items), the facets, and the
  two new tables. Their fixed reading notes follow *Reading notes under the tables* (off by
  default).
* The **reproducibility code** adds the facets, the coverage and the cosines between the
  definitions with the pairs above the cut.
* The facets are embedded with the items and the definitions in the same call; an analysis
  without definitions keeps the same results and the same cache as before.

# ItemSemanticLab 1.1.0 (released 2026-12-14, DOI 10.5281/zenodo.25187489)

## Construct anchors and item-definition similarity

* **Construct definitions** (new editor under the item texts): one line per factor, as
  `factor name: definition`, written apart from the items. They are embedded with the same model
  in the same call, but they never enter the analysis as items: the similarity matrix, the pairs,
  the groups, the networks and the factor analyses use the items only.
* **Checks of the definitions:** names that are not factors, factors with two definitions, names
  without text and lines left over are reported in a notice (the items are then analysed without
  the definitions); a notice also names the factors without a definition and warns when the
  definitions seem to be in another language than the items (a guess from common words, offline,
  that stays silent without enough evidence).
* **Anchors on the networks** (Plot options, on by default): each definition is a labelled box at
  the mean position of its three closest items, with dotted lines to the items of its factor.
* **Similarity of each item with the definitions:** the cosine with every definition, with the
  own definition, with the closest other one, and the margin (own minus closest other).
* **Semantic confusion matrix** (assigned factor by closest definition, with the share closest to
  their own per factor) and **Candidates for misassignment** (items closer to another definition
  than to their own, largest gap first). The key findings mention both when there are definitions.
* The **reproducibility code** includes the definitions: their cosines with the items, the margin,
  the semantic confusion matrix and the candidates for misassignment.
* The saved matrices of a file now include the definitions; an analysis without definitions keeps
  the same results and the same cache as before.

## Interpretation in the report, teaching text in the help panel

* **Key findings, Applied interpretation and Method paragraph are back in the results**, short
  and written only from the results of the run (they name items, values and tests). Each has
  its own check box under Report content and is on by default, as in MokkenLab and PLSsemLab.
  jamovi's documentation of the Text result recommends it for interpretive statements; what it
  rules out is fixed text that does not change with the data.
* The sentences that never change with the data (what the model measures, what a high
  similarity means in general, reversed items, what to do next) are not repeated in the
  results: they are in jamovi's help panel (jamovi 29), `jamovi/docs/semsim.md`, with the
  "How to read" of every table and plot.
* The Method paragraph is its own result, separate from the Reproducibility record.
* **Reading notes under the tables** (new, off by default): the table footnotes that are the
  same with any data (how a column is computed, the fit reference, what a loading is) are shown
  only when ticked. Footnotes written from the results, warnings and keys of codes (DIF sizes)
  are always shown. Rule: fixed text is off by default or in the help panel; text written from
  the results is on.

## Internal changes

* **Ribbon icon drawn like MokkenLab's.** `jamovi/icons/itemsemanticlab.svg` was a copy of the
  logo scaled down to 40 %, so its squares and lines fell between pixels, it used only part of
  the 74 × 44 canvas and its dotted links almost disappeared. It is now drawn directly on the
  ribbon grid, as in MokkenLab: squares of 9 px with a 3 px border on half-pixel coordinates,
  from the top to the bottom of the canvas, with the same colours and motif (two similar items
  in amber joined by a line, two items in blue linked by dotted lines). Nothing else changes.

# ItemSemanticLab 1.0.5 (released 2026-12-11, DOI 10.5281/zenodo.25081987)

Changes asked for by the review of the jamovi Library (review of 1.0.4, December 2026).

## Nothing is downloaded

* **The model is part of the module.** multilingual-e5-small (Q8_0, 126 MB, MIT licence), the
  same file that earlier versions downloaded, is included in `inst/models` in three pieces of
  about 42 MB (GitHub does not accept files of more than 100 MB). Before its first use the module
  joins them in the user's cache folder (or R's temporary folder) and checks the SHA-256. The
  analysis no longer fetches anything, so it can also run where there is no network.
* The options "Allow downloading the model" and "Download the model again", and the download
  code, are removed.
* **Why this model:** mainly its size, the smallest of the four (with MiniLM); over MiniLM it
  covers about 100 languages instead of about 50 and texts of 512 tokens instead of 128, it is
  MIT licensed, and it was already the default, so earlier results stay comparable. See
  `docs/MODEL.md`.
* **Saved analyses still open.** An analysis saved with MiniLM-L12, LaBSE or bge-m3 as the main
  or the second model opens with the included model and no second model, and a notice names the
  model that left the list (jamovi would otherwise stop with "Argument 'compareModel' must be
  one of ...").
* MiniLM-L12, LaBSE and bge-m3 are no longer in the list of models. Any of them can still be
  used as your own model file (their GGUF files stay in the release ItemSemanticLab-models v1.0.0).

## Item-text editor

* **The editor has its full width in jamovi 28.11.** jamovi's panel grid gave its column the
  width of its content, which is zero for the editor; the box now stretches and has a minimum width.

## Results without help text

* "Before you start", "About the chosen model", "About your choices", "Key findings",
  "Applied interpretation" and the 17 "How to read…" guides are no longer part of the results,
  with their options ("Key findings", "About your choices", "How to read each table"). Their texts
  are kept word for word in `docs/ayuda/ayuda-en.md` and `docs/ayuda/ayuda-es.md`, for jamovi's
  help panel and the manual.
* The quick checks of the item texts (duplicates, very short or long texts, negations) are now
  notes of the item summary, and the longest notes of the tables are one sentence.

## Short explanations where jamovi allows them

* **A note on every table.** Tables that had no note now say in one sentence how to read
  them: model status (the model runs on this computer), link table, similarity matrix, fit
  of the factor model (reference values of Hu & Bentler, 1999) and residual pairs.
* **One-sentence notes about the result**, shown only when they apply: the least typical
  item, a most similar pair across factors, the within/between comparison, the link with the
  residuals, the pairs that meet both conditions (at most five named), items with moderate or
  large DIF, and a first component that holds most of the similarity.
* **A one-sentence caption under every plot** (heat map, dendrogram, similarity against
  residuals, one model against the other), next to the existing ones of the network and the
  factor diagram.
* **Help for jamovi's help panel** in `jamovi/docs/index.md` and `jamovi/docs/semsim.md`,
  in the layout of jamovi's own analyses (Overview, When to use it, Assumptions, Options,
  Results, Example, References). `docs/ayuda` keeps the texts as they were in the results.

## Colour and jamovi's own result types (jamovi 28.14 or later)

* **Optional highlight colour.** The "Label color" and "Color of the strongest lines" lists
  are removed: labels and lines follow jamovi's theme. A new "Highlight with a color" check box
  (Plot Options > Highlight, off by default) with a colour picker marks only what deserves
  attention: the candidate pairs in the plot of similarity against residual correlation, the
  pairs where the two models disagree most, the lines between items of different factors in the
  network (also dashed) and the most similar residual arcs of the factor diagram. The colour is
  never the only cue (the marked points are named, the marked lines dashed), and a one-sentence
  caption says what it marks.
* **Reproducibility in jamovi's own result types.** The record and the Method paragraph are a
  Text result; the equivalent R code is Preformatted. No html and no inline styles are left in
  the results.
* **No "Technical information" at the end of the report.** The versions are in the
  reproducibility record, the model folder in the status table, and the SHA-256 of your own
  model file now goes in the reproducibility record. The few messages that matter (joining the
  included model, a second model equal to the main one, repeated identifiers) are notes of the
  status table; load and run times are no longer shown. It had no option, so saved analyses
  are not affected.
* The module now needs jamovi 28.14 or newer (`minApp: 28.14.0`), for the Color option.

## Panel

* **"Activate calculations" comes after everything it uses:** the factors, the item texts and the
  Semantic Model box.
* **One way to give each input.** Your own model is chosen only with jamovi's file dialog (the box
  for a typed path is removed), and there is one prefix field ("Text prefix", which applies to the
  main model and to your own model). Saved analyses that used the typed path or the second prefix
  field need the file and the prefix to be given again.
* "Link table" sits directly under the item-text editor; two titles of the network options are
  shorter.

## Your own model in the record

* The model is named by the name of the file you chose, not by jamovi's copy of it in the session,
  in the status table, the reproducibility record and the method paragraph. The equivalent R code
  writes `path/to/<file name>` with a comment to replace the folder.
* Its saved matrices are found again when a saved file is reopened: their key is the file name,
  its size and a hash of its first and last megabyte, not the session path.
* The number of dimensions of the method paragraph is saved with the matrices, so a reopened
  file no longer says "NA dimensions" and two analyses with different models keep their own value.

## Translation

* The Spanish catalogue is complete again (one message of 1.0.4 had no translation).

# ItemSemanticLab 1.0.4

Corrections asked for by the review of the jamovi Library (audit of 1.0.3). The numbers of the
results do not change and no option is renamed, so saved analyses are not affected.

## Build

* **The module builds from a fresh clone.** The npm package `brace` (Ace editor), which the editor
  of the item texts requires, is now included in `jamovi/js/node_modules/brace` (only the files the
  editor uses, unchanged; see `docs/THIRD_PARTY.md`), as Rj and SEMLj do.

## Your own model file: two ways

* **The model file can be chosen with jamovi's own file dialog** (a `File` option, jamovi 28.4 or
  newer). jamovi copies the file into the analysis and saves it inside the `.omv`, so the file grows
  by the size of the model and the analysis travels with it. A notice says so, with the size.
* **Or its full path can be written** in a native text box, for large models: the file is read in
  place and the `.omv` stays small, but the path only works on that computer (a notice says so).
  When both are given, the chosen file is used. The hand-built path box and its JavaScript are gone.
* The module now needs jamovi 28.4 or newer (`minApp: 28.4.0`).

## Fixes

* **Results of an earlier model file no longer stay on screen.** Changing the path or the prefix of
  your own model now clears every result that depends on the model.
* **The within/between table explains itself with one factor:** the message that it needs at least
  two factors is now a note of the table (it was lost, leaving an empty row).
* **A download that ended abnormally no longer blocks the analysis for two hours.** A lock left by a
  closed jamovi or a stopped engine is removed when its process no longer exists (macOS and Linux),
  when it belongs to the same engine, or when the download has shown no progress for 3 minutes.
* **Indentation of the equivalent R code** uses the non-breaking space character instead of the
  HTML entity, which a future jamovi will show literally.
* The cache folder on Windows is computed without changing the environment of the engine.

## How the analysis runs

* **The tables show the items before the button is pressed.** An `.init()` lays out, from the
  options alone, the link table, the rows and columns of the similarity matrix, the rows of the item
  summary and of the agreement by item, and one network per factor; the run fills in the values.
* **Results are kept the jamovi way.** The factor model, the DIF regressions and the similarity
  matrices are kept in the state of the results that show them (and saved with the file), no longer
  in memory of the R engine; only the loaded model stays there. Changing a color or a cutoff still
  does not fit the factor model or run the language model again.
* `.run()` and `.fillPsychometrics()` are split into smaller steps (no change in the results).

## Polish

* **The options panel starts with the data:** the factor boxes and the grouping variable are at the
  top, as in jamovi's own analyses, followed by the editor of the item texts and the "Activate
  calculations" button. Then the boxes "Semantic Model" and "Pairs and Cutoff" (the number of pairs,
  the matrix size, the cutoff, the order and the seed), and the boxes that were already there.
* "Calculation needed" is a jamovi notice (it follows the theme); "Before you start" is hidden once
  the analysis has results.
* The dendrogram and the groups cite Murtagh and Contreras (2012); four references gained a link.
* Whole translatable sentences for the method paragraph and the cloud warning; the editor's hints
  are translated. "Link table" as the checkbox label, sentence-case titles and American spelling.
* The editor of the item texts no longer runs the analysis itself (its run icon and the Ctrl/⌘ +
  Shift + Enter shortcut pressed the "Activate calculations" button through the page): it writes the
  texts when it loses the focus, and the calculation starts with the button.
* The module no longer adds a style sheet to the options window: the editor's styles are set on its own
  elements, and the rule that lifted jamovi's "Add New Factor" button above the factor names (1.0.3) is
  removed. That stacking is jamovi's to fix and has been reported to jamovi.
* "Download the model again" is enabled only when downloads are allowed.
* Provenance metadata removed from the SVG icon and logos.

# ItemSemanticLab 1.0.3 (released 2026-11-29, DOI 10.5281/zenodo.24662379)

Example data and a guide to try the module, found while checking the repository against the
pre-submission list of the jamovi Library. The results are the same as in 1.0.2 and no option
changes, so saved analyses are not affected.

## Changes visible to users

* **Example responses:** the Data Library of jamovi (*Item Semantic Lab*) now also has answers, so
  that the link with the factor model and DIF can be tried. *BFI items* and *BFI responses*: the 25
  IPIP items of `psych::bfi` and the real answers of its 2800 respondents (with gender, education and
  age), from the SAPA project. *CPC-12R synthetic responses*: 300 **simulated** respondents answering
  the 12 CPC-12R items, clearly marked as not real. The 70-item set stays texts only, because a
  factor model of 70 items takes many minutes to fit.
* **The editor of the item texts accepts more forms of name.** A line is linked by name when it
  starts with the name of the variable followed by a colon (`A06: text`), as before, or by a period,
  a closing parenthesis, a tab or a hyphen between spaces (`A06. text`, `A06) text`, `A06<TAB>text`),
  the forms that come from a codebook or a spreadsheet. Before, such lines were taken for texts
  without name and linked by position, so a codebook pasted with `A06.` or `R01r.` at the start of
  every line gave "These items have no text" although they had one. The names with a period or a
  tab need a digit (`R06`, `q_90`), so a text that starts with a word and a period is still a text.
* **The syntax of the item texts is explained where the user looks:** a paragraph "How to write the
  item texts" in the instructions that open with the analysis (English and Spanish), an example of
  the forms of name in the empty editor, and a section in the README.
* **The instructions that open with the analysis start with what the module does** (what it is for, what it
  can show and how it works in one paragraph) and only then talk about the models and the downloads.
* The title of the box for the path of a model of your own is shorter, and the path no longer appears twice
  in the panel (the option had no control of its own and the compiler added a second box under the button).
* **The button "Add New Factor" is above the names of the factors and the icons of the type of variable.**
  jamovi paints that button at a stacking level (10) below the name box of a factor (98) and the icons of
  its list, so they covered it when the list was long or a factor was added. The button goes above them in
  the list of factors of this module only.
* **The tables "Agreement between the two models" appeared empty when no second model was chosen:** the
  condition that hides them was evaluated as true. They (and the guide and the scatter plot of the two
  models) now show only with a second model.
* **The equivalent R code keeps its lines in the PDF export** of the results (it came out in a single line);
  it is shown as a list without bullets with one item for each line (the PDF export ignores line breaks but
  keeps the items of a list apart), and copying it from jamovi gives the code back.
* **The diagram of the fitted factor model grows with the number of items:** its width follows them, and with
  more than 12 items the values of neighbouring arrows are placed at alternate heights, so that 25 items are
  readable.
* **Semantic factor analysis:** the congruence of Tucker is no longer rounded to two decimals (that was the
  default of psych); the warning about the rotation that did not converge is said in plain words; and a new
  option, "Remove what all the texts share (center on the mean item)", takes out the general component that
  holds most of the variance of a cosine matrix. In a test with the 70 SPI items it raised the share of items
  on the factor of their own from 20 to 50 % with e5-small and from 26 to 41 % with LaBSE, and did not change
  it with MiniLM or bge-m3, so it is an option and not the default.
* **The factor model and the DIF are kept.** Changing the options of the graphics no longer fits the factor
  model (or the DIF regressions) again: the result is kept while the data, the factors and the scale of
  the items do not change. When a fit takes more than a minute, a note under the table says so; with 70
  items lavaan took more than ten minutes in our test.


## Internal changes

* The README has a "Try it" guide that goes from the example data to the results, and
  `data/README.md` describes the origin and the licence of the five datasets and their references
  (Goldberg, 1999; Revelle, Wilt, & Rosenthal, 2010; Condon, 2017).
* Stress checks with missing values, an item that is all missing or constant, only 10 respondents,
  variable names with accents, spaces and symbols, an item stored as text, an empty data set and no
  variables at all ran without failures.

# ItemSemanticLab 1.0.2 (released 2026-11-29, DOI 10.5281/zenodo.24657330)

Housekeeping for the jamovi Library, after checking the repository against what jamovi's
audits asked of MokkenLab and EGAnetLab. The results are the same as in 1.0.1 and no option
changes, so saved analyses are not affected.


## Internal changes

* **One icon route.** The ribbon icon comes only from `menuIcons:` in `jamovi/0000.yaml`
  (`jamovi/icons/itemsemanticlab.svg`). The `icon:` key, which jamovi does not read, and the
  file it pointed to, `jamovi/assets/itemsemanticlab-icon.png`, were removed, so the PNG is no
  longer packaged into the module. The duplicate `docs/logo/analysis-itemsemanticlab.svg` and
  the obsolete `docs/logo/0000.yaml-fragment.txt` were removed too, and `R/00jmv.R` is tracked
  like in the other modules of the suite.
* **Long calculations yield to jamovi.** The permutation tests (within and between factors,
  residual link), the factor model and the DIF regressions call jamovi's checkpoint, so a
  change in the options panel stops an out-of-date run instead of letting it finish; the
  handlers that turn errors into notices let jamovi's stop request through. The results do not
  change (the permutation draws come in the same order).
* **`citation("ItemSemanticLab")` cites the installed version** and the Zenodo DOI of all the
  versions, with the author as in `DESCRIPTION` (it used to cite a fixed version and a
  shortened name).
* The descriptions of the module and of the analysis (`jamovi/0000.yaml` and `DESCRIPTION`) now
  say what the module does today: the link with the factor model and DIF, the comparison of
  two models, the semantic factor analysis and the model of your own.
* The GPL header was added to the files that lacked it (the three `.yaml` of the analysis,
  `R/sfa.R` and the tests).
* Files that are not part of the module were removed: the workflows and scripts used to convert
  the models and compute reference matrices (`embeddings.yml`, `gguf-catalog.yml`, `gguf-r.yml`
  and their scripts in `data-raw/`), the brief of the packaging test, the manual test guide of
  the factor boxes and `CLAUDE.md`. They stay in the history of the repository.
* `docs/DESIGN.md` was rewritten to record the decisions of the module as they are today, and
  the README describes what the module does and how to install it.

# ItemSemanticLab 1.0.1 (released 2026-11-29, DOI 10.5281/zenodo.24656417)

Corrections after an independent review of the 1.0.0 output, checks of the item texts, and
three additions: an optional semantic factor analysis, the use of a model file of your own and a
more compact report.

## Changes visible to users

* The cutoff is always stated with the number of pairs that reach it, and the report warns when
  it keeps almost every pair or none.
* "Groups of near-redundant items" are now groups of items connected at the cutoff, with the
  lowest similarity inside each group, the share of pairs at the cutoff and a column that marks
  the real candidates for redundancy.
* One rule (absolute value at or above the value chosen) decides which residual correlations are
  high in the table, the counts, the diagram and the key findings.
* "Points of uncertainty" now include the disagreement between two models, a cutoff that does not
  tell the pairs apart and the warnings of the factor model.
* Checks of the item texts (duplicates, very short or long items, strange characters and
  negations) appear among the warnings.
* A new optional section, **Semantic Factor Analysis**, runs an exploratory factor analysis of
  the cosine matrix with the psych package (no responses and no Python): semantic loadings,
  eigenvalues, fit (KMO, RMSR, variance) and the congruence of Tucker between the semantic
  factors and the factors you defined. The number of factors is chosen by the user, because the
  retention rules designed for responses are not reliable with embeddings.
* **A model of your own:** the list of models has the option "Your own model (.gguf file)", with
  a wide box for the full path of the file and one for its text prefix. The module checks the
  file, does not download or delete anything, warns with jamovi notices that it has not tested
  or verified the file, and writes the path, size and SHA-256 of the file in the technical
  information.
* The table of the models of the list no longer has the long free-text column (the model cards
  already say what each is useful for), so it fits on the screen.
* The matrix table shows at most 30 items by default (option "Items shown in the matrix table"),
  with a note when it is cut; the heat map and all the other results use every item.
* The axes (numbers and ticks) no longer appear in the network and in the diagram of the factor
  model: with the theme of jamovi they could come back, so every axis element is now removed
  one by one.
* The semantic diagram in the style of a path diagram was removed: the network of the items shows
  the same information more clearly, and both shared their plot options. The diagram of the
  fitted factor model stays, with the option for a second-order factor.
* A Method paragraph, ready to copy, is written from what the run did and added to the
  reproducibility record.

# ItemSemanticLab 1.0.0 (released 2026-11-29, DOI 10.5281/zenodo.24652635)

First release. The module, in the jamovi menu *Item Semantic Lab > Semantic Similarity*, shows
how much the items of a scale resemble each other in meaning and how that relates to the
psychometrics of the scale. The embedding models run on your own computer (edgemodelr and GGUF
models, downloaded once); the texts of your items never leave it, and no account or API key is
needed. It needs the desktop version of jamovi 2.7 or later.

## Changes visible to users

* **Similarity of the wording:** cosine matrix, heat map, most similar pairs with their shared
  words, summary and atypical items, groups of near-redundant items at a cutoff you set, and a
  dendrogram. The factor boxes ("Factors and Items") link the items to the texts of an editor
  (one per line, as `id: text`).
* **Dimensional structure:** similarity within and between factors, with a permutation test.
* **Comparison of two models:** agreement of the order of the pairs and of each item, with a
  card for each model (facts, advantages and points to take into account).
* **Link with the answers:** residual correlations of a lavaan factor model against the
  similarity (Mantel-type permutation test), candidates for local dependence, and differential
  item functioning by group (ordinal logistic regression).
* **Graphics:** a semantic diagram in the style of a path diagram, the diagram of the fitted
  factor model with the residuals coloured by similarity, the network of the items (all the
  items, one for each factor, or both), and two scatter plots, all customisable in "Plot
  Options" and following the palette chosen in jamovi.
* **Teaching text:** key findings, a guide to every table and graphic, an explanation of your
  choices, an applied interpretation in four questions (what happened, why, what it means, what
  to do now), native references under the tables (complete list in `docs/Bibliography.md`) and a
  reproducibility record with the equivalent R code.
* Interface and results in English and Spanish.


## Internal changes

* Repository organised as a Lab-suite module: the repository root is the module and the
  documentation, metadata and folder layout follow MokkenLab, EGAnetLab, PLSsemLab, FiabilityLab
  and AssumptionsLab.
* Module icon and logo in the visual line of the suite: two similar items (amber) linked by a
  thick connector, and two distant items (blue) linked by dotted ones.
* Item texts in `data/`, registered as example datasets, and the models in the repository
  `ItemSemanticLab-models`, checked with their SHA-256.
* The packaging test of edgemodelr inside a jamovi module is kept on the `packaging-test`
  branch (tag `packaging-test-v1`); its findings are in DEVELOPER_GUIDE.md §19.
