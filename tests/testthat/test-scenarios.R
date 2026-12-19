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
# ItemSemanticLab - scenario mode (1.6.0): reading of the blocks, the analysis and
# its stress cases. The contract is the one of the editors (docs/STRESS_TESTS.md):
# nothing stops except a result that would mislead; everything else ends in results
# and a notice that names the scenario and the option. Never an error of R.
#
# ES: Modo escenario: lectura de los bloques, el análisis y sus casos de estrés. Nada
# detiene salvo un resultado engañoso; lo demás termina en resultados y un aviso que
# nombra el escenario y la opción. Nunca un error de R.
# -----------------------------------------------------------------------------

sc_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v / sqrt(sum(v^2))
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}

local_scen <- function(env = parent.frame()) {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(.local_envir = env),
                        LOCALAPPDATA = "", .local_envir = env)
    local_mocked_bindings(.is_embed = sc_embed, .package = "ItemSemanticLab", .env = env)
}

J <- function(...) paste(c(...), collapse = "\n")
parse <- function(x) ItemSemanticLab:::.is_parse_scenarios(x)
ids <- function(p) vapply(p$scen, function(s) s$id, "")

s51 <- J("S51",
         "SCENARIO: You supervise claims intake after a storm. Four hundred claims are",
         "waiting, inspectors cannot reach the area for three days.",
         "What do you do?",
         "A [low]: Hold every payment until an inspector has verified each claim.",
         "B [mid]: Pay photograph-only claims up to a fixed limit, review a sample",
         "daily, and stop the fast track if errors pass the agreed threshold.",
         "C [high]: Pay all photograph-only claims today and accept the losses.")
s52 <- J("S52",
         "SCENARIO: A colleague asks for your password because their access is not ready.",
         "A [low]: Refuse and tell them to wait for their own access.",
         "B [mid]: Ask the support team to speed up the access and help meanwhile.",
         "C [high]: Give them your password so that the customer is served at once.")
sc_defs <- J("Risk taking: willingness to accept uncertain losses in order to act quickly; acting before the information is verified.",
             "Customer orientation: concern for the needs of customers and for serving them promptly.")

sc_run <- function(items, defs = sc_defs, factors = list(list(label = "Risk taking", vars = character())),
                   data = data.frame(), ...) {
    res <- tryCatch(ItemSemanticLab::semsim(data = data, factors = factors, itemsText = items,
                                            definitionsText = defs, scenarioMode = TRUE,
                                            run = TRUE, ...),
                    error = function(e) e)
    if (inherits(res, "error")) {
        expect_false(is.null(res$code),
                     info = paste("an error of R instead of a message for the user:", conditionMessage(res)))
        return(list(error = conditionMessage(res), notices = "", res = NULL))
    }
    notices <- unlist(lapply(res$items, function(x) if (inherits(x, "Notice")) x$content))
    list(error = NULL, notices = paste(notices, collapse = " "), res = res)
}

# -----------------------------------------------------------------------------
# 1. Reading of the blocks.
# ES: 1. Lectura de los bloques.
# -----------------------------------------------------------------------------

test_that("a block is read as identifier, scenario over several lines and options", {
    p <- parse(s51)
    expect_length(p$scen, 1)
    s <- p$scen[[1]]
    expect_equal(s$id, "S51")
    expect_match(s$stem, "^You supervise .* What do you do\\?$")
    expect_equal(s$options$letter, c("A", "B", "C"))
    expect_equal(s$options$level, c(1, 2, 3))
    # An option continues on the next line.
    # ES: Una opción sigue en la línea siguiente.
    expect_match(s$options$text[2], "review a sample daily, and stop", fixed = TRUE)
    expect_length(p$notes, 0)
})

test_that("every marker of the scenario is accepted, in any capitals and with or without accent", {
    for (m in c("SCENARIO:", "scenario:", "Escenario:", "SITUACIÓN:", "situacion:", "Situation:", "STEM:"))
        expect_equal(parse(J("X1", paste(m, "Some text."), "A [low]: a", "B [high]: b"))$scen[[1]]$stem,
                     "Some text.", info = m)
})

test_that("blocks are split by blank lines, by a new marker or by a new identifier", {
    expect_equal(ids(parse(J(s51, "", s52))), c("S51", "S52"))
    expect_equal(ids(parse(J(s51, s52))), c("S51", "S52"))            # no blank line
    two <- J("SCENARIO: first.", "A [low]: a", "B [high]: b", "SCENARIO: second.", "A [low]: c")
    expect_equal(length(parse(two)$scen), 2)
    # A blank line before an option does not split the block.
    # ES: Una línea en blanco antes de una opción no divide el bloque.
    p <- parse(J("S1", "SCENARIO: text.", "", "A [low]: a", "", "B [high]: b"))
    expect_length(p$scen, 1)
    expect_equal(nrow(p$scen[[1]]$options), 2)
})

