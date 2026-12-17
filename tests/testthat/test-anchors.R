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
    # Free anchors: the closest definition and the difference with the second one.
    # ES: Anclas libres: la definición más cercana y la diferencia con la segunda.
    free <- ItemSemanticLab:::.is_repro_code(c("x", "y"), c("one", "two"), c(NA, NA),
                                             list(list(path = "m.gguf", prefix = "query: ")),
                                             NA_real_, 1L, list(), transform(defs, how = "free"))
    expect_true(any(grepl("gap <- apply(D", free, fixed = TRUE)))
    expect_false(any(grepl("own_factor", free, fixed = TRUE)))
    expect_false(inherits(try(parse(text = free), silent = TRUE), "try-error"))
    expect_false(any(grepl("definitions", ItemSemanticLab:::.is_repro_code(
        c("x", "y"), c("one", "two"), c("A", "B"), list(list(path = "m.gguf", prefix = "")), NA_real_, 1L, list()))))
})

# -----------------------------------------------------------------------------
# Coverage, discrimination and checks of the definitions (phases 3 and 4).
# ES: Cobertura, discriminación y comprobaciones de las definiciones (fases 3 y 4).
# -----------------------------------------------------------------------------

test_that("a definition is cut into facets at sentences and semicolons, and nowhere else", {
    split <- ItemSemanticLab:::.is_split_definition
    expect_equal(split("The drive to start. It includes energy, will and effort; persistence; and focus."),
                 c("The drive to start", "It includes energy, will and effort", "persistence", "focus"))
    # Abbreviations followed by lower case and commas are not cut.
    # ES: No se corta en abreviaturas seguidas de minúscula ni en comas.
    expect_equal(split("Capacidad de planear, p. ej. fijar metas y seguirlas"),
                 "Capacidad de planear, p. ej. fijar metas y seguirlas")
    expect_equal(split("Optimismo. ¿Qué espera? Y lo bueno"), c("Optimismo", "¿Qué espera?", "lo bueno"))
    expect_length(split(""), 0)
    f <- ItemSemanticLab:::.is_definition_facets(data.frame(factor = c("A", "B"), text = c("one; two", "three")))
    expect_equal(f$factor, c("A", "A", "B")); expect_equal(f$facet, c(1L, 2L, 1L))
})

test_that("a facet is uncovered when no item of its factor is closer than an item of another factor", {
    facets <- data.frame(factor = c("A", "A", "B"), facet = c(1L, 2L, 1L), text = c("a1", "a2", "b1"))
    Fc <- rbind(c(0.9, 0.8, 0.7, 0.6),   # covered by x1
                c(0.7, 0.6, 0.8, 0.5),   # closer to y1, of B
                c(0.5, 0.5, 0.6, 0.9))   # covered by y2
    cv <- ItemSemanticLab:::.is_coverage(Fc, facets, c("A", "A", "B", "B"), c("x1", "x2", "y1", "y2"))
    expect_equal(cv$own_item, c("x1", "x1", "y2"))
    expect_equal(cv$other_item, c("y1", "y1", "x1"))
    expect_equal(cv$margin, c(0.2, -0.1, 0.4))
    expect_equal(cv$uncovered, c(FALSE, TRUE, FALSE))
    # With a single factor there is no reference.
    # ES: Con un solo factor no hay referencia.
    one <- ItemSemanticLab:::.is_coverage(Fc[1:2, ], facets[1:2, ], c("A", "A", NA, NA), c("x1", "x2", "y1", "y2"))
    expect_true(all(is.na(one$uncovered)))
})

test_that("a covered facet with a margin under the cut is covered narrowly", {
    facets <- data.frame(factor = c("A", "A", "B"), facet = c(1L, 2L, 1L),
                         text = c("first facet", "second facet", "third facet"))
    Fc <- rbind(c(0.805, 0.70, 0.80, 0.60),   # margin 0.005: narrow
                c(0.90, 0.60, 0.70, 0.50),    # margin 0.20: covered
                c(0.80, 0.50, 0.60, 0.79))    # margin -0.01: uncovered, not narrow
    cv <- ItemSemanticLab:::.is_coverage(Fc, facets, c("A", "A", "B", "B"), c("x1", "x2", "y1", "y2"))
    expect_equal(cv$narrow, c(TRUE, FALSE, FALSE))
    expect_equal(cv$uncovered, c(FALSE, FALSE, TRUE))
    expect_equal(ItemSemanticLab:::.is_coverage(Fc, facets, c("A", "A", "B", "B"), letters[1:4], narrow = 0.3)$narrow,
                 c(TRUE, TRUE, FALSE))
    # The list for the note and the finding: factor, facet and margin.
    # ES: La lista para la nota y el hallazgo: factor, faceta y margen.
    expect_equal(ItemSemanticLab:::.is_narrow_list(cv[1, ], function(x) x),
                 "A: \"first facet\" (margin 0.0050)")
})

