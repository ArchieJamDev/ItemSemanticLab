# Bibliography

References cited in the teaching texts of ItemSemanticLab (APA 7th edition).
In the module the texts cite in prose, as "Author, year; see references", and
the native jamovi citations (`refs:` in `jamovi/semsim.r.yaml`, defined in
`jamovi/00refs.yaml`) appear under the tables. Every entry was checked against
Crossref, the ACL Anthology, arXiv or CRAN; check it again before a release
(DEVELOPER_GUIDE.md §16). `edgemodelr` must be cited from `citation("edgemodelr")`.

Four entries have no DOI or are books or reports that Crossref does not describe
(Holm 1979, Mantel 1967, Kline 2016, Zumbo 1999). Their authors, title, publisher,
volume and pages were checked on 29 November 2026 against library catalogues, JSTOR and
the page of the author (Zumbo), not against the originals. The statements that the
texts attribute to them (for example the .10 limit for residual correlations in Kline)
still have to be checked in the books themselves.

## Embedding models in the catalog

- Chen, J., Xiao, S., Zhang, P., Luo, K., Lian, D., & Liu, Z. (2024).
  M3-Embedding: Multi-linguality, multi-functionality, multi-granularity text
  embeddings through self-knowledge distillation. *Findings of the Association for
  Computational Linguistics: ACL 2024*, 2318-2335.
  https://doi.org/10.18653/v1/2024.findings-acl.137 (bge-m3)
- Feng, F., Yang, Y., Cer, D., Arivazhagan, N., & Wang, W. (2022). Language-agnostic
  BERT sentence embedding. *Proceedings of the 60th Annual Meeting of the
  Association for Computational Linguistics (Volume 1: Long Papers)*, 878-891.
  https://doi.org/10.18653/v1/2022.acl-long.62 (LaBSE)
- Reimers, N., & Gurevych, I. (2019). Sentence-BERT: Sentence embeddings using
  Siamese BERT-networks. *Proceedings of the 2019 Conference on Empirical Methods
  in Natural Language Processing and the 9th International Joint Conference on
  Natural Language Processing (EMNLP-IJCNLP)*, 3982-3992.
  https://doi.org/10.18653/v1/D19-1410
- Reimers, N., & Gurevych, I. (2020). Making monolingual sentence embeddings
  multilingual using knowledge distillation. *Proceedings of the 2020 Conference
  on Empirical Methods in Natural Language Processing (EMNLP)*, 4512-4525.
  https://doi.org/10.18653/v1/2020.emnlp-main.365
  (paraphrase-multilingual-MiniLM-L12-v2)
- Wang, L., Yang, N., Huang, X., Yang, L., Majumder, R., & Wei, F. (2024).
  *Multilingual E5 text embeddings: A technical report* (arXiv:2402.05672).
  arXiv. https://arxiv.org/abs/2402.05672 (multilingual-e5-small)

## Natural language inference (membership judgement)

- Bowman, S. R., Angeli, G., Potts, C., & Manning, C. D. (2015). A large annotated
  corpus for learning natural language inference. In *Proceedings of the 2015
  Conference on Empirical Methods in Natural Language Processing* (pp. 632–642).
  Association for Computational Linguistics. https://doi.org/10.18653/v1/D15-1075
- Conneau, A., Rinott, R., Lample, G., Williams, A., Bowman, S., Schwenk, H., &
  Stoyanov, V. (2018). XNLI: Evaluating cross-lingual sentence representations. In
  *Proceedings of the 2018 Conference on Empirical Methods in Natural Language
  Processing* (pp. 2475–2485). Association for Computational Linguistics.
  https://doi.org/10.18653/v1/D18-1269
- Laurer, M., van Atteveldt, W., Casas, A., & Welbers, K. (2024). Less annotating, more
  classifying: Addressing the data scarcity issue of supervised machine learning with
  deep transfer learning and BERT-NLI. *Political Analysis, 32*(1), 84–100.
  https://doi.org/10.1017/pan.2023.20 (multilingual-MiniLMv2-L12-mnli-xnli)
- Wang, W., Bao, H., Huang, S., Dong, L., & Wei, F. (2021). MiniLMv2: Multi-head
  self-attention relation distillation for compressing pretrained transformers. In
  *Findings of the Association for Computational Linguistics: ACL-IJCNLP 2021*
  (pp. 2140–2151). Association for Computational Linguistics.
  https://doi.org/10.18653/v1/2021.findings-acl.188