test_that("levels: words, numbers, Spanish words, empty and unknown", {
    lv <- ItemSemanticLab:::.is_scen_level(c("low", "MID", "High", "-5", "+10", "0,5", "alto", "", "weird"))
    expect_equal(lv$value, c(1, 2, 3, -5, 10, 0.5, 3, NA, NA))
    expect_equal(lv$kind, c(rep("word", 3), rep("number", 3), "word", "none", "unknown"))
})

# -----------------------------------------------------------------------------
# 2. Stress cases of the user's specification (docs/STRESS_TESTS.md).
# ES: 2. Casos de estrés de la especificación del usuario.
# -----------------------------------------------------------------------------

test_that("a block without identifier is numbered and reported, and goes on", {
    p <- parse(J("SCENARIO: no name.", "A [low]: a", "B [high]: b"))
    expect_equal(ids(p), "S1")
    expect_equal(p$notes$auto, "S1")
    expect_false(p$scen[[1]]$stop)
    p_es <- ItemSemanticLab:::.is_parse_scenarios(J("SCENARIO: x.", "A [low]: a"), fmt = "E%d")
    expect_equal(ids(p_es), "E1")
})

test_that("a scenario without options is analysed as an item, with a notice", {
    p <- parse(J("S1", "SCENARIO: only the scenario."))
    expect_false(p$scen[[1]]$stop)
    expect_equal(p$notes$no_options, "S1")
})

test_that("an option without level enters the profiles but not the order", {
    p <- parse(J("S1", "SCENARIO: text.", "A [low]: a", "B: b", "C [high]: c"))
    expect_equal(p$notes$no_level, "S1 B")
    expect_true(is.na(p$scen[[1]]$options$level[2]))
})

test_that("equal levels in every option: no order to check, with a notice", {
    p <- parse(J("S1", "SCENARIO: text.", "A [mid]: a", "B [mid]: b"))
    expect_equal(p$notes$equal_levels, "S1")
    o <- ItemSemanticLab:::.is_scen_order(diag(2), c(2, 2), c("word", "word"))
    expect_equal(o$why, "equal")
})

test_that("two options with the same text are reported as an exact copy", {
    p <- parse(J("S1", "SCENARIO: text.", "A [low]: Pay now.", "B [high]: pay  now"))
    expect_equal(p$notes$copies, "S1 A = B")
})

test_that("an empty scenario with options stops only that scenario", {
    p <- parse(J("S1", "SCENARIO:", "A [low]: a", "B [high]: b", "", s52))
    expect_true(p$scen[[1]]$stop)
    expect_false(p$scen[[2]]$stop)
    expect_equal(p$notes$empty_stem, "S1")
})

test_that("without the marker: the block is the scenario with no options, empty with options", {
    p <- parse(J("S1", "Just the text", "on two lines"))
    expect_equal(p$scen[[1]]$stem, "Just the text on two lines")
    expect_false(p$scen[[1]]$stop)
    p <- parse(J("S2", "Text without marker", "A [low]: a", "B [high]: b"))
    expect_true(p$scen[[1]]$stop)
    expect_equal(p$notes$no_marker, "S2")
    msg <- ItemSemanticLab:::.is_scen_notes_text(p$notes, function(s) s)
    expect_true(any(grepl("Write SCENARIO: before", msg, fixed = TRUE)))
})

test_that("words and numbers mixed: the order is not checked, with a notice", {
    p <- parse(J("S1", "SCENARIO: text.", "A [low]: a", "B [5]: b"))
    expect_equal(p$notes$mixed, "S1")
    o <- ItemSemanticLab:::.is_scen_order(diag(2), c(1, 5), c("word", "number"))
    expect_equal(o$why, "mixed")
})

test_that("typographic quotes and invisible characters are normalised without a notice", {
    p <- parse(J("S1\u200b", "SCENARIO:\u00a0\u201cQuoted\u201d text.", "A [low]: it\u2019s a", "B [high]: b"))
    expect_equal(p$scen[[1]]$id, "S1")
    expect_equal(p$scen[[1]]$stem, "\"Quoted\" text.")
    expect_equal(p$scen[[1]]$options$text[1], "it's a")
    expect_length(p$notes, 0)
    # Text that is not UTF-8 changes when it is read, so it is reported.
    # ES: Un texto que no es UTF-8 cambia al leerse, así que se informa.
    expect_true(isTRUE(parse("S1\nSCENARIO: caf\xe9.\nA [low]: a")$notes$recoded))
})

