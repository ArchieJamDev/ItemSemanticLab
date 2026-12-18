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
# ItemSemanticLab - edge cases of the Semantic Similarity analysis that do not
# need a model file.
# ES: Casos límite del análisis de Similitud semántica que no necesitan un
# archivo de modelo.
# -----------------------------------------------------------------------------

items <- paste(c("a: I feel hopeful.", "b: I feel confident.", "c: I am tired."), collapse = "\n")

test_that("without the button nothing is computed, and the table shows the items", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small", run = FALSE)
    status <- as.data.frame(res$status)
    expect_equal(status$model, "multilingual-e5-small")
    expect_match(status$state, "Ready")
    # .init() lays out the items of the matrix; no similarity is computed.
    sim <- as.data.frame(res$sim)
    expect_equal(sim$item, c("a", "b", "c"))
    expect_true(all(is.na(sim[setdiff(names(sim), "item")])))
})

test_that("the module offers only the included model: no file of the user, no second model", {
    opts <- ItemSemanticLab:::semsimOptions$new()
    expect_null(tryCatch(opts$option("customFile"), error = function(e) NULL))
    expect_null(tryCatch(opts$option("compareModel"), error = function(e) NULL))
})

test_that("the old reading notes and models table are gone, and the help page keeps the explanations", {
    # The teaching texts are back in the results as separate guides (see the next test);
    # the reading notes inside the tables and the table of the models are not, and the help
    # page (jamovi/docs/semsim.md) keeps the same explanations for jamovi's help panel.
    # ES: Los textos didácticos volvieron a los resultados como guías separadas; las notas
    # de lectura dentro de las tablas y la tabla de modelos no, y la página de ayuda
    # conserva las mismas explicaciones para el panel de ayuda de jamovi.
    opts <- ItemSemanticLab:::semsimOptions$new()
    expect_null(tryCatch(opts$option("showReadingNotes"), error = function(e) NULL))
    expect_null(tryCatch(opts$option("showModelsInfo"), error = function(e) NULL))
    res <- ItemSemanticLab:::semsimResults$new(options = opts)
    expect_null(tryCatch(res$modelsInfo, error = function(e) NULL))
    help <- testthat::test_path("..", "..", "jamovi", "docs", "semsim.md")
    skip_if_not(file.exists(help), "the help page is only in the source tree")
    text <- paste(readLines(help, encoding = "UTF-8"), collapse = " ")
    for (moved in c("SRMR of .08 or less", "2000 permutations", "Check that each text is next to its variable",
                    "no text leaves your computer", "root mean square of its residuals",
                    "numbered in the order of the analysis", "a branch that mixes factors",
                    "a clue about the wording", "suggests local dependence", "512 tokens"))
        expect_match(text, moved, fixed = TRUE, info = moved)
})

