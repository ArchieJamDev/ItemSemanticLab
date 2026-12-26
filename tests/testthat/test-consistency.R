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
# ItemSemanticLab - semantic consistency (R/consistency.R): the logic of
# psych::alpha() on the cosines centered on the mean item, crossed with the coverage
# of the facets.
# ES: Consistencia semántica: la lógica de psych::alpha() sobre los cosenos centrados
# en el ítem medio, cruzada con la cobertura de las facetas.
# -----------------------------------------------------------------------------

# Unit vectors with two groups of three items and two loose items.
# ES: Vectores unitarios con dos grupos de tres ítems y dos ítems sueltos.
cons_matrix <- function(seed = 7) {
    set.seed(seed)
    base <- matrix(stats::rnorm(8 * 16), 8)
    base[1:3, 1:4] <- base[1:3, 1:4] + 2
    base[4:6, 5:8] <- base[4:6, 5:8] + 2
    E <- base + 3                                       # what all the texts share
    E <- E / sqrt(rowSums(E^2))
    S <- E %*% t(E)
    dimnames(S) <- list(paste0("i", 1:8), paste0("i", 1:8))
    S
}
cons_factor <- c("A", "A", "A", "B", "B", "B", "C", NA)

test_that("the consistency is psych::alpha() on the centered matrix (std.alpha, r.drop, alpha.drop)", {
    S <- cons_matrix()
    co <- ItemSemanticLab:::.is_consistency(S, cons_factor)
    expect_equal(co$factors$factor, c("A", "B"))            # C has one item, NA none
    expect_equal(co$n_center, 8L)
    C <- ItemSemanticLab:::.is_center_cosine(S)
    for (f in c("A", "B")) {
        idx <- which(cons_factor == f)
        a <- suppressWarnings(psych::alpha(C[idx, idx], keys = FALSE, warnings = FALSE))
        expect_equal(co$factors$consistency[co$factors$factor == f], a$total$std.alpha)
        it <- co$items[co$items$factor == f, ]
        expect_equal(it$rest, unname(a$item.stats$r.drop))
        expect_equal(it$without, unname(a$alpha.drop$std.alpha))
        expect_equal(it$change, it$without - co$factors$consistency[co$factors$factor == f])
    }
})

test_that("the raw cosines are never used: they give nearly 1 for any factor", {
    S <- cons_matrix()
    raw <- ItemSemanticLab:::.is_std_consistency(S[1:3, 1:3])
    co <- ItemSemanticLab:::.is_consistency(S, cons_factor)
    expect_gt(raw, 0.9)
    expect_lt(co$factors$consistency[1], raw)
})

test_that("factors with fewer than three items, and no factors, give no consistency", {
    S <- cons_matrix()
    expect_null(ItemSemanticLab:::.is_consistency(S, rep(NA_character_, 8))$factors)
    expect_equal(attr(ItemSemanticLab:::.is_consistency(S, c("A", "A", rep("B", 2), rep(NA, 4))), "reason"), "factors")
    expect_true(is.na(ItemSemanticLab:::.is_std_consistency(matrix(1))))
    # A mean similarity so negative that the formula has no meaning gives NA, not a number.
    # ES: Una similitud media tan negativa que la fórmula no tiene sentido da NA.
    M <- matrix(-0.6, 3, 3); diag(M) <- 1
    expect_true(is.na(ItemSemanticLab:::.is_std_consistency(M)))
    M <- matrix(-0.6, 4, 4); diag(M) <- 1
    expect_true(is.na(ItemSemanticLab:::.is_item_rest(M, 1)))   # the rest sums to 3 - 3.6 < 0
})

test_that("removing the only item close to a facet is marked as a trade-off", {
    S <- cons_matrix()
    facets <- data.frame(factor = c("A", "A", "B"), facet = c(1L, 2L, 1L),
                         text = c("facet one", "facet two", "facet of B"), stringsAsFactors = FALSE)
    labels <- rownames(S)
    # Facet 2 of A is close only to i3; the other facets have room.
    # ES: La faceta 2 de A solo está cerca de i3; las demás tienen margen.
    Fc <- matrix(0.2, 3, 8, dimnames = list(NULL, labels))
    Fc[1, 1:3] <- 0.8; Fc[2, 3] <- 0.7; Fc[2, 4:8] <- 0.5; Fc[3, 4:6] <- 0.8
    cov <- ItemSemanticLab:::.is_coverage(Fc, facets, cons_factor, labels)
    expect_false(any(cov$uncovered))
    co <- ItemSemanticLab:::.is_consistency(S, cons_factor)
    co$items$change[co$items$item == 3] <- 0.05             # removing i3 raises it
    cc <- ItemSemanticLab:::.is_consistency_coverage(co, Fc, facets, cons_factor, labels, cov)
    expect_equal(cc$items$lost[[3]], 2L)
    expect_true(cc$items$tradeoff[3])
    expect_false(any(cc$items$tradeoff[-3]))
    expect_equal(cc$factors$facets, c(2L, 1L))
    expect_equal(cc$factors$covered, c(2L, 1L))
})

fake_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}

six <- list(list(label = "Agency", vars = c("a1", "a2", "a3")), list(label = "Pathways", vars = c("p1", "p2", "p3")))
six_items <- paste(c("a1: I energetically pursue my goals.", "a2: I meet the goals that I set.",
                     "a3: I do not give up on my goals.",
                     "p1: I can think of many ways around a problem.", "p2: There are lots of ways around any problem.",
                     "p3: I find routes to get what I want."), collapse = "\n")
