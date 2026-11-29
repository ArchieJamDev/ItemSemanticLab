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
# ItemSemanticLab - tests of what the similarity matrix says.
# ES: Pruebas de lo que dice la matriz de similitud.
#
# They use a small matrix made by hand: no model is needed.
# ES: Usan una matriz pequeña hecha a mano: no hace falta ningún modelo.
# -----------------------------------------------------------------------------

S <- matrix(c(1.00, 0.95, 0.40, 0.35,
              0.95, 1.00, 0.45, 0.30,
              0.40, 0.45, 1.00, 0.90,
              0.35, 0.30, 0.90, 1.00), 4, 4)
labels <- c("a", "b", "c", "d")
texts <- c("I feel hopeful about the future",
           "I am hopeful about the future",
           "I solve difficult problems",
           "I solve hard problems well")
factor <- c("F1", "F1", "F2", "F2")

test_that("the cutoff is only set when the user sets it", {
    f <- ItemSemanticLab:::.is_cutoff_value
    expect_true(is.na(f(S, "cosine", 0)))
    expect_true(is.na(f(S, "top", 0)))
    expect_equal(f(S, "cosine", 0.9), 0.9)
    # top 1 of 6 pairs: the highest similarity
    expect_equal(f(S, "top", 100 / 6 * 0.999), 0.95, tolerance = 0.06)
    expect_true(f(S, "top", 50) <= 0.95 && f(S, "top", 50) >= 0.30)
})

test_that("the pairs are ranked, limited, cut off and classified", {
    pairs <- ItemSemanticLab:::.is_pair_table(S, labels, factor, texts, top = 2)
    expect_equal(nrow(pairs), 2)
    expect_equal(pairs$similarity, c(0.95, 0.90))
    expect_equal(pairs$item1, c("a", "c"))
    expect_equal(pairs$item2, c("b", "d"))
    expect_equal(pairs$relation, c("within", "within"))
    expect_true(pairs$overlap[1] > 0)
    expect_match(pairs$shared[1], "hopeful")

    cut <- ItemSemanticLab:::.is_pair_table(S, labels, factor, texts, top = 10, cutoff = 0.42)
    expect_equal(nrow(cut), 3)
    expect_true("between" %in% cut$relation)

    none <- ItemSemanticLab:::.is_pair_table(S, labels, factor, texts, top = 10, cutoff = 0.99)
    expect_equal(nrow(none), 0)

    # Without factors the relation is unknown.
    nofactor <- ItemSemanticLab:::.is_pair_table(S, labels, rep(NA_character_, 4), texts, top = 1)
    expect_true(is.na(nofactor$relation))
})

test_that("each item is compared with the rest of the scale", {
    sm <- ItemSemanticLab:::.is_item_summary(S, labels, factor, texts)
    expect_equal(sm$item, labels)
    expect_equal(sm$mean[1], mean(c(0.95, 0.40, 0.35)))
    expect_equal(sm$max, c(0.95, 0.95, 0.90, 0.90))
    expect_equal(sm$partner, c("b", "a", "d", "c"))
    expect_equal(sm$words[1], 6)
    # With fewer than 10 items nothing is flagged as atypical.
    expect_false(any(sm$atypical))
})

test_that("similarity within and between factors has a reproducible permutation p", {
    wb <- ItemSemanticLab:::.is_within_between(S, factor, seed = 1, nperm = 500)
    expect_equal(wb$within, mean(c(0.95, 0.90)))
    expect_equal(wb$between, mean(c(0.40, 0.35, 0.45, 0.30)))
    expect_equal(wb$difference, wb$within - wb$between)
    expect_equal(wb$n_within, 2)
    expect_equal(wb$n_between, 4)
    expect_equal(wb$p, ItemSemanticLab:::.is_within_between(S, factor, seed = 1, nperm = 500)$p)
    expect_true(wb$p > 0 && wb$p <= 1)
    # one factor, or no factor: not computable
    expect_null(ItemSemanticLab:::.is_within_between(S, rep("F1", 4)))
    expect_null(ItemSemanticLab:::.is_within_between(S, rep(NA_character_, 4)))
    # the random state of the session is left as it was
    set.seed(99); before <- runif(1); set.seed(99)
    ItemSemanticLab:::.is_within_between(S, factor, seed = 5, nperm = 50)
    expect_equal(runif(1), before)
})

test_that("near-redundant groups are the connected components over the cutoff", {
    g <- ItemSemanticLab:::.is_redundant_groups(S, labels, 0.85)
    expect_equal(length(g), 2)
    expect_equal(g[[1]]$items, c("a", "b"))
    expect_equal(g[[2]]$items, c("c", "d"))
    expect_equal(g[[1]]$mean, 0.95)
    # items that resemble the same others end up together (a-b, b-c, c-d chain)
    chain <- matrix(0.1, 4, 4); diag(chain) <- 1
    chain[1, 2] <- chain[2, 1] <- chain[2, 3] <- chain[3, 2] <- chain[3, 4] <- chain[4, 3] <- 0.9
    expect_equal(ItemSemanticLab:::.is_redundant_groups(chain, labels, 0.8)[[1]]$size, 4)
    expect_equal(length(ItemSemanticLab:::.is_redundant_groups(S, labels, 0.99)), 0)
    expect_null(ItemSemanticLab:::.is_redundant_groups(S, labels, NA_real_))
})

