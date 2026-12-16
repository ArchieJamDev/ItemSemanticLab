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

test_that("the fixed texts are in the help panel: no option turns them on in the results", {
    # jamovi accepts in the results only notes written from the data, the Method paragraph
    # and keys of codes; the explanation that is the same with any data is in the help panel.
    # ES: jamovi solo acepta en los resultados notas escritas con los datos, el párrafo de
    # Método y claves de códigos; la explicación igual con cualquier dato está en la ayuda.
    opts <- ItemSemanticLab:::semsimOptions$new()
    expect_null(tryCatch(opts$option("showReadingNotes"), error = function(e) NULL))
    expect_null(tryCatch(opts$option("showModelsInfo"), error = function(e) NULL))
    # Nor the general guides ("How to read ...", "About your choices"): the report only
    # holds text that changes when the data change (Archie, 2026-12-16).
    # ES: Tampoco las guías generales: el informe solo tiene texto que cambia si cambian
    # los datos (Archie, 2026-12-16).
    expect_null(tryCatch(opts$option("showGuides"), error = function(e) NULL))
    expect_null(tryCatch(opts$option("showChoicesGuide"), error = function(e) NULL))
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
