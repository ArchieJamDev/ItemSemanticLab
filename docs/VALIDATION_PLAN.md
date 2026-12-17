# Validation plan: does the order check of scenario mode recover declared levels?

**Status:** fixed before running (2026-12-17). The criterion below was agreed with the
author before any result was computed, and this file was committed before the
validation script was run. The results go in a separate section added afterwards,
without changing the plan.

ES: **Plan fijado antes de ejecutar (2026-12-17).** El criterio se acordó con el autor
antes de calcular ningún resultado, y este archivo se guardó en el repositorio antes de
ejecutar el guion de validación. Los resultados van en una sección aparte, añadida
después, sin cambiar el plan.

## What is tested

Scenario mode (1.6.0) checks whether the semantic order of the response options of a
scenario follows the level that the user declared for each option. For each option it
computes a *contrast of poles*: its mean cosine with the other options declared at the
highest level minus its mean cosine with the other options declared at the lowest level
(an option is never compared with itself, so an option alone at an extreme level defines
that pole and has no contrast). The question is whether this contrast recovers the
declared level better than chance. If it does not, the order check is turned off by
default and the documentation says so; every other result of scenario mode is unchanged.

The check describes the coherence of the content of the texts. It is never evidence of
validity or of the real level of an option.

## Criterion (fixed in advance)

1. **Scenarios used:** only scenarios with 4 or more options that have a contrast of
   poles.
2. **Statistic:** the median, over the scenarios, of Spearman's rank correlation between
   the contrast of poles and the declared level of the options.
3. **Chance reference:** 10,000 permutations; in each, the declared levels are shuffled
   within every scenario (the poles are recomputed from the shuffled levels) and the
   median correlation is recomputed. The p value is the share of permutations whose median
   is at least the observed median (with the observed value counted once).
4. **Recovered** only if all three hold:
   - median Spearman correlation **≥ 0.50**;
   - permutation p **< 0.05**;
   - at least **70 %** of the scenarios have a **positive** correlation.
5. **Decision:** if the criterion holds on the primary data set, the order check stays on
   by default. If it fails, the order check is off by default (option *Check the order of
   the options against the declared levels*), and the help, README and NEWS say that it did
   not recover the order better than chance in this test.

Seed of every random draw: 1234. Model: multilingual-e5-small, included in the module,
with its own prefix (`query: `), exactly as the module runs it.

## Data (public material only)

No private material is used (no item or scenario of any unpublished instrument).

**Primary: IPIP Big-Five factor markers** (Goldberg, 1992; International Personality Item
Pool, public domain), the 50 items in English as published by the IPIP. They are the
closest public material to the use of scenario mode: statements of one construct that
express it at a high level (positively keyed items, declared `high`) or at a low level
(negatively keyed items, declared `low`). Each scenario takes one factor and four of its
items: two drawn from the positively keyed and two from the negatively keyed ones, so
every option has a contrast. Ten scenarios per factor are drawn without repeating a
combination (Emotional stability has only two items of one key, so its ten scenarios
share them), 50 scenarios in all. The situation of each scenario is the same neutral
sentence, which does not enter the order check.

Limitation, stated in advance: the IPIP items have two keyed levels, not the graded
levels of a situational judgement test, so this test asks whether the contrast separates
the high from the low expression of a construct within a scenario.

**Secondary (sanity check, reported but not deciding): the Modified Mercalli Intensity
scale** (abbreviated descriptions of the U.S. Geological Survey, public domain), twelve
graded descriptions of what people observe during an earthquake, levels I to XII. Here the
level is written in the text itself, so a method that fails here is broken. Each scenario
takes six of the twelve levels (30 scenarios, drawn with the seed above); the two extreme
options define the poles and the four in between have a contrast.

## What will be reported

For each data set: the number of scenarios, the median correlation, the permutation p,
the share of scenarios with a positive correlation, whether the criterion holds, and the
share of scenarios whose order is coherent by the rule of the module (no pair of options
out of order). The script is `validation/scenario_order.R`; it needs the included model
and edgemodelr, and writes its results to the console.
