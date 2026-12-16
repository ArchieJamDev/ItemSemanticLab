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
# Items worded in the negative (reversed), declared by the user (R/polarity.R).
# ES: Ítems redactados en negativo (inversos), declarados por el usuario.
# -----------------------------------------------------------------------------

pol_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}
pol_factors <- list(list(label = "Agency", vars = c("a1", "a2")), list(label = "Pathways", vars = c("p1", "p2")))
pol_items <- paste(c("a1: I energetically pursue my goals.", "a2: I do not pursue my goals energetically.",
                     "p1: I can think of many ways around a problem.", "p2: I find ways around any problem."),
                   collapse = "\n")
pol_defs <- "Agency: energy to pursue and meet goals.\nPathways: thinking of ways around a problem."
pol_data <- data.frame(a1 = 1:5, a2 = c(5, 4, 2, 3, 1), p1 = c(1, 3, 2, 5, 4), p2 = c(2, 3, 1, 5, 4), x = 1:5)

test_that("the names of the box are matched with the items, and the rest are ignored", {
    r <- ItemSemanticLab:::.is_reversed(c("a1", "a2", "P1"), "a2, x;  a2 p1")
    expect_equal(r$rev, c(FALSE, TRUE, TRUE))                 # p1 matches P1 without regard to case
    expect_equal(r$declared, c("a2", "P1"))
    expect_equal(r$ignored, "x")
    none <- ItemSemanticLab:::.is_reversed(c("a1", "a2"), "")
    expect_false(any(none$rev))
    expect_length(none$declared, 0)
    expect_length(none$ignored, 0)
    expect_equal(ItemSemanticLab:::.is_split_names(" A1 ,A2;; A3 "), c("A1", "A2", "A3"))
    expect_equal(ItemSemanticLab:::.is_reversed_list(character(), function(x) x), "none")
    expect_equal(ItemSemanticLab:::.is_reversed_list(c("a", "b"), function(x) x), "a, b")
})

test_that("pairs and groups say when their items go in opposite directions", {
    S <- matrix(c(1, .9, .2, .9, 1, .3, .2, .3, 1), 3)
    rev <- c(FALSE, TRUE, FALSE)
    p <- ItemSemanticLab:::.is_pair_table(S, c("x", "y", "z"), rep("F", 3), c("a", "b", "c"), 3, rev = rev)
    expect_equal(p$direction[1], "opposite")                 # x - y, the most similar pair
    expect_equal(p$direction[paste(p$item1, p$item2) %in% c("x z", "z x")], "same")
    expect_true(all(is.na(ItemSemanticLab:::.is_pair_table(S, c("x", "y", "z"), rep("F", 3),
                                                           c("a", "b", "c"), 3)$direction)))
    g <- ItemSemanticLab:::.is_redundant_groups(S, c("x", "y", "z"), 0.8, rev = rev)
    expect_true(g[[1]]$complete)
    expect_true(g[[1]]$mixed)
    expect_false(ItemSemanticLab:::.is_redundant_groups(S, c("x", "y", "z"), 0.8)[[1]]$mixed)
})

test_that("a facet that only reversed items cover is marked", {
    facets <- data.frame(factor = c("A", "A", "B"), facet = c(1L, 2L, 1L), text = c("f1", "f2", "g1"))
    # Items: a1 (A, positive), a2 (A, reversed), b1 (B).
    Fc <- rbind(c(.80, .90, .85),     # f1: the reversed a2 covers it, a1 alone would not
                c(.90, .70, .85),     # f2: a1 covers it
                c(.70, .70, .90))     # g1: b1 covers it
    cov <- ItemSemanticLab:::.is_coverage(Fc, facets, c("A", "A", "B"), c("a1", "a2", "b1"),
                                          rev = c(FALSE, TRUE, FALSE))
    expect_equal(cov$only_rev, c(TRUE, FALSE, FALSE))
    expect_equal(cov$own_rev, c(TRUE, FALSE, FALSE))
    cov0 <- ItemSemanticLab:::.is_coverage(Fc, facets, c("A", "A", "B"), c("a1", "a2", "b1"))
    expect_false(any(cov0$only_rev))
    expect_equal(cov0$margin, cov$margin)                     # the polarity never changes a cosine
    # Covered by nobody: not "covered only by reversed items".
    Fc2 <- rbind(c(.80, .82, .85), c(.9, .7, .85), c(.7, .7, .9))
    expect_false(ItemSemanticLab:::.is_coverage(Fc2, facets, c("A", "A", "B"), c("a1", "a2", "b1"),
                                                rev = c(FALSE, TRUE, FALSE))$only_rev[1])
})

