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
  between about 0.7 and 1.0. Compare items with each other, never with
  absolute values reported with other models. The numbers of a run belong to
  its model: before drawing conclusions about specific items, check them
  against the answers of your data and the judgement of experts.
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

### Cautions With the Membership Judgement (NLI)

- **It judges textual membership, not validity.** The model says whether the
  text of an item implies the text of a hypothesis. That is evidence about
  content, not a certification: whether an item measures its construct is
  decided by people who know the construct and by how people answer.
- **Small models confuse shared vocabulary with entailment.** An item that
  repeats the words of its hypothesis with another meaning can still get a high
  entailment. The table marks items with a high entailment that share several
  words with their hypothesis.
- **The result depends on the wording of the hypothesis.** A long, abstract or
  badly worded definition lowers every entailment; in the test of the module
  with the BFI-25, the sentence "This item measures {factor}." did no better
  than chance (docs/MODEL.md). Short, concrete hypotheses work best, and a
  result that changes with the wording of the hypothesis is not firm.
- **The hypotheses must be in the language of the items.** The model is
  multilingual, but it reads a premise and a hypothesis in different languages
  less well. The module warns when it can tell that they differ.
- **Polarity is not guaranteed.** The model detects many negations and reversed
  items as contradictions, but not all of them.
- **A facet is not the whole construct.** With facets, an item counts as
  belonging when it implies one facet of the definition. That is what an item
  usually does, but it says nothing about whether the items together cover
  every facet: the coverage table answers that. Facets that are very general
  ("a tendency to...") can be implied by items of other factors too.
- **Neutral is common and not a failure.** An item is often an example of a
  behaviour, and the model only says "entailment" when the item makes the
  hypothesis true. Compare the probabilities between definitions rather than
  reading them as absolute values.
- **Review the marked items before deciding.** A mark is a reason to read the
  item again with the definitions in view, not to move or remove it.

The short notes under the table (**Cautions under the table**, on by default)
only appear when this run gives a reason: marked items, shared words, a
language that differs, or low entailments overall.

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

Text pasted from a word processor, a PDF, a spreadsheet or a web page is cleaned
first: every kind of line break counts as one, blank lines are skipped, and
invisible characters (byte-order marks, zero-width and no-break spaces) are
removed. A name written in other capitals (`a06` for `A06`) is still found. A
name with no text after it, a numbered list (`1. text`), a line pasted twice and
a block pasted twice are reported by name, and the analysis waits until they are
corrected. Two items with the same text (apart from capitals, spaces or
punctuation) are named in a warning before the results, and their pair is marked
in the table of pairs: their cosine of 1 is the copy, not a finding. An item
longer than about 300 words is also named, because the model reads only the
first 512 tokens of a text.

### Negatively Worded Items (Reversed)

The lists under the item texts. Optional; none by default, and then every result
is read as before. The list **Items** fills itself with the names of the items:
the variables of the factor boxes, or, without variables, the names that start
the lines of the item texts (`E1` for `E1: Don't talk a lot.`). Move the items
that are worded in the negative (for example "Don't talk a lot" in an
extraversion scale) to **Negatively Worded Items (Reversed)**. The list is
updated when you leave the editor; an item that disappears from the texts also
leaves the box. Without variables, a line without a name is not offered (it would
be called *Item n*, a name that changes with the language of jamovi): when some
lines have a name and others not, a notice gives the lines to fix, written as
`name: text`. The module never decides by itself which items are reversed, and no
score is recoded: the declaration only changes how some results are read, never
a cosine. The cosine of two texts measures closeness of topic, not direction
("I enjoy parties" and "I avoid parties" speak of the same thing), so:

- a pair of an item and a reversed item is marked **Opposite** in *Direction*:
  similar in topic, opposite in direction, never a candidate for redundancy, and
  a group that joins both directions is not a candidate either;
- a negation can move an item away from the definition of its factor, so the
  confusion matrix counts positively worded and reversed items apart, and a
  reversed candidate for misassignment is marked;
- a facet whose only close items of the factor are reversed is marked **Covered
  only by reversed items**: it is represented by items that deny it;
- in the membership judgement, a reversed item is expected to contradict its own
  definition, which is not flagged; a reversed item that implies its own
  definition is flagged, and reversed items are left out of the agreement;
- a semantic factor made mostly of reversed items of several factors is marked.

The items declared always appear in a note under the item summary, in the
reproducibility record and in its R code (or *none*).

### Situational Judgement Items

