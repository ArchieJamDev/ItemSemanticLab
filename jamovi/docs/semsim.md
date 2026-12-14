# Semantic Similarity

## Overview

Shows how much the items of a scale resemble each other in meaning, from their
wording alone. A language model turns the text of each item into a list of
numbers (an embedding) that places it in a space where texts with a similar
meaning lie close together (Reimers & Gurevych, 2019). Two items are compared
with the cosine of their embeddings: the closer to 1, the closer in meaning.

Items that say almost the same thing can share variance that the factor model
does not explain (local dependence) or ask the same question twice. With the
answers of your respondents, the analysis also shows whether the pairs worded
alike have higher residual correlations in a factor model, and which items work
differently between groups.

The similarity describes the wording, not anyone's answers, and it never says
that an item should be deleted.

## When to use it

- While writing or revising the items of a scale, to find items that repeat
  each other and items that stand apart from the rest.
- Before or after a factor analysis, to see whether the wording reflects the
  factors you propose, and whether residual correlations go with similar
  wording.
- To compare two language versions of a scale, with differential item
  functioning by language.

What the literature shows: the semantic overlap of items predicts how strongly
their answers correlate (Arnulf et al., 2014; Gefen & Larsen, 2017; Hommel &
Arslan, 2024), and embeddings of item texts can be factor analysed or used to
detect overlap between scales (Guenole et al., 2024; Wulff & Mata, 2025).

## Assumptions

- **The texts are linked to the right variables.** If one line is shifted,
  every item gets the wording of another and the whole analysis describes the
  wrong items. Check the link table once for every new analysis.
- **The similarity depends on the model.** Every model has its own scale.
  Embedding spaces are not centred, so unrelated texts do not get a cosine near
  0 (Ethayarajh, 2019), and multilingual-e5-small concentrates its cosines
  between about 0.7 and 1.0. Compare items with each other within one model,
  never absolute values across models. The numbers of a run belong to its
  model: repeat the analysis with a second model before drawing conclusions
  about specific items, and trust what holds with both.
- **Similarity is not agreement.** An item and its negation are very close in
  meaning, even though people answer them in opposite ways (Weijters &
  Baumgartner, 2012). Take care with reversed items when the similarity is
  compared with correlations.
- **The residual correlations need a model that fits.** They only mean
  something if the factor model fits reasonably (see the fit table).

### Cautions With the Construct Definitions

- **Semantic closeness does not replace expert judgment or response
  evidence.** The comparison with the definitions (similarity, confusion
  matrix, coverage, discrimination) says how the wording of the items and of
  the definitions relates for one model. Whether an item belongs to a
  construct, whether a facet is represented and whether two factors are
  distinct is decided by people who know the construct (content validation;
  Colquitt et al., 2019) and by how people answer (factor structure,
  discriminant validity). A flag here is a reason to read the texts again, not
  to move, remove or merge anything.
- **Very short or very long definitions distort the comparison.** A label of
  one or two words is not a definition: labels look alike to a model (with
  multilingual-e5-small, *Conscientiousness.* and *Agreeableness.* have a
  cosine of 0.92, more than definitions of constructs that overlap). A very
  long definition averages many ideas, so every item seems somewhat close to
  it. Definitions of very different length are not compared on equal terms.
  The table of definitions marks those under 8 words or over 80, and a note
  says when the longest has three or more times the words of the shortest.
- **The definitions must be in the language of the items.** A multilingual
  model also places two texts closer because they share a language, so a
  definition in another language looks farther from every item. The module
  guesses the language from common words and warns when it differs; it says
  nothing when it cannot tell.

## Options

### Factors and Items

The variables of each factor, one box per factor. The factors only classify the
pairs as within or between factors; they do not change the similarity. With a
single factor no comparison within and between factors is possible. The
**Grouping variable** (optional) is used for differential item functioning.

### Item Texts

