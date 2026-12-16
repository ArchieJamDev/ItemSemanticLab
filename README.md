<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/itemsemanticlab-logo-dark.svg">
    <img src="docs/logo/itemsemanticlab-logo.svg" alt="ItemSemanticLab" width="560">
  </picture>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License: GPL v3"></a>
  <img src="https://img.shields.io/badge/version-1.3.0-E6AC40" alt="Version 1.3.0">
</p>

A jamovi module that computes the **semantic similarity of the items of a scale**
with sentence-embedding models that run on your own computer, and relates it to
residual correlations of a confirmatory factor analysis (local dependence) and to
differential item functioning (DIF).

> **Version 1.3.0.** Semantic similarity of the items of a scale with an embedding model
> included in the module (nothing is downloaded), an optional semantic factor analysis, and the link with the answers (residual correlations of
> a factor model and DIF). New in 1.1.0: construct definitions as anchors on the networks,
> the similarity of each item with the definitions, a semantic confusion matrix and the
> candidates for misassignment. New in 1.2.0: the coverage of each definition by the items
> (facets without an item), the discrimination between definitions (pairs that are too close)
> and checks of their length and language. New in 1.3.0: an optional membership judgement by
> natural language inference (NLI), with a second model included, that reads each item against
> each facet of the definitions. See [`NEWS.md`](NEWS.md) for the changes and
> [`docs/DESIGN.md`](docs/DESIGN.md) for the design.

## Contents

