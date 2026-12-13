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
# ItemSemanticLab - the interpretation that depends on the data (key findings and
# applied interpretation): every sentence comes from the results of the run.
# ES: La interpretación que depende de los datos: cada oración sale de los
# resultados de la ejecución.
# -----------------------------------------------------------------------------

lang <- local({ e <- new.env(); e$tr <- function(x) x; e })
S <- matrix(c(1, .9, .2, .1,
              .9, 1, .3, .2,
              .2, .3, 1, .4,
              .1, .2, .4, 1), 4, dimnames = list(letters[1:4], letters[1:4]))
idx <- which(lower.tri(S), arr.ind = TRUE)
base <- list(n = 4L, model = list(name = "M"), model2 = NULL, sims = S[idx],
             pair = function(k) c(letters[idx[k, 2]], letters[idx[k, 1]]),
             hi = which.max(S[idx]), lo = which.min(S[idx]), atypical = character(0),
             groups = list(list(items = c("a", "b"), complete = TRUE)),
             cutoff = 0.8, cutoff_type = "cosine", cutoff_value = 0.8,
             wb = NULL, cmp = NULL, sfa = NULL, psy = list())

test_that("the key findings name the results of the run and nothing generic", {
    md <- ItemSemanticLab:::.is_key_findings(lang, base)
    expect_match(md, "**Findings**", fixed = TRUE)
    expect_match(md, "The most similar pair is a and b (cosine 0.90).", fixed = TRUE)
    expect_match(md, "1 of the 6 pairs reach it", fixed = TRUE)
    expect_match(md, "Candidates for redundancy (every pair of the group reaches the cutoff): a + b.", fixed = TRUE)
    expect_match(md, "With fewer than 10 items", fixed = TRUE)
    # The fixed warning about reversed items is in the help panel, not in the report.
    expect_false(grepl("Similarity is not agreement", md, fixed = TRUE))
})

test_that("the applied interpretation is short and names items", {
    md <- ItemSemanticLab:::.is_applied_interpretation(lang, base)
    expect_match(md, "least similar wording is a and d (0.10)", fixed = TRUE)
    expect_match(md, "(a + b)", fixed = TRUE)
    expect_false(grepl("What to do now", md, fixed = TRUE))
    no_cut <- modifyList(base, list(cutoff = NA_real_, groups = list()))
    expect_false(grepl("groups of items", ItemSemanticLab:::.is_applied_interpretation(lang, no_cut), fixed = TRUE))
})

test_that("each block can be turned off", {
    skip_if_not_installed("edgemodelr")
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    items <- paste(c("a: I feel hopeful.", "b: I feel confident.", "c: I am tired."), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small", run = FALSE,
                                   showKeySummary = FALSE, showInterpretation = FALSE, showMethod = FALSE)
    expect_false(res$keySummary$visible)
    expect_false(res$interpretation$visible)
    expect_false(res$method$visible)
})