- Williams, A., Nangia, N., & Bowman, S. R. (2018). A broad-coverage challenge corpus
  for sentence understanding through inference. In *Proceedings of the 2018
  Conference of the North American Chapter of the Association for Computational
  Linguistics: Human Language Technologies* (Vol. 1, pp. 1112–1122). Association for
  Computational Linguistics. https://doi.org/10.18653/v1/N18-1101
- Yin, W., Hay, J., & Roth, D. (2019). Benchmarking zero-shot text classification:
  Datasets, evaluation and entailment approach. In *Proceedings of the 2019
  Conference on Empirical Methods in Natural Language Processing and the 9th
  International Joint Conference on Natural Language Processing (EMNLP-IJCNLP)*
  (pp. 3914–3923). Association for Computational Linguistics.
  https://doi.org/10.18653/v1/D19-1404

## Software

- Mali, P. R. (2026). *edgemodelr: Local large language model inference engine*
  (Version 0.7.0) [R package]. https://CRAN.R-project.org/package=edgemodelr

## Semantics of items and psychometrics

- Anderson, J. C., & Gerbing, D. W. (1991). Predicting the performance of measures in a
  confirmatory factor analysis with a pretest assessment of their substantive validities.
  *Journal of Applied Psychology, 76*(5), 732-740. https://doi.org/10.1037/0021-9010.76.5.732
- Arnulf, J. K., Larsen, K. R., Martinsen, Ø. L., & Bong, C. H. (2014). Predicting
  survey responses: How and why semantics shape survey statistics on
  organizational behaviour. *PLoS ONE, 9*(9), e106361.
  https://doi.org/10.1371/journal.pone.0106361
- Chen, W.-H., & Thissen, D. (1997). Local dependence indexes for item pairs using
  item response theory. *Journal of Educational and Behavioral Statistics, 22*(3),
  265-289. https://doi.org/10.3102/10769986022003265
- Clark, L. A., & Watson, D. (1995). Constructing validity: Basic issues in
  objective scale development. *Psychological Assessment, 7*(3), 309-319.
  https://doi.org/10.1037/1040-3590.7.3.309
- Colquitt, J. A., Sabey, T. B., Rodell, J. B., & Hill, E. T. (2019). Content validation
  guidelines: Evaluation criteria for definitional correspondence and definitional
  distinctiveness. *Journal of Applied Psychology, 104*(10), 1243-1265.
  https://doi.org/10.1037/apl0000406
- Ethayarajh, K. (2019). How contextual are contextualized word representations?
  Comparing the geometry of BERT, ELMo, and GPT-2 embeddings. *Proceedings of the
  2019 Conference on Empirical Methods in Natural Language Processing and the 9th
  International Joint Conference on Natural Language Processing (EMNLP-IJCNLP)*,
  55-65. https://doi.org/10.18653/v1/D19-1006
- Gefen, D., & Larsen, K. R. (2017). Controlling for lexical closeness in survey
  research: A demonstration on the technology acceptance model. *Journal of the
  Association for Information Systems, 18*(10), 727-757.
  https://doi.org/10.17705/1jais.00469
- Guenole, N., D'Urso, E. D., Samo, A., & Sun, T. (2024). *Pseudo factor analysis of
  language embedding similarity matrices: New ways to model latent constructs*
  [Preprint]. PsyArXiv. https://doi.org/10.31234/osf.io/vf3se
- Hommel, B. E., & Arslan, R. C. (2024). *Language models accurately infer
  correlations between psychological items and scales from text alone* [Preprint].
  PsyArXiv. https://doi.org/10.31234/osf.io/kjuce
- Weijters, B., & Baumgartner, H. (2012). Misresponse to reversed and negated items
  in surveys: A review. *Journal of Marketing Research, 49*(5), 737-747.
  https://doi.org/10.1509/jmr.11.0368
- Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address taxonomic
  incommensurability in psychological measurement. *Nature Human Behaviour, 9*(5),
  944-954. https://doi.org/10.1038/s41562-024-02089-y
- Yen, W. M. (1993). Scaling performance assessments: Strategies for managing local
  item dependence. *Journal of Educational Measurement, 30*(3), 187-213.
  https://doi.org/10.1111/j.1745-3984.1993.tb00423.x