- [Why ItemSemanticLab?](#why-itemsemanticlab)
- [What it does](#what-it-does)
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
behave differently across groups. ItemSemanticLab measures how much the items of
one scale resemble each other and puts that next to the psychometric numbers: the
similarity of every pair of items next to the residual correlations of the CFA
(local dependence), and the DIF of every item next to how much it resembles the
other items of the scale. Comparing two language versions of a scale is a
secondary use of the same similarity.

## What it does

- **Similarity of the wording (the main analysis):** cosine matrix between the items,
  heat map, most similar pairs with their shared words, summary and atypical items,
  groups of items connected at a cutoff you set, and a dendrogram.
- **Dimensional structure:** similarity within and between factors, with a permutation test.
- **Link with the answers:** residual correlations of a lavaan factor model against the
  similarity (Mantel-type permutation test), candidates for local dependence, and DIF by group.
- **Semantic factor analysis (optional):** an exploratory factor analysis of the cosine
  matrix with psych, compared with the factors you defined.
- **Graphics:** network of the items, diagram of the fitted factor model with residuals
  coloured by similarity, and a scatter plot of the similarity against the residual
  correlations, all customisable in Plot Options.
- **Between language versions (secondary):** the same similarity between two versions of
  the same items.

### Construct definitions (new in 1.1.0)

- **Construct definitions editor:** under the item texts, one line per factor, written as
  `factor name: definition`, apart from the items. The definitions are embedded with the same
  model, but they never enter the analysis as items: the similarity matrix, the pairs, the
  groups, the networks and the factor analyses use the items only.
- **Anchors on the networks** (Plot Options, on by default): each definition is a box labelled
  with the factor name, placed near its most similar items, with dotted lines to the items of
  its factor.
- **Item-definition similarity:** for each item, the cosine with the definition of its own
  factor and with the others, and the margin between its own definition and the closest other.
- **Semantic confusion matrix** (assigned factor by closest definition) and **candidates for
  misassignment** (items closer to another definition than to their own, largest gap first).
- **Checks of the definitions:** a notice when a name matches no factor, a factor has two
  definitions, a definition is empty, some factors have no definition, or the definitions seem
  to be in another language than the items.
- The reproducibility code includes the definitions and these results.

### Coverage, discrimination and checks of the definitions (new in 1.2.0)

- **Coverage of the definitions:** each definition is cut into facets (its sentences, or the
  parts you separate with semicolons). For each facet, the closest item of its own factor and
  the closest item of the other factors; a facet is marked when no item of its factor is closer
  to it than the rest of the scale (a facet of the construct without representation).
- **Discrimination between the definitions:** the cosine of every pair of definitions; a pair at
  or above an adjustable cut (0.90 by default, calibrated with multilingual-e5-small) is marked
  as very close: those factors overlap in their definitions before any data are collected.
- **Checks of each definition** in the table of definitions and its notes: very short (under 8
  words), very long (over 80), very unequal lengths, and a definition that seems to be in
  another language than the items. The key findings list the uncovered facets and the very
  close pairs, and the points of uncertainty repeat the checks that apply.
- **Cautions** in the help panel: semantic closeness does not replace expert judgement or the
  evidence from the answers; very short or very long definitions distort the comparison; the
  definitions must be in the language of the items.
- The reproducibility code adds the facets, the coverage and the cosines between definitions.

### Membership judgement by NLI (new in 1.3.0)

- An optional second reading of the construct definitions, off by default: a natural language
  inference model, included in the module and run locally like the embedding model
  (multilingual MiniLMv2, 12 layers, fine-tuned on MultiNLI and XNLI, MIT licence), reads each
  item with a hypothesis built from a definition and gives the probabilities that the item
  implies it, contradicts it or neither.
- One row per item: the probabilities with its own definition, the most probable other
  definition and the margin, with marks for a contradiction (reversed wording or
  misassignment), another definition that is more probable, and words shared with the
  hypothesis (the model can take them for implication).
- By default each facet of a definition (its sentences, or its parts separated by
  semicolons) is a hypothesis of its own, and the facet that the item implies most stands
  for the definition: an item usually speaks of one facet, and a long definition that joins
  several ideas lowers every entailment.
- Each item is judged against its own definition and the closest other ones in the
  embeddings; the pairs go through the model in batches, with a progress bar, after the
  button, and the result is saved with the file.
- It is evidence about the text, not about validity. Short notes under the table warn when the
  run gives a reason (marked items, shared words, another language, low entailments), and the
  help panel lists the fixed cautions.

### Report and help

The report shows the text written from the results of the run, each part with its own check
box under Report content: key findings, applied interpretation and a Method paragraph. Reading
notes under the tables (the footnotes that are the same with any data) are off by default.
The generic "How to read" of every table and plot is in jamovi's help panel (jamovi 29),
[`jamovi/docs/semsim.md`](jamovi/docs/semsim.md). Every result comes with its references and an
optional reproducibility record with the equivalent R code, in the language of jamovi's
interface (English and Spanish). The help texts that were part of the results until 1.0.4 are
kept in [`docs/ayuda/ayuda-en.md`](docs/ayuda/ayuda-en.md) and
[`docs/ayuda/ayuda-es.md`](docs/ayuda/ayuda-es.md).

## Install

**Requirements:** jamovi **28.14 or later** (the module uses jamovi's native file option and
colour option, which older versions do not have). Nothing else is needed: R comes with jamovi,
edgemodelr and the embedding model come with the module, and the analysis runs offline.

| ItemSemanticLab | jamovi | How to install |
|---|---|---|
| 1.3.0 (current) | 28.14 or later | Build from source |
| 1.2.0 | 28.14 or later | Build from source |
| 1.1.0 | 28.14 or later | Build from source |
| 1.0.5 | 28.14 or later | jamovi Library (once the jamovi team publishes it), or build from source |
| 1.0.3 | 2.7.x | `ItemSemanticLab_1.0.3_windows.jmo` from the [v1.0.3 release](https://github.com/ArchieJamDev/ItemSemanticLab/releases/tag/v1.0.3) |

- **From the jamovi Library (recommended).** Version 1.0.5 has been submitted to the jamovi
  Library. When it appears there, open **Modules (+) > jamovi library**, search for
  *ItemSemanticLab* and press *Install*. jamovi builds the module from this repository for every
  system.
- **From source.** With jamovi 28.14 or later and R installed, build and install it with
  [jmvtools](https://github.com/jamovi/jmvtools): `jmvtools::install(home = "<jamovi folder>")`.
  edgemodelr is newer than the CRAN copy that jamovi's compiler uses, so the build needs the
  `--mirror https://cloud.r-project.org` option of jamovi-compiler (see
  [`DEVELOPER_GUIDE.md`](DEVELOPER_GUIDE.md) §19).
- **jamovi 2.7.x.** Versions 1.0.5, 1.1.0, 1.2.0 and 1.3.0 do not install there. Use 1.0.3: download its `.jmo` and
  open it from **Modules (+) > Sideload**. 1.0.3 downloads its models from the internet the
  first time and still shows the interpretation texts in the results.

The releases of 1.0.4, 1.0.5, 1.1.0, 1.2.0 and 1.3.0 have no `.jmo` of their own, because the `.jmo` for jamovi 28 is
the one built by the jamovi Library. Only Windows `.jmo` files have been built by hand; on macOS
and Linux the module installs as an R package and passes its tests, and the jamovi Library
builds it for those systems.

## Local models

Embeddings are computed with [edgemodelr](https://cran.r-project.org/package=edgemodelr)
on your computer. **Nothing is downloaded:** the module includes the GGUF model
multilingual-e5-small (one GGUF file of 96 MB, MIT licence, layers in Q8_0 and token table
in Q5_0; the module checks its SHA-256 before the first use; see
[`docs/MODEL.md`](docs/MODEL.md) and [`docs/THIRD_PARTY.md`](docs/THIRD_PARTY.md)). No text leaves your computer and there is no
API key. Calculation time depends on the model and your computer. It was chosen mainly for its
size; [`docs/MODEL.md`](docs/MODEL.md) explains why this model and not another (in English and
Spanish).

| Model | Size | Licence |
|---|---|---|
| multilingual-e5-small (included) | 96 MB | MIT |

The included model is the only one. Versions up to 1.2.0 also accepted a model file of your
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

### Try it

1. Open *BFI responses (2800 respondents)* from the Data Library, then choose
   **Analyses > Item Semantic Lab > Semantic Similarity**.
2. In the box *Factors and Items*, make five factors and drag the variables to them: `A1`-`A5`,
   `C1`-`C5`, `E1`-`E5`, `N1`-`N5` and `O1`-`O5`.
3. In the editor of the item texts, write one line for each item as `A1: text`, or open
   *BFI items (25 items)* and copy its `text` column (25 texts, in the order of the variables).
4. Wait for the status to say *Ready* and press *Activate calculations*.
5. To see the residual correlations, tick *Residual correlations of the factor model* in *Psychometric Link*; to see
   the DIF, also put `gender` in the *Grouping Variable* box and tick *Differential item functioning by group*.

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

- CPC-12R: Dudasova, L., Prochazka, J., Vaculik, M., & Lorenz, T. (2021). *PLoS ONE,
  16*(3), e0247114. Lorenz, T., Hagitte, L., & Prasath, P. R. (2022). *Frontiers in
  Psychology, 13*, 1075031.

## How to cite

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24652634.svg)](https://doi.org/10.5281/zenodo.24652634)

Chacón Chacón, A. (2026). *ItemSemanticLab: A jamovi Module for the Semantic Similarity
of Scale Items* (Version 1.2.0) [Computer software]. Zenodo.
https://doi.org/10.5281/zenodo.25200919

The reference above uses the DOI of version 1.2.0. The DOI of the badge,
[10.5281/zenodo.24652634](https://doi.org/10.5281/zenodo.24652634), is the one of all the
versions, which always points to the latest one. Earlier versions have their own DOI, for
example 1.1.0 [10.5281/zenodo.25187489](https://doi.org/10.5281/zenodo.25187489),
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

ItemSemanticLab es un módulo de jamovi que calcula la **similitud semántica de
los ítems de una escala** con un modelo de incrustación de oraciones que corre en
su propia computadora, y la relaciona con las correlaciones residuales de un
análisis factorial confirmatorio (dependencia local) y con el funcionamiento
diferencial de los ítems. Desde la 1.0.5 **no se descarga nada**: el módulo incluye
el modelo multilingual-e5-small (un solo archivo GGUF de 96 MB, con las capas en Q8_0 y
la tabla de fichas en Q5_0; ver [`docs/MODEL.md`](docs/MODEL.md)) y funciona sin conexión; ningún texto sale
de su equipo. Es el único modelo: la opción «Tu propio modelo» (archivo `.gguf`) y la
comparación con un segundo modelo se quitaron después de la 1.2.0 a petición de la
biblioteca de jamovi. Ofrece también un análisis factorial semántico opcional. Los textos de ayuda que antes aparecían en los resultados están en
[`docs/ayuda/ayuda-es.md`](docs/ayuda/ayuda-es.md). La 1.1.0 añade las definiciones de los
constructos como anclas en las redes, la similitud de cada ítem con las definiciones, una
matriz de confusión semántica y los candidatos a mala asignación, con avisos cuando las
definiciones no coinciden con los factores o parecen estar en otro idioma. La 1.2.0 añade la **cobertura** (cada definición se divide en facetas, sus
oraciones o las partes separadas por punto y coma, y se marcan las facetas sin un ítem de su
factor más cercano que el resto de la escala), la **discriminación** (coseno entre cada par de
definiciones, con aviso desde 0,90, ajustable) y **comprobaciones de cada definición**
(muy corta, muy larga, longitudes muy desiguales, otro idioma), con las advertencias
generales en el panel de ayuda (la cercanía semántica no sustituye el juicio experto ni
la evidencia de las respuestas; las definiciones muy cortas o muy largas distorsionan la
comparación; el idioma de las definiciones debe coincidir con el de los ítems).
La 1.3.0 añade un **juicio de pertenencia por inferencia en lenguaje natural
(NLI)**, apagado por defecto: un segundo modelo incluido (MiniLMv2 multilingüe de 12 capas,
licencia MIT) lee cada ítem junto a cada faceta de una definición, como hipótesis, y da la
probabilidad de que la implique, la contradiga o ninguna de las dos. Es evidencia sobre el
texto, no sobre la validez.

**Instalación.** Las versiones 1.0.5, 1.1.0, 1.2.0 y 1.3.0 necesitan **jamovi 28.14 o posterior**. La 1.0.5
se instalará desde la biblioteca de jamovi cuando el equipo de jamovi la publique (ya fue
enviada); la 1.1.0, la 1.2.0 y la 1.3.0, por ahora, se compilan desde el código fuente.
Con jamovi 2.7 se puede usar la versión 1.0.3, cuyo `.jmo` para Windows está en la
[release v1.0.3](https://github.com/ArchieJamDev/ItemSemanticLab/releases/tag/v1.0.3)
y se abre con **Módulos (+) > Sideload**.

**Cómo citar.** Chacón Chacón, A. (2026). *ItemSemanticLab: A jamovi Module for the
Semantic Similarity of Scale Items* (Versión 1.2.0) [Software]. Zenodo.
https://doi.org/10.5281/zenodo.25200919. El DOI de todas las versiones es
[10.5281/zenodo.24652634](https://doi.org/10.5281/zenodo.24652634).

Las novedades están en [`NEWS.md`](NEWS.md) y el diseño en [`docs/DESIGN.md`](docs/DESIGN.md).
