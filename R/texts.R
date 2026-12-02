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
        cached         = .("In cache"),
        downloaded     = .("In cache (downloaded now)"),
        missing        = .("Not downloaded. Tick \"Allow downloading the model\"."),
        not_hosted     = .("This model is not hosted yet."),
        bad_hash       = .("The SHA-256 does not match; the downloaded file was deleted."),
        download_error = .("Download failed (see Technical information)."),
        delete_error   = .("The cached model could not be deleted (is it in use?)."),
        rename_error   = .("The downloaded file could not be renamed."),
        needs_allow    = .("To download again, also tick \"Allow downloading the model\"."),
        custom         = .("Your file"),
        custom_empty   = .("Choose the .gguf file of your model, or write its full path."),
        custom_missing = .("The file does not exist at that path."),
        custom_ext     = .("The file is not a .gguf file."),
        code)
}

# Description of the chosen model, from the facts of the catalog only.
# ES: Descripción del modelo elegido, solo con los datos del catálogo.
.is_instructions_html <- function(.) {
    li <- function(x) paste0("<li>", x, "</li>")
    paste0(
        "<p><b>", .("What this module does."), "</b> ",
        .("ItemSemanticLab shows how much the items of a scale resemble each other in meaning, from their wording alone, and puts that next to the psychometrics of the scale. Items that say almost the same thing can share variance that the factor model does not explain (local dependence) or ask the same question twice."),
        "</p>\n<ul>\n",
        li(.("Which pairs and groups of items are closest in meaning, and whether the items of a factor are closer to each other than to those of the other factors.")), "\n",
        li(.("How two models, or a model file of your own, agree about the same items.")), "\n",
        li(.("With the answers of your respondents: whether the pairs with similar wording have higher residual correlations in a factor model, and which items work differently between groups (differential item functioning).")), "\n",
        li(.("An optional exploratory factor analysis of the wording.")), "\n",
        "</ul>\n<p><b>", .("How it works."), "</b> ",
        .("A language model turns the text of each item into a list of numbers, and the module compares two items with the cosine of their lists: the closer to 1, the closer in meaning. The similarity describes the wording, not the answers of anyone, and it never says that an item should be deleted."),
        "</p>\n<p><b>", .("The models run on your own computer."), "</b> ",
        .("The model you choose is downloaded once to a folder of your computer (shown below) and is used offline afterwards. The texts of your items never leave your computer, and no account or API key is needed."),
        "</p>\n<ul>\n",
        li(.("The download time depends on the size of the model (from about 126 MB to 605 MB) and on your connection.")), "\n",
        li(.("The calculation time depends on the size of the model and on the characteristics of your computer (processor and memory). The module calculates with the processor, without a graphics card.")), "\n",
        li(.("You need free disk space for the model. To free it, delete the model file in the folder shown in the status table.")), "\n",
        li(paste0("<b>", .("This module cannot be used in the cloud (jamovi cloud or hosted versions): it needs the desktop version of jamovi, because the model is downloaded and run on the same computer."), "</b>")), "\n",
        "</ul>\n<p>",
        .("To continue: put the item texts in the editor at the top of the panel, choose the model in \"Semantic Model\", tick \"Allow downloading the model\", wait until the status says \"In cache\" and press \"Activate calculations\"."),
        "</p>\n<p><b>", .("How to write the item texts."), "</b> ",
        .("One line for each item. Start the line with the name of the variable and a colon (A06: text), or a period, a closing parenthesis, a tab or a hyphen between spaces (A06. text, A06) text): the text is then linked to that variable, whatever the order of the lines. A line without a name is linked by position, the first to the first variable of the factor boxes and so on. With no variables, each line is an item and its name is only a label."),
        "</p>\n<p><b>", .("What the button does."), "</b> ",
        .("\"Activate calculations\" is only needed to run the model, which takes time: press it the first time and every time you change the item texts or the model. Every other option (cutoff, guides, psychometric link, grouping variable...) updates the results by itself, without the model running again, and a saved file shows its results when you reopen it."),
        "</p>\n")
}

# What the model is for, from its model card (checked against the card of each one).
# ES: Para qué sirve el modelo, según su ficha (comprobado con la ficha de cada uno).
.is_model_description <- function(id, .) {
    switch(id,
        e5small = .("A small multilingual model for about 100 languages, trained from a compact multilingual encoder for text retrieval; its authors warn that low-resource languages may perform worse. It was trained with a prefix before every text (\"query: \"), which the module adds for you."),
        minilm = .("A small multilingual model trained on paraphrase data, which maps sentences to a 384-dimensional space; its card lists around fifty languages. It is light and fast, with less capacity than the larger models."),
        labse = .("A language-agnostic model that maps 109 languages to one shared space; it was built to match sentences with their translations, so it suits the comparison of two language versions of a scale. It needs no prefix."),
        bgem3 = .("The largest model of the list: more than 100 languages and texts of up to 8192 tokens. Its card also describes sparse and multi-vector retrieval; the module only uses the dense vectors. It is the slowest and uses the most memory."),
        custom = .("A model file that you provide. The module did not choose it, has not tested it and cannot verify its origin, its license or its quality: you are responsible for using a GGUF model made to produce text embeddings."),
        "")
}

