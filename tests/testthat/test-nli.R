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
# ItemSemanticLab - membership judgement by natural language inference (R/nli.R).
# The items and definitions are written for these tests.
# ES: Juicio de pertenencia por inferencia en lenguaje natural. Los ítems y las
# definiciones se escribieron para estas pruebas.
# -----------------------------------------------------------------------------

defs <- data.frame(factor = c("Anxiety", "Sociability", "Order"),
                   text = c("Feeling nervous or worried in social situations.",
                            "Enjoying the company of other people.",
                            "Keeping things tidy and planned."),
                   stringsAsFactors = FALSE)

test_that("the hypotheses follow the chosen form and the language of the items", {
    expect_equal(ItemSemanticLab:::.is_nli_hypotheses(defs, "definition"), defs$text)
    expect_equal(ItemSemanticLab:::.is_nli_hypotheses(defs[1, ], "label", lang = "en"),
                 "This item measures Anxiety.")
    expect_equal(ItemSemanticLab:::.is_nli_hypotheses(defs[1, ], "label", lang = "es"),
                 "Este ítem mide Anxiety.")
    # Any other language, or an unknown one, gets the English sentence.
    expect_equal(ItemSemanticLab:::.is_nli_hypotheses(defs[1, ], "label", lang = NA),
                 "This item measures Anxiety.")
})

test_that("the prefilter keeps the own definition and the closest other ones", {
    D <- rbind(c(0.9, 0.5, 0.8),   # item of Anxiety: Order is closer than Sociability
               c(0.4, 0.9, 0.7),   # item of Sociability
               c(0.6, 0.7, 0.3))   # item without a factor
    factor <- c("Anxiety", "Sociability", NA)
    p <- ItemSemanticLab:::.is_nli_pairs(D, factor, defs$factor, others = 1)
    expect_equal(p$def[p$item == 1], c(1, 3))
    expect_equal(p$own[p$item == 1], c(TRUE, FALSE))
    expect_equal(p$def[p$item == 2], c(2, 3))
    # Without its own definition an item gets one more of the closest.
    expect_equal(p$def[p$item == 3], c(1, 2))
    expect_false(any(p$own[p$item == 3]))
    # 0, or as many as there are, keeps every definition.
    expect_equal(nrow(ItemSemanticLab:::.is_nli_pairs(D, factor, defs$factor, others = 0)), 9)
    expect_equal(nrow(ItemSemanticLab:::.is_nli_pairs(D, factor, defs$factor, others = 5)), 9)
})

test_that("the classification head gives probabilities in the order entailment, neutral, contradiction", {
    head <- list(dense_W = diag(2), dense_b = c(0, 0),
                 out_W = rbind(c(0, 0), c(5, 0), c(0, 5)), out_b = c(0, 0, 0),
                 labels = c("contradiction", "entailment", "neutral"))
    P <- ItemSemanticLab:::.is_nli_probs(rbind(c(3, 0), c(0, 3)), head)
    expect_equal(colnames(P), c("entailment", "neutral", "contradiction"))
    expect_equal(unname(rowSums(P)), c(1, 1))
    expect_equal(unname(max.col(P)), c(1, 2))
})

test_that("the fit reads the own definition, the most probable other one and the flags", {
    pairs <- data.frame(item = c(1, 1, 2, 2, 3, 3), def = c(1, 2, 1, 2, 1, 2),
                        own = c(TRUE, FALSE, FALSE, TRUE, TRUE, FALSE))
    P <- rbind(c(0.80, 0.15, 0.05), c(0.10, 0.80, 0.10),   # item 1: its own first
               c(0.60, 0.30, 0.10), c(0.20, 0.70, 0.10),   # item 2: the other first
               c(0.02, 0.18, 0.80), c(0.05, 0.90, 0.05))   # item 3: contradicts its own
    colnames(P) <- c("entailment", "neutral", "contradiction")
    texts <- c("I feel nervous in social situations.", "I like parties.", "I am never nervous.")
    hyps <- defs$text[1:2]
    fit <- ItemSemanticLab:::.is_nli_fit(pairs, P, c("Anxiety", "Sociability", "Anxiety"),
                                        defs$factor[1:2], texts, hyps, contradiction = 0.5)
    expect_equal(fit$table$ent, c(0.80, 0.20, 0.02))
    expect_equal(fit$table$other, c("Sociability", "Anxiety", "Sociability"))
    expect_equal(fit$table$margin, c(0.70, -0.40, -0.03))
    expect_equal(fit$contradict, 3)
    expect_equal(fit$other_first, c(2, 3))
    expect_equal(fit$agree, 1 / 3)
    # Item 1 shares "nervous", "social" and "situations" with its hypothesis.
    expect_equal(fit$overlap, 1)
    expect_match(fit$table$shared[1], "nervous")
})