test_that("the dendrogram has one leaf per item and the clustering joins the closest items first", {
    hc <- ItemSemanticLab:::.is_cluster(S)
    expect_equal(sort(hc$order), 1:4)
    first <- hc$merge[1, ]
    expect_true(all(first < 0) && setequal(-first, c(1, 2)))
    segs <- ItemSemanticLab:::.is_dendro_segments(hc, labels)
    expect_equal(nrow(segs$segments), 3 * 3)
    expect_equal(sort(segs$labels$label), labels)
    expect_null(ItemSemanticLab:::.is_cluster(matrix(1, 1, 1)))
})

test_that("very common function words are left out of the shared words", {
    expect_equal(ItemSemanticLab:::.is_words("I think about myself and many things"),
                 c("think", "things"))
})

test_that("words are letters only, lower case and longer than three letters", {
    expect_equal(ItemSemanticLab:::.is_words("I FEEL hopeful, really!"), c("feel", "hopeful", "really"))
    shared <- ItemSemanticLab:::.is_shared_words("I solve difficult problems", "I solve hard problems well")
    expect_equal(shared$words, c("solve", "problems"))
    expect_equal(shared$overlap, 2 / 5)
    expect_equal(ItemSemanticLab:::.is_shared_words("a b", "c d")$overlap, 0)
})

test_that("the comparison of two models gives the rank agreement of the pairs", {
    set.seed(3)
    E <- matrix(rnorm(8 * 5), 8, 5)
    E <- E / sqrt(rowSums(E^2))
    S <- E %*% t(E)
    labels <- paste0("i", 1:8)
    same <- ItemSemanticLab:::.is_compare_models(S, S, labels)
    expect_equal(same$rho, 1)
    expect_equal(same$top_shared, same$top_k)
    expect_equal(same$n_pairs, 28)
    expect_true(all(abs(same$items$rho - 1) < 1e-12))
    expect_equal(same$items$partner1, same$items$partner2)
    # a monotone transformation keeps the order: rho is still 1
    mono <- ItemSemanticLab:::.is_compare_models(S, 0.5 + 0.4 * S, labels)
    expect_equal(mono$rho, 1)
    # the reversed order gives -1
    rev <- ItemSemanticLab:::.is_compare_models(S, -S, labels)
    expect_equal(rev$rho, -1)
})

test_that("a group is a candidate for redundancy only when every pair reaches the cutoff", {
    S <- matrix(0.5, 4, 4); diag(S) <- 1
    S[1, 2] <- S[2, 1] <- 0.92
    S[2, 3] <- S[3, 2] <- 0.91
    S[1, 3] <- S[3, 1] <- 0.60            # A-B and B-C are linked, A-C is not
    S[3, 4] <- S[4, 3] <- 0.95; S[4, 3] <- 0.95
    groups <- ItemSemanticLab:::.is_redundant_groups(S, c("A", "B", "C", "D"), 0.90)
    expect_length(groups, 1)
    expect_setequal(groups[[1]]$items, c("A", "B", "C", "D"))
    expect_false(groups[[1]]$complete)
    expect_equal(groups[[1]]$min, 0.5)
    expect_lt(groups[[1]]$density, 1)
    tight <- matrix(0.95, 3, 3); diag(tight) <- 1
    g2 <- ItemSemanticLab:::.is_redundant_groups(tight, c("A", "B", "C"), 0.90)
    expect_true(g2[[1]]$complete)
    expect_equal(g2[[1]]$density, 1)
})

test_that("one rule decides which residuals are high", {
    res <- c(0.15, -0.12, 0.05, NA, -0.02)
    expect_equal(ItemSemanticLab:::.is_residual_rule(res, 0.10), c(TRUE, TRUE, FALSE, FALSE, FALSE))
})

test_that("the checks of the item texts find duplicates, short, long, odd and negated items", {
    lang <- function(x) x
    texts <- c("I am happy with my life.", "I am happy with my life!", "Yes.", "I do not feel useful at all.",
               paste(rep("word", 45), collapse = " "), "Broken � text here now", "I feel calm in class.")
    labels <- paste0("i", 1:7)
    msg <- paste(ItemSemanticLab:::.is_check_texts(texts, labels, lang), collapse = " | ")
    expect_match(msg, "same text: i1, i2", fixed = TRUE)
    expect_match(msg, "Very short items (fewer than 3 words): i3", fixed = TRUE)
    expect_match(msg, "Very long items (more than 40 words): i5", fixed = TRUE)
    expect_match(msg, "strange characters: i6", fixed = TRUE)
    expect_match(msg, "negation, possible reversed items: i4", fixed = TRUE)
    expect_length(ItemSemanticLab:::.is_check_texts(c("I feel calm in class.", "I like my teachers a lot."), c("a", "b"), lang), 0)
})