test_that("items of a factor without a definition are not a reference for the coverage", {
    # z1 and z2 belong to a factor that groups every item and has no definition: they
    # are the closest items to every facet, but they must not uncover any of them.
    # ES: z1 y z2 son de un factor sin definición que agrupa todos los ítems: son los
    # más cercanos a cada faceta, pero no deben dejar ninguna sin cubrir.
    facets <- data.frame(factor = c("A", "B"), facet = c(1L, 1L), text = c("a1", "b1"))
    Fc <- rbind(c(0.80, 0.70, 0.75, 0.60, 0.95, 0.90),
                c(0.60, 0.65, 0.70, 0.85, 0.95, 0.90))
    factor <- c("A", "A", "B", "B", "All", "All")
    cv <- ItemSemanticLab:::.is_coverage(Fc, facets, factor, c("x1", "x2", "y1", "y2", "z1", "z2"))
    expect_equal(cv$other_item, c("y1", "x2"))
    expect_equal(cv$margin, c(0.05, 0.20))
    expect_equal(cv$uncovered, c(FALSE, FALSE))
    # With a single factor with items, the factor without a definition is no
    # reference either.
    # ES: Con un solo factor con ítems, el que no tiene definición tampoco sirve.
    two <- ItemSemanticLab:::.is_coverage(Fc[1, , drop = FALSE], facets[1, ], c("A", "A", "All", "All", "All", "All"), letters[1:6])
    expect_true(is.na(two$uncovered))
})

test_that("pairs of definitions are listed closest first and marked from the cut", {
    DD <- matrix(c(1, 0.92, 0.85, 0.92, 1, 0.88, 0.85, 0.88, 1), 3)
    p <- ItemSemanticLab:::.is_def_pairs(DD, c("A", "B", "C"), 0.9)
    expect_equal(paste(p$a, p$b), c("A B", "B C", "A C"))
    expect_equal(p$close, c(TRUE, FALSE, FALSE))
    expect_false(any(ItemSemanticLab:::.is_def_pairs(DD, c("A", "B", "C"), 0)$close))
    expect_equal(nrow(ItemSemanticLab:::.is_def_pairs(matrix(1), "A")), 0)
})

test_that("the checks mark short, long, unequal and foreign definitions", {
    long <- paste(rep("word", 90), collapse = " ")
    es <- "La capacidad de la persona para encontrar muchas formas de alcanzar sus metas y de salir de un problema."
    en <- "The capacity of a person to find many ways to reach the goals and to get out of a problem with energy."
    ch <- ItemSemanticLab:::.is_def_checks(data.frame(factor = c("A", "B", "C", "D"), text = c("Hope.", long, es, en)), "en")
    expect_equal(ch$short, c(TRUE, FALSE, FALSE, FALSE))
    expect_equal(ch$long, c(FALSE, TRUE, FALSE, FALSE))
    expect_equal(ch$lang, c(NA, NA, "es", NA))
    expect_true(attr(ch, "unequal"))
    tr <- function(x) x
    expect_equal(ItemSemanticLab:::.is_def_check_text(ch[1, ], tr), "Very short")
    expect_equal(ItemSemanticLab:::.is_def_check_text(ch[3, ], tr), "In Spanish?")
    expect_equal(ItemSemanticLab:::.is_def_check_text(ch[4, ], tr), "")
    # Without the language of the items no language is marked.
    # ES: Sin el idioma de los ítems no se marca ningún idioma.
    expect_true(all(is.na(ItemSemanticLab:::.is_def_checks(data.frame(factor = "C", text = es))$lang)))
    expect_equal(ItemSemanticLab:::.is_shorten("short"), "short")
    expect_equal(ItemSemanticLab:::.is_shorten("one two three four five six", 12), "one two…")
})

