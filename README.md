<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/itemsemanticlab-logo-dark.svg">
    <img src="docs/logo/itemsemanticlab-logo.svg" alt="ItemSemanticLab" width="560">
  </picture>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License: GPL v3"></a>
  <a href="https://github.com/ArchieJamDev/ItemSemanticLab/releases/tag/v1.10.0"><img src="https://img.shields.io/badge/version-1.10.0-E6AC40" alt="Version 1.10.0"></a>
  <a href="https://doi.org/10.5281/zenodo.25456032"><img src="https://img.shields.io/badge/DOI-10.5281%2Fzenodo.25456032-blue" alt="DOI 10.5281/zenodo.25456032"></a>
  <img src="https://img.shields.io/badge/jamovi-28.14%2B-6B8E23" alt="jamovi 28.14 or later">
  <a href="https://github.com/ArchieJamDev/ItemSemanticLab/actions/workflows/jamovi-check.yml"><img src="https://github.com/ArchieJamDev/ItemSemanticLab/actions/workflows/jamovi-check.yml/badge.svg" alt="Validate jamovi module"></a>
  <img src="https://img.shields.io/badge/models-included%2C%20offline-555555" alt="Models included, offline">
</p>

A jamovi module that measures the **semantic similarity of the items of a scale** with a
sentence-embedding model that runs on your own computer, compares the items with the
**definitions of the constructs** they should measure, and sets all of it next to the
psychometrics of the scale: the residual correlations of a confirmatory factor analysis
(local dependence) and differential item functioning (DIF). It also reads **situational
judgement tests (SJT)**, scenario by scenario and option by option, and **second-order
definitions** (a general construct above some factors).