The check box **Situational judgement items** under the item texts (off by default)
reads the same editor as blocks, one per scenario, instead of one item per line.
Ordinary items and situational judgement items share the definitions and their
facets; what changes is the unit: a statement in an ordinary item, and in a
situational judgement item a scenario proper with its
response options and the level that you declare for each option in the
principal construct.

```
S51
SCENARIO: You supervise claims intake after a storm. Four hundred claims are
waiting, inspectors cannot reach the area for three days, and customers are
calling. What do you do?
A [low]: Hold every payment until an inspector has verified each claim.
B [mid]: Pay photograph-only claims up to a fixed limit and review a sample daily.
C [high]: Pay all photograph-only claims today and accept the losses.
```

- **First line:** the identifier of the scenario (`S51`). Without one, the
  scenario is numbered by position (`S1`, `S2`...; `E1`, `E2`... in Spanish) and
  a notice says so. With variables in the factor boxes, the identifier links the
  scenario to its variable, as the names of the items do, and the factor box of
  the variable is its **principal construct**. Without variables, the principal
  construct is the factor you drag it to in **Semantic Factors** (in Semantic Model),
  or else the definition whose name is the name of a factor box, or the only
  definition there is.
- **Marker of the scenario:** `SCENARIO:`, `ESCENARIO:`, `SITUATION:`,
  `SITUACIÓN:` or `STEM:`, in any capitals and with or without the accent.
  Everything after it until the first option is the scenario, even over several
  lines.
- **Options:** a letter, the declared level in brackets and the text. Levels are
  `low`, `mid`, `high` (also `bajo`, `medio`, `alto`), read as 1, 2 and 3, or a
  number if you work with declared weights (`A [-5]:`, `B [0]:`, `C [+10]:`). A
  line that is not an option continues the option above it. The level is always
  your declaration or the output of judges; the module never invents it.
- **Blocks** are separated by a blank line, or by a new identifier or marker.
- **Domain anchor:** a line of the definitions that starts with `Domain:` or
  `Dominio:` (a reserved name, in any capitals) describes the setting that the
  scenarios share. It is not a construct: each scenario is compared with it
  (domain saturation).

#### Semantic Factors

Without response data, **Semantic Factors** (inside the **Semantic Model** box)
says which construct each scenario calls for, in the usual jamovi
way: the list on the left has the identifiers of the scenarios of the editor and
there is one box on the right for each construct definition, named as it. Drag
each scenario to its factor.

- The list and the boxes follow the editors: a new definition adds its box, a
  deleted one takes its box away, and a renamed definition keeps its scenarios
  when the number of definitions stays the same. The domain anchor and the
  second-order lines have no box. A scenario without an identifier is not listed:
  give it one to declare its factor.
- A scenario can go to **more than one factor**. Its own definition is then, for
  each text, the closest of its factors, and only the other definitions count as
  contamination of its options.
- A notice lists the scenarios that are in no box (they have no own definition),
  the identifiers that are no longer in the editor and the boxes whose name is no
  longer a definition.
- **With data**, the variables in the factor boxes say the factor of each
  scenario and this panel is ignored, with a notice. Without any declaration
  everything works as before.

Nothing stops except a result that would mislead; every other problem is a
notice that names the scenario and the option:

- a scenario without options is analysed as an item;
- an option without a declared level enters the profiles and the similarity
  between options, but not the check of the order;
- every option with the same level, or words mixed with numbers in one scenario:
  the order is not checked there;
- two options with the same text are named as a copy and marked *Same text*;
- an **empty scenario with options** stops that scenario only: without the
  scenario there is no demand of the construct to judge;
- without the marker, a block with no options is read whole as the scenario; a
  block with options and no marker has an empty scenario (see above);
- a definition whose name does not match its factor box gets the notice of item
  mode, and the definitions are left out until it is corrected;
- typographic quotes, invisible characters and line separators are normalised
  when the text is read, with a notice only if the content changes (text that is
  not valid UTF-8).

Negatively worded items, the membership judgement (NLI), the psychometric link
and the semantic factor analysis do not apply to situational judgement items: without response
data every result describes the content of the texts.