test_that("coverage and discrimination tables are filled, and the facets stay out of the items", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    defs <- "Agency: energy to pursue goals; meeting the goals that one sets.\nPathways: thinking of ways around a problem."
    res <- ItemSemanticLab:::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                    definitionsText = defs, model = "e5small", run = TRUE,
                                    defPairCut = 0.01, showKeySummary = TRUE)
    expect_equal(nrow(as.data.frame(res$sim)), 4)
    cv <- as.data.frame(res$coverage)
    expect_true(res$coverage$visible)
    expect_equal(cv$facet, c("energy to pursue goals", "meeting the goals that one sets",
                             "thinking of ways around a problem"))
    expect_equal(cv$margin, cv$ownSim - cv$otherSim)
    expect_true(all(cv$ownItem %in% c("a1", "a2", "p1", "p2")))
    expect_equal(cv$status == "Covered narrowly" & !is.na(cv$status),
                 cv$margin >= 0 & cv$margin < ItemSemanticLab:::.is_coverage_narrow)
    dp <- as.data.frame(res$defPairs)
    expect_equal(nrow(dp), 1)
    expect_equal(dp$status == "Very close" & !is.na(dp$status), dp$cosine >= 0.01)
    expect_match(res$keySummary$content, "facet of the definitions|Facets of the definitions without")
    expect_match(res$keySummary$content, "very short or very long (Pathways, 6)", fixed = TRUE)
    an <- as.data.frame(res$anchors)
    expect_true("check" %in% names(an))
    # Coverage hidden by its option.
    # ES: Cobertura oculta por su opción.
    res2 <- ItemSemanticLab:::semsim(data = hope_data, factors = hope, itemsText = hope_items,
                                     definitionsText = defs, model = "e5small", run = FALSE,
                                     showCoverage = FALSE, showDefPairs = FALSE)
    expect_false(res2$coverage$visible)
    expect_false(res2$defPairs$visible)
})

test_that("the reproducibility code adds the coverage and the pairs of definitions", {
    defs <- data.frame(factor = c("A", "B"), text = c("first; second", "third"))
    code <- ItemSemanticLab:::.is_repro_code(c("x", "y"), c("one", "two"), c("A", "B"),
                                             list(list(path = "m.gguf", prefix = "query: ")),
                                             NA_real_, 1L, list(defPairCut = 0.85), defs)
    expect_true(any(grepl("facets <- c(A = \"first\", A = \"second\", B = \"third\")", code, fixed = TRUE)))
    expect_true(any(grepl("sort(coverage[coverage < 0])", code, fixed = TRUE)))
    expect_true(any(grepl("sort(coverage[coverage >= 0 & coverage < 0.01])", code, fixed = TRUE)))
    expect_true(any(grepl("DD >= 0.85", code, fixed = TRUE)))
    expect_false(inherits(try(parse(text = code), silent = TRUE), "try-error"))
})

# -----------------------------------------------------------------------------
# Free anchors (1.5.0): the definitions without any item assigned to a factor.
# ES: Anclas libres: las definiciones sin ningún ítem asignado a un factor.
# -----------------------------------------------------------------------------

test_that("free definitions take their name before the colon, or their position", {
    f <- ItemSemanticLab:::.is_free_definitions(
        "Agency: energy to pursue goals.\nthinking of ways around a problem\nHope total - the whole of hope",
        "Definition %d")
    expect_length(f$problems, 0)
    expect_equal(f$defs$factor, c("Agency", "Definition 2", "Definition 3"))
    expect_equal(f$defs$text[1], "energy to pursue goals.")
    expect_true(all(f$defs$how == "free"))
    expect_true(ItemSemanticLab:::.is_defs_free(f$defs))
    # A colon inside a long sentence is part of the definition.
    # ES: Dos puntos dentro de una oración larga son parte de la definición.
    f <- ItemSemanticLab:::.is_free_definitions("The perceived capacity to find many different routes: a skill")
    expect_equal(f$defs$factor, "Definition 1")
})

test_that("free definitions report empty texts, copies and repeated names", {
    f <- ItemSemanticLab:::.is_free_definitions("A: one\nB:\na: one\nC: x\nc: y")
    expect_equal(nrow(f$defs), 0)
    expect_equal(f$problems$empty, "B")
    expect_equal(f$problems$copies, "A")
    expect_equal(f$problems$repeated, "C")
    msg <- ItemSemanticLab:::.is_free_definitions_message(f$problems, identity)
    expect_match(msg, "a name but no text: B", fixed = TRUE)
    expect_match(msg, "has the name C", fixed = TRUE)
})

