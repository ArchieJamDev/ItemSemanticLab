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
# ItemSemanticLab - second-order definitions (1.7.0): general constructs declared as
# "general > factor, factor: definition" (R/hierarchy.R).
# ES: Definiciones de segundo orden: constructos generales declarados como
# «general > factor, factor: definición».
# -----------------------------------------------------------------------------

h_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}

h_factors <- list(list(label = "A", vars = c("a1", "a2")), list(label = "C", vars = c("c1", "c2")),
                  list(label = "N", vars = c("n1", "n2")), list(label = "E", vars = c("e1", "e2")))
h_items <- paste(c("a1: I care about the feelings of others.", "a2: I am kind to people.",
                   "c1: I do my work carefully.", "c2: I make plans and follow them.",
                   "n1: I worry about many things.", "n2: I get upset easily.",
                   "e1: I am the life of the party.", "e2: I talk to many people at parties."), collapse = "\n")
h_first <- c("A: caring and kindness toward the feelings of other people.",
             "C: careful work, plans followed and order.",
             "N: worry and being upset easily by many things.",
             "E: talking to people and being lively at parties.")
h_defs <- paste(c(h_first, "Stability > A, C, N: caring, careful and calm; little worry; kindness and plans."),
                collapse = "\n")
h_data <- local({
    pop <- paste("A =~ .8*a1 + .8*a2", "C =~ .8*c1 + .8*c2", "N =~ .8*n1 + .8*n2", "E =~ .8*e1 + .8*e2",
                 "S =~ .7*A + .7*C", "P =~ .7*N + .7*E", "S ~~ .4*P", sep = "\n")
    set.seed(3)
    lavaan::simulateData(pop, sample.nobs = 500, standardized = TRUE)[, c("a1", "a2", "c1", "c2", "n1", "n2", "e1", "e2")]
})

h_notices <- function(res) unlist(lapply(res$items, function(x) if (inherits(x, "Notice")) x$content))

test_that("a general line is taken out of the definitions; the other lines stay as they were", {
    split <- ItemSemanticLab:::.is_split_hierarchy
    h <- split(paste(c(h_first, "Stability > A, C; N: calm and careful.", "Plasticity > E"), collapse = "\n"))
    expect_equal(h$gens$general, c("Stability", "Plasticity"))
    expect_equal(h$gens$members[[1]], c("A", "C", "N"))
    expect_equal(h$gens$text, c("calm and careful.", NA))
    expect_equal(h$text, paste(h_first, collapse = "\n"))
    # A definition that only uses ">" in its text, or a long label, is not a general line.
    # ES: Una definición que solo usa «>» en su texto, o una etiqueta larga, no es una línea general.
    expect_equal(nrow(split("A: more than 3 > 2 in the count")$gens), 0)
    expect_equal(nrow(split("a very long name with many words > A, C: text")$gens), 0)
    expect_true(split("Top > Mid > A, C: text")$gens$nested)
    # Every reader of the definitions drops them, so the first-order link does not change.
    # ES: Todo lector de las definiciones las quita, así el vínculo de primer orden no cambia.
    r <- ItemSemanticLab:::.is_resolve_definitions(h_defs, h_factors)
    expect_length(r$problems, 0)
    expect_equal(r$defs$factor, c("A", "C", "N", "E"))
    expect_equal(r$hier$general, "Stability")
})

test_that("the hierarchy is checked and nothing is guessed", {
    split <- ItemSemanticLab:::.is_split_hierarchy
    check <- function(x) ItemSemanticLab:::.is_check_hierarchy(split(x)$gens, c("A", "C", "N", "E"))
    ok <- check("Stability > a, c, n: text")
    expect_length(ok$problems, 0)
    expect_equal(ok$gens$members[[1]], c("A", "C", "N"))          # written as the factors are
    expect_equal(check("S > A, X: text")$problems$unknown, "X")
    expect_equal(check("S > A, C: t\nP > S, E: t")$problems$nested, "P")
    expect_equal(check("A > C, N: t")$problems$same_name, "A")
    expect_equal(check("S > A, C: t\nS > N, E: t")$problems$repeated, "S")
    expect_equal(check("S > A, C: t\nP > C, E: t")$problems$shared, "C")
    expect_equal(check("S > A: t")$problems$few, "S")
    msg <- ItemSemanticLab:::.is_hierarchy_message(check("S > A, X: t")$problems, FALSE, identity)
    expect_match(msg, "not the names of the factors: X", fixed = TRUE)
    expect_match(msg, "first-order definitions are analysed as usual", fixed = TRUE)
})