test_that("with facets each facet is a hypothesis and the facet implied most stands for the definition", {
    fdefs <- data.frame(factor = c("Anxiety", "Sociability"),
                        text = c("Feeling nervous in social situations; worrying about the future; tension in the body.",
                                 "Enjoying the company of other people."),
                        stringsAsFactors = FALSE)
    units <- ItemSemanticLab:::.is_nli_units(fdefs, "facet")
    expect_equal(units$def, c(1, 1, 1, 2))
    expect_equal(units$facet, c(1, 2, 3, 1))
    expect_equal(units$text[2], "worrying about the future")
    # Other forms keep one hypothesis per definition.
    expect_equal(ItemSemanticLab:::.is_nli_units(fdefs, "definition")$text, fdefs$text)

    # Item 1 is judged with both definitions; the facets kept are the closest to it.
    pairs <- data.frame(item = c(1, 1), def = c(1, 2), own = c(TRUE, FALSE))
    Fc <- matrix(c(0.9, 0.6, 0.8, 0.7), ncol = 1)       # facets by items
    ex <- ItemSemanticLab:::.is_nli_expand(pairs, units, Fc, per_def = 2)
    expect_equal(ex$unit[ex$pair == 1], c(1, 3))        # facets 1 and 3 of Anxiety
    expect_equal(ex$unit[ex$pair == 2], 4)              # the only facet of Sociability
    expect_equal(nrow(ItemSemanticLab:::.is_nli_expand(pairs, units, Fc, per_def = 0)), 4)

    Pu <- rbind(c(0.30, 0.60, 0.10),   # facet 1: neutral
                c(0.05, 0.25, 0.70),   # facet 3: contradicted
                c(0.20, 0.70, 0.10))   # Sociability
    colnames(Pu) <- c("entailment", "neutral", "contradiction")
    col <- ItemSemanticLab:::.is_nli_collapse(pairs, units, ex, Pu)
    expect_equal(unname(col$P[1, ]), c(0.30, 0.60, 0.10))
    expect_equal(col$pairs$facet[1], 1)
    expect_equal(col$pairs$con_max[1], 0.70)
    expect_equal(col$pairs$con_facet[1], 3)
    fit <- ItemSemanticLab:::.is_nli_fit(col$pairs, col$P, "Anxiety", fdefs$factor,
                                        "I stay calm when I think about tomorrow.", fdefs$text, 0.5)
    # Flagged because it contradicts facet 3, though it implies facet 1 most.
    expect_true(fit$table$contradicts[1])
    expect_equal(fit$table$facet[1], 1)
    expect_equal(fit$table$con_facet[1], 3)
    expect_equal(fit$table$ent[1], 0.30)
})

test_that("NLI and the embeddings are compared on the definitions judged", {
    pairs <- data.frame(item = c(1, 1, 2, 2), def = c(1, 2, 1, 2), own = c(TRUE, FALSE, FALSE, TRUE))
    P <- cbind(entailment = c(0.9, 0.1, 0.8, 0.2), neutral = 0, contradiction = 0)
    D <- rbind(c(0.9, 0.5), c(0.3, 0.8))
    expect_equal(ItemSemanticLab:::.is_nli_agree_embeddings(pairs, P, D, c("A", "B"), c("A", "B")), 0.5)
})