# Facts of each model, taken from its model card (languages, maximum length of a text in
# tokens).
# ES: Datos de cada modelo, tomados de su ficha (idiomas, longitud máxima de un texto en
# tokens).
.is_model_facts <- function(id, .) {
    switch(id,
        e5small = list(languages = .("100 languages"), tokens = 512L),
        minilm = list(languages = .("About 50 languages"), tokens = 128L),
        labse = list(languages = .("109 languages"), tokens = 256L),
        bgem3 = list(languages = .("More than 100 languages"), tokens = 8192L),
        list(languages = "", tokens = NA_integer_))
}

# Advantages and points to take into account of each model, from its model card (and from
# the size of the download). The advice is a summary, not a ranking.
# ES: Ventajas y puntos a tener en cuenta de cada modelo, según su ficha (y el tamaño de
# la descarga). Los consejos son un resumen, no un ranking.
.is_model_pros <- function(id, .) {
    switch(id,
        e5small = c(.("Small (126 MB) and fast: it lets you try the analysis quickly."),
                    .("About 100 languages in one shared space, so items in different languages can be compared."),
                    .("Trained to find texts of similar meaning, which is what the cosine of two items measures.")),
        minilm = c(.("Small (126 MB) and fast."),
                   .("Trained on paraphrases: it recognises sentences that say the same thing in other words, which is close to detecting redundant items."),
                   .("It needs no prefix.")),
        labse = c(.("109 languages in one shared space."),
                  .("Built to match sentences with their translations: the natural choice to compare two language versions of a scale."),
                  .("It needs no prefix.")),
        bgem3 = c(.("More than 100 languages."),
                  .("The largest capacity of the list, and texts of up to 8192 tokens."),
                  .("It needs no prefix.")),
        character(0))
}

.is_model_cons <- function(id, .) {
    switch(id,
        e5small = c(.("It needs the prefix \"query: \", which the module adds; its authors say that the quality drops without it."),
                    .("Its cosines concentrate between about 0.7 and 1.0 (model card), so the differences between items look small: read them against the rest of the matrix."),
                    .("Low-resource languages may perform worse (its authors).")),
        minilm = c(.("Its card recommends texts of up to 128 tokens: a long or double-barrelled item may be represented less well."),
                   .("About 50 languages, fewer than the other models."),
                   .("Its capacity is smaller than that of the large models, so it may blur fine differences of meaning.")),
        labse = c(.("Larger (489 MB) and slower than the small models."),
                  .("It was built to pair translations, so when you compare items of a single language check it against a second model.")),
        custom = c(.("A large model needs much memory and time: the module calculates with the processor, without a graphics card, and the texts are embedded one by one."),
                   .("Its license and origin are yours to check before you report or publish results."),
                   .("To repeat the analysis, keep the same file: the record of reproducibility notes its path, size and SHA-256.")),
        bgem3 = c(.("The largest download (605 MB), the slowest model and the one that uses the most memory."),
                  .("Its extra functions (sparse and multi-vector retrieval) are not used here, only its dense vectors.")),
        character(0))
}

# The warnings (jamovi notices, at the top of the results) of a model file of the user.
# ES: Las advertencias (avisos de jamovi, arriba de los resultados) de un archivo de modelo del usuario.
.is_custom_notices <- function(model, ., model2 = NULL) {
    own <- Filter(function(m) !is.null(m) && isTRUE(m$custom), list(model, model2))
    if (length(own) == 0)
        return(character(0))
    size <- own[[1]]$size_mb
    c(.("Your own model: the module has not tested it and cannot verify its origin, its license or its quality."),
      .("Use a GGUF model made to produce text embeddings, with the text prefix that its card asks for; a model with an architecture newer than the library that runs the models may not load."),
      if (isTRUE(size > 1500))
          sprintf(.("Large file (%.1f GB): loading it can take minutes and needs about that much free memory; if jamovi closes or becomes very slow, the computer ran out of memory."), size / 1024),
      .("The results are not comparable with those of another model: compare them with a model of the list before drawing conclusions."))
}

# Where the user's model file lives, and what that means for the saved .omv file.
# ES: Dónde está el archivo del modelo propio y qué significa para el archivo .omv guardado.
.is_custom_source_notice <- function(source, model, ., model2 = NULL) {
    own <- Filter(function(m) !is.null(m) && isTRUE(m$custom), list(model, model2))
    if (length(own) == 0 || !nzchar(source))
        return(character(0))
    size <- own[[1]]$size_mb
    if (identical(source, "file"))
        sprintf(.("The model file is copied into the analysis and saved inside the .omv file, which grows by its size (%.0f MB). For a large model, give its full path instead: the file is then read in place."),
                if (is.na(size)) 0 else size)
    else
        .("The model file is read in place from its full path, so the .omv file does not carry it: on another computer, or if the file is moved, the path has to be given again.")
}