test_that("the cosine with the centre of the definitions comes from the cosines alone", {
    set.seed(7)
    E <- matrix(stats::rnorm(5 * 16), 5)
    E <- E / sqrt(rowSums(E^2))
    C <- E %*% t(E)
    gens <- data.frame(general = "G", text = "g", stringsAsFactors = FALSE)
    gens$members <- list(c("d1", "d2", "d3"))
    out <- ItemSemanticLab:::.is_general_defs(C[5, 1:4, drop = FALSE], C[1:4, 1:4], gens, paste0("d", 1:4))
    centre <- colMeans(E[1:3, ])
    expect_equal(out$summary$center, sum(E[5, ] * centre) / sqrt(sum(centre^2)))
    expect_equal(out$summary$mean_members, mean(C[5, 1:3]))
    expect_equal(out$summary$mean_others, C[5, 4])
    expect_equal(out$table$member, c(TRUE, TRUE, TRUE, FALSE))
    expect_equal(out$summary$not_closer, mean(C[5, 1:3]) <= C[5, 4])
})

test_that("items closer to their general than to their own definition are found", {
    gens <- data.frame(general = c("S", "P"), text = c("s", "p"), stringsAsFactors = FALSE)
    gens$members <- list(c("A", "C"), c("E"))
    G <- cbind(c(0.2, 0.6, 0.1, 0.3), c(0.1, 0.1, 0.5, 0.4))
    it <- ItemSemanticLab:::.is_general_items(G, own = c(0.5, 0.4, 0.3, NA), construct = c("A", "C", "E", "E"), gens)
    expect_equal(it$general, c("S", "S", "P", "P"))
    expect_equal(it$closer, c(FALSE, TRUE, TRUE, FALSE))        # no own definition: not judged
    expect_equal(it$elsewhere, c(FALSE, FALSE, FALSE, FALSE))
    it2 <- ItemSemanticLab:::.is_general_items(G[, 2:1], own = c(0.5, 0.4, 0.3, 0.1), construct = c("A", "C", "E", "E"), gens)
    expect_true(it2$elsewhere[2])
    expect_null(ItemSemanticLab:::.is_general_items(G, rep(0.1, 4), rep(NA_character_, 4), gens))
})

test_that("the facets of a general definition are compared with the items inside and outside it", {
    gens <- data.frame(general = "S", text = "x", stringsAsFactors = FALSE)
    gens$members <- list(c("A", "C"))
    facets <- data.frame(factor = "S", facet = 1:2, text = c("f1", "f2"), stringsAsFactors = FALSE)
    Fg <- rbind(c(0.5, 0.2, 0.3), c(0.1, 0.2, 0.4))
    cov <- ItemSemanticLab:::.is_general_coverage(Fg, facets, c("A", "C", "E"), gens, c("i1", "i2", "i3"))
    expect_equal(cov$own_item, c("i1", "i2"))
    expect_equal(cov$other_item, c("i3", "i3"))
    expect_equal(cov$uncovered, c(FALSE, TRUE))
    all_in <- ItemSemanticLab:::.is_general_coverage(Fg, facets, c("A", "C", "C"), gens, c("i1", "i2", "i3"))
    expect_true(all(is.na(all_in$margin)))
})

test_that("the second-order model follows the declared generals and refuses one that is not identified", {
    hier <- data.frame(general = c("S", "P"), text = NA_character_, stringsAsFactors = FALSE)
    hier$members <- list(c("A", "C"), c("N", "E"))
    gm <- ItemSemanticLab:::.is_general_model(hier, c("A", "C", "N", "E"))
    expect_equal(gm$lines, c("G1 =~ F1 + F2", "G2 =~ F3 + F4"))
    one <- hier[1, ]
    expect_null(ItemSemanticLab:::.is_general_model(one, c("A", "C", "N", "E")))
    one$members <- list(c("A", "C", "N"))
    expect_equal(ItemSemanticLab:::.is_general_model(one, c("A", "C", "N", "E"))$lines, "G1 =~ F1 + F2 + F3")
    fit <- ItemSemanticLab:::.is_cfa_residuals(h_data, names(h_data), rep(c("A", "C", "N", "E"), each = 2),
                                               ordinal = FALSE, second = TRUE, hier = hier)
    expect_equal(fit$second$general, c("S", "S", "P", "P"))
    expect_equal(fit$second$factor, c("A", "C", "N", "E"))
    # The diagram draws one ellipse per general, over its own factors.
    # ES: El diagrama dibuja una elipse por general, sobre sus propios factores.
    S <- diag(8); S[S == 0] <- 0.2
    lay <- ItemSemanticLab:::.is_fit_layout(S, names(h_data), rep(c("A", "C", "N", "E"), each = 2), fit$R,
                                            fit$loadings, fit$fcor, fit$second, 0.1)
    expect_equal(lay$top$node$group, c("S", "P"))
    expect_equal(lay$top$edges$factor, c("A", "C", "N", "E"))
    expect_equal(lay$top$edges$label, fit$second$est)
    expect_true(lay$top$node$x[2] - lay$top$node$x[1] >= 2.6)
})

