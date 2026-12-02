<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/itemsemanticlab-logo-dark.svg">
    <img src="docs/logo/itemsemanticlab-logo.svg" alt="ItemSemanticLab" width="560">
  </picture>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License: GPL v3"></a>
  <img src="https://img.shields.io/badge/version-1.0.4-E6AC40" alt="Version 1.0.4">
</p>

A jamovi module that computes the **semantic similarity of the items of a scale**
with sentence-embedding models that run on your own computer, and relates it to
residual correlations of a confirmatory factor analysis (local dependence) and to
differential item functioning (DIF).

> **Version 1.0.4.** Semantic similarity of the items of a scale with local embedding
> models, comparison between two models (or your own model file), an optional semantic
> factor analysis, and the link with the answers (residual correlations of a factor
> model and DIF). See [`NEWS.md`](NEWS.md) for the changes and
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
- **Comparison of two models:** agreement of the order of the pairs and of each item; one
  of the two can be a model file of your own (`.gguf`).
- **Link with the answers:** residual correlations of a lavaan factor model against the
  similarity (Mantel-type permutation test), candidates for local dependence, and DIF by group.
- **Semantic factor analysis (optional):** an exploratory factor analysis of the cosine
  matrix with psych, compared with the factors you defined.
- **Graphics:** network of the items, diagram of the fitted factor model with residuals
  coloured by similarity, and two scatter plots, all customisable in Plot Options.
- **Between language versions (secondary):** the same similarity between two versions of
  the same items.

Every result comes with a plain-language interpretation, a guide to read it, key findings,
references and a reproducibility record with the equivalent R code, in the language of
jamovi's interface (English and Spanish).

## Install

Download `ItemSemanticLab_<version>_windows.jmo` from the
[releases](https://github.com/ArchieJamDev/ItemSemanticLab/releases) and open it from jamovi
(Modules > jamovi library > Install from file). It needs the desktop version of jamovi 28.4 or
later. The first time you choose a model of the list, tick "Allow downloading the model": the
models are hosted at
[ItemSemanticLab-models](https://github.com/ArchieJamDev/ItemSemanticLab-models/releases/tag/v1.0.0)
(a permanent release) and are checked with their SHA-256. Each model also has its origin in
`inst/models.csv` (Hugging Face id and commit): if that release were ever unavailable, the same
GGUF file can be converted from that commit and given to the module as your own model file. There is no `.jmo` for macOS or Linux yet: on those
systems the module installs as an R package and passes its tests, but its installation inside
jamovi has not been tested.

## Local models

Embeddings are computed with [edgemodelr](https://cran.r-project.org/package=edgemodelr)
and GGUF models that are **downloaded once to your computer** (126 MB to 605 MB,
depending on the model). Download time depends on the model size and your
connection; calculation time depends on the model and your computer. No text
leaves your computer and there is no API key. The module needs the desktop
version of jamovi: it **cannot be used in the cloud**.

| Model | Size | Licence |
|---|---|---|
| multilingual-e5-small | 126 MB | MIT |
| paraphrase-multilingual-MiniLM-L12-v2 | 126 MB | Apache-2.0 |
| LaBSE | 489 MB | Apache-2.0 |
| bge-m3 | 605 MB | MIT |

You can also use a model file of your own: choose "Your own model (.gguf file)" and either pick
the file with jamovi's file dialog (it is copied into the analysis and saved inside the `.omv`,
which grows by the size of the model, so the analysis travels with its model), or write the full
path of the file (it is read in place and the `.omv` stays small, but the path only works on that
computer). If both are given, the chosen file is used. The module does not verify the model and
shows warnings. The file dialog needs jamovi 28.4 or newer.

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
4. Tick *Allow downloading the model* (the first time), wait for the status to say *In cache*, and
   press *Activate calculations*.
5. To see the residual correlations, tick *Residual correlations of the factor model* in *Psychometric Link*; to see
   the DIF, also put `gender` in the *Grouping Variable* box and tick *Differential item functioning by group*.

## For developers

- [`ARCHITECTURE.md`](ARCHITECTURE.md), [`DEVELOPER_GUIDE.md`](DEVELOPER_GUIDE.md)
  and [`CODE_STYLE.md`](CODE_STYLE.md) follow the other Lab modules.
- `data-raw/make_test_data.R` generates the synthetic responses used by the tests and by
  `validation/end_to_end.R`; the origin of every model (Hugging Face id and commit) is in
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

De León Chacón, A. (2026). *ItemSemanticLab: A jamovi module for the semantic similarity
of scale items* (Version 1.0.4) [Computer software]. Zenodo.
https://doi.org/10.5281/zenodo.24652634

The DOI above is the one of all the versions, which always points to the latest one. Version
1.0.3 has its own DOI, [10.5281/zenodo.24662379](https://doi.org/10.5281/zenodo.24662379).
Cite also the embedding models and the methods that you use, as listed in
[`docs/Bibliography.md`](docs/Bibliography.md). `CITATION.cff` and `citation("ItemSemanticLab")`
give the same reference.

## License & author

GNU General Public License v3.0 or later. See [`LICENSE`](LICENSE).

Arquímedes De León Chacón Chacón (ORCID 0000-0002-7014-7513), Universidad Católica
Andrés Bello (UCAB), Caracas, Venezuela.

## Resumen en español

ItemSemanticLab es un módulo de jamovi que calcula la **similitud semántica de
los ítems de una escala** con modelos de incrustación de oraciones que corren en
tu propia computadora, y la relaciona con las correlaciones residuales de un
análisis factorial confirmatorio (dependencia local) y con el funcionamiento
diferencial de los ítems. Los modelos se descargan una sola vez a tu
computadora (de 126 MB a 605 MB); ningún texto sale de tu equipo y el módulo no
funciona en la nube. Incluye comparación entre dos modelos (o un archivo de modelo propio), un
análisis factorial semántico opcional y textos de interpretación en español e inglés. Las novedades
están en `NEWS.md` y el diseño en `docs/DESIGN.md`.
