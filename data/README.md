# Example datasets

Five files, all registered as datasets of the module and available in jamovi's Data Library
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

## References of the data

- Goldberg, L. R. (1999). A broad-bandwidth, public domain, personality inventory measuring the
  lower-level facets of several five-factor models. In I. Mervielde, I. Deary, F. De Fruyt, &
  F. Ostendorf (Eds.), *Personality psychology in Europe* (Vol. 7). Tilburg University Press.
- Revelle, W., Wilt, J., & Rosenthal, A. (2010). Individual differences in cognition: New methods
  for examining the personality-cognition link. In A. Gruszka, G. Matthews, & B. Szymura (Eds.),
  *Handbook of individual differences in cognition: Attention, memory and executive control*.
  Springer.
- Condon, D. M. (2017). *The SAPA Personality Inventory: An empirically-derived, hierarchically-organized
  self-report personality assessment model*. PsyArXiv. https://psyarxiv.com/sc4p9/