test_that("the analysis fills the second-order tables and keeps the first-order results", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    pre <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = h_defs, model = "e5small", run = FALSE)
    expect_true(pre$genSummary$visible)
    expect_equal(as.data.frame(pre$genSummary)$members, "A, C, N")
    res <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = h_defs, model = "e5small", run = TRUE,
                                   negItems = "n2", showRepro = TRUE, showKeySummary = TRUE)
    expect_equal(as.data.frame(res$anchors)$factor, c("A", "C", "N", "E"))
    gs <- as.data.frame(res$genSummary)
    expect_false(anyNA(gs$meanMembers)); expect_false(anyNA(gs$center))
    gd <- as.data.frame(res$genDefs)
    expect_equal(gd$definition, c("A", "C", "N", "E"))
    expect_equal(gd$member, c("Yes", "Yes", "Yes", "No"))
    gi <- as.data.frame(res$genItems)
    expect_equal(gi$item, c("a1", "a2", "c1", "c2", "n1", "n2"))
    expect_equal(gi$diff, gi$own - gi$gen)
    expect_equal(gi$rev %in% "Yes", c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE))
    expect_true(res$genItems$getColumn("rev")$visible)
    expect_equal(as.data.frame(res$genCoverage)$facet,
                 c("caring, careful and calm", "little worry", "kindness and plans"))
    # The items, the matrix and the first-order comparison do not change with the general line.
    # ES: Los ítems, la matriz y la comparación de primer orden no cambian con la línea general.
    res0 <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                    definitionsText = paste(h_first, collapse = "\n"), model = "e5small", run = TRUE)
    expect_equal(as.data.frame(res0$sim), as.data.frame(res$sim))
    expect_equal(as.data.frame(res0$defSim)$own, as.data.frame(res$defSim)$own)
    expect_false(res0$genSummary$visible)
    st <- res$semNetwork$state
    expect_equal(st$gens$general, "Stability"); expect_equal(dim(st$G), c(8L, 1L))
    code <- res$reproducibilityCode$content
    expect_match(code, "under <- list(Stability = c(\"A\", \"C\", \"N\"))", fixed = TRUE)
    expect_false(inherits(try(parse(text = code), silent = TRUE), "try-error"))
})

test_that("a hierarchy with a problem is reported and left out; the option hides the tables", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    bad <- paste(c(h_first, "Stability > A, X: calm."), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = bad, model = "e5small", run = TRUE)
    expect_true(any(grepl("not the names of the factors: X", h_notices(res), fixed = TRUE)))
    expect_false(res$genSummary$visible)
    expect_equal(as.data.frame(res$anchors)$factor, c("A", "C", "N", "E"))
    off <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = h_defs, model = "e5small", run = TRUE, showGenerals = FALSE)
    expect_false(off$genSummary$visible); expect_false(off$genItems$visible)
    expect_null(off$semNetwork$state$gens)
})

test_that("without factors the generals group free definitions", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    res <- ItemSemanticLab::semsim(itemsText = h_items, definitionsText = h_defs, model = "e5small", run = TRUE)
    expect_equal(as.data.frame(res$anchors)$factor, c("A", "C", "N", "E"))
    expect_true(res$genSummary$visible)
    expect_equal(as.data.frame(res$genDefs)$member, c("Yes", "Yes", "Yes", "No"))
    gi <- as.data.frame(res$genItems)
    # Only items that land clearly on a definition under the general are in the table.
    # ES: Solo los ítems que caen con claridad en una definición bajo el general están en la tabla.
    expect_true(all(gi$construct %in% c("A", "C", "N")))
})