six_defs <- "Agency: energy to pursue goals. Meeting the goals one sets.\nPathways: thinking of ways around a problem."
six_data <- data.frame(a1 = 1:5, a2 = c(2, 1, 4, 3, 5), a3 = c(1, 2, 2, 4, 5), p1 = c(1, 3, 2, 5, 4), p2 = 5:1, p3 = c(2, 3, 1, 5, 4))

test_that(".init() lays out the consistency tables from the options, before the button", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items,
                                   model = "e5small", run = FALSE)
    expect_equal(res$consistency$rowCount, 2L)
    expect_equal(res$consistencyItems$rowCount, 6L)
})

test_that("with the button the consistency and its balance with the coverage are filled", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, negItems = "a3",
                                   definitionsText = six_defs, model = "e5small", run = TRUE,
                                   showKeySummary = TRUE, showRepro = TRUE, showMethod = TRUE, showGuides = TRUE)
    ct <- as.data.frame(res$consistency)
    ci <- as.data.frame(res$consistencyItems)
    expect_true(res$consistency$visible)
    expect_equal(ct$factor, c("Agency", "Pathways"))
    expect_true(all(is.finite(ct$consistency)))
    expect_equal(ct$facets, c(2L, 1L))
    expect_true(res$consistency$getColumn("facets")$visible)
    expect_equal(nrow(ci), 6L)
    expect_equal(ci$change, ci$without - rep(ct$consistency, each = 3))
    expect_equal(ci$rev %in% "Yes", c(FALSE, FALSE, TRUE, FALSE, FALSE, FALSE))
    notes <- vapply(res$consistency$notes, function(n) n$note, "")
    expect_true(any(grepl("does not estimate the reliability", notes, fixed = TRUE)))
    expect_true(any(grepl("No sign was changed for the items declared reversed (a3)", notes, fixed = TRUE)))
    expect_match(res$keySummary$content, "Semantic consistency of the factors", fixed = TRUE)
    expect_match(res$method$content, "semantic consistency of 2 factors", fixed = TRUE)
    code <- res$reproducibilityCode$content
    expect_match(code, "psych::alpha(Sc[item_factor == f, item_factor == f]", fixed = TRUE)
    expect_false(inherits(try(parse(text = code), silent = TRUE), "try-error"))
})

test_that("without Help the fixed notes are not shown and the notes from the data are", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, negItems = "a3",
                                   model = "e5small", run = TRUE, showSfa = TRUE)
    expect_false("basis" %in% names(res$consistency$notes))
    expect_false("basis" %in% names(res$sfaOmega$notes))
    expect_true("rev" %in% names(res$consistency$notes))
    # Definitions without factors: the note of what is not computed stays.
    # ES: Definiciones sin factores: se mantiene la nota de lo que no se calcula.
    free <- function(help)
        ItemSemanticLab::semsim(data = data.frame(), itemsText = six_items, definitionsText = six_defs,
                                model = "e5small", run = TRUE, showDefSim = TRUE, showGuides = help)
    off <- free(FALSE)
    expect_false("free" %in% names(off$defSim$notes))
    expect_true("free" %in% names(off$anchors$notes))
    expect_true("free" %in% names(free(TRUE)$defSim$notes))
})

test_that("the consistency is hidden without factors, when it is off and for situational judgement items", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = six_items, model = "e5small", run = TRUE)
    expect_false(res$consistency$visible)
    expect_false(res$consistencyItems$visible)
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, model = "e5small",
                                   run = TRUE, showConsistency = FALSE)
    expect_false(res$consistency$visible)
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = "S1\nSCENARIO: A friend asks for help.\nA [high]: I help.\nB [low]: I leave.",
                                   model = "e5small", run = FALSE, scenarioMode = TRUE)
    expect_false(res$consistency$visible)
    # Without definitions the columns of the facets stay hidden.
    # ES: Sin definiciones las columnas de las facetas quedan ocultas.
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, model = "e5small", run = TRUE)
    expect_true(res$consistency$visible)
    expect_false(res$consistency$getColumn("facets")$visible)
    expect_false(res$consistencyItems$getColumn("lost")$visible)
})

test_that("the reproducibility code gives the same consistency as the module", {
    S <- cons_matrix()
    code <- ItemSemanticLab:::.is_repro_code(rownames(S), rep("t", 8), cons_factor,
                                             list(list(path = "m.gguf", prefix = "")), NA_real_, 1L, list(),
                                             consistency = TRUE)
    start <- grep("^item_factor <- ", code)
    block <- code[start:(start - 1 + match("}", code[start:length(code)]))]
    out <- capture.output(local({ S <- S; eval(parse(text = block)) }))
    co <- ItemSemanticLab:::.is_consistency(S, cons_factor)
    expect_true(any(grepl(sprintf("A : consistency %s", round(co$factors$consistency[1], 3)), out, fixed = TRUE)))
})

test_that("with the semantic factor analysis the descriptive omega is filled, with its note", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, model = "e5small",
                                   run = TRUE, showSfa = TRUE, sfaCenter = TRUE, showGuides = TRUE)
    om <- as.data.frame(res$sfaOmega)
    expect_true(res$sfaOmega$visible)
    expect_equal(om$factor, c("S1", "S2"))
    expect_equal(sum(om$k), 6L)
    notes <- vapply(res$sfaOmega$notes, function(n) n$note, "")
    expect_true(any(grepl("not the hierarchical omega", notes, fixed = TRUE)))
    expect_false(any(grepl("was not centered", notes, fixed = TRUE)))
    res <- ItemSemanticLab::semsim(data = six_data, factors = six, itemsText = six_items, model = "e5small", run = TRUE)
    expect_false(res$sfaOmega$visible)
})