One line per item. Start the line with the name of the variable and a colon
(`A06: text`), or a period, a closing parenthesis, a tab or a hyphen between
spaces: the text is then linked to that variable, whatever the order of the
lines. A line without a name is linked by position, the first to the first
variable of the factor boxes, and so on. With no variables, each line is an
item and its name is only a label. **Link table** shows the result.

### Construct Definitions

Optional. One line per factor with the definition of the construct, apart from
the items: start the line with the name of the factor box and a colon
(`Agency: the perceived capacity to start and keep moving toward one's goals`);
case does not matter and names with spaces are accepted. A line without a name
is linked by position to the factors that have no definition yet. A factor may
have no definition. The definitions are embedded with the same model as the
items, but they are never items: they do not enter the matrix, the pairs, the
groups, the networks or the factor analyses of the items. They are only
compared with the items, and drawn on the networks as anchors.

A name that is not a factor, a factor with two definitions, a name with no text
or lines left over are reported in a notice, and the items are then analysed
without the definitions. A notice also says which factors have no definition,
and when the definitions seem to be written in another language than the items.

**Facets.** For the coverage, each definition is cut into facets at every full
stop that ends a sentence and at every semicolon (`Agency: the drive to start
toward goals; persistence when obstacles appear; ...`). Nothing else is cut, so
you decide the facets: write them as sentences, or separate them with
semicolons. A definition with neither is a single facet.

### Semantic Model

**Model** is the model that turns the texts into embeddings.
multilingual-e5-small (MIT licence, about 100 languages, 384 dimensions) is
part of the module. It was trained with the prefix "query: " before every text,
which the module adds; its authors say quality drops without it, and that
low-resource languages may perform worse (Wang et al., 2024).

**Your model file (.gguf)** uses a model of your own, chosen with jamovi's file
dialog. The module did not choose it and cannot verify its origin, licence or
quality: use a GGUF model made to produce text embeddings. A large model needs
much memory and time, because the module computes with the processor.

**Compare with a second model** repeats the similarity with another model.
Conclusions that hold with both are safer.

**Text prefix** replaces the model's own prefix. Leave it empty unless you know
that another prefix suits your texts.

**Activate calculations** runs the model, which takes time: press it the first
time and every time you change the texts or the model. Every other option
updates the results without running the model again.

### Pairs and Cutoff

**Cutoff** is either a cosine value or the top percent of all the pairs. There
is no universal value, because the scale of the cosine depends on the model; a
relative cutoff is easier to compare across models. With no cutoff, the most
similar pairs are listed and no groups are formed.

**Number of pairs to list**, **Items shown in the matrix table** and **Order
the heat map by clusters** shape the tables and the heat map. **Seed** makes
the permutation tests reproducible.

### Psychometric Link

**Residual correlations of the factor model** fits a confirmatory factor model
to the answers, one factor per box (Rosseel, 2012). **Response scale of the
items**: with ordered categories the module uses WLSMV with polychoric
correlations, the usual choice for few categories (Li, 2016); use continuous
only for scales with many categories. **Residual correlation to flag** sets the
value from which a residual is flagged; absolute values above .10 are usually
worth a closer look (Kline, 2016).

**Differential item functioning by group** needs the grouping variable.
**Diagram of the factor model** and **Plot of the similarity against the
residual correlation** draw the fitted model and the pairs; a **Second-order
factor** needs at least three factors.

### Semantic Factor Analysis

An exploratory factor analysis of the cosine matrix. **Number of semantic
factors** is yours to choose; by default it is the number of factors you
defined. **Remove what all the texts share** centres the matrix on the mean
item, which takes out the general factor that items about one topic share.

### Plot Options