test_that("repeated identifiers and repeated letters are made unique", {
    p <- parse(J(s52, "", s52))
    expect_equal(ids(p), c("S52", "S52_1"))
    p <- parse(J("S1", "SCENARIO: t.", "A [low]: a", "A [high]: b"))
    expect_equal(p$scen[[1]]$options$letter, c("A", "A_1"))
})

test_that("an empty editor or only blank lines gives no scenario", {
    expect_length(parse("")$scen, 0)
    expect_length(parse("\n \n\t\n")$scen, 0)
    expect_length(parse(NULL)$scen, 0)
})

# -----------------------------------------------------------------------------
# 3. The order check: never circular.
# ES: 3. La comprobación de orden: nunca circular.
# -----------------------------------------------------------------------------

test_that("an option is never compared with itself: a lone pole has no contrast", {
    O <- matrix(c(1, .8, .6, .8, 1, .8, .6, .8, 1), 3)
    o <- ItemSemanticLab:::.is_scen_order(O, c(1, 2, 3), rep("word", 3))
    expect_true(is.na(o$contrast[1])); expect_true(is.na(o$contrast[3]))
    expect_equal(o$contrast[2], 0)
    expect_length(o$wrong, 0)                 # the middle option lies between the poles
    expect_true(is.na(o$rho))                 # fewer than 4 options with a contrast
    expect_equal(o$orders, 6)
    # The middle option farther from the low pole than the high option: not coherent.
    # ES: La opción del medio más lejos del polo bajo que la alta: no coherente.
    O2 <- matrix(c(1, .5, .7, .5, 1, .8, .7, .8, 1), 3)
    o2 <- ItemSemanticLab:::.is_scen_order(O2, c(1, 2, 3), rep("word", 3))
    expect_length(o2$wrong, 1)
})

test_that("Spearman is computed only with four or more options with a contrast", {
    set.seed(1)
    E <- matrix(stats::rnorm(6 * 8), 6); E <- E / sqrt(rowSums(E^2))
    O <- E %*% t(E)
    o <- ItemSemanticLab:::.is_scen_order(O, c(1, 1, 2, 2, 3, 3), rep("number", 6))
    expect_equal(o$n_rho, 6)
    expect_false(is.na(o$rho))
})

test_that("options of different level that are almost the same text are not judged", {
    O <- matrix(c(1, .99, .7, .99, 1, .7, .7, .7, 1), 3)
    o <- ItemSemanticLab:::.is_scen_order(O, c(1, 2, 3), rep("word", 3))
    expect_equal(o$why, "close")
})

# -----------------------------------------------------------------------------
# 4. The analysis, end to end.
# ES: 4. El análisis, de principio a fin.
# -----------------------------------------------------------------------------

test_that("scenario mode fills its four tables and hides the tables of the items", {
    local_scen()
    out <- sc_run(J(s51, "", s52, "", "S53", "SCENARIO: one more.", "A [low]: x", "B [high]: y"),
                  defs = J(sc_defs, "Domain: handling insurance claims in a regional office."),
                  scenCheckOrder = TRUE)
    expect_null(out$error)
    r <- out$res
    st <- as.data.frame(r$scenStems)
    expect_equal(st$id, c("S51", "S52", "S53"))
    expect_equal(st$factor, rep("Risk taking", 3))
    expect_true(all(is.finite(st$own)))
    expect_true(all(is.finite(st$domain)))
    expect_true(r$scenStems$getColumn("domain")$visible)
    op <- as.data.frame(r$scenOptions)
    expect_equal(nrow(op), 8)
    expect_equal(nrow(as.data.frame(r$scenOrder)), 3)
    expect_equal(nrow(as.data.frame(r$scenPairs)), 3 + 3 + 1)
    for (nm in c("sim", "summary", "pairs", "withinBetween", "heatmap", "dendrogram", "interpretation"))
        expect_false(r[[nm]]$visible, info = nm)
    expect_true(r$scenStems$visible)
    expect_match(r$keySummary$content, "3 scenarios analysed", fixed = TRUE)
    expect_match(r$method$content, "situational judgement scenarios", fixed = TRUE)
    expect_match(r$reproducibilityCode$content, "loo <- function", fixed = TRUE)
})

test_that("the order check is off by default and says so", {
    local_scen()
    out <- sc_run(s51)
    expect_null(out$error)
    expect_false(out$res$scenOrder$getColumn("order")$visible)
    expect_false(out$res$scenOptions$getColumn("contrast")$visible)
    expect_false(grepl("loo <- function", out$res$reproducibilityCode$content, fixed = TRUE))
})