test_that("the box of the second-order definitions gives the same results as the old lines", {
    join <- ItemSemanticLab:::.is_join_generals
    # Each line of the box must declare a general; the others are left out and reported.
    # ES: Cada línea de la caja debe declarar un general; las demás se dejan fuera y se informan.
    j <- join("A: one.\nB: two.", "G > A, B: both.\nG2: no members\n\n")
    expect_equal(j$text, "A: one.\nB: two.\nG > A, B: both.")
    expect_equal(j$bad, "G2: no members")
    expect_equal(join("A: one.", "")$text, "A: one.")
    expect_equal(join("A: one.", NULL)$bad, character())
    expect_equal(join("", "G > A, B")$text, "G > A, B")
    expect_match(ItemSemanticLab:::.is_join_message("G2: no members", function(x) x), "\"G2: no members\"", fixed = TRUE)
    expect_equal(ItemSemanticLab:::.is_join_message(character(), function(x) x), character())

    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    gen_line <- "Stability > A, C, N: caring, careful and calm; little worry; kindness and plans."
    old <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = h_defs, model = "e5small", run = TRUE)
    box <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = paste(h_first, collapse = "\n"), generalsText = gen_line,
                                   model = "e5small", run = TRUE)
    for (t in c("genSummary", "genDefs", "genItems", "genCoverage", "anchors", "sim"))
        expect_equal(as.data.frame(box[[t]]), as.data.frame(old[[t]]), info = t)
    expect_equal(box$semNetwork$state$gens$general, "Stability")
    # Before the button the tables are laid out from the box too.
    # ES: Antes del botón las tablas también se disponen desde la caja.
    pre <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                   definitionsText = paste(h_first, collapse = "\n"), generalsText = gen_line,
                                   model = "e5small", run = FALSE)
    expect_true(pre$genSummary$visible)
    expect_equal(as.data.frame(pre$genSummary)$members, "A, C, N")
    # A line of the box that is not a general is reported; the valid ones are used.
    # ES: Una línea de la caja que no es un general se informa; las válidas se usan.
    mixed <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                     definitionsText = paste(h_first, collapse = "\n"),
                                     generalsText = paste(gen_line, "Plasticity: open and lively.", sep = "\n"),
                                     model = "e5small", run = TRUE)
    expect_true(any(grepl("do not declare a general construct", h_notices(mixed), fixed = TRUE)))
    expect_equal(as.data.frame(mixed$genSummary)$general, "Stability")
    expect_equal(as.data.frame(mixed$anchors)$factor, c("A", "C", "N", "E"))
    # The same general in both boxes is a repeated name, reported like any other.
    # ES: El mismo general en las dos cajas es un nombre repetido, informado como cualquier otro.
    both <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items,
                                    definitionsText = h_defs, generalsText = gen_line, model = "e5small", run = TRUE)
    expect_true(any(grepl("More than one general construct has the name Stability", h_notices(both), fixed = TRUE)))
})

test_that("the diagram uses the declared generals, or says why it cannot", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    two <- paste(c(h_first, "Stability > A, C: calm and careful.", "Plasticity > N, E"), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items, definitionsText = two,
                                   model = "e5small", run = TRUE, showFittedDiagram = TRUE, secondOrder = TRUE,
                                   itemScale = "continuous")
    expect_equal(res$cfaDiagram$state$second$general, c("Stability", "Stability", "Plasticity", "Plasticity"))
    # A general without a definition is only used in the diagram.
    # ES: Un general sin definición solo se usa en el diagrama.
    expect_match(res$genSummary$notes$notext$note, "Plasticity", fixed = TRUE)
    one <- paste(c(h_first, "Stability > A, C: calm and careful."), collapse = "\n")
    res <- ItemSemanticLab::semsim(data = h_data, factors = h_factors, itemsText = h_items, definitionsText = one,
                                   model = "e5small", run = TRUE, showFittedDiagram = TRUE, secondOrder = TRUE,
                                   itemScale = "continuous")
    expect_null(res$cfaDiagram$state$second)
    notes <- unlist(lapply(res$status$notes, function(n) n$note))
    expect_true(any(grepl("not give an identified second-order model", notes, fixed = TRUE)))
})

# -----------------------------------------------------------------------------
# Scenario mode: the general is a declared comparison, like the domain anchor; it never
# competes with the definitions for the closest definition of a scenario.
# ES: Modo escenario: el general es una comparación declarada, como el ancla de dominio;
# nunca compite con las definiciones por la definición más cercana de un escenario.
# -----------------------------------------------------------------------------

hs_scen <- paste(c(
    "S51",
    "SCENARIO: You supervise claims intake after a storm. Four hundred claims are waiting.",
    "A [low]: Hold every payment until an inspector has verified each claim.",
    "B [mid]: Pay photograph-only claims up to a fixed limit and review a sample daily.",
    "C [high]: Pay all photograph-only claims today and accept the losses.",
    "S52",
    "SCENARIO: A colleague asks for your password because their access is not ready.",
    "A [low]: Refuse and tell them to wait for their own access.",
    "B [mid]: Ask the support team to speed up the access and help meanwhile.",
    "C [high]: Give them your password so that the customer is served at once."), collapse = "\n")
