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
# ItemSemanticLab - construct anchors: the definitions of the factors and the
# similarity of the items with them (R/anchors.R).
# ES: Anclas de constructo: las definiciones de los factores y la similitud de los
# ítems con ellas.
# -----------------------------------------------------------------------------

factors <- c("Agency", "Pathways", "Hope total")

test_that("definitions are linked by name (spaces and case allowed) and by position", {
    l <- ItemSemanticLab:::.is_link_definitions(
        "agency: the drive to pursue goals\nHope total - the whole of hope\nfinding routes to goals", factors)
    expect_length(l$problems, 0)
    expect_equal(l$defs$factor, c("Agency", "Pathways", "Hope total"))
    expect_equal(l$defs$text, c("the drive to pursue goals", "finding routes to goals", "the whole of hope"))
    expect_equal(l$defs$how, c("name", "position", "name"))
})

test_that("a factor without a definition is left out, not invented", {
    l <- ItemSemanticLab:::.is_link_definitions("Pathways: finding routes", factors)
    expect_equal(l$defs$factor, "Pathways")
    expect_length(ItemSemanticLab:::.is_link_definitions("", factors)$defs$factor, 0)
})

test_that("names that are not factors, empty definitions, repeats and surplus lines are reported", {
    l <- ItemSemanticLab:::.is_link_definitions("Optimism: expecting good things\nAgency:", factors)
    expect_equal(l$problems$unknown, "Optimism")
    expect_equal(l$problems$empty, "Agency")
    expect_equal(nrow(l$defs), 0)
    l <- ItemSemanticLab:::.is_link_definitions("Agency: a\nAGENCY: b\none\ntwo\nthree", factors)
    expect_equal(l$problems$repeated, "Agency")
    expect_equal(l$problems$extra, 1)
    msg <- ItemSemanticLab:::.is_definitions_message(l$problems, identity)
    expect_match(msg, "more than one definition: Agency", fixed = TRUE)
    # A colon inside a long sentence is part of the definition, not a name.
    # ES: Dos puntos dentro de una oración larga son parte de la definición, no un nombre.
    l <- ItemSemanticLab:::.is_link_definitions("The perceived capacity to find many different routes: a cognitive skill", factors)
    expect_length(l$problems, 0)
    expect_equal(l$defs$factor, "Agency")
})

test_that("the language guess tells the main languages apart and stays silent without evidence", {
    g <- ItemSemanticLab:::.is_guess_lang
    expect_equal(g(c("I can think of many ways to get out of a jam", "the ability of the person to find routes to their goals")), "en")
    expect_equal(g(c("Puedo pensar en muchas formas de salir de un aprieto", "la capacidad de la persona para encontrar caminos hacia sus metas")), "es")
    expect_equal(g("die Fähigkeit der Person, Wege zu ihren Zielen zu finden, und mit der Klemme umzugehen"), "de")
    expect_true(is.na(g("Hope")))
})

test_that("the confusion matrix and the candidates come from the nearest definition", {
    D <- matrix(c(0.8, 0.5, 0.3, 0.7,
                  0.4, 0.6, 0.75, 0.5), 4)
    fit <- ItemSemanticLab:::.is_anchor_fit(D, c("A", "A", "B", "B"), c("A", "B"))
    expect_equal(fit$table$own, c(0.8, 0.5, 0.75, 0.5))
    expect_equal(fit$table$other, c("B", "B", "A", "A"))
    expect_equal(fit$table$margin, c(0.4, -0.1, 0.45, -0.2))
    expect_equal(as.vector(fit$confusion), c(1, 1, 1, 1))
    expect_equal(fit$candidates, c(4, 2))   # the largest negative margin first
    expect_equal(fit$agree, 0.5)
    # An item of a factor without a definition has no own value and is no candidate.
    # ES: Un ítem de un factor sin definición no tiene valor propio y no es candidato.
    fit <- ItemSemanticLab:::.is_anchor_fit(D, c("A", "A", "C", NA), c("A", "B"))
    expect_true(all(is.na(fit$table$own[3:4])))
    expect_equal(fit$candidates, 2)
})

