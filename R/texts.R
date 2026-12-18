# -----------------------------------------------------------------------------
# ItemSemanticLab
# A jamovi module for the semantic similarity of scale items and its
# psychometric link.
#
# Copyright (C) 2026 Arquímedes De León Chacón Chacón
#
# This file is part of ItemSemanticLab.
#
# ItemSemanticLab is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License,
# or (at your option) any later version.
#
# ItemSemanticLab is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
# See the GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with ItemSemanticLab.
# If not, see https://www.gnu.org/licenses/.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Report text of the Semantic Similarity analysis.
# ES: Texto del informe del análisis de Similitud semántica.
#
# Every string is an English `.()` literal so that jamovi's compiler extracts
# it into jamovi/i18n/es.po (CODE_STYLE.md section 20). The argument of `.()`
# is never built with paste() or sprintf(): the template is translated and
# then filled.
#
# ES: Cada texto es un literal `.()` en inglés para que el compilador de
# jamovi lo extraiga a jamovi/i18n/es.po. El argumento de `.()` nunca se arma
# con paste() ni sprintf(): se traduce la plantilla y luego se llena.
# -----------------------------------------------------------------------------

# Status of the model, as the text of the "Status" column.
# ES: Estado del modelo, como texto de la columna «Status».
.is_status_text <- function(code, .) {
    switch(code,
        ready          = .("Ready"),
        verified       = .("Ready (verified now)"),
        not_included   = .("The model file is not part of this installation of the module."),
        bad_hash       = .("The model file does not match its SHA-256 and was not used; install the module again."),
        code)
}