test_that("stress cases end in results and notices, never in an error of R", {
    local_scen()
    cases <- list(
        no_options = J("S1", "SCENARIO: only the scenario."),
        no_level = J("S1", "SCENARIO: text here.", "A [low]: a one", "B: b two", "C [high]: c three"),
        equal = J("S1", "SCENARIO: text here.", "A [mid]: a one", "B [mid]: b two"),
        copies = J("S1", "SCENARIO: text here.", "A [low]: Pay now.", "B [high]: pay now"),
        mixed = J("S1", "SCENARIO: text here.", "A [low]: a one", "B [5]: b two"),
        one_empty = J("S1", "SCENARIO:", "A [low]: a", "", s52),
        no_marker = J("S2", "Text without marker", "A [low]: a", "B [high]: b", "", s51),
        unknown_level = J("S1", "SCENARIO: text here.", "A [lowest]: a one", "B [high]: b two"),
        long = J("S1", paste("SCENARIO:", paste(rep("word", 320), collapse = " ")), "A [low]: a", "B [high]: b"))
    for (nm in names(cases)) {
        out <- sc_run(cases[[nm]], scenCheckOrder = TRUE)
        expect_null(out$error, info = nm)
        expect_true(nzchar(out$notices), info = nm)
    }
})

test_that("only empty scenarios: nothing is analysed and the notice says why", {
    local_scen()
    out <- sc_run(J("S1", "SCENARIO:", "A [low]: a", "B [high]: b"))
    expect_null(out$error)
    expect_match(out$notices, "no demand of the construct to judge", fixed = TRUE)
    expect_equal(nrow(as.data.frame(out$res$scenStems)), 0)
})

test_that("an empty editor in scenario mode asks for a scenario", {
    local_scen()
    out <- sc_run("")
    expect_match(out$error, "Write at least one scenario", fixed = TRUE)
})

test_that("with variables, scenarios are linked by name and take the construct of their box", {
    local_scen()
    factors <- list(list(label = "Risk taking", vars = c("S51", "S52")),
                    list(label = "Customer orientation", vars = "S60"))
    data <- data.frame(S51 = 1:3, S52 = 1:3, S60 = 1:3)
    s60 <- J("S60", "SCENARIO: A customer calls angry about a delay.", "A [low]: Read the policy aloud.",
             "B [high]: Listen, apologise and solve the problem today.")
    out <- sc_run(J(s51, "", s52, "", s60), factors = factors, data = data)
    expect_null(out$error)
    st <- as.data.frame(out$res$scenStems)
    expect_equal(st$factor, c("Risk taking", "Risk taking", "Customer orientation"))
    # A name that is not a variable is the link message of the items.
    # ES: Un nombre que no es una variable da el mensaje de vínculo de los ítems.
    out <- sc_run(J(s51, "", "S99", "SCENARIO: x.", "A [low]: a"), factors = factors, data = data)
    expect_match(out$error, "S99", fixed = TRUE)
})

test_that("a definition named differently from the box gets the existing notice and is left out", {
    local_scen()
    factors <- list(list(label = "Risk taking", vars = "S51"))
    out <- sc_run(s51, defs = "Risktaking: a definition with another name.", factors = factors,
                  data = data.frame(S51 = 1:3))
    expect_null(out$error)
    expect_match(out$notices, "not the names of the factors", fixed = TRUE)
})

test_that("the domain line is reserved in both languages and never a construct", {
    d <- ItemSemanticLab:::.is_split_domain(J("Dominio: seguros.", "A: def", "domain: other"))
    expect_equal(d$domain, "seguros.")
    expect_true(d$repeated)
    expect_equal(d$text, "A: def")
})

# -----------------------------------------------------------------------------
# 5. Factors of the scenarios declared without data (option scenFactors, 1.9.0).
# ES: 5. Factores de los escenarios declarados sin datos.
# -----------------------------------------------------------------------------

test_that("the declared factors give each scenario its definitions and report the rest", {
    decl <- ItemSemanticLab:::.is_scen_declared
    defs <- c("Risk taking", "Customer orientation")
    expect_null(decl(NULL, "S1", defs))
    expect_null(decl(list(list(label = "Risk taking", vars = list())), "S1", defs))
    boxes <- list(list(label = "risk taking", vars = list("S1", "S2")),
                  list(label = "Customer orientation", vars = list("S2", "S9")),
                  list(label = "Empathy", vars = list("S3")))
    d <- decl(boxes, c("S1", "S2", "S3", "S4"), defs)
    expect_equal(d$sets, list("Risk taking", c("Risk taking", "Customer orientation"),
                              character(), character()))
    expect_equal(d$unknown, "Empathy")
    expect_equal(d$missing, "S9")
    expect_equal(d$unassigned, c("S3", "S4"))
    msg <- ItemSemanticLab:::.is_scen_declared_message(d, function(x) x)
    expect_length(msg, 3)
    expect_match(msg[1], "Empathy", fixed = TRUE)
    expect_match(msg[2], "S9", fixed = TRUE)
    expect_match(msg[3], "S3, S4", fixed = TRUE)
})