> **Latest release: 1.10.0** (2026-12-20, [DOI 10.5281/zenodo.25456032](https://doi.org/10.5281/zenodo.25456032)),
> with **practice data** in jamovi's Data Library: two **analyses ready to run**, BFI-25 and AOT-SJT, a real situational judgement test of 16 scenarios, with every box already filled in. Since 1.9.0 the scenarios of situational judgement items can be dragged to the factors of their definitions (*Semantic Factors*), without response data. **Version 1.3.1** is the version
> submitted to the jamovi Library. Two language models are part
> of the module and run offline, so nothing is downloaded and no text leaves your computer:
> **multilingual-e5-small** for the embeddings of every analysis and **multilingual MiniLMv2
> mnli-xnli** for the optional membership judgement by natural language inference (NLI). Every
> change, version by version, is in [`NEWS.md`](NEWS.md); the design is in
> [`docs/DESIGN.md`](docs/DESIGN.md).

## Contents

- [Why ItemSemanticLab?](#why-itemsemanticlab)
- [What it does](#what-it-does)
- [Screenshots](#screenshots)
- [Versions](#versions)
- [Install](#install)
- [Local models](#local-models)
- [Example datasets](#example-datasets)
- [For developers](#for-developers)
- [How to cite](#how-to-cite)
- [License & author](#license--author)
- [Resumen en español](#resumen-en-español)

## Why ItemSemanticLab?

Items of the same scale that say almost the same thing tend to share variance
that the factor model does not explain, and a similar wording can make an item
behave differently across groups. An item can also read closer to another construct
than to its own, and a facet of a construct can end up with no item at all.
ItemSemanticLab measures how much the items of one scale resemble each other and
the definitions of their constructs, and puts that next to the psychometric numbers:
the similarity of every pair of items next to the residual correlations of the CFA,
and the DIF of every item next to how much it resembles the rest of the scale.
Comparing two language versions of a scale is a secondary use of the same similarity.

The same questions apply to a **situational judgement test (SJT)**: does each scenario ask for
the construct it should measure, does each response option sit where its declared level says,
or does it lean towards another construct? And when a few factors are meant to sit under a
**general construct**, does its definition really group them, or is it close to everything?
And does each factor hold together in its wording, or does an item raise that consistency only
by leaving a facet of the definition without an item?
ItemSemanticLab answers these questions from the texts alone, before any data are collected.

## What it does

The module has one analysis, **Semantic Similarity**, in **Analyses > Item Semantic Lab**,
under the *Similarity* heading of the menu. Only the results you ask for are computed; the
optional parts are marked below with their default.

### Item texts and their link to the variables

- An editor for the **item texts**, one line per item, linked to the variables of the factor
  boxes by name (`A1: text`) or by position. With no variables the analysis runs on the texts
  alone. The **link table** shows how each text was linked, and the module reports names that
  match no item, items with two texts or none, and texts left over; it never guesses.
  See [How to write the item texts](#how-to-write-the-item-texts).

### Similarity of the wording (the main analysis)

- **Cosine matrix** between the items (the table is cut at 30 items, adjustable; every other
  result uses all of them) and a **heat map**, ordered by clusters if you want.
- **Most similar pairs** with the words they share, and the **items compared with the rest of
  the scale** (mean similarity, closest item, atypical items).
- **Groups of items connected at a cutoff** you set (a cosine value or the top percent of the
  pairs) and a **dendrogram** (hierarchical clustering).
- **Similarity within and between factors**, with a permutation test.

### Construct definitions

Optional: one line per factor in a second editor, written as `factor name: definition`. The
definitions are embedded with the same model, but they never enter the analysis as items: the
similarity matrix, the pairs, the groups, the networks and the factor analyses use the items
only. Each table below has its own check box and is on by default once there are definitions.

- **Construct anchors:** each definition is drawn on the networks as a labelled box near its
  most similar items, with dotted lines to the items of its factor (Plot Options, on by default).
- **Item-definition similarity:** for each item, the cosine with the definition of its own
  factor and with the closest other one, and the margin between them.
- **Semantic confusion matrix:** the factor of each item against the factor of its closest
  definition.
- **Candidates for misassignment:** items closer to another definition than to their own,
  largest gap first.
- **Coverage of the facets:** each definition is cut into facets (its sentences, or the parts
  you separate with semicolons). A facet is *uncovered* when no item of its factor is closer to
  it than the items of the other defined factors, and *covered narrowly* when the margin is
  under 0.01.
- **Discrimination between the definitions:** the cosine of every pair of definitions; a pair
  at or above an adjustable cut (0.90 by default, calibrated with multilingual-e5-small) is
  marked as very close, because those constructs already overlap on paper.
- **Definitions without factors (from 1.5.0):** with no item assigned to a factor (texts
  without variables, or one factor box with every item), the definitions are free anchors: each
  item gets its cosine with every definition, its closest definition and the difference with the
  second one, and each definition the count of items that land clearly on it (difference of
  0.01 or more). The confusion matrix, misassignment, coverage and NLI need factors and are left
  out.
- **Checks of the definitions:** notices when a name matches no factor, a factor has two
  definitions, a definition is empty or missing, a definition is very short (under 8 words) or
  very long (over 80), the lengths are very unequal (3 to 1 or more), or a definition seems to be
  in another language than the items.

### Membership judgement by NLI (optional, off by default)

- A second reading of the definitions by a **natural language inference model** included in the
  module (multilingual MiniLMv2, 12 layers, fine-tuned on MultiNLI and XNLI). It reads each item
  as the premise and a hypothesis built from a definition, and gives the probabilities that the
  item **implies** it, **contradicts** it or neither.
- The hypothesis is, by default, **each facet of the definition** (the facet the item implies
  most stands for the definition); it can also be the whole definition or the sentence
  *"This item measures {factor}."*. Each item is judged against its own definition and the
  closest other definitions in the embeddings (two by default, 0 judges all), with the closest
  facets of each (two by default).
- One row per item: the probabilities with its own definition, the facet it implies most, the
  most probable other definition and the margin, with marks for a **high contradiction**
  (reversed wording or misassignment; from 0.50 by default), **another definition that is more
  probable**, and **words shared with the hypothesis** (a small model can take them for
  implication).
- It runs after the button, in batches with a progress bar, and the result is saved with the
  file. It is evidence about the text, not about validity.

### Negatively worded items (optional, from 1.4.0)

- Lists under the item texts to declare which items are **worded in the negative** (reversed):
  the names of the items fill the list by themselves, with or without variables. None
  by default; the module never guesses it and no score is recoded: the declaration only changes
  how the results are read, never a cosine.
- A pair of an item and a reversed item is **similar in topic, opposite in direction**: it is
  marked in a *Direction* column and is never a candidate for redundancy, nor is a group that
  joins both directions.
- The confusion matrix counts positively worded and reversed items apart, reversed candidates
  for misassignment are marked (a negation moves an item away from its definition), and a facet
  **covered only by reversed items** is marked.
- In NLI a reversed item that **contradicts** its definition is what is expected and is not
  flagged; one that **implies** its definition is the real alarm. Reversed items are left out of
  the agreement, since neither probability chooses a definition for a negative item, and get a
  table of their own that says in words how each one was read.
- The declared items (or *none*) are always stated under the item summary and in the
  reproducibility record.

### Second-order definitions (optional, from 1.7.0)

- **General constructs in a box of their own:** the box *Second-Order Definitions*, right under
  the construct definitions, takes one general construct per line, such as
  `Stability > Agreeableness, Conscientiousness, Neuroticism: definition`, over some factors (or,
  without factors, over some definitions); several generals are allowed, and factors may stay
  outside them. The general definition is an anchor of its own. A line of the box that does not
  declare a general construct is named in a notice; lines with `>` written in the box of the
  definitions (as in the first builds of 1.7.0) are still read.
- **What it reports:** each general definition against the definitions under it and the others
  (and the centre of its definitions), items closer to the general definition than to their
  own, definitions closer to another general, and the facets of the general definition with
  their closest items inside and outside its constructs. On the network the generals are
  white boxes joined to the anchors of their constructs; with the factor model of your data
  they become the second-order factors of the diagram. With situational judgement items each
  scenario and option is compared with the general of its principal construct, as a declared comparison
  (like the domain anchor) that never competes with the definitions.
- **What it cannot say:** the texts cannot show that the answers are hierarchical; a
  second-order model, a bifactor model and correlated factors can fit the same texts.

### Semantic consistency (from 1.8.0)

- **The logic of `psych::alpha()` on the texts:** for each factor with three items or more, the
  formula of the standardized alpha with the mean similarity of its items; for each item, its
  similarity with the rest of its factor (r.drop) and the consistency without it.
- **On the cosines centered on the mean item**, never on the raw ones (which give 0.96 or more
  for any factor), and with no sign changed for reversed items.
- **Balance with the coverage:** with definitions, the facets covered in each factor and the
  facets each item is needed for; an item whose removal raises the consistency but loses a facet
  is marked, so that the consistency is never raised by narrowing the construct.
- **What it cannot say:** it is a description of the wording, not a reliability and not an
  expected alpha; general language models do not turn similarities into correlations between
  answers.
- **Descriptive omega of the semantic factors:** with the semantic factor analysis, the
  one-factor omega of the loadings of the items of each semantic factor, as semanticfa reports
  it; descriptive, not hierarchical, not a reliability.

### Situational judgement items, SJT (optional, from 1.6.0)

For the items of a **situational judgement test (SJT)**: a scenario followed by response
options, each with the level of the construct that you declare. The check box was called
*Scenario mode* in the first builds; the internal option is still `scenarioMode`, so saved
analyses open as before. See [How to write situational judgement items](#how-to-write-situational-judgement-items-sjt).

- **Situational judgement items in the same editor:** with *Situational judgement items* checked, each block is
  one scenario: an identifier, `SCENARIO:` (or `ESCENARIO:`, `SITUATION:`, `SITUACIÓN:`,
  `STEM:`) with the scenario proper, and options as `A [low]: text` with the level you declare
  in the principal construct (the factor box of the scenario). The module never invents a level.
- **Semantic Factors (from 1.9.0):** without response data, the panel *Semantic Factors* inside
  *Semantic Model* lists the identifiers of the scenarios on the left and one box per construct
  definition on the right; drag each scenario to its factor (or to several). With several, the own
  definition is the closest of them and only the others count as contamination. With data, the
  factor boxes of the variables decide. From 1.9.1 the variable-text link table shows the
  factors declared there, with a note saying where they come from.
- **What it reports:** the cosine of each scenario with its own definition and the closest one;
  for each option its closest facet and the closest definition of another construct (possible
  contamination); unbalanced elaboration of the options (length and closeness to the facets);
  the similarity between options; and, with a `Domain:` line in the definitions, the domain
  saturation of each scenario.
- **Order against the declared levels (optional, off by default):** a contrast of poles built
  from the options themselves, never comparing an option with itself. In a validation fixed in
  advance ([`docs/VALIDATION_PLAN.md`](docs/VALIDATION_PLAN.md)) it did not meet the agreed
  criterion with the public IPIP markers, so it stays off unless you turn it on, and it is read
  as coherence of content, not validity.

### Link with the answers (optional, off by default)

- **Residual correlations of a lavaan factor model** (ordered categories with WLSMV, or continuous
  with MLR) against the similarity of the pairs, with a Mantel-type permutation test, the fit of
  the model and the pairs that are candidates for local dependence.
- **Differential item functioning by group** by ordinal logistic regression (uniform and
  non-uniform DIF, change in Nagelkerke R², Holm-adjusted p values), next to the mean similarity
  of each item.
- **Semantic factor analysis** (optional): an exploratory factor analysis of the cosine matrix
  with psych, nobody's answers involved, compared with your factors by Tucker's congruence.

### Graphics

- Heat map, dendrogram, **network of the items** (one network, one per factor or both; by meaning,
  spring or circle layouts), **diagram of the fitted factor model** with the residuals coloured
  by similarity (optional second-order factor), and a **scatter plot of the similarity against the
  residual correlations**. Sizes, labels, lines, legend and an optional highlight colour are in
  Plot Options.

### Integrated warnings

- No empty tables: a result with nothing to show for this run is hidden (from 1.7.0).
- Warnings appear only when the run gives a reason. The notes under each table point out the
  items, facets or pairs that need a look; the **key findings** list the uncovered facets and the
  very close definitions; and the **points of uncertainty** name what weakens this run: a cutoff
  that keeps almost every pair or none, a factor model with warnings or a limited fit, fewer than
  10 items, definitions that are too short, too long, unequal or in another language, and items
  that share many words with their NLI hypothesis. The NLI table adds short notes for marked
  items, shared words, a language that differs or low entailments (**Cautions under the table**,
  on by default).
- The fixed cautions, the same for every run (semantic closeness does not replace expert
  judgement or the evidence from the answers; very short or very long definitions distort the
  comparison; the definitions must be in the language of the items; NLI judges the text, not
  validity), are in the help panel, together with the options and the "How to read" of every
  table and plot: [`jamovi/docs/semsim.md`](jamovi/docs/semsim.md).

### Report and reproducibility

- Under *Report Content*, each with its own check box and on by default: **key findings**,
  **applied interpretation** and the **Method paragraph**, all written from the data of the run.
- **Help, one option, off by default:** all the texts that do not change with the data, namely a
  short guide before each table and plot, *What this analysis does* at the top, *About your
  choices* (each decision as it is set now and when another would fit better) and the fixed notes
  under some tables. They will move to jamovi's help panel. Every guide starts with its
  own title, *Guide: ...* (*Guía: ...* in Spanish), as a plain text block without styles, so it
  is clearly apart from the results.
- **Reproducibility record** (on by default): the versions, the date and the seed, plus the
  **equivalent R code** of the run, with the item texts, the definitions and the model files
  named as `path/to/<file>` with their SHA-256.
- Every result comes with its references, in the language of jamovi's interface (English and
  Spanish; the Spanish texts address the reader as *usted*).

What the module does not do: it never says that an item should be deleted, moved or merged;
every mark is a reason to read the texts again with the evidence from the answers. Since 1.3.0
there is no option for a model file of your own and no comparison of two embedding models (both
were removed at the request of the jamovi Library).

## Screenshots

ItemSemanticLab 1.3.1 in jamovi 28.19 (Spanish interface; the tables added since 1.4.0 are not in these screenshots), with the 25 items of the BFI-25
bundled with the module (`itemsemanticlab_bfi.csv` and `itemsemanticlab_bfi_items.csv`, public
IPIP items, with the 2800 answers of the same file for the factor model and the DIF by gender) and five short construct definitions written for this example.

| | |
|---|---|
| ![Options, model status and link between the variables and the texts](docs/screenshots/01-options-model-status.png) | ![NLI membership options and key findings](docs/screenshots/02-nli-options-key-findings.png) |
| Factors and items, item texts, model status and link between the variables and the texts | NLI membership judgement and semantic model options, with the key findings |
| ![Semantic confusion matrix and candidates for misassignment](docs/screenshots/03-confusion-matrix-candidates.png) | ![Heat map of the similarity](docs/screenshots/04-heat-map.png) |
| Semantic confusion matrix, candidates for misassignment and coverage of the definitions | Heat map of the similarity, ordered by clusters |
| ![Hierarchical clustering of the items](docs/screenshots/05-dendrogram.png) | ![Network of the items](docs/screenshots/06-item-network.png) |
| Hierarchical clustering of the items | Network of the items with the definitions as anchors |
| ![Network of each factor](docs/screenshots/07-network-by-factor.png) | ![Fitted model diagram](docs/screenshots/09-factor-model-diagram.png) |
| Network of each factor, with its legend | Diagram of the factor model (CFA, WLSMV) with the residual correlations and the similarity of the pairs |
| ![Similarity against the residual correlation](docs/screenshots/10-similarity-vs-residual.png) | ![Differential item functioning by group](docs/screenshots/11-dif-by-group.png) |
| Similarity of the wording against the residual correlation of every pair | Differential item functioning by gender, next to the mean similarity of each item |
| ![Semantic factor analysis](docs/screenshots/12-semantic-factor-analysis.png) | ![Applied interpretation and Method paragraph](docs/screenshots/08-interpretation-method.png) |
| Semantic factor analysis of the texts (centred on the mean item) | Applied interpretation and Method paragraph |

## Versions

| Version | Released | Main changes |
|---|---|---|
| 1.10.0 | 2026-12-20 | Practice data in jamovi's Data Library: AOT-SJT, a real situational judgement test of 16 scenarios (CC BY 4.0), and two analyses ready to run (`ItemSemanticLab_BFI-25.omv`, `ItemSemanticLab_AOT-SJT.omv`) with the texts, definitions and factors already filled in; the same texts as plain files in `docs/examples/` |
| 1.9.1 | 2026-12-19 | The variable-text link table of situational judgement items shows the factors declared in *Semantic Factors* (it said "(none)") and a note says where they come from |
| 1.9.0 | 2026-12-19 | *Semantic Factors* inside *Semantic Model*: without response data, the scenarios of situational judgement items are dragged from a list to one box per construct definition (a scenario can be in several factors); notices for scenarios without factor, unknown identifiers and boxes without definition; the check of the panel works with jmvtools 29.0 |
| 1.8.0 | 2026-12-18 | Semantic consistency: the logic of `psych::alpha()` on the cosines centered on the mean item (consistency of each factor, similarity of each item with the rest, consistency without it), crossed with the coverage of the facets of the definitions; descriptive omega of the semantic factors (as in semanticfa) |
| 1.7.0 | 2026-12-18 | Second-order definitions in a box of their own (*Second-Order Definitions*): general constructs declared as `general > factor, factor: definition`, compared with the definitions and the items of their constructs and of the others, coverage of their facets, drawn on the network, used as the second-order factors of the diagram of the factor model, and compared with the scenarios of SJT items; "Scenario mode" renamed *Situational judgement items* (SJT); no empty tables (a result with nothing to show is hidden); the lessons of jamovi's reviews of the sibling modules (guides as native Text, visibility in the results definition, shorter option titles) |
| 1.6.0 | not released (included in 1.7.0) | Situational judgement items (SJT): scenario, response options and declared levels in the same editor; contamination, closest facet, unbalanced elaboration, domain saturation; optional order check (off by default after a validation fixed in advance) |
| 1.5.0 | 2026-12-17 | Construct definitions without factors (free anchors): each item against every definition, closest definition and difference with the second, items per definition, also on the network |
| 1.4.0 | not released (included in 1.5.0) | Negatively worded items (reversed) declared by the user: pairs and groups of opposite direction, counts by direction against the definitions, facets covered only by reversed items, NLI read with the polarity |
| 1.3.1 | 2026-12-16 | Version for the jamovi Library: the analysis of 1.3.0, with both included models named in the module description, the menu entry under the *Similarity* heading, catalogue sizes in decimal MB, and updated documentation |
| 1.3.0 | 2026-12-16 | Membership judgement by NLI (second included model); both models as one GGUF of 96.4 MB; only the included model (no model of your own, no second model); optional teaching guides, off by default, headed *Guide: ...*; fixed reading notes and the model table moved to the help panel; fixes of jamovi's review of 1.0.5; *Covered narrowly* facets |
| 1.2.0 | 2026-12-14 | Coverage of the definitions by facets, discrimination between definitions, checks of length and language |
| 1.1.0 | 2026-12-14 | Construct definitions as anchors, item-definition similarity, semantic confusion matrix, candidates for misassignment; key findings, interpretation and Method paragraph back in the report; ribbon icon redrawn on jamovi's grid |
| 1.0.5 | 2026-12-11 | Model included in the module (nothing downloaded), full-width editor, help texts out of the results, optional highlight colour |
| 1.0.4 | not released | Changes for the first jamovi Library review (vendored editor, native file option) |
| 1.0.3 | 2026-11-29 | Last version for jamovi 2.7 (`.jmo` for Windows) |

The DOI of each released version is in [`NEWS.md`](NEWS.md) and under [How to cite](#how-to-cite).

## Install

**Requirements:** jamovi **28.14 or later** (the module uses jamovi's native file option and
colour option, which older versions do not have). Nothing else is needed: R comes with jamovi,
edgemodelr and the embedding model come with the module, and the analysis runs offline.

| ItemSemanticLab | jamovi | How to install |
|---|---|---|
| 1.10.0 (latest release) | 28.14 or later | Build from source |
| 1.9.1 | 28.14 or later | Build from source |
| 1.9.0 | 28.14 or later | Build from source |
| 1.8.0 | 28.14 or later | Build from source |
| 1.7.0 | 28.14 or later | Build from source |
| 1.5.0 | 28.14 or later | Build from source |
| 1.3.1 (submitted to the jamovi Library) | 28.14 or later | jamovi Library (once the jamovi team publishes it), or build from source |
| 1.3.0 | 28.14 or later | Build from source |
| 1.2.0 | 28.14 or later | Build from source |
| 1.1.0 | 28.14 or later | Build from source |
| 1.0.5 | 28.14 or later | jamovi Library (once the jamovi team publishes it), or build from source |
| 1.0.3 | 2.7.x | `ItemSemanticLab_1.0.3_windows.jmo` from the [v1.0.3 release](https://github.com/ArchieJamDev/ItemSemanticLab/releases/tag/v1.0.3) |

- **From the jamovi Library (recommended).** The jamovi Library reviewed 1.0.5 and asked for
  changes, which are in 1.3.0 and 1.3.1 (the version submitted). When the module appears there, open **Modules (+) > jamovi library**, search for
  *ItemSemanticLab* and press *Install*. jamovi builds the module from this repository for every
  system.
- **From source.** With jamovi 28.14 or later and R installed, build and install it with
  [jmvtools](https://github.com/jamovi/jmvtools): `jmvtools::install(home = "<jamovi folder>")`.
  edgemodelr is newer than the CRAN copy that jamovi's compiler uses, so the build needs the
  `--mirror https://cloud.r-project.org` option of jamovi-compiler (see
  [`DEVELOPER_GUIDE.md`](DEVELOPER_GUIDE.md) §19).
- **jamovi 2.7.x.** Versions 1.0.5 and later do not install there. Use 1.0.3: download its `.jmo` and
  open it from **Modules (+) > Sideload**. 1.0.3 downloads its models from the internet the
  first time and still shows the interpretation texts in the results.

The releases of 1.0.4 to 1.10.0 have no `.jmo` of their own, because the `.jmo` for jamovi 28 is
the one built by the jamovi Library. Only Windows `.jmo` files have been built by hand; on macOS
and Linux the module installs as an R package and passes its tests, and the jamovi Library
builds it for those systems.

## Local models

Embeddings are computed with [edgemodelr](https://cran.r-project.org/package=edgemodelr)
on your computer. **Nothing is downloaded:** the module includes two GGUF models, the embedding
model multilingual-e5-small and, for the optional membership judgement, the NLI model
multilingual MiniLMv2-L12 mnli-xnli (each one GGUF file of 96.4 MB, MIT licence, layers in Q8_0
and token table in Q5_0; the module checks the SHA-256 of each file before its first use; see
[`docs/MODEL.md`](docs/MODEL.md) and [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md)). No text leaves your computer and there is no
API key. Calculation time depends on your computer. The embedding model was chosen mainly for
its size; [`docs/MODEL.md`](docs/MODEL.md) explains why this model and not another (in English and
Spanish).

| Model | Used for | Size | Licence |
|---|---|---|---|
| multilingual-e5-small (included) | embeddings: every analysis | 96.4 MB | MIT |
| multilingual MiniLMv2-L12 mnli-xnli (included) | membership judgement (NLI), optional | 96.4 MB, plus a head of 0.3 MB | MIT |

Each model is one GGUF file under 100 MB, the limit of the jamovi Library: the twelve
transformer layers in Q8_0 and only the token table (250,037 tokens × 384 dimensions) in Q5_0.
Against the Q8_0 files of earlier versions, the cosines between items correlate at least 0.999,
and the NLI probabilities move by 0.012 on average with the same label for 98.4 % of the test
pairs ([`docs/MODEL.md`](docs/MODEL.md)). The classification head of the NLI model is applied
in R from `inst/models/multilingual-MiniLMv2-L12-mnli-xnli-head.rds`.

The embedding model is the only one for the analysis. Versions up to 1.2.0 also accepted a model file of your
own ("Your own model (.gguf file)") and a second model to compare with; both were removed at
the request of the jamovi Library, because a file chosen by the user is saved inside the
`.omv` and loaded in native code. An analysis saved with your own model stops with a
message about the **Model** option: choose the included model and press "Activate
calculations".

## Example datasets

- `data/itemsemanticlab_cpc12r.csv`: the 12 items of the revised Compound PsyCap
  Scale (CPC-12R), English and German. Item wording taken from the codebooks of
  Lorenz (2021), PsychArchives, doi:10.23668/PSYCHARCHIVES.5033 (CC BY 4.0).
- `data/itemsemanticlab_cpc12r_synthetic.csv`: 300 **simulated** respondents answering the 12
  CPC-12R items (plus `age` and `sex`). They are not real data; they only let you try the link
  with the factor model and DIF with that scale.
- `data/itemsemanticlab_bfi_items.csv` and `data/itemsemanticlab_bfi.csv`: the 25 IPIP Big Five
  items of `psych::bfi` (id, factor, keying and text) and the real answers (1 to 6) of its 2800
  respondents, with `gender`, `education` and `age`. Items: IPIP (Goldberg, 1999; public domain);
  data: SAPA project (Revelle, Wilt, & Rosenthal, 2010), as distributed in the psych package
  (GPL >= 2).
- `data/itemsemanticlab_spi.csv`: 70 IPIP Big Five items from the SAPA Personality Inventory
  (`psychTools::spi.dictionary`; IPIP items are public domain), only item texts. With 70 items it
  shows how the module behaves with a long scale (the matrix table is cut at 30 items, the other
  results use all of them); without responses it runs in the texts-only mode.
- `data/itemsemanticlab_aot_sjt.csv`: the 16 scenarios of the Actively Open-minded Thinking SJT
  (AOT-SJT; Erceg, Vrhovnik, Galić, & Ružojčić, 2025, *Judgment and Decision Making*, CC BY 4.0),
  three options each with the authors' points as the levels `low`/`mid`/`high`, and the facet of
  each scenario. A real situational judgement test to practise *Situational judgement items*.
- **Analyses ready to run** (new in 1.10.0): `data/ItemSemanticLab_BFI-25.omv` (the BFI
  answers with the factor boxes, item texts, definitions and reversed items already filled) and
  `data/ItemSemanticLab_AOT-SJT.omv` (situational judgement items with the scenarios, the facet
  definitions and *Semantic Factors* already declared). Open them from the Data Library and press
  *Activate calculations*. The same texts, one file per box, are in [`docs/examples/`](docs/examples/).

The complete references are in [`docs/Bibliography.md`](docs/Bibliography.md) and the details of every
file in [`data/README.md`](data/README.md). All of them are in jamovi's Data Library (menu
**⋮ > Open > Data Library > Item Semantic Lab**).

With many items the factor model of the psychometric link takes long: in our tests, 25 items took
a few seconds and 70 items took more than ten minutes (lavaan, not the embeddings). The fit is kept
while the data, the factors and the scale of the items do not change, so changing the options of the
graphics does not repeat it; if you only want the similarity, leave the options of *Psychometric Link*
unticked.

### How to write the item texts

The texts go in the editor of the *Data* section, **one line for each item**:

```
Ho1: If I should find myself in a jam, I could think of many ways to get out of it.
Ho2. Right now, I see myself as being pretty successful.
Ho3) I can think of many ways to reach my current goals.
```

- **With a name:** the line starts with the name of a variable of the factor boxes followed by a
  colon (`Ho1: text`), a period, a closing parenthesis, a tab or a hyphen between spaces
  (`Ho2. text`, `Ho3) text`, `Ho3<TAB>text`, `Ho3 - text`). The text is linked to that variable
  whatever the order of the lines. The forms with a period, a parenthesis or a tab need a name with a
  digit (`R06`, `q_90`), so that a text that starts with a word and a period is still a text.
- **Without a name:** the line is linked by position, the first to the first variable of the factor
  boxes (factor by factor), and so on. The two ways can be mixed.
- **Without variables** (texts only): every line is an item, and its name, if it has one, is only a label.
- The module does not guess: it reports the names that are not among the items, the items with more than
  one text or with none, and the texts that are left over. The *Link between the variables and the
  texts* table shows how each text was linked.

### How to write situational judgement items (SJT)

Tick *Situational judgement items* under the item texts. The same editor is then read as blocks,
one per scenario, separated by a blank line:

```
S51
SCENARIO: You supervise claims intake after a storm. Four hundred claims are
waiting, inspectors cannot reach the area for three days, and customers are
calling. What do you do?
A [low]: Hold every payment until an inspector has verified each claim.
B [mid]: Pay photograph-only claims up to a fixed limit and review a sample daily.
C [high]: Pay all photograph-only claims today and accept the losses.
```

- **First line:** the identifier of the scenario; with variables it links the scenario to its
  variable, and the factor box of that variable is its **principal construct**.
- **Marker:** `SCENARIO:` (also `ESCENARIO:`, `SITUATION:`, `SITUACIÓN:` or `STEM:`, in any
  capitals, with or without the accent); the scenario may span several lines.
- **Options:** a letter, the declared level in brackets and the text. Levels are `low`, `mid`,
  `high` (also `bajo`, `medio`, `alto`) or numbers if you work with declared weights
  (`A [-5]:`, `B [0]:`, `C [+10]:`). The level is always your declaration or the output of
  judges; the module never invents it.
- **Domain anchor:** a line `Domain:` (or `Dominio:`) in the construct definitions describes the
  setting all scenarios share; each scenario is compared with it.
- Negatively worded items, NLI, the psychometric link and the semantic factor analysis do not
  apply to situational judgement items: every result describes the content of the texts.

The full rules and every notice are in the help panel ([`jamovi/docs/semsim.md`](jamovi/docs/semsim.md)).

### Try it

1. Open *BFI responses (2800 respondents)* from the Data Library, then choose
   **Analyses > Item Semantic Lab > Semantic Similarity** (under the *Similarity* heading).
2. In the box *Factors and Items*, make five factors and drag the variables to them: `A1`-`A5`,
   `C1`-`C5`, `E1`-`E5`, `N1`-`N5` and `O1`-`O5`.
3. In the editor of the item texts, write one line for each item as `A1: text`, or open
   *BFI items (25 items)* and copy its `text` column (25 texts, in the order of the variables).
4. Wait for the status to say *Ready* and press *Activate calculations*.
5. To see the residual correlations, tick *Residual correlations of the factor model* in *Psychometric Link*; to see
   the DIF, also put `gender` in the *Grouping Variable* box and tick *Differential item functioning by group*.
6. To compare the items with the constructs, write one definition per factor in *Construct
   Definitions* (`E: ...`, with its facets as sentences or separated by semicolons); the anchors,
   the item-definition similarity, the confusion matrix, the candidates for misassignment, the
   coverage and the discrimination appear. For the membership judgement, open *Membership
   Judgement (NLI)* and tick it.
7. To try second-order definitions, write in *Second-Order Definitions* a line such as
   `Stability > A, C, N: definition` (with the names of your factor boxes).

**Analyses ready to run.** *BFI-25 analysis ready to run* and *AOT-SJT analysis ready to run* in
the Data Library open with every box already filled (factors, item texts, definitions, reversed
items or semantic factors): press *Activate calculations*. The AOT-SJT is a real situational
judgement test of 16 scenarios (Erceg et al., 2025, CC BY 4.0) for *Situational judgement items*.
The texts, to paste by hand, are in [`docs/examples/`](docs/examples/); sources in
[`data/README.md`](data/README.md).

## For developers

- [`ARCHITECTURE.md`](ARCHITECTURE.md), [`DEVELOPER_GUIDE.md`](DEVELOPER_GUIDE.md)
  and [`CODE_STYLE.md`](CODE_STYLE.md) follow the other Lab modules.
- `data-raw/make_test_data.R` generates the synthetic responses used by the tests and by
  `validation/end_to_end.R`; the origin of the included model (Hugging Face id and commit) is in
  `inst/models.csv`. The GitHub Actions workflow in `.github/workflows/` runs the checks.
- The packaging test of edgemodelr inside a jamovi module is kept on the
  `packaging-test` branch (tag `packaging-test-v1`); its findings are in
  DEVELOPER_GUIDE.md §19.

## Sources

- AOT-SJT: Erceg, N., Vrhovnik, A., Galić, Z., & Ružojčić, M. (2025). *Judgment and Decision
  Making, 20*, e32. https://doi.org/10.1017/jdm.2025.10008 (CC BY 4.0).
- CPC-12R: Dudasova, L., Prochazka, J., Vaculik, M., & Lorenz, T. (2021). *PLoS ONE,
  16*(3), e0247114. Lorenz, T., Hagitte, L., & Prasath, P. R. (2022). *Frontiers in
  Psychology, 13*, 1075031.

## How to cite

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24652634.svg)](https://doi.org/10.5281/zenodo.24652634)

Chacón Chacón, A. (2026). *ItemSemanticLab: A jamovi Module for the Semantic Similarity
of Scale Items* (Version 1.10.0) [Computer software]. Zenodo.
https://doi.org/10.5281/zenodo.25456032

The reference above uses the DOI of version 1.10.0. The DOI of the badge,
[10.5281/zenodo.24652634](https://doi.org/10.5281/zenodo.24652634), is the one of all the
versions, which always points to the latest one. Earlier versions have their own DOI, for
example 1.9.1 [10.5281/zenodo.25428684](https://doi.org/10.5281/zenodo.25428684), 1.9.0 [10.5281/zenodo.25425891](https://doi.org/10.5281/zenodo.25425891), 1.8.0 [10.5281/zenodo.25400753](https://doi.org/10.5281/zenodo.25400753), 1.7.0 [10.5281/zenodo.25397334](https://doi.org/10.5281/zenodo.25397334), 1.5.0 [10.5281/zenodo.25345570](https://doi.org/10.5281/zenodo.25345570), 1.3.1 [10.5281/zenodo.25280663](https://doi.org/10.5281/zenodo.25280663), the version
submitted to the jamovi Library, 1.3.0 [10.5281/zenodo.25278823](https://doi.org/10.5281/zenodo.25278823),
1.2.0 [10.5281/zenodo.25200919](https://doi.org/10.5281/zenodo.25200919),
1.1.0 [10.5281/zenodo.25187489](https://doi.org/10.5281/zenodo.25187489),
1.0.5 [10.5281/zenodo.25081987](https://doi.org/10.5281/zenodo.25081987) and 1.0.3
[10.5281/zenodo.24662379](https://doi.org/10.5281/zenodo.24662379); see [`NEWS.md`](NEWS.md).
Cite also the embedding models and the methods that you use, as listed in
[`docs/Bibliography.md`](docs/Bibliography.md). `CITATION.cff` and `citation("ItemSemanticLab")`
give the same reference.

## License & author

GNU General Public License v3.0 or later. See [`LICENSE`](LICENSE).

Arquímedes De León Chacón Chacón (ORCID 0000-0002-7014-7513), Universidad Católica
Andrés Bello (UCAB), Caracas, Venezuela.

## Resumen en español

ItemSemanticLab es un módulo de jamovi que mide la **similitud semántica de los ítems de una
escala** con un modelo de incrustación de oraciones que corre en su propia computadora, compara
los ítems con las **definiciones de los constructos** que deben medir y lo pone junto a la
psicometría de la escala: las correlaciones residuales de un análisis factorial confirmatorio
(dependencia local) y el funcionamiento diferencial de los ítems (DIF). También lee **pruebas de
juicio situacional (SJT, por sus siglas en inglés)**, escenario por escenario y opción por opción,
y **definiciones de segundo orden** (un constructo general por encima de algunos factores). La
última versión publicada es la **1.10.0** (DOI [10.5281/zenodo.25456032](https://doi.org/10.5281/zenodo.25456032)),
que trae **datos de práctica** en la biblioteca de datos de jamovi: dos análisis listos para ejecutar, BFI-25 y AOT-SJT, con todas las cajas ya llenas. Desde la 1.9.0 trae los *Factores semánticos*: los escenarios de los ítems de juicio situacional se arrastran a los factores de sus definiciones, sin datos de respuesta. Su único análisis,
**Similitud semántica**, está en **Análisis > Item Semantic Lab**, bajo el apartado *Similitud*
del menú.

**Modelos incluidos.** Dos modelos forman parte del módulo y funcionan sin conexión, de modo que
no se descarga nada y ningún texto sale de su equipo: **multilingual-e5-small** para las
incrustaciones de todo el análisis y **MiniLMv2 multilingüe mnli-xnli** para el juicio de
pertenencia por NLI; cada uno es un solo archivo GGUF de 96,4 MB (ver
[`docs/MODEL.md`](docs/MODEL.md)). Desde la 1.3.0 no hay opción de «Tu propio modelo» ni
comparación entre dos modelos de incrustación: se quitaron a petición de la biblioteca de jamovi.

**Qué hace.**

- **Textos de los ítems:** un editor con una línea por ítem, vinculada a las variables por nombre
  (`A1: texto`) o por posición; la tabla de vínculo muestra cómo quedó cada texto. Sin variables,
  el análisis trabaja solo con los textos.
- **Similitud de la redacción:** matriz de cosenos, mapa de calor, pares más parecidos con sus
  palabras compartidas, ítems comparados con el resto de la escala (ítems atípicos), grupos de
  ítems conectados a un punto de corte, dendrograma y similitud dentro y entre factores con una
  prueba de permutación.
- **Definiciones de los constructos** (opcionales, una línea por factor): **anclas de constructo**
  en las redes, **similitud ítem-definición**, **matriz de confusión semántica**, **candidatos a
  mala asignación** (ítems más cercanos a otra definición que a la suya), **cobertura de facetas**
  (facetas sin un ítem de su factor más cercano que los demás, o cubiertas por poco),
  **discriminación** entre definiciones (aviso desde un coseno de 0,90, ajustable) y
  **comprobaciones** (definición muy corta o muy larga, longitudes muy desiguales, otro idioma,
  nombres que no coinciden con un factor). Desde la 1.5.0, **sin factores** (textos sin
  variables, o una sola caja con todos los ítems) las definiciones son anclas libres: cada ítem
  con su coseno con cada definición, su definición más cercana y la diferencia con la segunda, y
  cuántos ítems caen con claridad en cada definición.
- **Juicio de pertenencia por NLI** (opcional, **apagado por defecto**): el segundo modelo lee cada
  ítem con una hipótesis hecha con cada faceta de una definición (o la definición entera) y da la
  probabilidad de que la implique, la contradiga o ninguna de las dos, con marcas para una
  contradicción alta, otra definición más probable y palabras compartidas con la hipótesis. Es
  evidencia sobre el texto, no sobre la validez.
- **Ítems redactados en negativo** (opcional, desde la 1.4.0): listas bajo los textos para
  declarar los ítems inversos, que se llenan solas con los nombres de los ítems, con o sin variables. El módulo no los deduce ni recodifica puntajes: un par de un ítem y un ítem inverso es
  «similar en tema, opuesto en sentido» y no cuenta como redundante; los recuentos frente a las
  definiciones se dan por sentido; se marca la faceta cubierta solo por ítems inversos; y en NLI
  la contradicción de un ítem inverso es lo esperado, mientras que un inverso que implica su
  definición es la verdadera alarma; una tabla propia dice en palabras cómo se leyó cada uno.
- **Definiciones de segundo orden** (opcionales, desde la 1.7.0): en una caja propia,
  *Definiciones de segundo orden*, justo debajo de las definiciones de los constructos, una línea como
  `Estabilidad > Amabilidad, Responsabilidad, Neuroticismo: definición` declara un constructo
  general sobre algunos factores (o, sin factores, sobre algunas definiciones). Se compara la
  definición general con las definiciones que agrupa y con las demás (y con el centro de sus
  definiciones), se marcan los ítems más cercanos al general que a su propia definición y las
  definiciones más cercanas a otro general, y se revisan las facetas de la definición general. En
  la red los generales son recuadros blancos unidos a las anclas de sus constructos, y con los
  datos pasan a ser los factores de segundo orden del diagrama del modelo factorial. Con ítems
  de juicio situacional cada escenario y opción se compara con el general de su constructo principal, como
  comparación declarada (igual que el ancla de dominio) que no compite con las definiciones. Los textos no
  pueden mostrar que las respuestas tengan una estructura jerárquica.
- **Consistencia semántica** (desde la 1.8.0): la lógica de `psych::alpha()`
  aplicada a los textos, siempre sobre los cosenos centrados en el ítem medio y sin cambiar el
  signo de los ítems inversos: la consistencia de cada factor con tres ítems o más, la similitud
  de cada ítem con el resto de su factor y la consistencia sin él. Con definiciones se cruza con la
  cobertura de las facetas y se marca el ítem cuya eliminación subiría la consistencia pero
  dejaría una faceta sin un ítem cercano. Describe la redacción: no es una fiabilidad ni un alfa
  esperado. Con el análisis factorial semántico, un omega descriptivo de cada factor semántico,
  como lo informa semanticfa (no jerárquico, no es una fiabilidad).
- **Ítems de juicio situacional, SJT** (opcional, desde la 1.6.0): para los ítems de una prueba de
  juicio situacional (un escenario seguido de opciones de respuesta). La casilla se llamó «Modo
  escenario» en las primeras compilaciones; los análisis guardados se abren igual. Con la casilla *Ítems de juicio situacional*, cada bloque del
  editor es un escenario: identificador, `ESCENARIO:` con el escenario propiamente dicho y opciones
  como `A [low]: texto` con el nivel que usted declara en el constructo principal (la caja de factor
  del escenario o, sin datos, la caja de *Factores semánticos* en *Modelo semántico*, desde la 1.9.0). Informa la cercanía de cada escenario a su definición, la faceta más cercana de cada
  opción y la definición ajena más cercana (posible contaminación), la elaboración desequilibrada, la
  similitud entre opciones y, con una línea `Dominio:`, la saturación de dominio. La comprobación del
  orden contra los niveles declarados es opcional y está apagada por defecto: en una validación
  fijada de antemano no cumplió el criterio acordado con los marcadores públicos del IPIP.
- **Datos de práctica** (nuevos en la 1.10.0): en la biblioteca
  de datos de jamovi hay dos **análisis listos para ejecutar**, *BFI-25* y *AOT-SJT*, con todas las
  cajas ya llenas (factores, textos, definiciones, ítems invertidos o factores semánticos): basta con
  abrirlos y pulsar *Activar cálculos*. El AOT-SJT es una prueba de juicio situacional real de 16
  escenarios (Erceg et al., 2025, CC BY 4.0). Los textos están también en
  [`docs/examples/`](docs/examples/).
- **Vínculo con las respuestas** (opcional): correlaciones residuales de un modelo factorial de
  lavaan (WLSMV o MLR) frente a la similitud, con una prueba de permutación tipo Mantel, y DIF por
  regresión logística ordinal; además, un **análisis factorial semántico** opcional de la matriz de
  cosenos.
- **Gráficos:** red de los ítems, diagrama del modelo factorial con los residuos coloreados por
  similitud y dispersión de la similitud frente a las correlaciones residuales, configurables en
  Opciones de gráficos.
- **Sin tablas vacías** (desde la 1.7.0): un resultado sin nada que mostrar en esta ejecución se
  oculta.
- **Advertencias integradas:** aparecen solo cuando la ejecución da un motivo, en las notas de las
  tablas, en los hallazgos clave y en los puntos de incertidumbre. Las advertencias fijas (la
  cercanía semántica no sustituye el juicio experto ni la evidencia de las respuestas; las
  definiciones muy cortas o muy largas distorsionan la comparación; el idioma de las definiciones
  debe coincidir con el de los ítems; el NLI juzga el texto, no la validez) están en el panel de
  ayuda.
- **Informe y reproducibilidad:** hallazgos clave, interpretación aplicada y párrafo de Método,
  escritos a partir de los datos y activados por defecto, cada uno con su casilla en *Contenido del
  reporte*; la opción **Ayudas**, apagada por defecto, que activa o desactiva juntos los textos que
  no cambian con los datos (las guías «Guía: …», «Acerca de sus elecciones» y las notas fijas), como
  texto nativo de jamovi; y el **registro de reproducibilidad** con
  el código R equivalente, que incluye los textos, las definiciones y el SHA-256 de los modelos.
  Los textos en español tratan al lector de usted.

El módulo nunca dice que un ítem deba eliminarse: cada marca es un motivo para releer los textos
con la evidencia de las respuestas.

**Instalación.** Desde la 1.0.5, todas las versiones necesitan **jamovi 28.14 o posterior**. La 1.3.1 es
la versión enviada a la biblioteca de jamovi; el módulo se instalará desde la biblioteca cuando el
equipo de jamovi lo publique. Por ahora se compila desde el código fuente. Con jamovi 2.7 se puede
usar la versión 1.0.3, cuyo `.jmo` para Windows está en la
[release v1.0.3](https://github.com/ArchieJamDev/ItemSemanticLab/releases/tag/v1.0.3) y se abre
con **Módulos (+) > Sideload**. Las versiones están en la tabla [Versions](#versions) y cada
cambio en [`NEWS.md`](NEWS.md).

**Cómo citar.** Chacón Chacón, A. (2026). *ItemSemanticLab: A jamovi Module for the
Semantic Similarity of Scale Items* (Versión 1.10.0) [Software]. Zenodo.
https://doi.org/10.5281/zenodo.25456032. El DOI de todas las versiones es
[10.5281/zenodo.24652634](https://doi.org/10.5281/zenodo.24652634); la 1.9.1 tiene el DOI
[10.5281/zenodo.25428684](https://doi.org/10.5281/zenodo.25428684); la 1.9.0 tiene el DOI
[10.5281/zenodo.25425891](https://doi.org/10.5281/zenodo.25425891); la 1.8.0 tiene el DOI
[10.5281/zenodo.25400753](https://doi.org/10.5281/zenodo.25400753); la 1.7.0 tiene el DOI
[10.5281/zenodo.25397334](https://doi.org/10.5281/zenodo.25397334); la 1.5.0 tiene el DOI
[10.5281/zenodo.25345570](https://doi.org/10.5281/zenodo.25345570); la 1.3.1, enviada a la
jamovi Library, tiene el DOI [10.5281/zenodo.25280663](https://doi.org/10.5281/zenodo.25280663)
y la 1.3.0, [10.5281/zenodo.25278823](https://doi.org/10.5281/zenodo.25278823).

El diseño está en [`docs/DESIGN.md`](docs/DESIGN.md).