test_that("the anchors go where the definition lands and never move the items", {
    nodes <- data.frame(x = c(0, 1, 2, 10), y = c(0, 0, 0, 10))
    D <- matrix(c(0.9, 0.8, 0.7, 0.1), 4)
    a <- ItemSemanticLab:::.is_anchor_positions(nodes, D, "A")
    expect_equal(c(a$x, a$y), c(1, 0))
})

# A full analysis with deterministic embeddings (words hashed to vectors), so that it
# needs no model: the definitions are compared with the items but are not items.
# ES: Un análisis completo con incrustaciones deterministas (palabras convertidas en
# vectores), así no necesita un modelo: las definiciones se comparan con los ítems pero
# no son ítems.
fake_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}

hope <- list(list(label = "Agency", vars = c("a1", "a2")), list(label = "Pathways", vars = c("p1", "p2")))
hope_items <- paste(c("a1: I energetically pursue my goals.", "a2: I meet the goals that I set.",
                      "p1: I can think of many ways around a problem.", "p2: There are lots of ways around any problem."),
                    collapse = "\n")
hope_defs <- "Agency: energy to pursue and meet goals.\nPathways: thinking of ways around a problem."
hope_data <- data.frame(a1 = 1:5, a2 = c(2, 1, 4, 3, 5), p1 = c(1, 3, 2, 5, 4), p2 = 5:1)

test_that("before the button the anchor tables show the definitions and the items", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                   definitionsText = hope_defs, model = "e5small", run = FALSE)
    expect_true(res$anchors$visible)
    expect_true(res$defSim$visible)
    expect_true(res$confusion$visible)
    expect_equal(as.data.frame(res$anchors)$factor, c("Agency", "Pathways"))
    expect_equal(as.data.frame(res$defSim)$item, c("a1", "a2", "p1", "p2"))
    # Without definitions the anchor tables are not shown.
    # ES: Sin definiciones las tablas de las anclas no se muestran.
    res <- ItemSemanticLab::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                   model = "e5small", run = FALSE)
    expect_false(res$anchors$visible)
    expect_false(res$defSim$visible)
})

test_that("with the button the items are compared with the definitions, which stay out of the items", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                   definitionsText = hope_defs, model = "e5small", run = TRUE)
    sim <- as.data.frame(res$sim)
    expect_equal(nrow(sim), 4)                      # the definitions are not rows of the matrix
    ds <- as.data.frame(res$defSim)
    expect_false(anyNA(ds$own))
    expect_equal(ds$own[1], ds$d1[1]); expect_equal(ds$own[3], ds$d2[3])
    expect_equal(ds$margin, ds$own - ds$otherSim)
    cf <- as.data.frame(res$confusion)
    expect_equal(cf$n, c(2L, 2L))
    expect_equal(sum(cf$n1 + cf$n2), 4L)
    # The same matrix of the items with and without definitions.
    # ES: La misma matriz de los ítems con y sin definiciones.
    res0 <- ItemSemanticLab::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                    model = "e5small", run = TRUE)
    expect_equal(as.data.frame(res0$sim), sim)
    state <- res$semNetwork$state
    expect_equal(dim(state$D), c(4L, 2L))
    expect_equal(state$defs, c("Agency", "Pathways"))
})

test_that("the reproducibility code repeats the comparison with the definitions", {
    defs <- data.frame(factor = c("A", "B"), text = c("first", "second"))
    code <- ItemSemanticLab:::.is_repro_code(c("x", "y"), c("one", "two"), c("A", "B"),
                                             list(list(path = "m.gguf", prefix = "query: ")),
                                             NA_real_, 1L, list(), defs)
    expect_true(any(grepl("definitions <- c(A = \"first\", B = \"second\")", code, fixed = TRUE)))
    expect_true(any(grepl("sort(margin[has & margin < 0])", code, fixed = TRUE)))
    expect_false(inherits(try(parse(text = code), silent = TRUE), "try-error"))
    expect_false(any(grepl("definitions", ItemSemanticLab:::.is_repro_code(
        c("x", "y"), c("one", "two"), c("A", "B"), list(list(path = "m.gguf", prefix = "")), NA_real_, 1L, list()))))
})
