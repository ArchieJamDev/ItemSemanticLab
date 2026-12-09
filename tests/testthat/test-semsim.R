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

test_that("an own model without a file says what to do and computes nothing", {
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "custom", run = TRUE)
    expect_match(as.data.frame(res$status)$state, "Choose the .gguf file")
})

test_that("the included model is in the module, in pieces small enough for GitHub", {
    models <- ItemSemanticLab:::.is_models_table()
    dir <- ItemSemanticLab:::.is_bundled_dir()
    for (f in models$file) {
        parts <- list.files(dir, pattern = paste0("^", gsub(".", "\\.", f, fixed = TRUE), "\\.part[0-9]+$"), full.names = TRUE)
        expect_gte(length(parts), 1)
        expect_true(all(file.size(parts) < 100 * 1024^2))
    }
})

test_that("an analysis saved with a model that left the list opens with the included model", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    ns <- asNamespace("ItemSemanticLab")
    options <- ns$semsimOptions$new(itemsText = items, run = FALSE)
    # jamovi hands over the saved values as they are (1.0.4 offered minilm, labse and bgem3)
    saved_model <- options$option("model"); saved_model$value <- "labse"
    saved_second <- options$option("compareModel"); saved_second$value <- "minilm"
    analysis <- ns$semsimClass$new(options = options, data = data.frame())
    expect_error(analysis$init(), NA)
    analysis$run()
    expect_equal(analysis$options$model, "e5small")
    expect_equal(analysis$options$compareModel, "none")
    expect_equal(as.data.frame(analysis$results$status)$model, "multilingual-e5-small")
    notices <- Filter(function(x) inherits(x, "Notice"), analysis$results$items)
    expect_true(any(vapply(notices, function(n) grepl("labse, minilm", n$content, fixed = TRUE), logical(1))))
})
