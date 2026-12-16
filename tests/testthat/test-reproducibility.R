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
# ItemSemanticLab - tests of the reproducibility record, the palette and the
# notices of the packages.
# ES: Pruebas del registro de reproducibilidad, la paleta y los avisos de paquetes.
# -----------------------------------------------------------------------------

repro_opts <- list(itemScale = "ordinal", residualCut = 0.1, showResiduals = TRUE, showDif = TRUE,
                   groupVar = "sex", showFittedDiagram = FALSE, showSimResidual = FALSE)

test_that("the equivalent R code is valid R and names what the run did", {
    labels <- c("a1", "a2", "b1", "b2")
    texts <- c("I feel hopeful.", "I feel \"confident\".", "I am tired.", "I sleep badly.")
    models <- list(list(path = "C:/models/e5.gguf", prefix = "query: "))
    code <- ItemSemanticLab:::.is_repro_code(labels, texts, c("A", "A", "B", "B"), models,
                                              cutoff = 0.88, seed = 1234L, opt = repro_opts)
    expect_silent(parse(text = paste(code, collapse = "\n")))
    joined <- paste(code, collapse = "\n")
    expect_match(joined, "edge_load_model", fixed = TRUE)
    expect_match(joined, "S <- similarity(\"C:/models/e5.gguf\", \"query: \")", fixed = TRUE)
    expect_match(joined, "set.seed(1234)", fixed = TRUE)
    expect_match(joined, "WLSMV", fixed = TRUE)
    expect_match(joined, "MASS::polr", fixed = TRUE)
    expect_match(joined, "F1 =~ a1 + a2", fixed = TRUE)
    # the quotes of a text are escaped, so the code still runs
    expect_match(joined, "\\\"confident\\\"", fixed = TRUE)
})

test_that("the equivalent R code leaves out what the run did not do", {
    code <- ItemSemanticLab:::.is_repro_code(c("a", "b", "c"), c("x", "y", "z"), rep(NA_character_, 3),
                                              list(list(path = "m.gguf", prefix = "")), cutoff = NA_real_,
                                              seed = 1L, opt = list(itemScale = "ordinal", residualCut = 0.1))
    joined <- paste(code, collapse = "\n")
    expect_false(grepl("lavaan", joined, fixed = TRUE))
    expect_false(grepl("polr", joined, fixed = TRUE))
    expect_false(grepl("S2", joined, fixed = TRUE))
    expect_silent(parse(text = joined))
})

test_that("the palette follows the one chosen in jamovi and has a line variant", {
    fill <- ItemSemanticLab:::.is_global_palette(2, list(palette = "spss"))
    line <- ItemSemanticLab:::.is_global_palette(2, list(palette = "spss"), type = "color")
    default <- ItemSemanticLab:::.is_global_palette(2)
    expect_length(fill, 2)
    expect_false(identical(fill, default))
    expect_false(identical(fill, line))
    expect_identical(ItemSemanticLab:::.is_global_palette(2, NULL), default)
})

test_that("the warnings of the packages are collected for the notices", {
    skip_if_not_installed("lavaan")
    d <- data.frame(a1 = c(1, 2, 3, 4), a2 = c(1, 2, 3, 4))[rep(1:4, 10), ]
    d$b1 <- d$a1; d$b2 <- d$a2
    res <- tryCatch(ItemSemanticLab:::.is_cfa_residuals(d, names(d), c("A", "A", "B", "B")),
                    error = function(e) e)
    expect_true(inherits(res, "error") || is.character(res$warnings))
})

test_that("the Method paragraph tells what the run did and nothing else", {
    lang <- function(x) x
    base <- list(n = 12, model = "multilingual-e5-small", dim = 384L, edgemodelr = "0.7.0", prefix = "query: ",
                 cutoff = NA_real_, cutoff_type = "cosine", cutoff_value = 0, seed = 1234L, wb = NULL,
                 cfa = NULL, dif_group = NULL)
    plain <- ItemSemanticLab:::.is_method_text(lang, base)
    expect_match(plain, "12 items", fixed = TRUE)
    expect_match(plain, "without a cutoff", fixed = TRUE)
    expect_false(grepl("lavaan", plain, fixed = TRUE))
    full <- base
    full$cutoff <- 0.88
    full$wb <- list(within = 0.873, between = 0.856, p = 0.007)
    full$cfa <- list(n = 300, factors = 4, scale = "ordinal", lavaan = "0.6-19", rho = 0.07, p = 0.282)
    full$dif_group <- "sex"
    text <- ItemSemanticLab:::.is_method_text(lang, full)
    expect_match(text, "cosine cutoff of 0.88", fixed = TRUE)
    expect_match(text, "p = .007", fixed = TRUE)
    expect_false(grepl("agreement between", text, fixed = TRUE))
    expect_match(text, "WLSMV", fixed = TRUE)
    expect_match(text, "by sex", fixed = TRUE)
})

test_that("the equivalent R code names the model files as path/to/<file>, never a folder of the computer", {
    expect_equal(ItemSemanticLab:::.is_code_path("C:/Users/someone/AppData/models/e5.gguf"), "path/to/e5.gguf")
    models <- list(list(path = ItemSemanticLab:::.is_code_path("/home/someone/R/models/e5.gguf"),
                        prefix = "query: ", sha256 = "abc123"))
    code <- ItemSemanticLab:::.is_repro_code(c("a", "b"), c("x", "y"), rep(NA_character_, 2), models,
                                              cutoff = NA_real_, seed = 1L,
                                              opt = list(itemScale = "ordinal", residualCut = 0.1))
    joined <- paste(code, collapse = "\n")
    expect_silent(parse(text = joined))
    expect_match(joined, "S <- similarity(\"path/to/e5.gguf\", \"query: \")", fixed = TRUE)
    expect_match(joined, "digest::digest(file = \"path/to/e5.gguf\", algo = \"sha256\") == \"abc123\"", fixed = TRUE)
    expect_false(grepl("someone", joined, fixed = TRUE))
})