test_that("the teaching guides are off by default, headed as guides, and can be turned on", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    ns <- asNamespace("ItemSemanticLab")
    tr <- function(x) x
    # Every guide has a title and three to five points, and a result of its own.
    # ES: Cada guía tiene título y de tres a cinco puntos, y un resultado propio.
    opts <- ns$semsimOptions$new()
    res <- ns$semsimResults$new(options = opts)
    for (key in c("intro", ns$.IS_GUIDES)) {
        g <- ns$.is_guide_text(key, tr)
        expect_true(nzchar(g$title), info = key)
        expect_true(length(g$items) >= 3 && length(g$items) <= 5, info = key)
    }
    for (name in c("intro", "choicesGuide", names(ns$.IS_GUIDES)))
        expect_false(is.null(tryCatch(res[[name]], error = function(e) NULL)), info = name)
    expect_false(opts$showGuides)
    expect_false(opts$showChoicesGuide)
    # Turned on, the introduction, the guides and "About your choices" are filled
    # in as native Text results (Markdown, no HTML), each titled "Guide: ...".
    # ES: Activadas, se llenan la introducción, las guías y «Acerca de sus
    # elecciones» como resultados Text nativos (Markdown, sin HTML), cada una con el
    # título «Guía: ...».
    r <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small", run = FALSE,
                                 showGuides = TRUE, showChoicesGuide = TRUE)
    intro <- r$intro$content
    expect_equal(r$intro$title, "Guide: What this analysis does")
    expect_true(inherits(r$intro, "Text"))
    expect_false(grepl("<", intro, fixed = TRUE))
    expect_match(intro, "^- ", perl = TRUE)
    expect_equal(r$guidePairs$title, "Guide: How to read the pairs")
    # Before the button the summary shows the items, so its guide is shown; the pairs
    # have no rows yet, so their table and its guide are hidden (no empty tables).
    # ES: Antes del botón el resumen muestra los ítems, así que su guía se ve; los pares
    # aún no tienen filas, así que su tabla y su guía se ocultan.
    expect_true(r$guideSummary$visible)
    expect_false(r$pairs$visible)
    expect_false(r$guidePairs$visible)
    choices <- r$choicesGuide$content
    expect_equal(r$choicesGuide$title, "Guide: About your choices")
    expect_false(grepl("<", choices, fixed = TRUE))
    expect_false(grepl("not part of", paste(intro, choices), fixed = TRUE))
    expect_match(choices, "Model: multilingual-e5-small.", fixed = TRUE)
    expect_match(choices, "Cutoff: none set.", fixed = TRUE)
    expect_match(choices, "no variables (texts only)", fixed = TRUE)
    # The guides of tables that are off, and of the definitions and NLI without
    # definitions, are not shown.
    # ES: No se muestran las guías de tablas apagadas, ni las de definiciones y NLI sin
    # definiciones.
    expect_false(r$guideResiduals$visible)
    expect_false(r$guideAnchors$visible)
    expect_false(r$guideNli$visible)
    # With the defaults (off), nothing of them is shown.
    # ES: Con los valores por defecto (apagadas), no se muestra nada de ellas.
    r0 <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small", run = FALSE)
    for (name in c("intro", "choicesGuide", names(ns$.IS_GUIDES)))
        expect_false(r0[[name]]$visible, info = name)
})

test_that("the text of a guide is escaped for Markdown", {
    md <- ItemSemanticLab:::.is_guide_md(items = c("x < y", "a *b* [c]"), paragraphs = "1. one",
                                         pairs = list(c("Head:", "body_text")))
    expect_equal(md, "1\\. one\n\n**Head:** body\\_text\n\n- x &lt; y\n- a \\*b\\* \\[c\\]")
})

test_that("every text of the guides has its Spanish translation, in usted", {
    po_file <- testthat::test_path("..", "..", "jamovi", "i18n", "es.po")
    src <- testthat::test_path("..", "..", "R", "texts.R")
    skip_if_not(file.exists(po_file) && file.exists(src), "the catalog is only in the source tree")
    po <- paste(readLines(po_file, encoding = "UTF-8"), collapse = "\n")
    code <- paste(readLines(src, encoding = "UTF-8"), collapse = "\n")
    code <- substring(code, regexpr(".is_guide_text <- function", code, fixed = TRUE))
    ids <- regmatches(code, gregexpr('\\.\\("([^"\\\\]|\\\\.)*"\\)', code))[[1]]
    ids <- unique(substring(ids, 4, nchar(ids) - 2))
    expect_gt(length(ids), 100)
    for (id in ids)
        expect_true(grepl(paste0("msgid \"", id, "\""), po, fixed = TRUE), info = id)
    # No voseo and no tuteo in the new translations.
    # ES: Sin voseo ni tuteo en las traducciones nuevas.
    tail_po <- substring(po, regexpr("msgid \"What this analysis does\"", po, fixed = TRUE))
    expect_false(grepl("\\b(tus|tú|vos|elegí|fijaste|elegiste|revisá|mirá)\\b", tail_po, perl = TRUE))
})

test_that("the included model is in the module as one GGUF file under 100 MB", {
    models <- ItemSemanticLab:::.is_models_table()
    dir <- ItemSemanticLab:::.is_bundled_dir()
    for (f in models$file) {
        path <- file.path(dir, f)
        expect_true(file.exists(path))
        expect_lt(file.size(path), 100e6)        # jamovi library and GitHub: under 100 MB
        expect_equal(length(list.files(dir, pattern = "\\.part[0-9]+$")), 0)
    }
})