# -----------------------------------------------------------------------------
# .is_guide_text()
#
# Input: key - the guide (intro, link, matrix, summary, pairs, within, anchors, nli,
#   groups, residuals, fitted, scatter, dif, sfa, heat, dendro, network); . - the
#   translator.
# Output: list(title, items): the heading and the points of the teaching block shown
#   before its table when "How to read each table" is ticked. Each guide answers, in
#   3 to 5 points, what the table shows, how it works, what values to expect and the
#   most common misreading, as in the other modules of the suite. The same content is
#   in jamovi/docs/semsim.md, for jamovi's help panel when it is available.
#
# ES: Salida: list(title, items): el encabezado y los puntos del bloque didáctico que
# se muestra antes de su tabla cuando se marca «Cómo leer cada tabla». Cada guía
# responde, en 3 a 5 puntos, qué muestra la tabla, cómo funciona, qué valores esperar
# y la lectura errónea más común, como en los otros módulos de la suite. El mismo
# contenido está en jamovi/docs/semsim.md, para el panel de ayuda de jamovi cuando
# exista.
# -----------------------------------------------------------------------------
.is_guide_text <- function(key, .) {
    switch(key,
        intro = list(title = .("What this analysis does"), items = c(
            .("What it does: a language model reads the wording of each item and turns it into a list of numbers (an embedding) that places the item in a space where texts with a similar meaning lie close together (Reimers & Gurevych, 2019). Two items are compared with the cosine of their embeddings: the closer to 1, the closer in meaning."),
            .("Why it matters for psychometrics: when two items say almost the same thing, people tend to answer them alike because of the wording, and not only because of the trait. That can inflate the correlations between items and leave correlated residuals after a factor model is fitted, a form of local dependence (Yen, 1993; Chen & Thissen, 1997)."),
            .("What it does not tell you: the cosine measures closeness of meaning, not agreement or direction. An item and its negation are very close in meaning even though people answer them in opposite ways (Weijters & Baumgartner, 2012). The similarity describes the wording, not anyone's answers, and it never says that an item should be deleted."),
            .("The model runs on this computer: the texts of your items are not sent anywhere. Every model has its own scale, so compare the items with each other and check the conclusions against the answers of your data and the judgement of experts."),
            .("Suggested order: check the link table, then the pairs and the item summary, the comparison within and between factors and, if you gave them, the construct definitions; finally the psychometric link with your data."))),
        scenario = list(title = .("How to read the scenario tables"), items = c(
            .("How situational judgement items are read: each block of the editor is one scenario, with an identifier, SCENARIO: and the scenario proper, and its response options as \"A [low]: text\". The level of each option is your declaration in the principal construct, the construct of the factor box of the scenario; the module never invents it."),
            .("Scenarios: the cosine of the scenario with the definition of its construct, the closest definition and the difference with the second. With a Domain line in the definitions, Domain minus own above zero means that the scenario speaks more of the setting than of the construct (domain saturation)."),
            .("General constructs: with a line \"general > construct, construct: definition\" in the box of the second-order definitions, each scenario and option is also compared with the general of its principal construct. The general never competes with the definitions for the closest one; it is a declared comparison, like the Domain line. Closer to the general than to the principal construct is a reading of content and does not show a hierarchical structure in the answers."),
            .("Response options: each option with its closest facet and the closest definition of another construct; an option closer to another construct than to its own may be contaminated. Similarity between the options shows options that say nearly the same thing."),
            paste(.("Order and balance: an option much longer, or much closer to the facets, than the others can draw answers for its elaboration rather than its level."),
                  .("The check of the order against the declared levels is optional and off by default, because in the validation of the module it did not recover the declared level better than chance with personality statements; when it is on, read it as coherence of content.")),
            .("Common misreading: without response data every figure here describes the texts. A coherent scenario is not a valid one, and the level of an option is decided by experts and by how people answer."))),
        link = list(title = .("How to read the link between variables and texts"), items = c(
            .("What it shows: which text was assigned to each variable, its factor and how the link was made. By name means that the line started with the name of the variable followed by a colon (A06: text), a period, a closing parenthesis, a tab or a hyphen between spaces; by position means that the line had no name and took the next variable in the order of the factor boxes."),
            .("Why it matters: if one line is shifted, every item gets the wording of another item and the whole analysis describes the wrong items, with nothing else in the output to warn you. Read this table once for every new analysis."),
            .("If something does not fit, the module does not guess: it says which names are not among the items, which items have more than one text or none, and how many texts are left over."))),
        matrix = list(title = .("How to read the similarity matrix"), items = c(
            .("What each cell is: the cosine similarity between the wording of the item in the row and that of the item in the column. It is 1 on the diagonal and the matrix is symmetric."),
            .("How to read it: higher means closer in meaning, but the scale depends on the model, so read each value against the rest of the matrix and not against a fixed benchmark. A value of .85 does not mean 85 % shared meaning."),
            .("Items of one scale are usually about the same topic, so most cosines are high; what is informative is which pairs stand out. The heat map and the dendrogram show the whole matrix at once."),
            .("Common misreading: reading it as a correlation matrix of responses. It describes the wording only; nobody's answers are involved."))),
        summary = list(title = .("How to read the item summary"), items = c(
            .("What each column is: the mean similarity of the item with all the others, its highest similarity and with which item, the z of its mean (how many standard deviations it lies from the average of the items), the number of words and a flag for atypical items."),
            .("Why it helps: an item with a very high mean may duplicate the others, and one with a very low mean may be off topic or worded very differently. An item pool should cover the construct without redundant items (Clark & Watson, 1995)."),
            .("Atypical means a z below -2, applied from 10 items on: with fewer items the z is unstable. It is a description, not a test, and a low similarity is not a defect by itself, because a broad construct needs items about different aspects."),
            .("Common misreading: forgetting the length. Very short or very long items can differ from the rest partly because of their length, which is why the number of words is shown."))),
        pairs = list(title = .("How to read the pairs"), items = c(
            .("What it shows: the most similar pairs or, with a cutoff, the pairs at or above it. Factors says whether the two items share a factor (within) or not (between); word overlap is the share of words they have in common, and shared words lists them."),
            .("Why it helps: very similar pairs are candidates for local dependence and redundancy (Yen, 1993; Chen & Thissen, 1997). A very similar pair from different factors is a candidate for a cross-loading or a correlated error between factors."),
            .("Lexical closeness is a known source of inflated correlations (Gefen & Larsen, 2017): a high similarity with high word overlap points to repeated words, and with little overlap to a paraphrase."),
            paste(.("The cutoff is yours to set: there is no universal value, because the scale of the cosine depends on the model. Without a cutoff the list is only a ranking, and a ranking always has a first pair, even in a good scale."),
                  .("If you declared the negatively worded items, Direction says whether the two items go the same way or in opposite ways. A pair of opposite direction is similar in topic, as a reversed item is built to be, so it is never a candidate for redundancy.")),
            .("Common misreading: a similar pair is not proof that the answers correlate. Check it against your data, for example with the residual correlations of the factor model."))),
        within = list(title = .("How to read the comparison within and between factors"), items = c(
            .("What it shows: the mean similarity of the pairs of items in the same factor and of the pairs from different factors, their difference, a permutation p value and the number of pairs."),
            .("Why it helps: if the factors are defined by content, the items of one factor should be somewhat closer in meaning than items of different factors. If they are not, the wording does not reflect the proposed structure, or the factors are close in content."),
            .("How the p value is obtained: the factor labels are shuffled among the items 2000 times and the difference is recomputed each time (Good, 2005). A permutation test is used because the pairs share items and are not independent. The seed makes the result reproducible."),
            .("Common misreading: with many items a tiny difference can be significant, so look at the size of the difference. The comparison needs at least two factors with items."))),
        anchors = list(title = .("How to read the comparison with the construct definitions"), items = c(
            .("What the tables show: the definitions linked to each factor; the cosine of every item with the definition of its own factor and with the closest other definition (the margin is own minus other); a confusion matrix that counts the items closest to their own definition; the facets of each definition with their closest items; and the cosine between every pair of definitions."),
            .("How to read the margin: below zero, the wording of the item is closer to another construct than to the one it was written for. Compare the margins with each other rather than with a fixed value (definitional correspondence and distinctiveness; Colquitt et al., 2019)."),
            .("The confusion matrix is the semantic analogue of an item-sort task (Anderson & Gerbing, 1991). A facet marked as having no close item of its factor may have no item, or its items may say it in other words; underrepresenting a construct is a classic threat to validity (Clark & Watson, 1995)."),
            paste(.("Definitions work best when they are full sentences in the language of the items and of similar length: labels of one or two words look alike to a model, and a very long definition seems close to every item."),
                  .("Items declared negatively worded can lie farther from their own definition, because the negation moves the embedding even when the topic is the same. They stay in the tables, marked, with the counts apart for each direction; a facet that only reversed items cover is marked as covered only by reversed items.")),
            .("Common misreading: a flag here is a reason to read the texts again, not to move, remove or merge anything. Whether an item belongs to a construct is decided by people who know the construct and by how people answer."))),
        consistency = list(title = .("How to read the semantic consistency"), items = c(
            .("What it shows: for each factor with three items or more, the formula of the standardized alpha applied to the similarities of its items; for each item, its similarity with the rest of its factor, the consistency of the factor without it and, with definitions, the facets that would be left without a close item. It is the logic of psych::alpha() applied to the texts (Revelle, psych)."),
            .("How it is computed: the cosines are first centered on the mean item, which removes what all the texts share; without that, every factor of a scale gets 0.96 or more. The values depend on the model and on which items are in the analysis, so compare the factors and the items of one analysis with each other."),
            .("No sign is changed for the items declared reversed: the embeddings compare the topic of the texts, not their direction, so turning a reversed item around would give impossible values."),
            .("The balance with the coverage: a factor can become more consistent by dropping the only item close to a facet of its definition. The status marks those items, and the table of the factors shows how many facets are covered, so that the consistency is never raised by narrowing the construct (Clark & Watson, 1995)."),
            .("Common misreading: this is not a reliability and not an estimate of the alpha that the answers will have. General language models do not turn similarities into correlations between answers; the reliability is computed with the answers of people."))),
        generals = list(title = .("How to read the second-order definitions"), items = c(
            .("What the tables show: each general construct declared as \"general > factor, factor: definition\" against the definitions of its constructs and of the others (with the cosine with the centre of its definitions), the items of its constructs against their own definition and the general one, and the facets of the general definition with their closest items inside and outside its constructs."),
            .("How to read them: a general definition should be closer to the definitions it groups than to the others, and an item should be closer to its own definition than to the general one. An item closer to the general one may be worded too broadly for its construct; a definition closer to another general may belong under it."),
            .("Abstract texts are close to many texts: a general definition tends to be close to every item, so compare the differences with each other rather than with a fixed value. With the factor model of your data, the second-order option of the diagram uses these general constructs as second-order factors."),
            .("Common misreading: the texts cannot show that the answers have a hierarchical structure. A second-order factor, a bifactor model and correlated factors can all fit the same texts; only the answers can tell them apart."))),
        nli = list(title = .("How to read the membership judgement (NLI)"), items = c(
            .("What it shows: for each item, the probabilities that its text implies (entailment), leaves open (neutral) or contradicts the hypothesis of its own definition; the most probable other definition and the margin, own entailment minus that one."),
            .("How to read it: a margin below zero means that the model reads the item as implying another construct more than its own. A contradiction is expected for a reversed item; otherwise it points to wording that says the opposite of the construct, or to an item in the wrong factor."),
            paste(.("Neutral is common and not a failure: an item is often an example of a behaviour, and the model only says entailment when the item makes the hypothesis true. Compare the probabilities between definitions rather than reading them as absolute values."),
                  .("If you declared the negatively worded items, a contradiction with the own definition is what a reversed item should give, so it is not flagged; a reversed item that implies its own definition is flagged, because its wording or its declaration may be wrong. Reversed items are left out of the agreement and of the comparison with the other definitions: a negative item implies no definition, and a negative statement contradicts several at once. Their own table says in words how each one was read.")),
            .("The result depends on the wording of the hypothesis: short, concrete hypotheses in the language of the items work best, and a result that changes with the wording is not firm. Small models can confuse shared words with entailment, which is why shared words are marked."),
            .("Common misreading: it judges textual membership, not validity. When it agrees with the embeddings the evidence about an item is stronger; when they disagree, read the item."))),
        groups = list(title = .("How to read the groups of items connected at the cutoff"), items = c(
            .("What it shows: two items are linked when their similarity reaches the cutoff, and a group is a set of items connected through such links. The table gives the lowest similarity inside the group and the share of its pairs that reach the cutoff."),
            .("A group is a connected set, not a set of interchangeable items: A may be linked to B and B to C without A and C being alike. Only a group in which every pair reaches the cutoff (share 1) is a candidate for redundancy, which can inflate the internal consistency without adding information (Clark & Watson, 1995)."),
            .("The result depends on the cutoff: with a low cutoff the links chain into one large group, so raise it or look at the dendrogram. The table stays empty until you set a cutoff."),
            .("If you declared the negatively worded items, a group that joins items of opposite direction is a group of one topic, not of duplicates, so it is not a candidate for redundancy."),
            .("Common misreading: a group describes the wording; it is not a recommendation to delete items."))),
        residuals = list(title = .("How to read the residual correlations"), items = c(
            .("What the tables show: a confirmatory factor model is fitted to the answers, one factor per box; the residual correlation of a pair is what the model leaves unexplained of their association (Rosseel, 2012). The tables give the fit of the model, the Spearman correlation between similarity and residual correlation over all the pairs, and the pairs with the largest residuals."),
            .("Why it matters: a residual correlation clearly above zero is a sign of local dependence (Yen, 1993; Chen & Thissen, 1997), and similar wording is one reason why it can occur. Absolute values above .10 are usually worth a closer look (Kline, 2016)."),
            .("The p value comes from shuffling the items among the rows and columns of one matrix (a Mantel test; Mantel, 1967), one-sided, because the hypothesis is that similar wording goes with higher residuals."),
            .("Candidates are pairs both similar in wording (at or above the cutoff or, with none, in the most similar quarter) and with a residual at or above the value you chose. The residuals only mean something if the model fits reasonably (for example CFI and TLI near .95 or more and RMSEA near .06 or less; Hu & Bentler, 1999)."),
            .("Common misreading: a candidate is not proof that the wording causes the dependence, which can also come from a shared context or a missing factor, and deleting an item does not necessarily fix the model."))),
        fitted = list(title = .("How to read the diagram of the factor model"), items = c(
            .("What it shows: the factor model fitted to your data as a path diagram: ellipses are factors, rectangles items, arrows the standardized loadings and double arrows the correlations between factors (Rosseel, 2012; Kline, 2016)."),
            .("The dashed arcs under the items are the residual correlations at or above the value you chose; their colour is the similarity of the wording of the pair, so a thick, dark arc is a pair that the factors leave unexplained and that is worded alike, a candidate for local dependence."),
            .("Common misreading: the colours show the wording, not the cause of the residual, and the residuals only mean something if the model fits reasonably."))),
        scatter = list(title = .("How to read the plot of similarity and residuals"), items = c(
            .("What it shows: every pair of items is a point; the horizontal axis is the similarity of the wording and the vertical axis the residual correlation of the pair. Pairs within and between factors have different colours, and the dashed line is the linear trend."),
            .("How to read it: if the wording drives the residuals, the points rise to the right, and the pairs in the upper right corner (similar and with a high residual) are the candidates, named on the plot. A flat cloud means that, in these data, the wording says little about what the factors leave unexplained."),
            .("Common misreading: looking only at the line. A few pairs far from the trend can matter more than the correlation of all of them, and with few items the trend is unstable."))),
        dif = list(title = .("How to read the differential item functioning"), items = c(
            .("What it shows: for each item, whether people of different groups with the same level on the rest of the scale answer it differently. An ordinal logistic regression tests the group and its interaction with the rest score together (Zumbo, 1999; Swaminathan & Rogers, 1990)."),
            .("Size of the effect: the change in Nagelkerke R-squared is negligible (A, below .035), moderate (B, .035 to .07) or large (C, above .07) (Jodoin & Gierl, 2001), because with many people a tiny difference can be significant. The p values are adjusted with Holm's method (Holm, 1979)."),
            .("Why it matters here: when the wording of an item differs between groups, for example in two language versions, the difference can come from the wording; the mean similarity shows how close the item is in meaning to the others."),
            .("Common misreading: DIF does not mean that the item is biased in itself; look for the cause in the content, the translation or the sample."))),
        sfa = list(title = .("How to read the semantic factor analysis"), items = c(
            paste(.("What it shows: an exploratory factor analysis of the cosine matrix, with nobody's answers (minimum residual, oblimin; Revelle, psych). It asks which groups of items the wording itself separates."),
                  .("The omega of each semantic factor is descriptive, as in semanticfa: it is computed from the loadings of its items, rises with the number of items and is not a reliability.")),
            .("The number of factors is yours to choose; by default it is the number of factors you defined. No retention rule is applied, because the rules designed for responses are not reliable with embedding matrices; the eigenvalues are only an orientation."),
            .("Most of the variance is usually in one general factor, because all the items speak about the same topic. Removing what all the texts share (centring on the mean item) takes that part out so that the differences between groups of items show."),
            paste(.("Tucker's congruence compares each of your factors with the semantic factor it resembles most: near 1 means the same pattern, about .85 to .94 a fair similarity (Lorenzo-Seva & ten Berge, 2006)."),
                  .("If you declared the negatively worded items, a semantic factor made mostly of reversed items of several factors is marked: it may gather the negative wording, as a method factor does with the answers, rather than a shared content.")),
            .("Common misreading: a semantic factor is not a psychological factor, and a low match does not show that your model is wrong. Items of opposite poles are close in meaning and can fall together."))),
        heat = list(title = .("How to read the heat map"), items = c(
            .("What it shows: the similarity matrix as colours; the darker the cell, the closer in meaning the two items."),
            .("Ordered by clusters, the items follow the dendrogram, so blocks of similar items appear along the diagonal. A dark block is a set of items that resemble each other; a pale row is an item that resembles the others little."),
            .("Common misreading: the colour scale goes from the lowest to the highest similarity of this matrix, so the same colour means a different cosine with other items."))),
        dendro = list(title = .("How to read the dendrogram"), items = c(
            .("What it shows: a hierarchical clustering of the items (average linkage on 1 minus the cosine; Kaufman & Rousseeuw, 1990). Items that join low are close in meaning, and the height at which two branches join is the distance between them."),
            .("How to use it: there is no single right height to cut the tree; a gap between joins suggests a natural number of groups, and a branch that mixes factors points to overlap between them (Murtagh & Contreras, 2012)."),
            .("Common misreading: the order of the leaves inside a branch is arbitrary; only the heights and the branches carry information."))),
        network = list(title = .("How to read the network of the items"), items = c(
            .("What it shows: every item is a node, and items close in meaning are placed close together (classical multidimensional scaling of 1 minus the cosine). The lines join the pairs at or above the cutoff or, with none, the 10 % most similar pairs; the thicker and darker the line, the closer in meaning."),
            .("The size of a node is the mean cosine of the item with the others and its colour is its factor. A node of one colour inside the clump of another is worded like that factor; a small node apart is worded differently from the rest of the scale."),
            .("Common misreading: the distances are approximate, because two dimensions cannot hold every distance, and the axes have no meaning. A cluster here is a cluster of wording, not of answers."))),
        list(title = "", items = character()))
}