test_that("definitions are free anchors only without an assignment of the items to factors", {
    defs <- "Agency: energy.\nPathways: ways."
    r <- ItemSemanticLab:::.is_resolve_definitions(defs, list())
    expect_true(r$free); expect_equal(r$defs$factor, c("Agency", "Pathways"))
    one <- list(list(label = "All", vars = c("a1", "a2", "p1", "p2")))
    expect_true(ItemSemanticLab:::.is_resolve_definitions(defs, one)$free)
    # One box and one definition: linked to that factor, as before.
    # ES: Una caja y una definición: vinculada a ese factor, como antes.
    r1 <- ItemSemanticLab:::.is_resolve_definitions("energy.", one)
    expect_false(r1$free); expect_equal(r1$defs$factor, "All")
    r2 <- ItemSemanticLab:::.is_resolve_definitions(defs, hope)
    expect_false(r2$free); expect_equal(r2$defs$how, c("name", "name"))
})

test_that("the anchor fit gives the difference between the closest definition and the second", {
    D <- matrix(c(0.9, 0.5, 0.8, 0.6, 0.1, 0.7), nrow = 2, dimnames = list(NULL, c("A", "B", "C")))
    fit <- ItemSemanticLab:::.is_anchor_fit(D, c(NA, NA), c("A", "B", "C"))
    expect_equal(fit$table$nearest, c("A", "C"))
    expect_equal(fit$table$gap, c(0.1, 0.1))
    expect_true(all(is.na(fit$table$own)))
    expect_null(fit$confusion)
})

test_that("without factors the items are compared with every definition as free anchors", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    # Before the button the tables are laid out from the options.
    # ES: Antes del botón las tablas se disponen desde las opciones.
    res0 <- ItemSemanticLab::semsim(data = data.frame(), itemsText = hope_items,
                                    definitionsText = hope_defs, model = "e5small", run = FALSE)
    expect_true(res0$anchors$visible)
    expect_true(res0$defSim$visible)
    expect_false(res0$confusion$visible)
    expect_false(res0$misassigned$visible)
    expect_equal(as.data.frame(res0$anchors)$factor, c("Agency", "Pathways"))
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = hope_items,
                                   definitionsText = hope_defs, model = "e5small", run = TRUE)
    ds <- as.data.frame(res$defSim)
    expect_equal(nrow(ds), 4)
    expect_false(res$defSim$getColumn("own")$visible)
    expect_false(res$defSim$getColumn("factor")$visible)
    D <- as.matrix(ds[, c("d1", "d2")])
    expect_equal(ds$other, c("Agency", "Pathways")[max.col(D, ties.method = "first")])
    expect_equal(ds$otherSim, unname(apply(D, 1, max)))
    expect_equal(ds$margin, unname(abs(D[, 1] - D[, 2])))
    an <- as.data.frame(res$anchors)
    expect_equal(sum(an$items), sum(ds$margin >= 0.01))
    expect_false(res$confusion$visible)
    expect_false(res$coverage$visible)
    expect_true(res$defPairs$visible)
    notices <- unlist(lapply(res$items, function(x) if (inherits(x, "Notice")) x$content))
    expect_false(any(grepl("linked to the factor boxes", notices, fixed = TRUE)))
})

test_that("a single factor box with several definitions also uses free anchors", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = fake_embed, .package = "ItemSemanticLab")
    one <- list(list(label = "All", vars = c("a1", "a2", "p1", "p2")))
    res <- ItemSemanticLab::semsim(data = hope_data, factors = one, itemsText = hope_items,
                                   definitionsText = hope_defs, model = "e5small", run = TRUE)
    expect_equal(as.data.frame(res$anchors)$factor, c("Agency", "Pathways"))
    expect_false(res$confusion$visible)
    expect_false(anyNA(as.data.frame(res$defSim)$otherSim))
})

test_that("the boxes of the anchors are spread so that they do not overlap", {
    nodes <- data.frame(x = c(0, 1, 2, 3, 4, 5), y = c(0, 1, 0, 1, 0, 1))
    a <- data.frame(factor = c("Responsabilidad", "Extraversión"), x = c(2.5, 2.6), y = c(0.5, 0.5),
                    stringsAsFactors = FALSE)
    s <- ItemSemanticLab:::.is_anchor_spread(a, nodes)
    xr <- 5; yr <- 1
    hw <- (0.012 * nchar(a$factor) + 0.02) * xr
    apart <- abs(s$x[1] - s$x[2]) >= hw[1] + hw[2] || abs(s$y[1] - s$y[2]) >= 2 * 0.03 * yr
    expect_true(apart)
    expect_equal(nodes, data.frame(x = c(0, 1, 2, 3, 4, 5), y = c(0, 1, 0, 1, 0, 1)))
    expect_null(ItemSemanticLab:::.is_anchor_spread(NULL, nodes))
})
