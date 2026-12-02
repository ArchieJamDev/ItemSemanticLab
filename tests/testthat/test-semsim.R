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

test_that("a model that is not in the cache is reported and nothing is computed", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small",
                                   allowDownload = FALSE, run = TRUE)
    status <- as.data.frame(res$status)
    expect_match(status$state, "Not downloaded")
    # .init() lays out the items of the matrix; no similarity is computed.
    sim <- as.data.frame(res$sim)
    expect_equal(sim$item, c("a", "b", "c"))
    expect_true(all(is.na(sim[setdiff(names(sim), "item")])))
})

test_that("the status table names the chosen model", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "labse",
                                   allowDownload = FALSE, run = FALSE)
    expect_equal(as.data.frame(res$status)$model, "LaBSE")
})

test_that("every model of the catalog has a download address in the models repository", {
    models <- ItemSemanticLab:::.is_models_table()
    expect_false(anyNA(models$url))
    expect_true(all(startsWith(models$url, "https://github.com/ArchieJamDev/ItemSemanticLab-models/releases/download/")))
    expect_equal(basename(models$url), models$file)
})