Title, layout of the network, sizes of nodes, points, labels and lines, the
values on the lines and the legend. **Highlight with a color** marks only what
deserves attention (candidate pairs, pairs across factors, the pairs where two
models disagree most); the caption of each plot says what it marks, and the
colour is never the only cue. **Show the definitions as anchors** (on by default
when there are definitions) draws each definition as a labelled box at the mean
position of the three items closest to it, with dotted lines to the items of its
factor; the anchors never change where the items are.

### Report Content

Which optional tables and plots are shown (among them **Item-definition
similarity**, **Semantic confusion matrix**, **Coverage of the definitions** and
**Discrimination between the definitions**, which appear only when there are
construct definitions), and three short texts written from
your results: **Key findings**, **Applied interpretation** and the **Method
paragraph** (all on by default; untick any of them to leave it out). **Reading
notes under the tables** adds the fixed notes that explain how to read each
table, and the fixed sentence of each plot caption on how to read the plot (off
by default: they are the same with any data, and this page explains every table
and plot); notes written from your results, warnings and keys of codes (what a
colour, a line or a size marks) are always shown. **Information about the
included model** (off by default) adds the table with the facts of the included
model, which are the same with any data. The
**Reproducibility record** gives the versions, the seed, the times of the run
and the equivalent R code. The general explanation of every table and plot is this help page, not
the results.

## Results

### Model Status and Included Model

Whether the model is ready and where it is kept, and, if you tick
**Information about the included model**, the facts of the included model.

### Link Between the Variables and the Texts

Which text was assigned to each variable, its factor, and whether the link was
made by name or by position. If something does not fit, the module does not
guess: it says which names are not among the items, which items have more than
one text or none, or how many texts are left over.

### Cosine Similarity Between Items

The cosine between the wording of each pair of items: 1 on the diagonal, and
symmetric. Higher means closer in meaning, but read each value against the rest
of the matrix, not against a fixed benchmark: a value of .85 does not mean 85 %
shared meaning. Items of one scale are about the same topic, so most cosines
are high; what is informative is which pairs stand out. This is not a
correlation matrix of responses.

### Items Compared With the Rest of the Scale

The mean similarity of each item with the others, its highest similarity and
with which item, the z of its mean, the number of words and an atypical flag.
An item with a very high mean may duplicate the others; one with a very low
mean may be off topic or worded differently. An item pool should cover the
construct without redundant items (Clark & Watson, 1995).

Atypical means a z below −2, applied from 10 items on. It is a description, not
a test, and a low similarity is not a defect by itself: a broad construct needs
items about different aspects. Very short or long items can differ partly
because of their length, which is why the number of words is shown.

### Most Similar Pairs

The most similar pairs, or those at or above your cutoff. Factors says whether
the two items share a factor (within) or not (between). Very similar pairs are
candidates for local dependence and redundancy (Yen, 1993; Chen & Thissen,
1997); a very similar pair across factors is a candidate for cross-loadings.

Lexical closeness is a known source of inflated correlations (Gefen & Larsen,
2017): a high similarity with high word overlap points to repeated words, and
with little overlap to a paraphrase. A similar pair is not proof that the
answers correlate; check it against the residual correlations.

### Similarity Within and Between Factors

The mean similarity of pairs within the same factor and between factors, their
difference and a permutation p value. If the factors are defined by content,
items of one factor should be somewhat closer in meaning. The factor labels are
shuffled among the items many times (Good, 2005), because the pairs share items
and an ordinary test would not be valid. With many items a tiny difference can
be significant, so look at its size.

### Construct Definitions (Anchors)

The definitions that were linked to each factor, how they were linked, their
number of words and the number of items of the factor. Shown only when there
are definitions. The **Check** column marks a definition that is very short
(under 8 words), very long (over 80 words) or that seems to be written in
another language than the items; its notes say which ones, and when the
lengths are very unequal (see *Cautions With the Construct Definitions*).

### Similarity of Each Item With the Definitions