**Check option order against levels** (off by default)
adds the contrast of poles, the semantic order and Spearman's correlation (see
*Results*). In the validation fixed in advance
([docs/VALIDATION_PLAN.md](https://github.com/ArchieJamDev/ItemSemanticLab/blob/main/docs/VALIDATION_PLAN.md)),
with the public IPIP Big-Five markers, it did not recover the declared level
better than chance by the agreed criterion (median Spearman 0.89, permutation
p = 0.002, but only 60 % of the scenarios with a positive correlation, against
the 70 % required), so it is off by default. With the Modified Mercalli scale,
where the level is written in the text, it followed the level in every
scenario. When it is on, read it as coherence of content, never as validity or
as the real level of an option.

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

A name that is not a factor, a factor with two definitions (or the same one
pasted twice), a name with no text or lines left over are reported in a notice,
and the items are then analysed without the definitions. A notice also says
which factors have no definition, which definitions were written for a factor
box without items (they are left out), which factors have the same definition,
and when the definitions seem to be written in another language than the items.
A factor box whose name was deleted is called by its position (`Factor 2`), and
two boxes with the same name are reported.

**Definitions without factors (free anchors).** When no item is assigned to a
factor (the item texts are used without variables, or a single factor box holds
every item and there is more than one definition), the definitions are not
linked to factors: each line is one definition, named by what comes before its
colon (or `Definition 1`, `Definition 2`... without a name), and every item is
compared with every definition. The table of the items gives the cosine with
each definition, the closest definition and its difference with the second one;
the table of the definitions counts the items that land on each one. An item
whose difference is under 0.01 has no clear closest definition and is not
counted. The differences between definitions are usually small (a few
hundredths): read the closest definition as a description of the wording, not as
evidence that an item belongs to a construct. Without the factor of each item there is no own definition, so the
confusion matrix, the candidates for misassignment, the coverage and the
membership judgement (NLI) are not computed; the discrimination between the
definitions and the checks of length and language are. On the network, each
definition has dotted lines to the items that land clearly on it.

**Facets.** For the coverage, each definition is cut into facets at every full
stop that ends a sentence and at every semicolon (`Agency: the drive to start
toward goals; persistence when obstacles appear; ...`). Nothing else is cut, so
you decide the facets: write them as sentences, or separate them with
semicolons. A definition with neither is a single facet.

**Second-order definitions (general constructs).** They have a box of their
own, **Second-Order Definitions**, right under the construct definitions. Each
line declares a general construct above some factors: its name, `>`, the names of the factor
boxes it groups (separated by commas or semicolons) and, after a colon, its
definition (`Stability > Agreeableness, Conscientiousness, Neuroticism: a
tendency to keep emotional, social and motivational balance`). Several general
constructs can be declared, and a factor may stay outside all of them. Without
factors (free anchors) the names after `>` are the names of the definitions.
The general definition is an anchor of its own: it is embedded like the other
definitions and compared with them, with the items and with its facets (it never
competes with the first-order definitions for the closest one). The
first-order definitions are read exactly as without these lines. A line of the
box that does not declare a general construct is left out and named in a
notice. Lines with `>` written in the box of the construct definitions (as in
files saved with an earlier development version) are still read. A general
construct without a definition (no colon) is only used in the second-order
factor model of the diagram. Only two levels are read: a general construct
groups first-order constructs, never other general constructs. Names that are
not factors (or definitions), a general construct with the name of a factor,
two generals with the same name, a factor under two generals and a general
construct with fewer than two constructs are reported in a notice, and the
second-order definitions are left out until it is fixed.

With situational judgement items the names after `>` are the principal constructs (the factor
boxes or the definitions). The general of each scenario is the general its
principal construct is under, and, like the domain anchor, it is a declared
comparison: it never competes with the definitions, so the closest definition
and the difference with the second one do not change. The table of the
scenarios adds the general, the cosine with it and *Own minus general* (below
zero, the scenario is closer to its general than to its principal construct,
and may be written in terms too broad for it); the table of the options adds
the cosine of each option with the general. This is a reading of content:
being closer to the general does not show a hierarchical structure in the
answers.
### Membership Judgement (NLI)

Optional and off by default; it needs construct definitions. A second model,
included in the module and run on this computer like the first, reads each item
as the **premise** and a sentence built from a definition as the **hypothesis**,
and gives three probabilities that add up to 1: the item **implies** the
hypothesis (entailment), **contradicts** it, or neither (neutral). This is
natural language inference (NLI), the task of the SNLI, MultiNLI and XNLI
corpora (Bowman et al., 2015; Williams et al., 2018; Conneau et al., 2018).
Where the embeddings say how close two texts are, NLI says whether one follows
from the other, so it can tell an item from its negation, which the embeddings
place very close.

**NLI model**: multilingual MiniLMv2 (12 layers) fine-tuned on MultiNLI and XNLI
(Laurer et al., 2024; Wang et al., 2021), MIT licence, about 100 languages; its
authors report an accuracy of 0.82 on English and 0.78 on Spanish XNLI. It is
one GGUF file of 96 MB inside the module, with its layers in 8-bit precision
(Q8_0) and its token table in 5-bit precision (Q5_0), checked against its
SHA-256 before the first use in each session; nothing is downloaded.

**Hypothesis**: what each item is read against. **Each facet of the
definition** (default) reads every facet of the definition on its own (the same
facets as the coverage: the sentences of the definition, or its parts separated
by semicolons; see *Facets* above), and the facet that the item implies most
stands for the definition. An item usually speaks of one facet, while a long
definition that joins several ideas lowers every entailment: in the test of the
module with the BFI-25 and definitions of four facets, the own factor came first
for 17 of the 25 items with facets and for 9 with the whole definition
(docs/MODEL.md). A definition of one sentence is a single facet, so it is read
whole either way. **The whole definition** uses the definition as written.
**"This item measures {factor}."** writes that sentence, in Spanish when the
items are in Spanish, as in zero-shot classification (Yin et al., 2019).

**Facets per definition**: with facets, each definition is judged with the
facets closest to the item in the embeddings (2 by default; 0 judges every
facet). Every definition gets the same number, so the own definition has no
more chances than the others, and the number of pairs stays at most items ×
definitions judged × facets. A contradiction with any facet judged is flagged,
even when the item implies another facet.

**Other definitions per item**: each item is judged against the definition of
its own factor and the closest other definitions in the embeddings (2 by
default; 0 judges every definition). With many factors this keeps the
calculation short, since every pair goes through the model.

**High contradiction from**: the probability of contradiction with the own
definition from which an item is flagged (0.50 by default).

The pairs are judged when you press **Activate calculations**, with a progress
bar; the result is saved with the file. On a computer with four processor
threads it takes about one second for every 13 pairs of item and facet, and
about one second for every 5 pairs with whole definitions, which are longer:
the 25 items of the BFI-25 with 2 facets of 3 definitions each (150 pairs) took
about 11 seconds.

**Cautions under the table**: short notes that depend on this run (marked
items, shared words, the language of the hypotheses, low entailments); on by
default. The fixed cautions are in *Cautions With the Membership Judgement
(NLI)* above.

### Semantic Model

**Model** is the model that turns the texts into embeddings.
multilingual-e5-small (MIT licence, about 100 languages, 384 dimensions) is
part of the module. It was trained with the prefix "query: " before every text,
which the module adds; its authors say quality drops without it, and that
low-resource languages may perform worse (Wang et al., 2024).

It is the only model: the module does not accept a model file of your own, so
that every analysis is computed with a model whose origin, licence and quality
were checked.

The model is one GGUF file of 96 MB inside the module, run on your computer
with edgemodelr; nothing is downloaded and no text leaves your computer. Its
twelve layers are stored with 8-bit precision (Q8_0) and its table of 250,000
tokens with 5-bit precision (Q5_0), so that the file stays under the 100 MB that
the jamovi Library accepts. Compared with the 8-bit file used up to version
1.2.0, the cosines between items change by at most 0.004, so results of earlier
versions can differ in the third decimal. Before the first use in each session
the module checks the file against its SHA-256 and does not use a file that
does not match. Origin, file and checks: `docs/MODEL.md` and
`docs/THIRD_PARTY.md` in the repository.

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
factor** needs at least three factors. When general constructs are declared in
the second-order definitions (`general > factor, factor: ...`), the diagram uses them: one
second-order factor per general construct, over its factors only, and the
factors outside them stay correlated with them (these correlations are
estimated but not drawn). Each general construct needs two factors, and a
single general construct needs three; otherwise the model is not identified,
a note says so and the diagram shows the model without it.

### Semantic Factor Analysis

An exploratory factor analysis of the cosine matrix. **Number of semantic
factors** is yours to choose; by default it is the number of factors you
defined. **Remove what all the texts share** centres the matrix on the mean
item, which takes out the general factor that items about one topic share.

### Plot Options

Title, layout of the network, sizes of nodes, points, labels and lines, the
values on the lines and the legend. **Highlight with a color** marks only what
deserves attention (candidate pairs, pairs across factors); the caption of each plot says what it marks, and the
colour is never the only cue. **Show the definitions as anchors** (on by default
when there are definitions) draws each definition as a labelled box at the mean
position of the three items closest to it, with dotted lines to the items of its
factor; the anchors never change where the items are. A general construct
(second-order definition) is a white box in italics at the mean position of
the anchors of its constructs, joined to them by solid lines.

### Report Content

Which optional tables and plots are shown (among them **Item-definition
similarity**, **Semantic confusion matrix**, **Coverage of the definitions**,
**Discrimination between the definitions** and **Second-order definitions**,
which appear only when there are construct definitions, and **Semantic consistency**,
which needs factors with three items or more), and three short texts written from
your results: **Key findings**, **Applied interpretation** and the **Method
paragraph** (all on by default; untick any of them to leave it out). The
**Reproducibility record** gives the versions, the seed, the times of the run
and the equivalent R code.

**Help** (off by default) turns on or off, all together, the texts that do not
change with the data: *What this analysis does* at the top; *About your
choices*, which explains each decision as it is set now (model, prefix, cutoff,
link of the texts, factors, seed); a short guide before each table or plot (what
it shows, how it works, what values to expect and the most common misreading);
and the fixed notes under some tables (what the semantic consistency, the omega
of the semantic factors and the pole contrast are, and how small the differences
between definitions usually are). Each guide starts with its own title,
*Guide: ...*, that sets it apart from the tables and plots. Whether they go into
your report is your choice. They say what the sections of this help page say.

With Help off, the notes under the tables and the captions of the plots are only those written
from your results (numbers, names of items and factors, warnings about this
run) and the keys of codes (what a colour, a line or a size marks).

## Results

### Model Status

The models used, the size of each file and whether it is ready (its file
checked against its SHA-256). The model runs on this computer: the item texts
are not sent anywhere.

The included model, multilingual-e5-small, was chosen for its small size among
multilingual models, so that the module runs it on your computer with no
download. Its facts, the same with any data: about 100 languages; recommended
length of a text, 512 tokens; vector dimension, 384; file
of 96 MB; MIT licence (Wang et al., 2024). See *Semantic Model* above.

### Link Between the Variables and the Texts

Which text was assigned to each variable, its factor, and whether the link was
made by name or by position. If something does not fit, the module does not
guess: it says which names are not among the items, which items have more than
one text or none, or how many texts are left over. Check that each text is next
to its variable: a wrong link changes every other result.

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
with little overlap to a paraphrase. Shared words are a clue about the wording,
not an explanation of what the model did. A similar pair is not proof that the
answers correlate; check it against the residual correlations.

With items declared reversed, **Direction** says whether the two items go the
same way or in opposite ways. A pair of opposite direction is close in topic
because that is how a reversed item is built, so it is listed but its note says
that it is not a candidate for redundancy (with the public BFI-25 and
multilingual-e5-small, *Do things according to a plan* and *Do things in a
half-way manner* are among the ten most similar pairs).

### Similarity Within and Between Factors

The mean similarity of pairs within the same factor and between factors, their
difference and a permutation p value. If the factors are defined by content,
items of one factor should be somewhat closer in meaning. The factor labels are
shuffled among the items many times (2000 permutations; Good, 2005), because the pairs share items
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

With items declared reversed, a note gives the count of items closest to their
own definition apart for each direction, and the candidates that are reversed
are marked. They stay in the table: the embeddings compare the topic, and a
negation often moves an item away from the definition of its factor (with the
BFI-25 in English, 2 of 7 reversed items were closest to their own definition,
against 14 of 18 positively worded items), so their distance may come from the
wording and not from the content. Read them, or check them with NLI, before
moving them.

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

With items declared reversed, a reversed closest item is marked **(R)**, and a
covered facet is marked **Covered only by reversed items** when no positively
worded item of the factor would cover it (there is none, or it is farther than
the closest item of another factor). A facet represented only by negations is
represented differently from one with items that affirm it: consider adding a
positively worded item.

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

### Semantic Consistency

The logic of `psych::alpha()` applied to the texts (Revelle, psych). For each
factor with three items or more, **Consistency** is the formula of the
standardized alpha, k r / (1 + (k - 1) r), with the mean similarity r of its
items. For each item, **Similarity with the rest** is psych's r.drop (the sum of
its similarities with the other items of its factor over the square root of the
sum of their matrix), **Consistency without it** is the same formula without the
item, and **Change** is that value minus the consistency of the factor.

The cosines are first centered on the mean item, which removes what all the texts
share: with raw cosines every factor of a scale gets 0.96 or more (with
multilingual-e5-small, any two of the 25 items of `psych::bfi` are 0.76 to 0.97).
The values depend on the model and on which items are in the analysis (the note
says how many items the matrix was centered on), so compare the factors and the
items of one analysis with each other, never with 0.70 or another fixed value.
No sign is changed for the items declared reversed: the embeddings compare the
topic, not the direction, and turning a reversed item around gives impossible
values with this model.

With construct definitions, the consistency is read with the coverage. The table
of the factors shows how many facets of each definition are covered (see
*Coverage of the Definitions*), and the table of the items names the facets that
would be left without a close item of the factor if the item were removed. An
item whose removal raises the consistency but leaves a facet without a close item
is marked **Raises the consistency if removed, but leaves facets without a close
item**: the consistency would rise by narrowing the construct, a classic way of
buying internal consistency at the cost of content validity (Clark & Watson,
1995). An item whose removal would leave a facet covered only narrowly is marked
too.

This is not a reliability, and not an estimate of the alpha that the answers will
have. General language models do not turn similarities into correlations between
answers: in the evaluation of the module with the 2800 answers of `psych::bfi`, a
"synthetic alpha" calibrated from the cosines missed the empirical alpha by 0.17
on average and did not tell the factors apart. Second-order constructs are not
computed (only the factor boxes), and the tables are hidden for situational
judgement items, whose options do not form a scale.

### Second-Order Definitions

Shown when a general construct is declared in the second-order definitions (option
**Second-order definitions**, on by default).

- **Second-order definitions**: each general construct with the constructs it
  groups, the mean cosine of its definition with the definitions under it and
  with the other definitions, and its cosine with the centre of its definitions
  (the mean of their embeddings). A note names the general definitions that are
  not closer, on average, to their own definitions than to the others, and
  those to which a definition outside them is closer than one of their own.
- **Cosine of each general definition with the first-order definitions**: one
  row per general and definition; with two or more generals, the closest
  general of each definition, and a note for the definitions closer to another
  general than to the one they are under.
- **Items against their construct and their general construct**: for the items
  of the constructs under a general, the cosine with their own definition and
  with the general definition, and the difference. An item closer to the
  general definition than to its own may be worded too broadly for its
  construct. With two or more generals, an item closer to another general is
  marked too. Items declared reversed are counted apart. Without factors, the
  construct of an item is the definition it lands on clearly.
- **Coverage of the general definitions**: each facet of a general definition
  with its closest item among the items of its constructs and among the items of
  the other constructs; a facet with no item of its constructs closer than the
  closest item outside is marked. When every construct is under the general,
  there is nothing outside to compare with.

Abstract texts are close to many texts, so a general definition tends to be
close to every item: compare the cosines and the differences with each other
rather than with a fixed value. The texts cannot show that the answers have a
hierarchical structure: a second-order factor, a bifactor model and correlated
factors can all fit the same texts, and only the answers can tell them apart.
### Membership Judgement (NLI)

One row per item: the probabilities of **entailment**, **neutral** and
**contradiction** with the hypothesis of its own definition; the **most probable
other** definition (the highest entailment among the other definitions judged)
and its entailment; and the **margin**, own entailment minus that one. A margin
below zero means that the model reads the item as implying another construct
more than its own. **Check** names what to look at: a contradiction with the own
definition (expected for a reversed item; otherwise wording that says the
opposite of the construct, or an item in the wrong factor), another definition
that is more probable, or words shared with the hypothesis. The key findings
give the share of items whose most probable definition is their own and how
often NLI and the embeddings choose the same closest definition. When the two
readings agree, the evidence about an item is stronger; when they disagree,
read the item.

With **Each facet of the definition**, the probabilities of each definition are
those of the facet that the item implies most, and **Facet** gives its number
inside the own definition (the facets are numbered in the order they are
written, as in the coverage). A contradiction is checked against every facet
judged: **Check** then names the facet that the item contradicts, which may be
another than the one it implies.

With items declared reversed, each of them is read with its polarity. A
contradiction with the own definition (and no entailment from **High entailment
from**, 0.50 by default) is what
a reversed item should give: **Check** says *Reversed: contradicts its definition,
as expected* and the item is not counted among the items to review. A reversed
item that implies its own definition (entailment from that value without a high
contradiction) is the real alarm: its wording may not be negative, or it was
declared by mistake. One that implies one facet and contradicts another is
flagged too. Reversed items are left out of *Another definition is more
probable*, of the share of items whose most probable definition is their own
and of the agreement with the embeddings: a negative item implies no
definition, and a negative statement contradicts several definitions at once,
so neither probability chooses a definition for it. Items not declared reversed
that contradict their own definition are named under the table, with the hint
to declare them if they are worded in the negative.

**Negatively worded items in the judgement (NLI)**, under the table, has one row
for each item declared reversed: its entailment, neutral and contradiction with
its own definition, the other definition it contradicts most with that
probability, and a **Reading** in words: it contradicts its definition as
expected, it implies it (check the wording or the declaration), it implies one
part and contradicts another (it may mix two ideas), or neither (the model did
not read the negation). When another definition is contradicted at least as much,
the reading says that the contradiction does not point to the own definition.

### Situational Judgement Items: Scenarios, Options, Order and Balance

Shown only with *Situational judgement items* checked, where the tables of the items are hidden.

- **Scenarios:** for each scenario its principal construct, words and number of
  options, the cosine with its own definition, the closest definition, its
  cosine and the difference with the second. With a domain anchor, **Domain** is
  the cosine with the domain and **Domain minus own** the domain saturation:
  above zero, the scenario is closer to the setting than to the construct it
  should call for.
- **Response options:** for each option its declared level and words, the cosine
  with the own definition, its **closest facet** (the number of the facet in
  that definition) and its cosine, and the **closest other definition** and its
  cosine: an option closer to another construct than to its own is named as a
  possible contamination. With the order check on, **Pole contrast** is the mean
  cosine of the option with the *other* options declared at the highest level
  minus its mean cosine with the *other* options at the lowest level. An option
  is never compared with itself, so an option alone at an extreme level defines
  that pole and has no contrast (otherwise every pole would be closest to itself
  by construction).
- **Order and balance of the options:** the number of options and of options
  with a level, on which every figure rests. With the order check on, the
  **semantic order** is *coherent* when no option of lower level is closer to the
  high pole, or farther from the low pole, than an option of higher level (with
  three options low, mid and high: the middle option lies between the poles);
  **Spearman** is computed only with four or more options with a contrast, and a
  note gives the number of possible orders when there are fewer; options of
  different level that are almost the same text (cosine 0.96 or more) are not
  judged, because the module cannot tell their levels apart; a note gives the
  share of scenarios with a coherent order. **Elaboration** is *unbalanced* when
  the longest option has twice the words of the shortest or more, or the
  closeness of the options to the facets differs by 0.04 or more: a long,
  careful option can draw answers for its elaboration, whatever its level.
- **Similarity between the options:** the cosine of every pair of options of a
  scenario; a pair with the same text is marked.

The key findings, the Method paragraph and the reproducibility record (with the
equivalent R code) describe the situational judgement items when the option is on.

### Groups of Items Connected at the Cutoff

Two items are linked when their similarity reaches the cutoff, and a group is a
set of items connected through such links. A group is not a set of
interchangeable items: A may be linked to B and B to C without A and C being
alike. Only a group in which every pair reaches the cutoff (share 1) is a
candidate for redundancy, which can inflate internal consistency without adding
information (Clark & Watson, 1995). With a low cutoff the links chain into one
large group: raise it.

With items declared reversed, a group that joins items of opposite direction is
marked **No: opposite directions**: it is a group of one topic, not of
duplicates.

### Fit of the Factor Model, and Its Link With the Similarity

The fit of the confirmatory model (as a reference, CFI and TLI near .95 or more
RMSEA near .06 or less and SRMR of .08 or less; Hu & Bentler, 1999), and the Spearman correlation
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
whether they are candidates. A residual correlation at or above the value you
chose suggests local dependence; when the pair is also worded alike, the
wording is a likely cause.

### Differential Item Functioning by Group

For each item, whether people of different groups with the same level on the
rest of the scale answer it differently. An ordinal logistic regression tests
the group and its interaction with the rest score together (Zumbo, 1999;
Swaminathan & Rogers, 1990). The change in Nagelkerke R² is classified as
negligible (A, below .035), moderate (B, .035 to .07) or large (C, above .07)
(Jodoin & Gierl, 2001), and p values are adjusted with Holm's method (Holm,
1979). DIF does not mean that the item is biased in itself: look for the cause
in the content, the translation or the sample.