# The keys of the guides and the result that shows each one, in the order of the
# results.
# ES: Las claves de las guías y el resultado que muestra cada una, en el orden de los
# resultados.
.IS_GUIDES <- c(guideLink = "link", guideSim = "matrix", guideSummary = "summary",
                guidePairs = "pairs", guideWithin = "within", guideAnchors = "anchors",
                guideConsistency = "consistency", guideGenerals = "generals",
                guideNli = "nli", guideResiduals = "residuals", guideFitted = "fitted",
                guideScatter = "scatter", guideDif = "dif", guideGroups = "groups",
                guideSfa = "sfa", guideHeat = "heat", guideDendro = "dendro",
                guideNetwork = "network")

# The results that each guide explains: a guide is hidden when all of them are hidden
# (semsim.b.R, .hideEmpty()), so that no guide is left above a table that is not there.
# ES: Los resultados que explica cada guía: una guía se oculta cuando todos ellos están
# ocultos, para que no quede una guía sobre una tabla que no está.
.IS_GUIDE_OF <- list(
    guideLink = "link", guideSim = "sim", guideSummary = "summary", guidePairs = "pairs",
    guideWithin = "withinBetween", guideAnchors = c("anchors", "defSim", "confusion", "misassigned", "coverage", "defPairs"),
    guideConsistency = c("consistency", "consistencyItems"),
    guideGenerals = c("genSummary", "genDefs", "genItems", "genCoverage"),
    guideNli = c("nliTable", "nliReversed"),
    guideResiduals = c("residualFit", "residualLink", "residualPairs"),
    guideFitted = "cfaDiagram", guideScatter = "simResidualPlot", guideDif = "dif",
    guideGroups = "groups", guideSfa = c("sfaFit", "sfaEigen", "sfaLoadings", "sfaCongruence", "sfaOmega"),
    guideHeat = "heatmap", guideDendro = "dendrogram",
    guideNetwork = c("semNetwork", "semNetworkFactors"),
    guideScenario = c("scenStems", "scenOptions", "scenOrder", "scenPairs"))