hs_defs <- c("Risk taking: willingness to accept uncertain losses in order to act quickly; acting before the information is verified.",
             "Customer orientation: concern for the needs of customers and for serving them promptly.")
hs_box <- list(list(label = "Risk taking", vars = character()))
hs_run <- function(defs, ...) {
    res <- ItemSemanticLab::semsim(data = data.frame(), factors = hs_box, itemsText = hs_scen,
                                   definitionsText = paste(defs, collapse = "\n"), scenarioMode = TRUE, run = TRUE, ...)
    list(res = res, notices = paste(h_notices(res), collapse = " "))
}

test_that("in scenario mode each scenario and option is compared with its general, apart from the definitions", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    base <- hs_run(hs_defs)$res
    gen <- hs_run(c(hs_defs, "Work style > Risk taking, Customer orientation: how a person acts at work, quickly or carefully, for customers."),
                  showKeySummary = TRUE, showRepro = TRUE)
    st0 <- as.data.frame(base$scenStems); st <- as.data.frame(gen$res$scenStems)
    # The closest definition and the margin are the same: the general does not compete.
    # ES: La definición más cercana y el margen son los mismos: el general no compite.
    expect_equal(st$nearest, st0$nearest)
    expect_equal(st$margin, st0$margin)
    expect_equal(st$own, st0$own)
    expect_equal(st$general, c("Work style", "Work style"))
    expect_false(anyNA(st$genSim))
    expect_equal(st$genDiff, st$own - st$genSim)
    expect_true(gen$res$scenStems$getColumn("genSim")$visible)
    expect_false(base$scenStems$getColumn("genSim")$visible)
    op <- as.data.frame(gen$res$scenOptions)
    expect_equal(nrow(op), 6L); expect_false(anyNA(op$genSim))
    expect_equal(as.data.frame(base$scenOptions)$other, op$other)
    note <- gen$res$scenStems$notes$general$note
    expect_true(grepl("does not show a hierarchical structure", note, fixed = TRUE) ||
                grepl("Every scenario is closer", note, fixed = TRUE))
    expect_match(gen$res$reproducibilityCode$content, "General: Work style", fixed = TRUE)
    expect_false(grepl("do not apply to situational judgement items", gen$notices, fixed = TRUE))
})

test_that("in scenario mode the box of the second-order definitions is read too", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    line <- "Work style > Risk taking, Customer orientation: how a person acts at work, quickly or carefully, for customers."
    old <- hs_run(c(hs_defs, line))$res
    box <- hs_run(hs_defs, generalsText = paste(line, "Not a general", sep = "\n"))
    expect_equal(as.data.frame(box$res$scenStems), as.data.frame(old$scenStems))
    expect_match(box$notices, "do not declare a general construct and are left out: \"Not a general\"", fixed = TRUE)
})

test_that("stress cases of the general in scenario mode end in a notice, never an error", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    local_mocked_bindings(.is_embed = h_embed, .package = "ItemSemanticLab")
    bad <- hs_run(c(hs_defs, "Work style > Risk taking, Speed: text"))
    expect_match(bad$notices, "not the names of the factors: Speed", fixed = TRUE)
    expect_false(bad$res$scenStems$getColumn("genSim")$visible)
    expect_equal(nrow(as.data.frame(bad$res$scenStems)), 2L)
    few <- hs_run(c(hs_defs, "Work style > Risk taking: text"))
    expect_match(few$notices, "fewer than two constructs", fixed = TRUE)
    notext <- hs_run(c(hs_defs, "Work style > Risk taking, Customer orientation"))
    expect_match(notext$notices, "scenarios are not compared with them: Work style", fixed = TRUE)
    expect_false(notext$res$scenStems$getColumn("genSim")$visible)
    # With a Domain line too, both are declared comparisons and neither changes the other.
    # ES: Con una línea de dominio también, ambas son comparaciones declaradas.
    dom <- hs_run(c(hs_defs, "Domain: an insurance company and its office.",
                    "Work style > Risk taking, Customer orientation: how a person acts at work."))
    st <- as.data.frame(dom$res$scenStems)
    expect_false(anyNA(st$domain)); expect_false(anyNA(st$genSim))
    # The option off hides the comparison.
    # ES: La opción apagada oculta la comparación.
    off <- hs_run(c(hs_defs, "Work style > Risk taking, Customer orientation: how a person acts at work."),
                  showGenerals = FALSE)
    expect_false(off$res$scenStems$getColumn("genSim")$visible)
})