## Psychometric link (factor model and differential item functioning)

- Hu, L., & Bentler, P. M. (1999). Cutoff criteria for fit indexes in covariance
  structure analysis: Conventional criteria versus new alternatives. *Structural
  Equation Modeling, 6*(1), 1-55. https://doi.org/10.1080/10705519909540118
- Jodoin, M. G., & Gierl, M. J. (2001). Evaluating Type I error and power rates
  using an effect size measure with the logistic regression procedure for DIF
  detection. *Applied Measurement in Education, 14*(4), 329-349.
  https://doi.org/10.1207/S15324818AME1404_2
- Kline, R. B. (2016). *Principles and practice of structural equation modeling*
  (4th ed.). Guilford Press.
- Li, C.-H. (2016). Confirmatory factor analysis with ordinal data: Comparing robust
  maximum likelihood and diagonally weighted least squares. *Behavior Research
  Methods, 48*(3), 936-949. https://doi.org/10.3758/s13428-015-0619-7
- Rosseel, Y. (2012). lavaan: An R package for structural equation modeling.
  *Journal of Statistical Software, 48*(2), 1-36. https://doi.org/10.18637/jss.v048.i02
- Swaminathan, H., & Rogers, H. J. (1990). Detecting differential item functioning
  using logistic regression procedures. *Journal of Educational Measurement,
  27*(4), 361-370. https://doi.org/10.1111/j.1745-3984.1990.tb00754.x
- Zumbo, B. D. (1999). *A handbook on the theory and methods of differential item
  functioning (DIF): Logistic regression modelling as a unitary framework for
  binary and Likert-type (ordinal) item scores*. Directorate of Human Resources
  Research and Evaluation, Department of National Defense.

## Statistical methods

- Lorenzo-Seva, U., & ten Berge, J. M. F. (2006). Tucker's congruence coefficient as a
  meaningful index of factor similarity. *Methodology, 2*(2), 57-64.
  https://doi.org/10.1027/1614-2241.2.2.57
- Revelle, W. (2025). *psych: Procedures for psychological, psychometric, and
  personality research* [R package]. Northwestern University.
  https://CRAN.R-project.org/package=psych

- Holm, S. (1979). A simple sequentially rejective multiple test procedure.
  *Scandinavian Journal of Statistics, 6*(2), 65-70.
- Mantel, N. (1967). The detection of disease clustering and a generalized
  regression approach. *Cancer Research, 27*(2), 209-220.

- Good, P. (2005). *Permutation, parametric and bootstrap tests of hypotheses*
  (3rd ed.). Springer. https://doi.org/10.1007/b138696
- Kaufman, L., & Rousseeuw, P. J. (1990). *Finding groups in data: An introduction to
  cluster analysis*. Wiley. https://doi.org/10.1002/9780470316801
- Murtagh, F., & Contreras, P. (2012). Algorithms for hierarchical clustering: An
  overview. *WIREs Data Mining and Knowledge Discovery, 2*(1), 86-97.
  https://doi.org/10.1002/widm.53

## Example data

- Dudasova, L., Prochazka, J., Vaculik, M., & Lorenz, T. (2021). *PLoS ONE, 16*(3),
  e0247114.
- Lorenz, T., Hagitte, L., & Prasath, P. R. (2022). *Frontiers in Psychology, 13*,
  1075031.
- Lorenz, T. (2021). Codebooks of the CPC-12R. PsychArchives.
  https://doi.org/10.23668/PSYCHARCHIVES.5033
- Goldberg, L. R. (1999). A broad-bandwidth, public domain, personality inventory measuring the
  lower-level facets of several five-factor models. In I. Mervielde, I. Deary, F. De Fruyt, &
  F. Ostendorf (Eds.), *Personality psychology in Europe* (Vol. 7). Tilburg University Press.
- Revelle, W., Wilt, J., & Rosenthal, A. (2010). Individual differences in cognition: New methods
  for examining the personality-cognition link. In A. Gruszka, G. Matthews, & B. Szymura (Eds.),
  *Handbook of individual differences in cognition: Attention, memory and executive control*.
  Springer.
- Condon, D. M. (2017). *The SAPA Personality Inventory: An empirically-derived,
  hierarchically-organized self-report personality assessment model*. PsyArXiv.
  https://psyarxiv.com/sc4p9/