The cosine of every item with every definition, the cosine with the definition
of its own factor, the closest definition of another factor and the **margin**:
own minus closest other. A margin below zero means that the wording of the item
is closer to another construct than to the one it was written for. Compare the
values with each other rather than with zero (Colquitt et al., 2019, call the
two sides of this definitional correspondence and definitional distinctiveness).

### Semantic Confusion Matrix and Candidates for Misassignment

Rows are the factor each item was written for, columns the definition closest to
the item; the diagonal counts the items closest to their own definition, and the
last column gives that share per factor. It is the semantic analogue of an
item-sort task (Anderson & Gerbing, 1991). The candidates for misassignment are
the items with a negative margin, from the largest to the smallest. They need
two or more definitions. A candidate is an item to read again with the
definitions in view, not an item to move or remove.

### Coverage of the Definitions

Each facet of each definition (see *Facets* above) with the item of its own
factor that is closest to it and the closest item of the other factors, with
their cosines, and the **margin**: own minus other. A facet is marked **No
close item of its factor** when the margin is below zero: no item written for
the factor speaks of that facet more than the rest of the scale does, so the
facet may have no item, or its items may say it in other words. The rule uses
the items of the other factors as the reference because a fixed cosine cannot
say "close" (every model has its own scale); it is the same rule as the
candidates for misassignment, seen from the definition. It needs items in two
or more factors. Broad facets (the first sentence that summarises the whole
construct) are often marked, since no single item covers them: read them in
that light. Underrepresenting a construct is a classic threat to validity
(Clark & Watson, 1995).

### Discrimination Between the Definitions

The cosine of every pair of definitions, the closest pairs first. A pair at or
above **Very close from cosine** (0.90 by default) is marked **Very close**:
those factors already overlap in their definitions, before any data, and what
sets each one apart should be made explicit (definitional distinctiveness;
Colquitt et al., 2019). The default was chosen with multilingual-e5-small by
comparing definitions of constructs known to overlap (for example
neuroticism and negative affectivity, or emotional exhaustion and fatigue:
0.89 to 0.92) with definitions of distinct constructs (0.81 to 0.89).
Definitions written with the same template and the same words come closer
too. With another model, compare the pairs with each other and adjust the
value.

### Groups of Items Connected at the Cutoff

Two items are linked when their similarity reaches the cutoff, and a group is a
set of items connected through such links. A group is not a set of
interchangeable items: A may be linked to B and B to C without A and C being
alike. Only a group in which every pair reaches the cutoff (share 1) is a
candidate for redundancy, which can inflate internal consistency without adding
information (Clark & Watson, 1995). With a low cutoff the links chain into one
large group: raise it.

### Fit of the Factor Model, and Its Link With the Similarity

The fit of the confirmatory model (as a reference, CFI and TLI near .95 or more
and RMSEA near .06 or less; Hu & Bentler, 1999), and the Spearman correlation
between the similarity and the residual correlation of all pairs. Its p value
comes from shuffling the items among the rows and columns of one matrix (a
Mantel test; Mantel, 1967), one-sided, because the hypothesis is that similar
wording goes with higher residuals.

Candidates are pairs both similar in wording (at or above your cutoff or, with
none, in the most similar quarter) and with a residual correlation at or above
the value you chose. They deserve a closer look; they are not proof that the
wording causes the dependence, which can also come from a shared context or a
missing factor.

### Residual Correlation and Similarity of the Pairs

The pairs with the largest residual correlations, with their similarity, and
whether they are candidates.

### Differential Item Functioning by Group

For each item, whether people of different groups with the same level on the
rest of the scale answer it differently. An ordinal logistic regression tests
the group and its interaction with the rest score together (Zumbo, 1999;
Swaminathan & Rogers, 1990). The change in Nagelkerke R² is classified as
negligible (A, below .035), moderate (B, .035 to .07) or large (C, above .07)
(Jodoin & Gierl, 2001), and p values are adjusted with Holm's method (Holm,
1979). DIF does not mean that the item is biased in itself: look for the cause
in the content, the translation or the sample.