# The card of a model used in the analysis: facts, what it is, advantages and points to take
# into account. `role` says whether it is the main or the second model.
# ES: La ficha de un modelo usado en el análisis: datos, qué es, ventajas y puntos a tener
# en cuenta. `role` dice si es el modelo principal o el segundo.
.is_model_info_html <- function(model, ., role = NULL) {
    esc <- .is_html_escape
    prefix <- if (nzchar(model$prefix)) esc(model$prefix) else .("none")
    own <- isTRUE(model$custom)
    rows <- c(
        sprintf("<li><b>%s</b> %s</li>", .("Model:"), esc(model$name)),
        if (own) sprintf("<li><b>%s</b> %s</li>", .("File:"), esc(model$hf_id))
        else sprintf("<li><b>%s</b> %s (%s)</li>", .("Origin:"), esc(model$hf_id),
                esc(substr(model$hf_commit, 1, 7))),
        sprintf("<li><b>%s</b> %s</li>", if (own) .("File size:") else .("Download size:"),
                if (is.na(model$size_mb)) "-" else sprintf("%.1f MB", model$size_mb)),
        sprintf("<li><b>%s</b> %s</li>", .("Vector dimension:"),
                if (is.na(model$dim)) .("known after the calculation") else as.integer(model$dim)),
        sprintf("<li><b>%s</b> %s</li>", .("License:"),
                if (own) .("not verified by the module") else esc(model$license)),
        sprintf("<li><b>%s</b> %s</li>", .("Text prefix:"), prefix))
    desc <- .is_model_description(model$id, .)
    pros <- .is_model_pros(model$id, .)
    cons <- .is_model_cons(model$id, .)
    list_of <- function(x) paste0("<ul>", paste0("<li>", esc(x), "</li>", collapse = ""), "</ul>")
    paste0(if (!is.null(role)) paste0("<p style=\"margin: 0.9em 0 0.2em 0;\"><b>", esc(role), ": ", esc(model$name), "</b></p>"),
           "<ul>", paste(rows, collapse = ""), "</ul>",
           if (nzchar(desc)) paste0("<p>", esc(desc), "</p>"),
           if (length(pros) > 0) paste0("<p style=\"margin-bottom: 0.1em;\"><b>", esc(.("Advantages")), "</b></p>", list_of(pros)),
           if (length(cons) > 0) paste0("<p style=\"margin-bottom: 0.1em;\"><b>", esc(.("Take into account")), "</b></p>", list_of(cons)))
}

