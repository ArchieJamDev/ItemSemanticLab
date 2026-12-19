# Example datasets

Eight files, all registered as datasets of the module and available in jamovi's Data Library
(**⋮ > Open > Data Library > Item Semantic Lab**). The files of **item texts** go in the editor of the
module; the files of **responses** go in the data table, where the variables of the factor boxes are
taken from. Only `itemsemanticlab_cpc12r_synthetic.csv` is simulated; the others hold real texts and,
for the BFI, real answers. The 70-item set (`itemsemanticlab_spi.csv`) has no responses on purpose: a
factor model of 70 ordinal items takes many minutes to fit, so it is meant for the texts-only mode.

## Item texts

- `itemsemanticlab_cpc12r.csv`: the 12 items of the revised Compound PsyCap Scale
  (CPC-12R), English (`text_en`) and German (`text_de`), with the item `id` and its
  `factor`. Item wording taken from the codebooks of Lorenz (2021), PsychArchives,
  doi:10.23668/PSYCHARCHIVES.5033 (CC BY 4.0). Scale: Dudasova, L., Prochazka, J.,
  Vaculik, M., & Lorenz, T. (2021). *PLoS ONE, 16*(3), e0247114; Lorenz, T.,
  Hagitte, L., & Prasath, P. R. (2022). *Frontiers in Psychology, 13*, 1075031.
- `itemsemanticlab_bfi_items.csv`: the 25 IPIP Big Five items of `psych::bfi` (`id`, `factor`,
  `keying` and `text`, from `psych::bfi.dictionary`). The factor of the dictionary for the fifth
  trait is *Emotional Stability*. IPIP items are in the public domain (Goldberg, 1999).
- `itemsemanticlab_spi.csv`: 70 IPIP Big Five items from the SAPA Personality
  Inventory (`psychTools::spi.dictionary`), with `id` (the SAPA item number, for example
  `q_90`), `factor`, `keying` and `text`. IPIP items are in the public domain.

## Responses

- `itemsemanticlab_cpc12r_synthetic.csv`: 300 **simulated** respondents (fixed seed) with
  their answers (1 to 5) to the 12 CPC-12R items (`Ho1` ... `Op3`), `age` and `sex`. They are not
  real people's answers and must never be used for a substantive conclusion; they are generated
  by `data-raw/make_test_data.R`.
- `itemsemanticlab_bfi.csv`: the 2800 respondents of `psych::bfi`: their answers (1 to 6) to the
  25 items (`A1` ... `O5`, with 0.7 % of values missing, left empty), `gender` (`Male` or `Female`),
  `education` (1 to 5) and `age`. Data from the SAPA project (Revelle, Wilt, & Rosenthal, 2010),
  collected in spring 2010 and distributed in the psych package (GPL >= 2).

## Practice kits: texts ready for the boxes

Each kit is a dataset with **one column per box of the module**. Open it from the Data Library,
select the filled cells of a column (click the first one, Shift+click the last one), copy them
(Ctrl+C) and paste them (Ctrl+V) into the box of the same name. The same texts are in
[`docs/examples/`](../docs/examples/) as plain text files. Both kits are written by
`data-raw/make_example_boxes.R`, and `tests/testthat/test-examples.R` checks that the module reads
them without a notice.

- `itemsemanticlab_bfi_boxes.csv`, for items, with *BFI responses (2800 respondents)* in the
  data table and five factor boxes named `Agreeableness`, `Conscientiousness`, `Extraversion`,
  `Neuroticism` and `Openness` (`A1`-`A5`, `C1`-`C5`, `E1`-`E5`, `N1`-`N5`, `O1`-`O5`):
  - `item_texts`: the 25 items as `A1: text`, for *Item Texts*.
  - `construct_definitions`: five definitions of the Big Five, written for the module (not taken
    from any instrument), three facets each separated by semicolons, for *Construct Definitions*.
  - `negatively_worded_items`: the seven reversed items (`A1`, `C4`, `C5`, `E1`, `E2`, `O2`,
    `O5`), to move into *Negatively worded items*. The dictionary of psych keys the fifth trait
    as *Emotional Stability*; with a box named *Neuroticism* its five items go in the direction
    of the construct, so they are not reversed here.
- `itemsemanticlab_aot_sjt_boxes.csv`, for situational judgement items (tick *Situational
  judgement items*; no data needed):
  - `item_texts`: the 16 scenarios of the AOT-SJT as blocks (`AOT01`, `SCENARIO:`, options
    `A [low]`, `B [mid]`, `C [high]`), for *Item Texts*.
  - `construct_definitions`: the three facets of actively open-minded thinking
    (`SearchQuantity`, `SearchDirection`, `OverconfidenceAvoidance`), written for the module from
    the description in the article, for *Construct Definitions*.
  - `semantic_factors`: which scenarios belong to each facet, as a guide to drag them in the panel
    *Semantic Factors* (`AOT01`-`AOT04` quantity of search, `AOT05`-`AOT11` direction of search,
    `AOT12`-`AOT16` avoidance of overconfidence).

## Situational judgement items

- `itemsemanticlab_aot_sjt.csv`: the 16 items of the final version of the Actively Open-minded
  Thinking Situational Judgment Test (AOT-SJT; Erceg, Vrhovnik, Galić, & Ružojčić, 2025), one row
  per scenario and per option: `id` (`AOT01` ... `AOT16`), `number` (the number in Table A1 of the
  article), `facet`, `part` (`scenario` or `option`), `option` (`A`, `B`, `C` = the options a, b, c
  of the article), `level` (`low`, `mid`, `high`), `points` (1, 2, 3, as scored by the authors) and
  `text`. Texts transcribed from Table A1 (the English version used in Study 4) of the article,
  published under the Creative Commons Attribution 4.0 licence
  (https://creativecommons.org/licenses/by/4.0/), which permits re-use and distribution with
  attribution. Changes: typographic quotes and dashes written as plain ones, line breaks of the
  PDF removed, identifiers and the columns `facet` and `level` added. The article gives the facet
  of the sample items (AOT03, AOT08, AOT13) and how many items each facet has (4, 7, 5); the facet
  of the other items is assigned from their content and from those counts, in the order of the
  table. The response data of the authors are on OSF (linked in the article) and are not
  included here. The authors, not the module, are the source of the levels.

## References of the data

- Goldberg, L. R. (1999). A broad-bandwidth, public domain, personality inventory measuring the
  lower-level facets of several five-factor models. In I. Mervielde, I. Deary, F. De Fruyt, &
  F. Ostendorf (Eds.), *Personality psychology in Europe* (Vol. 7). Tilburg University Press.
- Revelle, W., Wilt, J., & Rosenthal, A. (2010). Individual differences in cognition: New methods
  for examining the personality-cognition link. In A. Gruszka, G. Matthews, & B. Szymura (Eds.),
  *Handbook of individual differences in cognition: Attention, memory and executive control*.
  Springer.
- Erceg, N., Vrhovnik, A., Galić, Z., & Ružojčić, M. (2025). Development and initial validation
  of a situational judgment test for the measurement of actively open-minded thinking. *Judgment
  and Decision Making, 20*, e32. https://doi.org/10.1017/jdm.2025.10008
- Condon, D. M. (2017). *The SAPA Personality Inventory: An empirically-derived, hierarchically-organized
  self-report personality assessment model*. PsyArXiv. https://psyarxiv.com/sc4p9/