### Agreement Between the Two Models

The Spearman correlation between the similarities of all pairs in the two
models, how many of the most similar pairs they share, and the agreement item
by item. A high correlation (for example above .80) means that the conclusions
are likely to hold with either model. Agreement is not proof that the
similarity is right, since models trained on similar data can share biases.

### Semantic Factor Analysis

An exploratory factor analysis of the cosine matrix (minimum residual, oblimin;
Revelle, psych). No retention rule is applied: rules designed for responses are
not reliable with embedding matrices, and the eigenvalues are only an
orientation. Most of the variance is usually in one general factor; centring
the matrix takes it out. Tucker's congruence compares each of your factors with
the semantic factor it resembles most: near 1 means the same pattern, about .85
to .94 a fair similarity (Lorenzo-Seva & ten Berge, 2006). A semantic factor is
not a psychological factor, and a low match does not show that your model is
wrong.

### Plots

- **Diagram of the factor model**: ellipses are factors, rectangles items,
  arrows standardized loadings and double arrows correlations between factors.
  Dashed arcs are residual correlations at or above the value you chose; their
  colour is the similarity of the pair, so a thick, dark arc is a candidate for
  local dependence.
- **Similarity and residual correlation**: one point per pair. If wording
  drives the residuals, points rise to the right; the pairs in the upper right
  are the candidates, named on the plot. A few pairs far from the trend can
  matter more than the correlation.
- **One model against the other**: one point per pair. Points along a rising
  line mean both models rank the pairs alike; the named pairs are those that
  move most. A different scale is not a disagreement.
- **Heat map**: the matrix as colours, ordered like the dendrogram, so blocks
  of similar items appear along the diagonal. The colour scale is relative to
  this matrix.
- **Dendrogram**: average linkage on 1 − cosine (Kaufman & Rousseeuw, 1990;
  Murtagh & Contreras, 2012). Items that join low are close in meaning; only
  the heights and branches carry information, not the order of the leaves.
- **Network of the items**: items close in meaning are placed close together
  (classical multidimensional scaling of 1 − cosine). Lines join pairs at or
  above the cutoff; node size is the mean cosine and colour the factor. A node
  inside the clump of another factor is worded like that factor. The axes have
  no meaning, and a cluster is a cluster of wording, not of answers.

### Key Findings and Applied Interpretation

Written from the results of each run, so they change with your data: the
findings (overview, most similar pair, within and between factors, atypical
items, what the cutoff keeps, groups, agreement between models, residual
correlations, differential item functioning) and the points of uncertainty
that this run raises, such as a cutoff that keeps almost every pair or a factor
model that fits poorly. The applied interpretation reads the same results in a
few sentences that name your items. They describe; they never decide to remove
an item.

### Method Paragraph

A paragraph for the Method section of a report, written from what the run did
(model, prefix, cutoff, tests, seed).

### Reproducibility

The versions, the seed, the times of the run (for each model, how many texts it
embedded, with how many dimensions and in how long, or that the saved
similarities were reused) and the equivalent R code. A model file of your own is written as `path/to/<its name>`, to be filled
in.

## Example

Open **CPC-12R items** and **CPC-12R synthetic responses** from the module's
data sets. Put the twelve items in four factor boxes (Hope, Efficacy,
Resilience, Optimism), paste the English texts as `Ho1: text` lines and press
**Activate calculations**. Then tick **Residual correlations of the factor
model** and set **sex** as the grouping variable. Read the link table first,
then the pairs across factors and the candidates for local dependence.

## References

- Anderson, J. C., & Gerbing, D. W. (1991). Predicting the performance of
  measures in a confirmatory factor analysis with a pretest assessment of their
  substantive validities. *Journal of Applied Psychology, 76*(5), 732–740.