test_that("a saved model value that left the list is not rewritten: jmvcore rejects it", {
    # The values removed from the list (minilm, labse, bgem3 in 1.0.5, custom after 1.2.0) were
    # never in the jamovi library, so they are not migrated through jmvcore's private fields.
    ns <- asNamespace("ItemSemanticLab")
    expect_false(exists(".is_migrate_options", envir = ns, inherits = FALSE))
    for (old in c("labse", "custom")) {
        options <- ns$semsimOptions$new(itemsText = items, run = FALSE)
        saved_model <- options$option("model"); saved_model$value <- old
        analysis <- ns$semsimClass$new(options = options, data = data.frame())
        expect_error(analysis$run(), "must be one of")
    }
})

test_that("every plot is cleared by the options its state and its drawing come from", {
    skip_if_not_installed("yaml")
    file <- testthat::test_path("..", "..", "jamovi", "semsim.r.yaml")
    skip_if_not(file.exists(file), "the results definition is only in the source tree")
    lines <- readLines(file, encoding = "UTF-8")
    r <- yaml::yaml.load(paste(lines[-seq_len(match("---", lines))], collapse = "\n"))
    items_r <- stats::setNames(r$items, vapply(r$items, `[[`, "", "name"))
    expect_true(all(c("orderByClusters", "factors") %in% unlist(items_r$heatmap$clearWith)))
    expect_true(all(c("cutoffType", "cutoffValue") %in% unlist(items_r$simResidualPlot$clearWith)))
    # The cache of the matrices lives in a result that no display option clears.
    expect_setequal(unlist(items_r$status$clearWith), c("model", "prefix"))
})

test_that("each table gets a short note, and the notes about the result appear only when they apply", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    ns <- asNamespace("ItemSemanticLab")
    labels <- sprintf("i%02d", 1:12)
    factor <- rep(c("A", "B", "C"), each = 4)
    texts <- paste("text", labels)
    # Pairs within a factor are alike; i01 is unlike every item; i04 and i05 (different
    # factors) are the most alike pair.
    S <- outer(factor, factor, function(a, b) ifelse(a == b, 0.80, 0.60))
    S[1, ] <- S[, 1] <- 0.30
    S[4, 5] <- S[5, 4] <- 0.95
    diag(S) <- 1
    options <- ns$semsimOptions$new(itemsText = paste(labels, texts, sep = ". ", collapse = "\n"), run = FALSE, seed = 1)
    an <- ns$semsimClass$new(options = options, data = data.frame())
    an$init()
    p <- an$.__enclos_env__$private
    tr <- function(x) x
    notes <- function(tbl) vapply(tbl$.__enclos_env__$private$.notes, function(n) n$note, "")
    p$.fillSim(S, labels, tr)
    p$.fillSummary(S, labels, factor, texts, tr)
    expect_match(notes(an$results$summary)[["least"]], "^i01 is the item least like the rest")
    p$.fillPairs(S, labels, factor, texts, 0.7, tr)
    expect_match(notes(an$results$pairs)[["top"]], "i04 – i05 (0.950), joins items of different factors", fixed = TRUE)
    wb <- p$.fillWithinBetween(S, factor, tr)
    expect_match(notes(an$results$withinBetween)[["read"]], "more alike within the factors", fixed = TRUE)
    # Nothing flagged, nothing said about the result.
    S2 <- outer(factor, factor, function(a, b) ifelse(a == b, 0.80, 0.60)); diag(S2) <- 1
    an2 <- ns$semsimClass$new(options = options, data = data.frame())
    an2$init()
    an2$.__enclos_env__$private$.fillSummary(S2, labels, factor, texts, tr)
    expect_false("least" %in% names(notes(an2$results$summary)))
    an2$.__enclos_env__$private$.fillPairs(S2, labels, factor, texts, 0.7, tr)
    expect_false("top" %in% names(notes(an2$results$pairs)))
    # The fixed notes on how to read a table are in the help panel, never in the results;
    # the notes written from the results are.
    # ES: Las notas fijas sobre cómo leer una tabla están en el panel de ayuda, nunca en los
    # resultados; las notas escritas con los resultados sí.
    an2$.__enclos_env__$private$.fillSim(S2, labels, tr)
    expect_false("how" %in% names(notes(an2$results$sim)))
    expect_false("shared" %in% names(notes(an2$results$pairs)))
    an2$.__enclos_env__$private$.fillWithinBetween(S2, factor, tr)
    expect_false("test" %in% names(notes(an2$results$withinBetween)))
    expect_true("read" %in% names(notes(an2$results$withinBetween)))
    for (tbl in list(an$results$sim, an$results$summary, an$results$pairs, an$results$withinBetween))
        expect_false(any(c("how", "shared", "test", "atypical") %in% names(notes(tbl))))
    # Every note is at most two sentences.
    all_notes <- c(notes(an$results$sim), notes(an$results$summary), notes(an$results$pairs), notes(an$results$withinBetween))
    expect_true(all(lengths(gregexpr("[.!?](\\s|$)", all_notes)) <= 3))
})