# -----------------------------------------------------------------------------
# .is_choices_text()
#
# Input: o - self$options; vars - the variables of the factor boxes; n_lines - the
#   lines of the item texts; n_named - how many of them start with a variable name;
#   model - the model of the catalog (.is_model()); has_cutoff - whether the cutoff
#   keeps pairs; . - the translator.
# Output: list(title, intro, pairs): "About your choices", one c(heading, body) for
#   each decision as it is set now, with when another choice would fit better.
#
# ES: Salida: list(title, intro, pairs): «Acerca de sus elecciones», un
# c(encabezado, cuerpo) por decisión tal como está ahora, con cuándo convendría otra.
# -----------------------------------------------------------------------------
.is_choices_text <- function(o, vars, n_lines, n_named, n_factors, model, has_cutoff, .) {
    out <- list()
    out[[length(out) + 1]] <- c(sprintf(.("Model: %s."), model$name),
        .("The model decides what 'similar' means. It is a multilingual model chosen for its small size, so that it runs on this computer; its cosines have their own scale, so compare the items with each other rather than with values reported for other models."))
    prefix <- if (nzchar(o$prefix)) paste0("'", o$prefix, "'")
              else if (nzchar(model$prefix)) paste0("'", model$prefix, "'") else .("none")
    out[[length(out) + 1]] <- c(sprintf(.("Text prefix: %s."), prefix),
        if (nzchar(o$prefix))
            .("You set your own prefix, which is added before each item instead of the model's own. A model trained with a prefix, such as multilingual-e5-small, gives worse results without it.")
        else
            .("The module adds before each item the prefix the model was trained with ('query: ' for multilingual-e5-small; Wang et al., 2024). Leave the box empty unless you know that another prefix suits your texts."))
    kind <- if (!has_cutoff) "none" else if (identical(o$cutoffType, "top")) "top" else "cosine"
    out[[length(out) + 1]] <- switch(kind,
        none = c(sprintf(.("Cutoff: %s."), .("none set")),
                 .("The pairs are only ranked and no groups are formed. There is no universal cutoff, because the cosine depends on the model: choose one after looking at the matrix.")),
        cosine = c(sprintf(.("Cutoff: %s."), .("cosine value")),
                   .("The pairs at or above the value are listed and linked into groups. A fixed cosine depends on the scale of the model; a top percent of the pairs depends only on their order.")),
        top = c(sprintf(.("Cutoff: %s."), .("top percent of the pairs")),
                .("The cutoff is the cosine that leaves above it the share of pairs you set. It depends on the order of the pairs and not on the scale of the cosine, so it always keeps some pairs: read them as the most similar of this scale, not as redundant.")))
    mode <- if (length(vars) == 0) "texts" else if (n_named == n_lines) "name"
            else if (n_named == 0) "position" else "mixed"
    out[[length(out) + 1]] <- switch(mode,
        name = c(sprintf(.("Link of the texts to the variables: %s."), .("by name")),
                 .("Each line that starts with the name of a variable is linked to it, whatever its position, so the order of the lines does not matter. This is the safest way.")),
        position = c(sprintf(.("Link of the texts to the variables: %s."), .("by position")),
                     .("The lines take the variables in the order of the factor boxes, so they must follow that same order. Start each line with the name of its variable (A06: text) to make the link independent of the order.")),
        mixed = c(sprintf(.("Link of the texts to the variables: %s."), .("by name and by position")),
                  .("The lines with a name are linked by name; the others take, in order, the variables still without a text. Check the link table.")),
        texts = c(sprintf(.("Link of the texts to the variables: %s."), .("no variables (texts only)")),
                  .("No variable was placed in the factors, so each line is an item and there are no factors, no comparison within and between factors and no psychometric link.")))
    if (n_factors >= 2) {
        out[[length(out) + 1]] <- c(sprintf(.("Factors: %s."), sprintf("%d", n_factors)),
            .("The factors classify the pairs as within or between and allow the comparison within and between factors; they do not change the similarity."))
        out[[length(out) + 1]] <- c(sprintf(.("Seed: %s."), sprintf("%d", as.integer(o$seed))),
            .("The seed starts the random generator of the permutation tests, so that the same data and the same seed always give the same p values."))
    } else if (length(vars) > 0) {
        out[[length(out) + 1]] <- c(sprintf(.("Factors: %s."), .("one")),
            .("With a single factor there is no comparison within and between factors. Put the items of each factor in its own box if the scale has several."))
    }
    n_rev <- length(.is_split_names(o$negItems))
    out[[length(out) + 1]] <- if (n_rev > 0)
            c(sprintf(.("Negatively worded items: %s."), sprintf("%d", as.integer(n_rev))),
              .("The items you declared are read with their direction: a pair or a group of opposite direction is not a candidate for redundancy, a reversed item is expected to contradict its definition in NLI, and a facet covered only by reversed items is marked. No score is recoded and the similarities do not change; the module never decides by itself which items are reversed."))
        else
            c(sprintf(.("Negatively worded items: %s."), .("none declared")),
              .("Every item is read as positively worded. If the scale has items worded in the negative, move them to Negatively Worded Items, under the item texts: then pairs of opposite direction are not counted as redundant and NLI reads their contradiction as expected."))
    list(title = .("About your choices"),
         intro = .("Each decision is explained for the option set now, with when another choice would fit better."),
         pairs = out)
}
