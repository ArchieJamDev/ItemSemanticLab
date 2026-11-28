# ItemSemanticLab — prototype

Exploratory prototype for **ItemSemanticLab**, a planned jamovi module (Lab suite) that relates the
semantic similarity of scale items to psychometric results: residual correlations of a CFA
(local dependence) and differential item functioning between language versions.

This repository only computes the **item similarity matrices** with sentence-embedding models.
The psychometric analysis runs separately in R.

## Contents

| Path | Description |
|---|---|
| `items/items_spi.csv` | 70 IPIP Big Five items from the SAPA Personality Inventory (`psychTools::spi.dictionary`) |
| `items/items_cpc12r.csv` | 12 items of the revised Compound PsyCap Scale (CPC-12R), English and German |
| `scripts/calcular_similitudes.py` | Encodes the items and writes cosine-similarity matrices |
| `.github/workflows/embeddings.yml` | GitHub Actions workflow; results are uploaded as the `similarity-matrices` artifact |

No response data are stored here, only item texts.

## Models

- `sentence-transformers/all-mpnet-base-v2` (English)
- `sentence-transformers/paraphrase-multilingual-mpnet-base-v2` (multilingual; also gives the EN–DE matrix)
- `zihoo/all-mpnet-base-v2-survey3000` (tagged *surveybot3000* on the Hugging Face Hub; provenance not verified)

## Sources

- IPIP items: International Personality Item Pool (public domain), via the SAPA Personality Inventory
  in the R package `psychTools`.
- CPC-12R: Dudasova, L., Prochazka, J., Vaculik, M., & Lorenz, T. (2021). *PLoS ONE, 16*(3), e0247114.
  Lorenz, T., Hagitte, L., & Prasath, P. R. (2022). *Frontiers in Psychology, 13*, 1075031.
  Item wording taken from the codebooks of Lorenz (2021), PsychArchives, doi:10.23668/PSYCHARCHIVES.5033 (CC BY 4.0).

## Author

Arquímedes De León Chacón (ORCID 0000-0002-7014-7513)