# -----------------------------------------------------------------------------
# Text repository of the teaching blocks.
# ES: Repositorio de textos de los bloques didácticos.
#
# Every user-facing paragraph that is assembled at run time lives here, keyed
# by (section, key), written in English inside jamovi's `.()` so that the
# jamovi compiler extracts it into jamovi/i18n/es.po. .is_text_table() takes
# the translator of the current run and returns the translated table; it is
# built once per run (see .is_text()).
#
# Writing rules (CODE_STYLE.md sections 21 and 24): every interpretation answers
# four questions (what happened, why, what it means, what the researcher should
# do now); a source is named as "Author, year; see references", never with a
# bracketed number; the complete list is in docs/Bibliography.md.
#
# ES: Reglas de redacción: cada interpretación responde cuatro preguntas (qué
# ocurrió, por qué, qué significa, qué debe hacer ahora el investigador); una
# fuente se nombra como «Autor, año; see references», nunca con un número entre
# corchetes; la lista completa está en docs/Bibliography.md.
# -----------------------------------------------------------------------------
.is_text_table <- function(.) list(

    common = list(
        interp_title = .("Applied interpretation"),
        key_title = .("Key findings")
    ),

    guide_titles = list(
        intro   = .("What this analysis does"),
        link    = .("How to read the link between variables and texts"),
        matrix  = .("How to read the similarity matrix"),
        summary = .("How to read the item summary"),
        pairs   = .("How to read the pairs"),
        within  = .("How to read the comparison within and between factors"),
        groups  = .("How to read the groups of items connected at the cutoff"),
        compare = .("How to read the comparison between models"),
        sfa = .("How to read the semantic factor analysis"),
        network = .("How to read the network of the items"),
        fitted = .("How to read the diagram of the factor model"),
        scatter = .("How to read the plot of similarity and residuals"),
        modelscatter = .("How to read the plot of one model against the other"),
        residuals = .("How to read the residual correlations"),
        dif     = .("How to read the differential item functioning"),
        heat    = .("How to read the heat map"),
        dendro  = .("How to read the dendrogram")
    ),

    guide = list(
        intro = c(
            .("What it does: a language model reads the wording of each item and turns it into a list of numbers (an embedding) that places the item in a space where texts with a similar meaning lie close together (Reimers & Gurevych, 2019; see references). The module compares two items with the cosine of their lists: the closer the cosine is to 1, the more alike the meaning of the two wordings."),
            .("Why it matters for psychometrics: when two items say almost the same thing, respondents tend to answer them alike because of the wording, and not only because of the trait. That can inflate the correlations between items, produce factors that only reflect wording, and leave correlated residuals after a factor model is fitted, a form of local dependence (Yen, 1993; Chen & Thissen, 1997; see references)."),
            .("What the literature shows: in survey data, the semantic overlap of items predicts how strongly their answers correlate (Arnulf et al., 2014; Gefen & Larsen, 2017; Hommel & Arslan, 2024; see references), and embeddings of item texts can be factor analysed or used to detect overlap between scales (Guenole et al., 2024; Wulff & Mata, 2025; see references)."),
            .("What it does not tell you: the cosine measures closeness of meaning, not agreement or direction. An item and its negation are very close in meaning even though respondents answer them in opposite ways (Weijters & Baumgartner, 2012; see references). The similarity is not a psychometric result either: it describes the wording, and whether the wording affects the answers is what the residual correlations and the differential item functioning of your data can show."),
            .("How far to trust the numbers: every model has its own scale. Embedding spaces are not centered, so unrelated texts do not get a cosine near 0 (Ethayarajh, 2019; see references), and the multilingual-e5 models concentrate their cosines between about 0.7 and 1.0, as their authors state in the model card. Compare the items with each other within one model, never absolute values across models, and repeat the analysis with a second model before drawing conclusions about specific items.")
        ),
        link = c(
            .("What the table shows: which text was assigned to each variable, in which factor the variable is, and how the link was made. By name means that the line of the editor started with the name of the variable followed by a colon (A06: text) or by a period, a closing parenthesis, a tab or a hyphen between spaces (A06. text); by position means that the line had no name and took the next variable in the order of the factor boxes."),
            .("Why it matters: if one line is shifted, every item gets the wording of another item and the whole analysis describes the wrong items, with nothing else in the output to warn you. Read this table once for every new analysis."),
            .("If something does not fit, the module does not guess: it says which names are not among the items, which items have more than one text, which have none, or how many texts are left over.")
        ),
        matrix = c(
            .("What each cell is: the cosine similarity between the wording of the item in the row and that of the item in the column. It is 1 on the diagonal (an item with itself) and the matrix is symmetric."),
            .("How to read it: higher means closer in meaning, but the scale depends on the model, so read each value against the rest of the matrix and not against a fixed benchmark. A value of .85 does not mean 85% agreement or 85% shared meaning."),
            .("Items of one scale are usually about the same topic, so most cosines are high; what is informative is which pairs stand out above or below the others. The heat map and the dendrogram give a view of the whole matrix."),
            .("Common misreading: reading the matrix as if it were a correlation matrix of responses. It describes the wording only; the answers of the respondents are not involved.")
        ),
        summary = c(
            .("What each column is: the mean similarity of the item with all the others, the highest similarity it reaches and with which item, the z score of its mean (how far it lies from the average of the items, in standard deviations), the number of words, and a flag for atypical items."),
            .("Why it helps: an item with a very high mean may duplicate the others, and one with a very low mean may be off topic or worded very differently from the rest of the scale. An item pool should cover the construct without redundant items (Clark & Watson, 1995; see references)."),
            .("Atypical means a z below -2 and it is only applied from 10 items on: with fewer items the z is unstable. It is a description and not a test, and a low similarity is not a defect by itself, because a broad construct needs items about different aspects."),
            .("Common misreading: the length of the item matters. Very short or very long items can differ from the rest partly because of their length, which is why the number of words is shown.")
        ),
        pairs = c(
            .("What the table shows: the most similar pairs or, if you set a cutoff, the pairs at or above it (at most the number you chose). Factors says whether the two items are in the same factor (within) or in different factors (between). Word overlap is the share of words that the two items have in common, and Shared words lists them."),
            .("Why it helps: pairs of very similar items are candidates for local dependence and redundancy, because they may share variance that the factor does not explain (Yen, 1993; Chen & Thissen, 1997; see references). A very similar pair from different factors is a candidate for cross-loadings or for correlated errors between factors."),
            .("The cutoff is yours to set: there is no universal value, because the scale of the cosine depends on the model. You can give a value of the cosine or the top percent of all the pairs."),
            .("Lexical closeness is a known source of inflated correlations (Gefen & Larsen, 2017; see references): a high similarity with a high word overlap points to repeated words, whereas a high similarity with little overlap points to a paraphrase. Shared words are a clue about the wording, not an explanation of what the model did."),
            .("Common misreading: a similar pair of items is not proof that their answers correlate. Check it against your data, for example with the residual correlations of the factor model.")
        ),
        within = c(
            .("What the table shows: the mean similarity of the pairs of items that are in the same factor and of the pairs from different factors, their difference, and a permutation p value. The last column counts the pairs."),
            .("Why it helps: if the factors are defined by content, the items of one factor should be somewhat closer in meaning than items of different factors. If they are not, the wording does not reflect the proposed structure, or the factors are close in content."),
            .("How the p value is obtained: the factor labels are shuffled among the items many times and the difference is recomputed each time; the p value is the share of shuffles that give a difference at least as large as the observed one (Good, 2005; see references). A permutation test is used because the pairs share items and are not independent, so an ordinary test would not be valid. The seed in the options makes the result reproducible."),
            .("Common misreading: with many items a tiny difference can be significant, so look at the size of the difference, and remember that it depends on the model: with another model the same items can give another result."),
            .("The comparison needs at least two factors, each with items. With one factor, as for a scale that is not dimensional, there is nothing to compare.")
        ),
        groups = c(
            .("What the table shows: groups of items connected at your cutoff. Two items are linked when their similarity is at or above it, and a group is a set of items connected through such links, so items that resemble the same others end up together and not only loose pairs. A group is a connected set, not a set of interchangeable items: A may be linked to B and B to C without A and C being alike. The table gives the lowest similarity inside the group and the share of its pairs that reach the cutoff; only a group in which every pair reaches it (share 1) is a candidate for redundancy, to be confirmed by reading the items."),
            .("Why it helps: a candidate group of three or more items suggests that one idea is being asked several times, which can inflate the internal consistency without adding information about the trait (Clark & Watson, 1995; see references)."),
            .("The result depends on the cutoff: with a low cutoff the links chain together and one large group appears; raise the cutoff or look at the dendrogram to see how the groups form. The table stays empty until you set a cutoff."),
            .("Common misreading: a group describes the wording, it is not a recommendation to delete items. Decide with the content of the items and with the psychometric results.")
        ),
        fitted = c(
            .("What the diagram shows: the factor model fitted to your data (the one of the table of residual correlations), drawn as a path diagram: ellipses are factors, rectangles are items, the arrows carry the standardized loadings and the double arrows between factors their correlations (Rosseel, 2012; Kline, 2016; see references). With a second-order factor, the factors hang from it and carry its loadings; that needs at least three factors."),
            .("The dashed arcs under the items are the residual correlations at or above the value you chose: what the model leaves unexplained between two items. The color of an arc is the similarity of the wording of the pair, so a thick, dark arc is a pair that the factors leave unexplained and whose wording is alike, a candidate for local dependence (Yen, 1993; see references)."),
            .("A thicker arrow is a larger loading. There is no universal limit for a good loading, so compare the items with each other and read the loadings together with the fit of the model."),
            .("Common misreading: the colors show the wording, not the cause of the residual, and the residuals only mean something if the factor model fits reasonably (see the fit measures in the table).")
        ),
        scatter = c(
            .("What the plot shows: every pair of items is a point; the horizontal axis is the similarity of the wording and the vertical axis the residual correlation of the pair in the factor model. Pairs from the same factor and pairs from different factors have different colors, the dashed line is the linear trend, and the Spearman correlation and the permutation p value are the ones of the table."),
            .("How to read it: if the wording drives the residuals, the points rise to the right, and the pairs in the upper right corner (similar and with a high residual) are the candidates, named in the plot. A flat cloud means that, in these data, the similarity of the wording says little about what the factors leave unexplained."),
            .("Common misreading: a few pairs far from the trend can matter more than the correlation of all of them, so look at the named pairs and not only at the line. With few items there are few points and the trend is unstable.")
        ),
        modelscatter = c(
            .("What the plot shows: every pair of items is a point; the horizontal axis is its cosine with the first model and the vertical axis its cosine with the second. The dashed line is the linear trend; the Spearman correlation of the table says how well the order of the pairs agrees."),
            .("How to read it: points that rise along one line mean that both models order the pairs alike. The named pairs are those whose position changes most between the two models: read them with care, because their similarity depends on the model."),
            .("Common misreading: a different scale is not a disagreement. A model whose cosines are all higher than those of the other shifts the points but not their order.")
        ),
        network = c(
            .("What the network shows: every item is a node, and items that are close in meaning are placed close together (a two-dimensional map made from 1 minus the cosine, with classical multidimensional scaling). The lines join the pairs at or above your cutoff (or, with no cutoff, the 10 % most similar pairs); the thicker and darker the line, the closer in meaning. This is the way of drawing used by the network plots of EGAnet, here with the similarity of the wording instead of partial correlations of the answers."),
            .("The size of a node is the mean cosine of the item with all the others, so a large node is worded like the rest of the scale and a small one stands apart from it; the color is the factor you gave the item. Items of one color that form a clump are worded alike; a node of one color sitting inside the clump of another is worded like the other factor."),
            .("With two or more factors you can draw one network with all the items, one network for each factor, or both; a factor needs at least three items to have a network of its own. The network of a factor shows how its items are arranged among themselves, with the same cutoff, so an item that sits far from the others in its factor network is worded differently from them."),
            .("Common misreading: the distances on the map are approximate, because two dimensions cannot hold all the distances between the items, and the axes have no meaning; read the lines and the sizes, not the exact positions. A cluster in this map is a cluster of wording, not of answers.")
        ),
        residuals = c(
            .("What the tables show: a confirmatory factor model is fitted to the answers in your data, one factor for each box, and the residual correlation of a pair is what the model leaves unexplained of the association between the two items (Rosseel, 2012; see references). The first table gives the fit of the model; the second, the Spearman correlation between the similarity of the wording and the residual correlation of all the pairs, and how many pairs are flagged; the third lists the pairs with the highest residual correlation."),
            .("Why it matters: if the factors explain all the association between the items, the residuals are close to zero. A residual correlation clearly above zero between two items is a sign of local dependence (Yen, 1993; Chen & Thissen, 1997; see references), and similar wording is one reason why it can occur. Absolute residual correlations above .10 are usually taken as worth a closer look (Kline, 2016; see references)."),
            .("How the p value is obtained: the items are shuffled among the rows and columns of one matrix and the correlation is recomputed many times (a Mantel test; Mantel, 1967; see references). The test is one sided, because the hypothesis is that more similar wording goes with higher residuals, and the seed in the options makes it reproducible."),
            .("Candidates are pairs that are both similar in wording (at or above your cutoff or, if you set none, among the most similar quarter of the pairs) and have a residual correlation at or above the value you chose. They are candidates for a closer look, not proof that the wording causes the dependence: there are other causes, such as a shared context or a missing factor."),
            .("How far to trust the numbers: the residuals are only meaningful if the factor model fits reasonably (for example CFI and TLI near .95 or more and RMSEA near .06 or less; Hu & Bentler, 1999; see references). With ordered categories the module uses WLSMV with polychoric correlations, the usual choice for few response categories (Li, 2016; see references); use the continuous option only for scales with many categories."),
            .("Common misreading: a weak or absent association does not mean that the wording is irrelevant, and a strong one does not mean that deleting an item will fix the model. Decide with the content of the items.")
        ),
        dif = c(
            .("What the table shows: for each item, whether respondents of different groups who have the same level on the rest of the scale answer it differently (differential item functioning, DIF). An ordinal logistic regression compares three models: the item on the rest score, then adding the group (uniform DIF) and then the interaction (non-uniform DIF); the chi-square tests the group and the interaction together (Zumbo, 1999; Swaminathan & Rogers, 1990; see references)."),
            .("Size of the effect: the change in Nagelkerke R-squared is classified as negligible (A, below .035), moderate (B, from .035 to .07) or large (C, above .07), because with many respondents a tiny difference can be significant (Jodoin & Gierl, 2001; see references). The p values are adjusted across the items with Holm's method (Holm, 1979; see references)."),
            .("Why it matters here: when the wording of an item differs between groups, for example in two language versions, a group difference in how it is answered can come from the wording. The mean similarity shows how close the item is in meaning to the others."),
            .("Common misreading: DIF does not mean that the item is biased in itself; it means that the same level on the rest of the scale gives different answers in the groups, and the cause has to be sought in the content, the translation or the sample.")
        ),
        compare = c(
            .("What the table shows: how much the two models agree about the same items. The first table gives the Spearman correlation between the similarities of all the pairs in the two models and how many of the most similar pairs of one model are also among the most similar of the other. The second table gives, for each item, the agreement of its similarities with all the other items and its most similar item in each model."),
            .("Why it helps: every model has its own scale and its own training, so a conclusion about a specific pair or item is safer when two models agree (Reimers & Gurevych, 2019; see references). What the models can be compared on is the order of the pairs, not the values of the cosine, which is why a rank correlation is used (Ethayarajh, 2019; see references)."),
            .("How to read it: a high correlation, for example above .80, means that the two models order the pairs in nearly the same way and the conclusions are likely to hold with either. A low one means that the result depends on the model; look at the items with the lowest agreement before trusting anything about them. There is no universal threshold: it depends on the number of items and on how different the models are."),
            .("Common misreading: agreement between models is not a proof that the similarity is right, since models trained on similar data can share the same biases. It only shows that the result does not depend on one particular model.")
        ),
        sfa = c(
            .("What the tables show: an exploratory factor analysis of the cosine matrix between the items, with no responses from anyone, done with the minimum residual method and an oblique (oblimin) rotation (Revelle, psych; see references). It asks which groups of items the wording itself separates, and each item gets a loading on every semantic factor, so the semantic factors can be compared with the factors you defined."),
            .("The number of factors is yours to choose; by default it is the number of factors you defined. No rule is applied automatically: the retention rules designed for responses are not reliable with matrices of embeddings (in tests of this module, a parallel analysis on the same 70 items gave from 1 to 19 factors depending on the model and the reference). The eigenvalues are shown only as an orientation."),
            .("Most of the variance of a cosine matrix is usually in one general factor, because all the items of a scale speak about the same topic, and then the analysis separates little. The option \"Remove what all the texts share\" centers the matrix on the mean item, which takes out that common part so that the differences between groups of items show; in our tests it helped with some models and not with others, so compare both ways."),
            .("How to read it: the congruence coefficient of Tucker compares the pattern of loadings of a semantic factor with the items of one of your factors; values near 1 mean the same pattern, and about .85 to .94 a fair similarity (Lorenzo-Seva & ten Berge, 2006; see references). Each of your factors is matched with the semantic factor it resembles most, and the share of items on the matching factor says how much of your structure the wording alone reproduces."),
            .("Common misreading: a semantic factor is not a psychological factor, and a low match does not show that your model is wrong. Items of opposite poles, such as positive and negative wordings of one trait, are close in meaning and can fall together, and the result depends on the model, so compare it with another one (Arnulf et al., 2014; see references).")
        ),
        heat = c(
            .("What the plot shows: the similarity matrix as colors; the darker the cell, the closer in meaning the two items are. The colors follow the palette of jamovi."),
            .("The items are ordered like the dendrogram (if you left that option on), so blocks of similar items appear along the diagonal. A dark block is a set of items that resemble each other; a pale row is an item that resembles the others little."),
            .("Common misreading: the color scale is relative to this matrix (it goes from the lowest to the highest similarity found), so the same color means a different cosine with other items or with another model.")
        ),
        dendro = c(
            .("What the plot shows: a hierarchical clustering of the items (average linkage on the distance 1 minus the cosine; Kaufman & Rousseeuw, 1990; see references). Items that join low are close in meaning, and the height at which two branches join is the distance between the two groups."),
            .("How to use it: cut the tree at a height to obtain groups. There is no single right height; a gap between joins suggests a natural number of groups. Compare the groups with the factors you proposed (Murtagh & Contreras, 2012; see references, for an overview of the methods)."),
            .("Common misreading: the order of the leaves inside a branch is arbitrary, since a branch can be flipped without changing the tree, so only the heights and the branches carry information.")
        )
    ),

    choices = list(
        title = .("About your choices"),
        intro = .("Each decision below is explained for the option currently selected, with guidance on when an alternative would fit better."),
        h_model = .("Model: %s."),
        model_body = .("The model decides what 'similar' means. The models of the list read many languages, but they were trained with different data and objectives, so they give different cosines and can rank pairs differently. A smaller model is faster; a larger one usually captures finer differences of meaning. Repeat the analysis with a second model: conclusions that hold with both are safer."),
        h_prefix = .("Text prefix: %s."),
        prefix_model = .("The module adds before each item the prefix that this model was trained with (for the multilingual-e5 models it is 'query: ' (Wang et al., 2024; see references); the other models need none). Leave the box empty unless you know that another prefix suits your texts."),
        prefix_custom = .("You set your own prefix, which the module adds before each item instead of the one of the model. A model trained with a prefix, such as the e5 models, gives worse results without it."),
        h_cutoff = .("Cutoff: %s."),
        cutoff_none = .("No cutoff is set, so the module lists the most similar pairs and forms no groups. There is no universal cutoff, because the cosine depends on the model: choose one after looking at the matrix."),
        cutoff_cosine = .("Pairs at or above the value you set are listed and linked into groups. Because the scale of the cosine depends on the model, a value that works with one model can be too low or too high with another."),
        cutoff_top = .("The cutoff is the cosine that leaves above it the top percent of all the pairs that you set. A relative cutoff is easier to compare across models, because it depends on the order of the pairs and not on the scale of the cosine."),
        h_link = .("Link of the texts to the variables: %s."),
        link_name = .("Each line that starts with the name of a variable, followed by a colon, a period, a closing parenthesis, a tab or a hyphen between spaces, is linked to that variable, whatever its position, so the order of the lines does not matter."),
        link_position = .("The lines without a name take the variables in the order of the factor boxes, factor by factor, so the lines must follow that same order."),
        link_mixed = .("The lines with a name are linked by name; the others take, in order, the variables that are still without a text, in the order of the factor boxes."),
        link_texts = .("No variable was placed in the factors, so each line is an item and its name is only a label. There are no factors and no comparison within and between factors."),
        h_factors = .("Factors: %s."),
        factors_one = .("A single factor is used, as for a scale that is not dimensional. No comparison within and between factors is possible, and the pairs are not marked as within or between."),
        factors_many = .("The items are grouped into %d factors, as you placed them. The factors only classify the pairs as within or between; they do not change the similarity."),
        h_seed = .("Seed: %s."),
        seed_body = .("The seed starts the random generator of the permutation test of the comparison within and between factors, so that the same data and the same seed always give the same p value. The module restores the random state of jamovi afterwards.")
    ),

    key = list(
        intro = .("A summary of the results below, each line naming what it comes from. Read the sections for the details and the reasons."),
        h_findings = .("Findings"),
        h_uncertain = .("Points of uncertainty"),
        h_warnings = .("Warnings"),
        none_findings = .("No findings to report."),
        none_uncertain = .("No points of uncertainty were detected."),
        none_warnings = .("No warnings."),
        f_overview = .("%d items were compared with the model %s: the mean similarity between items is %.2f, from %.2f to %.2f."),
        f_top = .("The most similar pair is %s and %s (cosine %.2f)."),
        f_within_yes = .("Items of the same factor are somewhat closer in meaning than items of different factors (%.2f against %.2f, permutation p %s)."),
        f_within_no = .("No evidence that items of the same factor are closer in meaning than items of different factors (%.2f against %.2f, permutation p %s)."),
        f_atypical = .("Atypical items (low similarity with the rest of the scale): %s."),
        f_groups = .("Groups of items connected at the cutoff you set (%d): %s."),
        f_groups_complete = .("Candidates for redundancy (every pair of the group reaches the cutoff): %s."),
        f_cutoff_cos = .("The cutoff is a cosine of %s: %d of the %d pairs reach it (%s)."),
        f_cutoff_top = .("The cutoff is the top %s %% of the pairs, which is a cosine of %s: %d of the %d pairs reach it."),
        f_cutoff_none = .("No cutoff is set, so the pairs are only ranked by similarity: a ranking always has candidates, even in a good scale, and it is not evidence of redundancy."),
        u_cutoff_all = .("The cutoff keeps almost every pair (%d of %d), so it does not tell pairs apart: raise it."),
        u_cutoff_none = .("No pair reaches the cutoff: lower it to see the most similar pairs."),
        u_models = .("The two models disagree about the order of the pairs (Spearman %.2f): the conclusions about specific pairs depend on the model."),
        u_custom = .("One of the models is a file that you provided: the module has not tested it or verified its origin, so check that it is a text-embedding model and compare the result with a model of the list."),
        u_warnings = .("The factor model produced warnings (see the notices at the top of the results): read the residual correlations with care."),
        f_nogroups = .("No items are linked at the cutoff you set."),
        f_compare_high = .("The two models (%s and %s) order the pairs in nearly the same way (Spearman %.2f), and %d of the %d most similar pairs are the same."),
        f_compare_low = .("The two models (%s and %s) order the pairs differently (Spearman %.2f), and only %d of the %d most similar pairs are the same, so conclusions about specific pairs depend on the model."),
        f_resid_pos = .("In your data, pairs of items with more similar wording tend to have higher residual correlations (Spearman %.2f, permutation p %s)."),
        f_resid_no = .("There is no evidence in your data that pairs with more similar wording have higher residual correlations (Spearman %.2f, permutation p %s)."),
        f_candidates = .("Pairs that are both similar in wording and have a residual correlation of at least %.2f (%d): %s."),
        f_nocandidates = .("No pair is both similar in wording and has a residual correlation of at least %.2f."),
        f_dif = .("Items with a moderate or large DIF effect and a significant adjusted p: %s."),
        f_sfa = .("A semantic factor analysis with %d factors puts %s of the items on the semantic factor that matches their own factor. It describes what the wording alone reproduces and depends on the model."),
        f_nodif = .("No item shows a moderate or large DIF effect with a significant adjusted p."),
        u_fit = .("The fit of the factor model is limited (CFI %.2f, RMSEA %.2f), so the residual correlations can also reflect a misspecified model."),
        u_resid_failed = .("The residual correlations could not be computed (see their table)."),
        f_compare_same = .("The comparison model is the same as the main model, so there is nothing to compare."),
        u_model = .("These numbers belong to this model. Repeat the analysis with another model before drawing conclusions about specific items."),
        u_small = .("With fewer than 10 items the atypical flag is not applied, and the z of the means is unstable."),
        u_notest = .("The comparison within and between factors was not possible: it needs at least two factors, each with items."),
        w_reversed = .("Similarity is not agreement: an item and its negation are very close in meaning, so reversed items need special care when the similarity is compared with correlations.")
    ),

    interp = list(
        what = .("What happened. %d items were compared with the model %s. The mean similarity between items is %.2f. The pair with the most similar wording is %s and %s (%.2f), and the pair with the least similar wording is %s and %s (%.2f)."),
        why = .("Why. The model measures closeness of meaning from the wording alone. Pairs that score high usually share the topic, the situation they describe or the same words; pairs that score low differ in content."),
        why_within_yes = .("Items of the same factor are somewhat closer in meaning than items of different factors (%.2f against %.2f; permutation p %s), so the wording of the items reflects, to some extent, the proposed factors."),
        why_within_no = .("Items of the same factor are not clearly closer in meaning than items of different factors (%.2f against %.2f; permutation p %s), so the wording alone does not separate the proposed factors with this model."),
        means = .("What it means. A high similarity between two items raises the possibility that their answers are correlated because of the wording, which is a form of local dependence (Yen, 1993; see references); it does not show that they are. Similarity is not agreement: an item and its negation are very close in meaning (Weijters & Baumgartner, 2012; see references)."),
        means_atypical = .("The items flagged as atypical (%s) are less similar to the rest of the scale than the others; this can mean a different aspect of the construct, a different wording style or an item that is off topic, and it is a reason to read them, not to remove them."),
        means_groups = .("The groups of items connected at the cutoff (%s) are sets of items linked through pairs that reach it, not necessarily interchangeable items; a group in which every pair reaches the cutoff is a candidate for redundancy, which can inflate the internal consistency without adding information about the trait (Clark & Watson, 1995; see references). Decide with the content of the items."),
        psy = .("What the answers add. The residual correlations of a factor model show where the answers of the respondents are related beyond what the factors explain (local dependence), and the differential item functioning shows the items that work differently between groups. Both are computed from your data, so unlike the similarity they do describe the answers. Compare them with the pairs and groups above: pairs that are similar in wording and have a high residual correlation deserve a first look."),
        next_ = .("What to do now. Compare the pairs and groups above with your data: the residual correlations of the factor model and the item-rest correlations show whether the similarity of the wording matters for the answers. If two items are near-redundant and ask about the same aspect, consider keeping the clearer one, and decide with the content of the items. Repeat the analysis with a second model and trust the conclusions that hold with both.")
    )
)

# The text of a section and key, from the table of the current run (built once).
# ES: El texto de una sección y clave, de la tabla de la ejecución actual (se
# arma una sola vez).
.is_text <- function(lang, section, key) {
    if (is.null(lang$texts))
        lang$texts <- .is_text_table(lang$tr)
    lang$texts[[section]][[key]]
}
