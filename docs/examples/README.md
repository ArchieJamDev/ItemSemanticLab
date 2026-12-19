# Practice texts / Textos de práctica

The texts of the two analyses ready to run in the Data Library (`data/ItemSemanticLab_BFI-25.omv`
and `data/ItemSemanticLab_AOT-SJT.omv`), one file per box of the module, to paste into the box of
the same name when you set up the analysis yourself. They are written by
`data-raw/make_example_boxes.R`; do not edit them by hand. Sources and licences are in
[`data/README.md`](../../data/README.md).

Los textos de los dos análisis listos de la biblioteca de datos de jamovi (los `.omv` de `data/`),
un archivo por caja del módulo, para pegarlos en la caja del mismo nombre si arma el análisis
usted mismo. Los escribe
`data-raw/make_example_boxes.R`; no los edite a mano.

| File / Archivo | Box / Caja |
|---|---|
| `bfi-25_item_texts.txt` | Item Texts / Textos de los ítems |
| `bfi-25_construct_definitions.txt` | Construct Definitions / Definiciones de constructo |
| `bfi-25_negatively_worded_items.txt` | Negatively worded items / Ítems redactados en negativo |
| `aot-sjt_item_texts.txt` | Item Texts, with *Situational judgement items* ticked / con *Ítems de juicio situacional* marcado |
| `aot-sjt_construct_definitions.txt` | Construct Definitions / Definiciones de constructo |
| `aot-sjt_semantic_factors.txt` | Guide for the panel Semantic Factors / Guía para el panel Factores semánticos |

## BFI-25 (items / ítems)

1. Open *BFI responses (2800 respondents)* from the Data Library and make five factor boxes named
   `Agreeableness`, `Conscientiousness`, `Extraversion`, `Neuroticism` and `Openness` with
   `A1`-`A5`, `C1`-`C5`, `E1`-`E5`, `N1`-`N5` and `O1`-`O5`.
2. Paste the item texts and the definitions; move `A1`, `C4`, `C5`, `E1`, `E2`, `O2` and `O5` into
   *Negatively worded items*.

The items are IPIP items (public domain, Goldberg, 1999), from `psych::bfi.dictionary`. The five
definitions were written for the module.

## AOT-SJT (situational judgement items / ítems de juicio situacional)

1. Tick *Situational judgement items* and paste the item texts (no data needed).
2. Paste the three definitions; in *Semantic Factors* drag `AOT01`-`AOT04` to `SearchQuantity`,
   `AOT05`-`AOT11` to `SearchDirection` and `AOT12`-`AOT16` to `OverconfidenceAvoidance`.

Scenarios and options: Erceg, N., Vrhovnik, A., Galić, Z., & Ružojčić, M. (2025). Development and
initial validation of a situational judgment test for the measurement of actively open-minded
thinking. *Judgment and Decision Making, 20*, e32. https://doi.org/10.1017/jdm.2025.10008,
licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: plain quotes and
dashes, identifiers, the levels low/mid/high for the authors' 1/2/3 points and a facet for each
scenario (see `data/README.md`). The three definitions were written for the module from the
description in the article.