### Semantic Factor Analysis

An exploratory factor analysis of the cosine matrix (minimum residual, oblimin;
Revelle, psych); RMSR is the root mean square of its residuals. The semantic
factors are numbered in the order of the analysis, not by size, and the highest
loading of each item decides its semantic factor. No retention rule is applied: rules designed for responses are
not reliable with embedding matrices, and the eigenvalues are only an
orientation. Most of the variance is usually in one general factor; centring
the matrix takes it out. Tucker's congruence compares each of your factors with
the semantic factor it resembles most: near 1 means the same pattern, about .85
to .94 a fair similarity (Lorenzo-Seva & ten Berge, 2006). A semantic factor is
not a psychological factor, and a low match does not show that your model is
wrong.

**Descriptive omega of the semantic factors** gives, for each semantic factor,
the items whose highest loading is on it and the one-factor omega of their
loadings, (sum of the loadings)² / ((sum of the loadings)² + sum of
(1 − loading²)) (McDonald, 1999), as semanticfa reports it among its
diagnostics (Yanitski & Westbury). Absolute loadings are used, since the sign of
a factor is arbitrary; a semantic factor with fewer than three items, or with a
loading of 1 or more, has no omega. It is descriptive: it rises with the number
of items, it is computed from the similarities of the texts and not from
answers, and it is not the hierarchical omega. Without centering, the loadings,
and the omega, also hold what all the texts share, so read it with *Remove what
all the texts share* ticked.