- Arnulf, J. K., Larsen, K. R., Martinsen, Ø. L., & Bong, C. H. (2014).
  Predicting survey responses. *PLoS ONE, 9*(9), e106361.
- Chen, W.-H., & Thissen, D. (1997). Local dependence indexes for item pairs.
  *Journal of Educational and Behavioral Statistics, 22*(3), 265–289.
- Clark, L. A., & Watson, D. (1995). Constructing validity. *Psychological
  Assessment, 7*(3), 309–319.
- Colquitt, J. A., Sabey, T. B., Rodell, J. B., & Hill, E. T. (2019). Content
  validation guidelines. *Journal of Applied Psychology, 104*(10), 1243–1265.
- Ethayarajh, K. (2019). How contextual are contextualized word
  representations? *EMNLP-IJCNLP*.
- Gefen, D., & Larsen, K. R. (2017). Controlling for lexical closeness in
  survey research. *Journal of the Association for Information Systems,
  18*(10).
- Good, P. (2005). *Permutation, parametric and bootstrap tests of hypotheses*
  (3rd ed.). Springer.
- Guenole, N., D'Urso, E. D., Samo, A., & Sun, T. (2024). Pseudo factor
  analysis of language embedding similarity matrices. PsyArXiv.
- Holm, S. (1979). A simple sequentially rejective multiple test procedure.
  *Scandinavian Journal of Statistics, 6*(2), 65–70.
- Hommel, B. E., & Arslan, R. C. (2024). Language models accurately infer
  correlations between psychological items and scales from text alone.
  PsyArXiv.
- Hu, L., & Bentler, P. M. (1999). Cutoff criteria for fit indexes. *Structural
  Equation Modeling, 6*(1), 1–55.
- Jodoin, M. G., & Gierl, M. J. (2001). Evaluating Type I error and power rates
  using an effect size measure with logistic regression DIF. *Applied
  Measurement in Education, 14*(4), 329–349.
- Kaufman, L., & Rousseeuw, P. J. (1990). *Finding groups in data*. Wiley.
- Kline, R. B. (2016). *Principles and practice of structural equation
  modeling* (4th ed.). Guilford.
- Li, C.-H. (2016). Confirmatory factor analysis with ordinal data. *Behavior
  Research Methods, 48*(3), 936–949.
- Lorenzo-Seva, U., & ten Berge, J. M. F. (2006). Tucker's congruence
  coefficient as a meaningful index of factor similarity. *Methodology, 2*(2),
  57–64.
- Mantel, N. (1967). The detection of disease clustering. *Cancer Research,
  27*(2), 209–220.
- Murtagh, F., & Contreras, P. (2012). Algorithms for hierarchical clustering.
  *WIREs Data Mining and Knowledge Discovery, 2*(1), 86–97.
- Reimers, N., & Gurevych, I. (2019). Sentence-BERT. *EMNLP-IJCNLP*.
- Revelle, W. (2025). *psych*. Northwestern University.
- Rosseel, Y. (2012). lavaan. *Journal of Statistical Software, 48*(2), 1–36.
- Swaminathan, H., & Rogers, H. J. (1990). Detecting differential item
  functioning using logistic regression procedures. *Journal of Educational
  Measurement, 27*(4), 361–370.
- Wang, L., Yang, N., Huang, X., Yang, L., Majumder, R., & Wei, F. (2024).
  Multilingual E5 text embeddings. arXiv:2402.05672.
- Weijters, B., & Baumgartner, H. (2012). Misresponse to reversed and negated
  items in surveys. *Journal of Marketing Research, 49*(5), 737–747.
- Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
  taxonomic incommensurability in psychological measurement. *Nature Human
  Behaviour, 9*(5), 944–954.
- Yen, W. M. (1993). Scaling performance assessments. *Journal of Educational
  Measurement, 30*(3), 187–213.
- Zumbo, B. D. (1999). *A handbook on the theory and methods of differential
  item functioning (DIF)*. Department of National Defense.