test_that("NLI reads a reversed item with its polarity", {
    tb <- data.frame(ent = c(.1, .8, .7, .2, .9, .1), contradicts = c(TRUE, FALSE, TRUE, FALSE, FALSE, TRUE))
    rev <- c(TRUE, TRUE, TRUE, TRUE, FALSE, FALSE)
    expect_equal(ItemSemanticLab:::.is_nli_reading(tb, rev),
                 c("expected", "implies", "both", "neutral", NA, NA))
    # A higher cut for the entailment ("High entailment from") turns item 3 into "expected".
    expect_equal(ItemSemanticLab:::.is_nli_reading(tb, rev, 0.75)[2:3], c("implies", "expected"))
    expect_true(all(is.na(ItemSemanticLab:::.is_nli_reading(tb, NULL))))
    # In the fit, the reversed items leave the agreement and the contradictions to review.
    pairs <- data.frame(item = c(1, 1, 2, 2), def = c(1, 2, 1, 2), own = c(TRUE, FALSE, TRUE, FALSE))
    P <- rbind(c(.05, .05, .90), c(.30, .60, .10),            # item 1: reversed, contradicts its own
               c(.80, .15, .05), c(.10, .80, .10))            # item 2: positive, implies its own
    colnames(P) <- c("entailment", "neutral", "contradiction")
    f0 <- ItemSemanticLab:::.is_nli_fit(pairs, P, c("A", "A"), c("A", "B"), c("x", "y"), c("h1", "h2"))
    expect_equal(f0$contradict, 1L)
    expect_equal(f0$other_first, 1L)
    f1 <- ItemSemanticLab:::.is_nli_fit(pairs, P, c("A", "A"), c("A", "B"), c("x", "y"), c("h1", "h2"),
                                        rev = c(TRUE, FALSE))
    expect_length(f1$contradict, 0)
    expect_length(f1$other_first, 0)
    expect_equal(f1$rev_expected, 1L)
    expect_equal(f1$n_agree, 1L)
    expect_equal(f1$agree, 1)
    expect_equal(f1$table$ent, f0$table$ent)                  # same probabilities, another reading
})

test_that("a semantic factor of reversed items from several factors is marked", {
    assigned <- c("S1", "S1", "S1", "S2", "S2", "S2")
    factor <- c("A", "B", "C", "A", "B", "C")
    labels <- paste0("i", 1:6)
    expect_equal(ItemSemanticLab:::.is_sfa_wording(assigned, factor, c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE), labels),
                 "S1 (i1, i2, i3)")
    # Reversed items of one factor together are that factor, not the wording.
    expect_length(ItemSemanticLab:::.is_sfa_wording(assigned, rep("A", 6), c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE), labels), 0)
    expect_length(ItemSemanticLab:::.is_sfa_wording(assigned, factor, NULL, labels), 0)
})