With items declared reversed, the loadings table marks them, and a semantic
factor is noted when at least three items fall on it, at least three quarters of
them are reversed and they come from two or more of your factors: it may gather
the negative wording, as a method factor does with the answers, rather than a
shared content. Cosines are positive for both directions, so a reversed item
never loads negatively here as it would with the answers.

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
- **Heat map**: the matrix as colours, ordered like the dendrogram, so blocks
  of similar items appear along the diagonal. The colour scale is relative to
  this matrix.
- **Dendrogram**: average linkage on 1 − cosine (Kaufman & Rousseeuw, 1990;
  Murtagh & Contreras, 2012). Items that join low are close in meaning, and
  a branch that mixes factors points to overlap between them; only the heights
  and branches carry information, not the order of the leaves.
- **Network of the items**: items close in meaning are placed close together
  (classical multidimensional scaling of 1 − cosine). Lines join pairs at or
  above the cutoff; node size is the mean cosine and colour the factor. A node
  inside the clump of another factor is worded like that factor. The axes have
  no meaning, and a cluster is a cluster of wording, not of answers.

### Key Findings and Applied Interpretation

Written from the results of each run, so they change with your data: the
findings (overview, most similar pair, within and between factors, atypical
items, what the cutoff keeps, groups, residual
correlations, differential item functioning) and the points of uncertainty
that this run raises, such as a cutoff that keeps almost every pair or a factor
model that fits poorly. The applied interpretation reads the same results in a
few sentences that name your items. They describe; they never decide to remove
an item.

