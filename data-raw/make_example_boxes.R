# -----------------------------------------------------------------------------
# ItemSemanticLab
# A jamovi module for the semantic similarity of scale items and its
# psychometric link.
#
# Copyright (C) 2026 Arquímedes De León Chacón Chacón
#
# This file is part of ItemSemanticLab; see the GNU General Public License
# v3.0 or later in the LICENSE file.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Practice files with the texts ready for the boxes of the module.
# ES: Archivos de práctica con los textos listos para las cajas del módulo.
#
# Two practice kits, each a dataset of jamovi's Data Library with one column per
# box of the module. Open the file, select the filled cells of a column, copy them
# and paste them into the box of the same name:
#
#   itemsemanticlab_aot_sjt_boxes.csv  situational judgement items: the 16
#     scenarios of the AOT-SJT (Erceg et al., 2025, CC BY 4.0) as blocks of the
#     editor, the three definitions of its facets and the scenarios of each
#     facet for the panel Semantic Factors.
#   itemsemanticlab_bfi_boxes.csv      items: the 25 BFI items as "A1: text",
#     five definitions of the Big Five written for the module and the
#     negatively worded items.
#
# The same texts are written as plain text files in docs/examples/ for those who
# read the repository. The source of the scenarios is data/itemsemanticlab_aot_sjt.csv
# (transcribed from Table A1 of the article) and the one of the BFI items is
# data/itemsemanticlab_bfi_items.csv. The definitions are the ones below.
# tests/testthat/test-examples.R checks that the files are what this script writes
# and that the module reads them without notices.
#
# Usage (from the repository root): Rscript data-raw/make_example_boxes.R
#
# ES: Dos juegos de práctica, cada uno un conjunto de datos de la biblioteca de
# jamovi con una columna por caja del módulo: se abren, se seleccionan las celdas
# llenas de una columna, se copian y se pegan en la caja del mismo nombre. Los
# mismos textos quedan como texto plano en docs/examples/. Las definiciones son
# las de abajo; el test comprueba que los archivos son los que escribe este
# script y que el módulo los lee sin avisos.
# -----------------------------------------------------------------------------

# Definitions of the three facets of actively open-minded thinking, written for the module
# from the description of the article (section 1 and 3.1); facets separated by semicolons.
# ES: Definiciones de las tres facetas del pensamiento activamente abierto, redactadas para el
# módulo a partir de la descripción del artículo; facetas separadas por punto y coma.
aot_definitions <- c(
    SearchQuantity = paste(
        "thinking and gathering evidence in proportion to how important the decision is;",
        "taking the time to look at several options before choosing;",
        "not settling for the first or the most convenient answer."),
    SearchDirection = paste(
        "actively looking for evidence and arguments against one's initial or preferred view;",
        "asking the people who disagree and the sources that could prove one wrong;",
        "giving the other side a fair hearing instead of looking only for confirmation."),
    OverconfidenceAvoidance = paste(
        "holding beliefs with a confidence that matches the evidence behind them;",
        "revising one's view when new evidence or a good counterargument appears;",
        "admitting openly that one may be wrong."))

# Definitions of the Big Five written for the module (not taken from any instrument), in the
# order of the factor boxes of the README (A, C, E, N, O); facets separated by semicolons.
# ES: Definiciones de los Cinco Grandes escritas para el módulo (no tomadas de ningún
# instrumento), en el orden de las cajas de factores del README.
bfi_definitions <- c(
    Agreeableness = paste(
        "concern for the feelings and needs of other people;",
        "warmth, kindness and cooperation;",
        "trust and consideration in relationships."),
    Conscientiousness = paste(
        "orderliness, planning and self-discipline;",
        "care and thoroughness in one's work;",
        "persistence until tasks are done."),
    Extraversion = paste(
        "sociability and talkativeness;",
        "energy and enjoyment in the company of others;",
        "assertiveness and taking the lead."),
    Neuroticism = paste(
        "a tendency to experience negative emotions such as anger, anxiety and sadness;",
        "emotional instability and mood swings;",
        "vulnerability to stress."),
    Openness = paste(
        "curiosity and a rich imagination;",
        "interest in ideas and intellectual challenge;",
        "reflection and depth of thought."))

# Pads the columns of a list to the same length with empty strings.
# ES: Rellena las columnas de una lista hasta la misma longitud con cadenas vacías.
pad_columns <- function(cols) {
    n <- max(lengths(cols))
    as.data.frame(lapply(cols, function(x) c(x, rep("", n - length(x)))), stringsAsFactors = FALSE)
}

write_kit <- function(cols, csv, txt_prefix) {
    utils::write.csv(pad_columns(cols), csv, row.names = FALSE, fileEncoding = "UTF-8")
    for (nm in names(cols))
        writeLines(cols[[nm]], file.path("docs", "examples", paste0(txt_prefix, "_", nm, ".txt")),
                   useBytes = TRUE)
}

dir.create(file.path("docs", "examples"), showWarnings = FALSE)

# --- AOT-SJT: one block per scenario, a blank line between blocks ---
aot <- utils::read.csv("data/itemsemanticlab_aot_sjt.csv", stringsAsFactors = FALSE, encoding = "UTF-8")
ids <- unique(aot$id)
blocks <- lapply(ids, function(id) {
    sc <- aot[aot$id == id & aot$part == "scenario", ]
    op <- aot[aot$id == id & aot$part == "option", ]
    c(id, paste("SCENARIO:", sc$text), sprintf("%s [%s]: %s", op$option, op$level, op$text))
})
aot_items <- head(unlist(lapply(blocks, function(b) c(b, ""))), -1)
facet_of <- tapply(aot$facet, aot$id, `[`, 1)
aot_factors <- vapply(names(aot_definitions), function(f)
    paste0(f, ": ", paste(ids[facet_of[ids] == f], collapse = ", ")), "")
write_kit(list(item_texts = aot_items,
               construct_definitions = paste0(names(aot_definitions), ": ", aot_definitions),
               semantic_factors = unname(aot_factors)),
          "data/itemsemanticlab_aot_sjt_boxes.csv", "aot-sjt")

# --- BFI-25: one line per item, the reversed items by name ---
bfi <- utils::read.csv("data/itemsemanticlab_bfi_items.csv", stringsAsFactors = FALSE, encoding = "UTF-8")
# The dictionary keys the fifth trait as Emotional Stability; the box here is Neuroticism, so its
# five items are worded in the direction of the construct and only the other seven are reversed.
# ES: El diccionario puntúa el quinto rasgo como Estabilidad emocional; aquí la caja es Neuroticismo,
# así que sus cinco ítems van en la dirección del constructo y solo los otros siete son inversos.
keyed_neg <- ifelse(bfi$factor == "Emotional Stability", -bfi$keying, bfi$keying) < 0
write_kit(list(item_texts = paste0(bfi$id, ": ", bfi$text),
               construct_definitions = paste0(names(bfi_definitions), ": ", bfi_definitions),
               negatively_worded_items = bfi$id[keyed_neg]),
          "data/itemsemanticlab_bfi_boxes.csv", "bfi-25")