# Every visible result of a run, with what makes it empty (a table without rows, a plot
# without its data, a text without content).
# ES: Cada resultado visible de una ejecución, con lo que lo deja vacío.
visible_empty <- function(group) {
    out <- character()
    for (item in group$items) {
        if (!isTRUE(item$visible) || inherits(item, "Notice"))
            next
        if (inherits(item, "Array") || inherits(item, "Group"))
            out <- c(out, visible_empty(item))
        else if (inherits(item, "Table") && item$rowCount == 0)
            out <- c(out, item$name)
        else if (inherits(item, "Image") && is.null(item$state))
            out <- c(out, item$name)
        else if ((inherits(item, "Html") || inherits(item, "Text") || inherits(item, "Preformatted")) &&
                 !nzchar(paste(item$content, collapse = "")))
            out <- c(out, item$name)
    }
    out
}

test_that("no empty tables: without items only the model status is shown", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = "", model = "e5small", run = FALSE,
                                   showKeySummary = TRUE, showGuides = TRUE, showChoicesGuide = TRUE)
    expect_equal(visible_empty(res), character())
    for (nm in c("link", "sim", "summary", "pairs", "withinBetween", "groups", "heatmap",
                 "dendrogram", "keySummary", "guideSim", "guideSummary", "choicesGuide", "reproducibilityCode"))
        expect_false(res[[nm]]$visible, info = nm)
    expect_true(res$status$visible)
    expect_true(res$intro$visible)
    # Scenario mode without scenarios, the same.
    # ES: Modo escenario sin escenarios, lo mismo.
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = "", model = "e5small", run = FALSE,
                                   scenarioMode = TRUE)
    expect_equal(visible_empty(res), character())
    expect_false(res$scenStems$visible)
})

test_that("no empty tables: a problem in the link shows only the link that explains it", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    d <- data.frame(a = 1:5, b = 5:1, c = c(1, 3, 2, 5, 4))
    res <- ItemSemanticLab::semsim(data = d, factors = list(list(label = "F", vars = c("a", "b", "c"))),
                                   itemsText = paste(c("x: I feel hopeful.", "y: I feel confident.", "z: I am tired."), collapse = "\n"),
                                   model = "e5small", run = FALSE)
    expect_true(res$link$visible)
    expect_equal(visible_empty(res), character())
    expect_false(res$sim$visible)
    expect_false(res$summary$visible)
})

test_that("no empty tables: without factors or data the tables that need them are hidden, with a note", {
    skip_if_not_installed("edgemodelr")
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    six <- paste(c("a: I feel hopeful.", "b: I feel confident.", "c: I am tired.",
                   "d: I sleep badly.", "e: I enjoy parties.", "f: I talk to strangers."), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = six, model = "e5small", run = TRUE,
                                   showResiduals = TRUE, showDif = TRUE, showSfa = TRUE, showGuides = TRUE)
    expect_equal(visible_empty(res), character())
    for (nm in c("withinBetween", "guideWithin", "residualFit", "residualLink", "residualPairs",
                 "guideResiduals", "dif", "guideDif", "sfaFit", "sfaEigen", "guideSfa"))
        expect_false(res[[nm]]$visible, info = nm)
    for (nm in c("link", "sim", "summary", "pairs", "groups", "heatmap", "dendrogram"))
        expect_true(res[[nm]]$visible, info = nm)
    notes <- paste(vapply(res$status$notes, function(n) n$note, character(1)), collapse = " ")
    expect_match(notes, "needs the variables of the data set", fixed = TRUE)
    expect_match(notes, "semantic factor analysis needs factors", fixed = TRUE)
    # No factor was declared, so the comparison within and between factors is not missed.
    # ES: No se declaró ningún factor, así que no se echa en falta la comparación.
    expect_false(grepl("within and between factors needs", notes, fixed = TRUE))
})