### Method Paragraph

A paragraph for the Method section of a report, written from what the run did
(model, prefix, cutoff, tests, seed).

### Reproducibility

The items declared negatively worded (or *none*), the versions, the seed, the
times of the run (how many texts the model embedded, with how many dimensions
and in how long, or that the saved similarities were reused) and the equivalent
R code, which lists the reversed items.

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
- Bowman, S. R., Angeli, G., Potts, C., & Manning, C. D. (2015). A large
  annotated corpus for learning natural language inference. *EMNLP*, 632–642.
- Chen, W.-H., & Thissen, D. (1997). Local dependence indexes for item pairs.
  *Journal of Educational and Behavioral Statistics, 22*(3), 265–289.
- Clark, L. A., & Watson, D. (1995). Constructing validity. *Psychological
  Assessment, 7*(3), 309–319.
- Conneau, A., Rinott, R., Lample, G., Williams, A., Bowman, S., Schwenk, H.,
  & Stoyanov, V. (2018). XNLI: Evaluating cross-lingual sentence
  representations. *EMNLP*, 2475–2485.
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
- Laurer, M., van Atteveldt, W., Casas, A., & Welbers, K. (2024). Less
  annotating, more classifying. *Political Analysis, 32*(1), 84–100.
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
- Wang, W., Bao, H., Huang, S., Dong, L., & Wei, F. (2021). MiniLMv2:
  Multi-head self-attention relation distillation for compressing pretrained
  transformers. *Findings of ACL-IJCNLP 2021*, 2140–2151.
- Weijters, B., & Baumgartner, H. (2012). Misresponse to reversed and negated
  items in surveys. *Journal of Marketing Research, 49*(5), 737–747.
- Williams, A., Nangia, N., & Bowman, S. R. (2018). A broad-coverage challenge
  corpus for sentence understanding through inference. *NAACL-HLT*, 1112–1122.
- Wulff, D. U., & Mata, R. (2025). Semantic embeddings reveal and address
  taxonomic incommensurability in psychological measurement. *Nature Human
  Behaviour, 9*(5), 944–954.
- Yen, W. M. (1993). Scaling performance assessments. *Journal of Educational
  Measurement, 30*(3), 187–213.
- Yin, W., Hay, J., & Roth, D. (2019). Benchmarking zero-shot text
  classification: Datasets, evaluation and entailment approach.
  *EMNLP-IJCNLP*, 3914–3923.
- Zumbo, B. D. (1999). *A handbook on the theory and methods of differential
  item functioning (DIF)*. Department of National Defense.
