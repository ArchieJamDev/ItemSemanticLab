<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo/itemsemanticlab-logo-dark.svg">
    <img src="docs/logo/itemsemanticlab-logo.svg" alt="ItemSemanticLab" width="560">
  </picture>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License: GPL v3"></a>
  <img src="https://img.shields.io/badge/status-in%20development-E6AC40" alt="Status: in development">
</p>

A jamovi module that computes the **semantic similarity of the items of a scale**
with sentence-embedding models that run on your own computer, and relates it to
residual correlations of a confirmatory factor analysis (local dependence) and to
differential item functioning (DIF).

> **Version 1.0.0.** Semantic similarity of the items of a scale with local embedding
> models, comparison between two models, and the link with the answers (residual
> correlations of a factor model and DIF). The design is in
> [`docs/DESIGN.md`](docs/DESIGN.md).

## Contents

- [Why ItemSemanticLab?](#why-itemsemanticlab)
- [Planned analyses](#planned-analyses)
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

## Planned analyses

- **Semantic similarity within a scale (the main analysis):** item × item matrix,
  heat map and most similar pairs.
- **Psychometric link:** residual correlations of a CFA (lavaan) and DIF compared
  with the semantic similarity between the items of the scale.
- **Between language versions (secondary):** similarity between two versions of the
  same items, and of each item with its translation.

Every result comes with a plain-language interpretation, in the language of
jamovi's interface (English and Spanish).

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

## Example datasets

- `data/itemsemanticlab_cpc12r.csv`: the 12 items of the revised Compound PsyCap
  Scale (CPC-12R), English and German. Item wording taken from the codebooks of
  Lorenz (2021), PsychArchives, doi:10.23668/PSYCHARCHIVES.5033 (CC BY 4.0).
- `data/itemsemanticlab_spi.csv`: 70 IPIP Big Five items from the SAPA
  Personality Inventory (`psychTools::spi.dictionary`; IPIP items are public
  domain).

No response data are stored here, only item texts.

## For developers

- [`ARCHITECTURE.md`](ARCHITECTURE.md), [`DEVELOPER_GUIDE.md`](DEVELOPER_GUIDE.md)
  and [`CODE_STYLE.md`](CODE_STYLE.md) follow the other Lab modules.
- `data-raw/` holds the scripts that convert models to GGUF and compute the
  reference similarity matrices (GitHub Actions workflows in `.github/workflows/`).
- The packaging test of edgemodelr inside a jamovi module is kept on the
  `packaging-test` branch (tag `packaging-test-v1`); its findings are in
  DEVELOPER_GUIDE.md §19.

## Sources

- CPC-12R: Dudasova, L., Prochazka, J., Vaculik, M., & Lorenz, T. (2021). *PLoS ONE,
  16*(3), e0247114. Lorenz, T., Hagitte, L., & Prasath, P. R. (2022). *Frontiers in
  Psychology, 13*, 1075031.

## How to cite

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24652635.svg)](https://doi.org/10.5281/zenodo.24652635)

De León Chacón, A. (2026). *ItemSemanticLab: A jamovi module for the semantic similarity
of scale items* (Version 1.0.0) [Computer software]. Zenodo.
https://doi.org/10.5281/zenodo.24652635

The DOI above is the one of version 1.0.0; the DOI of all the versions, which always
points to the latest one, is [10.5281/zenodo.24652634](https://doi.org/10.5281/zenodo.24652634).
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
funciona en la nube. Está en desarrollo: el diseño está en `docs/DESIGN.md`.