test_that("a scenario is away only when the closest definition is none of its own", {
    st <- data.frame(factor = c("A", "A, B", "", "A"), own = c(.5, .5, NA, NA),
                     nearest = c("B", "B", "B", "B"), stringsAsFactors = FALSE)
    expect_equal(ItemSemanticLab:::.is_scen_away(st), c(TRUE, FALSE, FALSE, FALSE))
})

test_that("without data the scenarios take the factors dragged to their boxes", {
    local_scen()
    s60 <- J("S60", "SCENARIO: A customer calls angry about a delay.", "A [low]: Read the policy aloud.",
             "B [high]: Listen, apologise and solve the problem today.")
    boxes <- list(list(label = "Risk taking", vars = list("S51", "S52")),
                  list(label = "Customer orientation", vars = list("S52", "S60")))
    none <- list(list(label = "Factor 1", vars = character()))
    out <- sc_run(J(s51, "", s52, "", s60), factors = none, scenFactors = boxes)
    expect_null(out$error)
    st <- as.data.frame(out$res$scenStems)
    expect_equal(st$factor, c("Risk taking", "Risk taking, Customer orientation", "Customer orientation"))
    expect_true(all(is.finite(st$own)))
    # With two factors the own definition is the closer of the two, and neither is
    # contamination for its options.
    # ES: Con dos factores la definición propia es la más cercana de las dos, y ninguna
    # es contaminación para sus opciones.
    op <- as.data.frame(out$res$scenOptions)
    s52op <- op[op$id == "S52", ]
    expect_true(all(is.na(s52op$other) | s52op$other == ""))
    expect_false(grepl("in no box", out$notices, fixed = TRUE))
    # The link table shows the same factors and says where they come from (Archie's
    # AOT-SJT report showed "(none)" for every scenario).
    # ES: La tabla de vínculo muestra los mismos factores y dice de dónde salen.
    lk <- as.data.frame(out$res$link)
    expect_equal(lk$factor, st$factor)
    expect_match(out$res$link$notes$source$note, "Semantic factors", fixed = TRUE)
    # A scenario left out of every box has no own definition, and the notice names it.
    # ES: Un escenario sin caja no tiene definición propia, y el aviso lo nombra.
    out <- sc_run(J(s51, "", s52, "", s60), factors = none,
                  scenFactors = list(list(label = "Risk taking", vars = list("S51")),
                                     list(label = "Gone", vars = list("S52", "S77"))))
    expect_null(out$error)
    st <- as.data.frame(out$res$scenStems)
    expect_equal(st$factor[1], "Risk taking")
    expect_true(all(is.na(st$factor[2:3]) | st$factor[2:3] == ""))
    expect_true(is.na(st$own[2]))
    expect_match(out$notices, "in no box of Semantic factors, so they have no own definition: S52, S60", fixed = TRUE)
    expect_match(out$notices, "Gone", fixed = TRUE)
    lk <- as.data.frame(out$res$link)
    expect_equal(lk$factor, c("Risk taking", "(none)", "(none)"))
})

test_that("nothing declared works as before, and with data the boxes are ignored", {
    local_scen()
    none <- list(list(label = "Factor 1", vars = character()))
    out <- sc_run(J(s51, "", s52), factors = none, scenFactors = list())
    expect_null(out$error)
    f <- as.data.frame(out$res$scenStems)$factor
    expect_true(all(is.na(f) | f == ""))
    factors <- list(list(label = "Risk taking", vars = c("S51", "S52")))
    out <- sc_run(J(s51, "", s52), factors = factors, data = data.frame(S51 = 1:3, S52 = 1:3),
                  scenFactors = list(list(label = "Customer orientation", vars = list("S51"))))
    expect_null(out$error)
    expect_equal(as.data.frame(out$res$scenStems)$factor, c("Risk taking", "Risk taking"))
    expect_match(out$notices, "boxes of Semantic factors are ignored", fixed = TRUE)
    expect_equal(as.data.frame(out$res$link)$factor, c("Risk taking", "Risk taking"))
    expect_null(out$res$link$notes$source)
})