test_that("the catalog describes the included NLI model and its files are there", {
    m <- ItemSemanticLab:::.is_nli_model("mminilm12")
    expect_equal(m$license, "MIT")
    expect_equal(nchar(m$sha256), 64)
    dir <- ItemSemanticLab:::.is_bundled_dir()
    # One GGUF file under the 100 MB that the jamovi Library accepts, no pieces.
    # ES: Un solo archivo GGUF de menos de los 100 MB que acepta la biblioteca de jamovi.
    path <- file.path(dir, m$file)
    expect_true(file.exists(path))
    expect_lt(file.size(path), 100e6)
    expect_length(list.files(dir, pattern = "mnli-xnli.*\\.part[0-9]+$"), 0)
    head <- ItemSemanticLab:::.is_nli_head(m)
    expect_false(is.null(head))
    expect_equal(dim(head$dense_W), c(384L, 384L))
    expect_equal(dim(head$out_W), c(3L, 384L))
    expect_setequal(head$labels, c("entailment", "neutral", "contradiction"))
})

test_that("the progress bar says how many pairs are done", {
    html <- ItemSemanticLab:::.is_nli_progress_html(16, 64, identity)
    expect_match(html, "16 of 64 pairs (25 %)", fixed = TRUE)
    expect_match(html, "<progress max=\"64\" value=\"16\"", fixed = TRUE)
})

test_that("the method paragraph and the code describe the membership judgement", {
    txt <- ItemSemanticLab:::.is_method_text(identity, list(
        n = 3, model = "m", dim = 384, edgemodelr = "0.7.0", prefix = "", cutoff = NA_real_,
        cutoff_type = "cosine", cutoff_value = 0.8, seed = 1, wb = NULL, model2 = NULL,
        cfa = NULL, dif_group = NULL,
        nli = list(model = "multilingual-MiniLMv2-L12-mnli-xnli", pairs = 6, mode = "definition",
                   others = 1, cut = 0.5)))
    expect_match(txt, "natural language inference", fixed = TRUE)
    expect_match(txt, "the 1 closest other definitions", fixed = TRUE)
    expect_match(txt, "not evidence of validity", fixed = TRUE)
    code <- ItemSemanticLab:::.is_repro_code(c("a", "b"), c("I worry.", "I like parties."),
                                             c("Anxiety", "Sociability"),
                                             list(list(path = "m.gguf", prefix = "query: ", custom = FALSE)),
                                             NA_real_, 1L, list(nliOthers = 1), defs[1:2, ],
                                             nli = list(path = "nli.gguf", head = "head.rds", hyps = defs$text[1:2]))
    expect_true(any(grepl("readRDS(\"head.rds\")", code, fixed = TRUE)))
    expect_true(any(grepl("</s></s>", code, fixed = TRUE)))
    expect_true(any(grepl("others <- 1", code, fixed = TRUE)))
    expect_true(all(nzchar(deparse(parse(text = code)))))
    # With facets the code judges the closest facets and keeps the one implied most.
    units <- ItemSemanticLab:::.is_nli_units(defs[1:2, ], "facet")
    code <- ItemSemanticLab:::.is_repro_code(c("a", "b"), c("I worry.", "I like parties."),
                                             c("Anxiety", "Sociability"),
                                             list(list(path = "m.gguf", prefix = "query: ", custom = FALSE)),
                                             NA_real_, 1L, list(nliOthers = 1, nliHypothesis = "facet", nliFacets = 2),
                                             defs[1:2, ],
                                             nli = list(path = "nli.gguf", head = "head.rds", hyps = defs$text[1:2], units = units))
    expect_true(any(grepl("per_def <- 2", code, fixed = TRUE)))
    expect_true(any(grepl("Pu <- nli(", code, fixed = TRUE)))
    expect_true(all(nzchar(deparse(parse(text = code)))))
    txt <- ItemSemanticLab:::.is_method_text(identity, list(
        n = 3, model = "m", dim = 384, edgemodelr = "0.7.0", prefix = "", cutoff = NA_real_,
        cutoff_type = "cosine", cutoff_value = 0.8, seed = 1, wb = NULL, model2 = NULL,
        cfa = NULL, dif_group = NULL,
        nli = list(model = "m", pairs = 12, mode = "facet", facets = 2, others = 1, cut = 0.5)))
    expect_match(txt, "each facet of the definition, the 2 closest", fixed = TRUE)
})