test_that("the analysis reads the declared items without changing the similarities", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = pol_embed, .package = "ItemSemanticLab")
    run <- function(neg) do.call(ItemSemanticLab::semsim, list(
        data = pol_data, factors = pol_factors, itemsText = pol_items, definitionsText = pol_defs,
        negItems = neg, model = "e5small", cutoffType = "cosine", cutoffValue = 0.01, run = TRUE))
    r0 <- run(NULL)
    r1 <- run(list("a2", "x"))
    expect_equal(as.data.frame(r1$sim), as.data.frame(r0$sim))
    expect_equal(as.data.frame(r1$defSim)$own, as.data.frame(r0$defSim)$own)
    # The columns of the polarity only appear when something is declared.
    expect_false(r0$pairs$getColumn("direction")$visible)
    expect_true(r1$pairs$getColumn("direction")$visible)
    expect_true(r1$summary$getColumn("rev")$visible)
    expect_equal(as.data.frame(r1$summary)$rev %in% "Yes", c(FALSE, TRUE, FALSE, FALSE))
    pr <- as.data.frame(r1$pairs)
    a12 <- (pr$item1 == "a2" & pr$item2 == "a1") | (pr$item1 == "a1" & pr$item2 == "a2")
    expect_equal(pr$direction[a12], "Opposite")
    # A group with items of both directions is not a candidate for redundancy.
    g <- as.data.frame(r1$groups)
    expect_true(all(g$candidate[grepl("a2", g$members)] == "No: opposite directions"))
    # Always one line with the declared items; the ignored variable gets a notice.
    notice <- tryCatch(r1$get(".islRev1")$content, error = function(e) NULL)
    expect_match(notice, "ignored: x.", fixed = TRUE)
    note0 <- r0$summary$notes$rev$note
    expect_match(note0, "(reversed): none.", fixed = TRUE)
    expect_match(r1$summary$notes$rev$note, "(reversed): a2.", fixed = TRUE)
    # The reproducibility record and code say it too.
    expect_match(r1$reproducibility$content, "(reversed): a2.", fixed = TRUE)
    expect_match(r1$reproducibilityCode$content, "reversed <- c(\"a2\")", fixed = TRUE)
    expect_match(r0$reproducibilityCode$content, "reversed <- character(0)", fixed = TRUE)
    expect_match(r1$method$content, "were declared negatively worded", fixed = TRUE)
    expect_false(grepl("declared negatively worded", r0$method$content, fixed = TRUE))
})

test_that("without variables (texts only) the items are declared by the names of their lines", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = pol_embed, .package = "ItemSemanticLab")
    texts <- "g1: I pursue my goals with energy.\ng2: I do not pursue my goals.\ng3: I find ways around problems."
    r <- ItemSemanticLab::semsim(data = data.frame(), itemsText = texts, negItems = list("g2"),
                                 model = "e5small", run = TRUE)
    expect_true(r$summary$getColumn("rev")$visible)
    expect_equal(as.data.frame(r$summary)$rev %in% "Yes", c(FALSE, TRUE, FALSE))
    expect_match(r$summary$notes$rev$note, "(reversed): g2.", fixed = TRUE)
    r0 <- ItemSemanticLab::semsim(data = data.frame(), itemsText = texts, model = "e5small", run = TRUE)
    expect_false(r0$summary$getColumn("rev")$visible)
    expect_match(r0$summary$notes$rev$note, "none", fixed = TRUE)
})

test_that("names chosen in the list stay whole, and lines without a name are pointed out", {
    expect_equal(ItemSemanticLab:::.is_split_names(list("item one", "B2")), c("item one", "B2"))
    expect_equal(ItemSemanticLab:::.is_split_names("A1, B2"), c("A1", "B2"))
    expect_equal(ItemSemanticLab:::.is_split_names(NULL), character(0))
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = pol_embed, .package = "ItemSemanticLab")
    texts <- "g1: I pursue my goals with energy.\ng2 I do not pursue my goals.\ng3: I find ways around problems."
    r <- ItemSemanticLab::semsim(data = data.frame(), itemsText = texts, model = "e5small", run = TRUE)
    notice <- tryCatch(r$get(".islNoName1")$content, error = function(e) NULL)
    expect_match(notice, "Lines 2 of the item texts have no name", fixed = TRUE)
    plain <- "I pursue my goals with energy.\nI do not pursue my goals."
    r2 <- ItemSemanticLab::semsim(data = data.frame(), itemsText = plain, model = "e5small", run = TRUE)
    expect_null(tryCatch(r2$get(".islNoName1"), error = function(e) NULL))
})

test_that("NLI gives the other definition that a reversed item contradicts most", {
    pairs <- data.frame(item = c(1, 1, 1), def = c(1, 2, 3), own = c(TRUE, FALSE, FALSE))
    P <- cbind(entailment = c(0.01, 0.02, 0.03), neutral = c(0.29, 0.88, 0.17),
               contradiction = c(0.70, 0.10, 0.80))
    fit <- ItemSemanticLab:::.is_nli_fit(pairs, P, "A", c("A", "B", "C"), "I am not tidy.",
                                         c("h1", "h2", "h3"), rev = TRUE)
    expect_equal(fit$table$other_con_def, "C")
    expect_equal(fit$table$other_con, 0.80)
    expect_equal(fit$table$reading, "expected")
})
