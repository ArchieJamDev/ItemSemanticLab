# Example datasets

The first and the third files contain only item texts. The second one holds **simulated**
answers, only to try the link with the factor model and DIF.

- `itemsemanticlab_cpc12r.csv`: the 12 items of the revised Compound PsyCap Scale
  (CPC-12R), English (`text_en`) and German (`text_de`), with the item `id` and its
  `factor`. Item wording taken from the codebooks of Lorenz (2021), PsychArchives,
  doi:10.23668/PSYCHARCHIVES.5033 (CC BY 4.0). Scale: Dudasova, L., Prochazka, J.,
  Vaculik, M., & Lorenz, T. (2021). *PLoS ONE, 16*(3), e0247114; Lorenz, T.,
  Hagitte, L., & Prasath, P. R. (2022). *Frontiers in Psychology, 13*, 1075031.
- `itemsemanticlab_cpc12r_synthetic.csv`: 300 **simulated** respondents (fixed seed) with
  their answers (1 to 5) to the 12 CPC-12R items (`Ho1` ... `Op3`), `age` and `sex`. They are not
  real people's answers and must never be used for a substantive conclusion; they are generated
  by `data-raw/make_test_data.R`.
- `itemsemanticlab_spi.csv`: 70 IPIP Big Five items from the SAPA Personality
  Inventory (`psychTools::spi.dictionary`). IPIP items are in the public domain.