test_that("with the option off nothing of NLI is shown", {
    skip_if_not_installed("edgemodelr")
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    items <- paste(c("a: I feel hopeful.", "b: I feel confident.", "c: I am tired."), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small", run = FALSE)
    expect_false(res$nliTable$visible)
    expect_false(res$nliProgress$visible)
})

test_that("the analysis judges the pairs after the button and reads a negation as a contradiction", {
    skip_if_not_installed("edgemodelr")
    skip_on_cran()
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    d <- data.frame(a1 = 1:5, a2 = c(2, 1, 3, 5, 4), s1 = c(5, 4, 3, 2, 1), s2 = c(4, 5, 2, 3, 1))
    factors <- list(list(label = "Anxiety", vars = c("a1", "a2")),
                    list(label = "Sociability", vars = c("s1", "s2")))
    items <- paste(c("a1: I feel nervous before speaking in front of a group.",
                     "a2: I never feel nervous before speaking in front of a group.",
                     "s1: I enjoy spending time with other people.",
                     "s2: I like going to parties with friends."), collapse = "\n")
    definitions <- paste(c("Anxiety: I feel nervous before speaking in front of a group.",
                           "Sociability: I enjoy being with other people."), collapse = "\n")
    args <- list(data = d, factors = factors, itemsText = items, definitionsText = definitions,
                 model = "e5small", nli = TRUE, nliOthers = 1)
    before <- do.call(ItemSemanticLab::semsim, c(args, run = FALSE))
    expect_true(before$nliTable$visible)
    after <- do.call(ItemSemanticLab::semsim, c(args, run = TRUE))
    tb <- after$nliTable$asDF
    expect_equal(nrow(tb), 4)
    expect_true(all(is.finite(tb$ent)))
    expect_equal(unname(tb$ent + tb$neu + tb$con), rep(1, 4), tolerance = 1e-6)
    # The item that repeats its definition implies it; its negation contradicts it.
    expect_gt(tb$ent[1], 0.9)
    expect_gt(tb$con[2], 0.9)
    expect_match(tb$flag[2], "Contradicts its own definition", fixed = TRUE)
    expect_equal(nrow(after$nliTable$state$P), 8)
    # Each definition here is one sentence, so one facet: the default reads it whole.
    expect_equal(unname(tb$facet), rep(1, 4))
    # The cautions that depend on the run are shown under the table and can be turned off.
    notes <- vapply(after$nliTable$notes, function(n) n$note, character(1))
    expect_true(any(grepl("^Read the [0-9]+ marked items", notes)))
    quiet <- do.call(ItemSemanticLab::semsim, c(args, nliCautions = FALSE, run = TRUE))
    notes <- vapply(quiet$nliTable$notes, function(n) n$note, character(1))
    expect_false(any(grepl("marked items", notes, fixed = TRUE)))
    expect_true(any(grepl("pairs judged", notes, fixed = TRUE)))
    expect_false(after$nliReversed$visible)
    # Declared reversed, a2 gets a table of its own with a reading in words.
    rev <- do.call(ItemSemanticLab::semsim, c(args, negItems = list(list("a2")), run = TRUE))
    expect_true(rev$nliReversed$visible)
    rt <- rev$nliReversed$asDF
    expect_equal(rt$item, "a2")
    expect_equal(rt$con, tb$con[2])
    expect_match(rt$reading, "as expected", fixed = TRUE)
    notes <- vapply(rev$nliReversed$notes, function(n) n$note, character(1))
    expect_true(any(grepl("High entailment from", notes, fixed = TRUE)))
})

test_that("the record of times includes the membership judgement", {
    txt <- ItemSemanticLab:::.is_timing_text(identity, list(), 12.3,
                                             nli = list(name = "m", n = 150, seconds = 11.4, reused = FALSE))
    expect_match(txt[1], "150 judgements of item and hypothesis in 11.4 s", fixed = TRUE)
    txt <- ItemSemanticLab:::.is_timing_text(identity, list(), NA_real_,
                                             nli = list(name = "m", n = 150, seconds = 11.4, reused = TRUE))
    expect_match(txt, "were reused", fixed = TRUE)
})
