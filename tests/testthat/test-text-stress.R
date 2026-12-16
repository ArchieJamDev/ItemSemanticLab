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
# ItemSemanticLab - stress tests of the texts of the items and of the definitions.
#
# The two editors are free text, so mistakes in them are far more common than
# mistakes in the data: lines pasted twice, names written in other capitals,
# invisible characters copied from a word processor, a numbered list, a whole
# paragraph as one item... Each case below is a mistake that a user can make, and
# the contract is always the same: the analysis either runs, or stops with a
# message (jmvcore::reject(), which carries a `code`) that names what is wrong and
# says what to do. It never ends in an error of R. The cases, what each one expects
# and how to run them are documented in docs/STRESS_TESTS.md.
#
# ES: Pruebas de estrés de los textos de los ítems y de las definiciones. Los dos
# editores son texto libre, así que los errores en ellos son mucho más comunes que en
# los datos. Cada caso es un error que un usuario puede cometer, y el contrato es
# siempre el mismo: el análisis corre, o se detiene con un mensaje (jmvcore::reject(),
# que lleva un `code`) que nombra el problema y dice qué hacer. Nunca termina en un
# error de R. Los casos, lo que espera cada uno y cómo ejecutarlos están en
# docs/STRESS_TESTS.md.
# -----------------------------------------------------------------------------

# Deterministic embeddings (words hashed to vectors), so that no model is needed.
# ES: Incrustaciones deterministas (palabras convertidas en vectores), sin modelo.
stress_embed <- function(path, texts, prefix, checkpoint = NULL) {
    E <- t(vapply(texts, function(t) {
        w <- tolower(strsplit(gsub("[^[:alpha:] ]", " ", t), " +")[[1]])
        v <- rep(0.05, 32)
        for (x in w[nchar(w) > 2]) { set.seed(sum(utf8ToInt(x))); v <- v + stats::rnorm(32) }
        v / sqrt(sum(v^2))
    }, numeric(32), USE.NAMES = FALSE))
    list(E = E)
}

st_factors <- list(list(label = "Agency", vars = c("a1", "a2")),
                   list(label = "Pathways", vars = c("p1", "p2")))
st_data <- data.frame(a1 = 1:6, a2 = c(2, 1, 4, 3, 5, 6), p1 = c(1, 3, 2, 5, 4, 6), p2 = 6:1)
st_items <- c("a1: I energetically pursue my goals.", "a2: I meet the goals that I set.",
              "p1: I can think of many ways around a problem.",
              "p2: There are lots of ways around any problem.")
st_defs <- "Agency: energy to pursue and meet goals.\nPathways: thinking of ways around a problem."
J <- function(...) paste(c(...), collapse = "\n")

# Runs the analysis with the button pressed and returns list(error, notices, link,
# res). `error` is NULL, or the message of a jmvcore::reject(); an error of R makes
# the test fail here, with its message.
# ES: Corre el análisis con el botón pulsado. `error` es NULL o el mensaje de un
# jmvcore::reject(); un error de R hace fallar la prueba aquí, con su mensaje.
stress_run <- function(items, defs = st_defs, factors = st_factors, data = st_data, ...) {
    res <- tryCatch(ItemSemanticLab::semsim(data = data, factors = factors, itemsText = items,
                                            definitionsText = defs, model = "e5small",
                                            run = TRUE, ...),
                    error = function(e) e)
    if (inherits(res, "error")) {
        expect_false(is.null(res$code),
                     info = paste("an error of R instead of a message for the user:", conditionMessage(res)))
        return(list(error = conditionMessage(res), notices = character(), link = NULL, res = NULL))
    }
    notices <- unlist(lapply(res$items, function(x) if (inherits(x, "Notice")) x$content))
    list(error = NULL, notices = paste(notices, collapse = " "), link = as.data.frame(res$link), res = res)
}

local_stress <- function(env = parent.frame()) {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(.local_envir = env),
                        LOCALAPPDATA = "", .local_envir = env)
    local_mocked_bindings(.is_embed = stress_embed, .package = "ItemSemanticLab", .env = env)
}

# -----------------------------------------------------------------------------
# 1. Cleaning of the text: line breaks, invisible characters, encodings.
# ES: 1. Limpieza del texto: saltos de línea, caracteres invisibles, codificaciones.
# -----------------------------------------------------------------------------

test_that("every kind of line break separates the lines", {
    lines_of <- function(x) ItemSemanticLab:::.is_lines(x)
    expect_equal(lines_of("a\nb\nc"), c("a", "b", "c"))
    expect_equal(lines_of("a\r\nb\r\nc"), c("a", "b", "c"))            # Windows
    expect_equal(lines_of("a\rb\rc"), c("a", "b", "c"))                # old Mac
    expect_equal(lines_of("a b c\u0085d"), c("a", "b", "c", "d"))  # Unicode
    expect_equal(lines_of("a\r\n\r\n\n  \t \nb"), c("a", "b"))         # blank lines
})

test_that("invisible characters and Unicode spaces do not hide a name", {
    clean <- function(x) ItemSemanticLab:::.is_clean_text(x)
    expect_equal(clean("﻿a1: text"), "a1: text")                  # byte-order mark
    expect_equal(clean("a1​: te­xt"), "a1: text")            # zero width, soft hyphen
    expect_equal(clean("a1: text here"), "a1: text here")    # no-break spaces
    expect_equal(clean("a1:\ttext"), "a1:\ttext")                      # a tab stays
    expect_equal(clean("a\001b\033c"), "a b c")                        # control characters
    expect_equal(clean(NULL), ""); expect_equal(clean(NA), ""); expect_equal(clean(character()), "")
})

test_that("text that is not valid UTF-8 is read as Windows-1252 instead of failing", {
    latin <- "a1: caf\xe9 \x93ok\x94"
    expect_false(validUTF8(latin))
    out <- ItemSemanticLab:::.is_clean_text(latin)
    expect_true(validUTF8(out))
    expect_equal(out, "a1: café “ok”")
    expect_equal(ItemSemanticLab:::.is_link_items(latin, "a1")$items$text, "café “ok”")
})

# -----------------------------------------------------------------------------
# 2. Link of the item texts to the variables.
# ES: 2. Vínculo de los textos de los ítems con las variables.
# -----------------------------------------------------------------------------

link <- function(x, vars = c("a1", "a2", "p1", "p2")) ItemSemanticLab:::.is_link_items(x, vars)
msg <- function(p) ItemSemanticLab:::.is_link_message(p, function(s) s)

test_that("names written in other capitals are linked when there is no doubt", {
    out <- link(J("A1: one", "A2: two", "P1: three", "p2: four"))
    expect_equal(out$items$how, rep("name", 4))
    expect_equal(out$items$text, c("one", "two", "three", "four"))
    # Two variables that differ only in capitals need the exact name.
    # ES: Dos variables que solo difieren en mayúsculas necesitan el nombre exacto.
    out <- link(J("a: one", "A: two"), vars = c("a", "A"))
    expect_equal(out$items$text, c("one", "two"))
})

test_that("a name with no text is reported, not taken as the text of another item", {
    for (line in c("a1:", "a1: ", "a1", "a1 -", "a1.")) {
        out <- link(J(line, "a2: two", "p1: three", "p2: four"))
        expect_null(out$items, info = line)
        expect_equal(out$problems$empty, "a1", info = line)
        expect_match(msg(out$problems), "no text after it: a1", info = line)
    }
    out <- link(J("zz:", "a1: one", "a2: two", "p1: three", "p2: four"))
    expect_equal(out$problems$unknown, "zz")
})

test_that("a numbered list gets a hint about the numbers", {
    out <- link(J("1. one", "2. two", "3. three", "4. four"))
    expect_true(out$problems$numbered)
    expect_match(msg(out$problems), "start with a number and a period", fixed = TRUE)
    # A number among other unknown names is only one more unknown name.
    # ES: Un número entre otros nombres desconocidos es solo un nombre desconocido más.
    out <- link(J("a1: one", "a2: two", "p1: three", "p2: four", "zz: five", "7) six"))
    expect_equal(out$problems$unknown, c("zz", "7"))
    expect_null(out$problems$numbered)
})

test_that("extra colons, tabs, hyphens and periods after the name are understood", {
    out <- link(J("a1: Note: I pursue: my goals", "a2\ttwo", "p1 - three", "p2. four"))
    expect_equal(out$items$text, c("Note: I pursue: my goals", "two", "three", "four"))
    expect_equal(out$items$how, rep("name", 4))
})

test_that("a line pasted twice is told apart from two different texts for one item", {
    out <- link(J(st_items, "a1: I energetically pursue my goals."))
    expect_equal(out$problems$copies, "a1"); expect_null(out$problems$repeated)
    expect_match(msg(out$problems), "written twice with the same text", fixed = TRUE)
    # Only capitals, spaces or the final period differ: still a copy.
    # ES: Solo difieren mayúsculas, espacios o el punto final: sigue siendo copia.
    out <- link(J(st_items, "a1:  i ENERGETICALLY pursue   my goals"))
    expect_equal(out$problems$copies, "a1")
    out <- link(J(st_items, "a1: Something else."))
    expect_equal(out$problems$repeated, "a1"); expect_null(out$problems$copies)
})

test_that("a block pasted twice without names is counted and pointed out", {
    plain <- sub("^..: ", "", st_items)
    out <- link(J(plain, plain))
    expect_equal(out$problems$extra, 4L)
    expect_equal(out$problems$extra_copies, 4L)
    expect_match(msg(out$problems), "pasted twice", fixed = TRUE)
    out <- link(J(plain, "one more"))
    expect_match(msg(out$problems), "There is 1 text without a name", fixed = TRUE)
})

test_that("variable names that contain others or regex characters are linked exactly", {
    vars <- c("A1", "A10", "A1.1", "q(1)", "x+y")
    out <- link(J("A10: ten", "A1: one", "A1.1: one dot one", "q(1): paren", "x+y: plus"), vars)
    expect_equal(out$items$text, c("one", "ten", "one dot one", "paren", "plus"))
})

test_that("texts only of numbers, symbols or one letter are kept as they are", {
    out <- link(J("a1: 1", "a2: 3.5", "p1: !", "p2: x"))
    expect_equal(out$items$text, c("1", "3.5", "!", "x"))
})

test_that("thousands of items are linked quickly", {
    n <- 3000
    vars <- sprintf("i%04d", seq_len(n))
    x <- paste0(rev(vars), ": text of ", rev(vars), collapse = "\n")
    t0 <- proc.time()[["elapsed"]]
    out <- link(x, vars)
    expect_lt(proc.time()[["elapsed"]] - t0, 30)
    expect_equal(out$items$text[1], "text of i0001")
    expect_equal(out$items$how, rep("name", n))
})

# -----------------------------------------------------------------------------
# 3. Link of the definitions to the factors.
# ES: 3. Vínculo de las definiciones con los factores.
# -----------------------------------------------------------------------------

ldef <- function(x, f = c("Agency", "Pathways"), empty = character())
    ItemSemanticLab:::.is_link_definitions(x, f, empty)
dmsg <- function(p) ItemSemanticLab:::.is_definitions_message(p, function(s) s)

test_that("a definition pasted twice is told apart from two different definitions", {
    out <- ldef("Agency: energy.\nAgency: energy.\nPathways: ways.")
    expect_equal(out$problems$copies, "Agency")
    expect_match(dmsg(out$problems), "written twice with the same text", fixed = TRUE)
    out <- ldef("Agency: energy.\nAgency: will.\nPathways: ways.")
    expect_equal(out$problems$repeated, "Agency")
})

test_that("a definition for a factor box without items is left out with a note", {
    out <- ldef("Agency: energy.\nPathways: ways.\nOther: something.", empty = "Other")
    expect_length(out$problems, 0)
    expect_equal(out$notes$no_items, "Other")
    expect_equal(out$defs$factor, c("Agency", "Pathways"))
})

test_that("definitions survive line breaks, invisible characters and capitals", {
    out <- ldef("﻿AGENCY: energy to pursue goals.\rpathways: ways around a problem.")
    expect_length(out$problems, 0)
    expect_equal(out$defs$text, c("energy to pursue goals.", "ways around a problem."))
})

test_that("empty factor names take the name of their position, and repeated ones are reported", {
    f <- list(list(label = "", vars = "a1"), list(label = "  ", vars = "p1"), list(label = "Empty", vars = character()))
    expect_equal(ItemSemanticLab:::.is_box_labels(f), c("Factor 1", "Factor 2", "Empty"))
    expect_equal(ItemSemanticLab:::.is_factor_labels(f), c("Factor 1", "Factor 2"))
    expect_equal(ItemSemanticLab:::.is_factor_labels(f, with_items = FALSE), "Empty")
    expect_equal(ItemSemanticLab:::.is_factor_label_problems(f)$empty, c("Factor 1", "Factor 2"))
    f2 <- list(list(label = "F", vars = "a1"), list(label = "f", vars = "p1"))
    expect_equal(ItemSemanticLab:::.is_factor_label_problems(f2)$repeated, c("F", "f"))
})

# -----------------------------------------------------------------------------
# 4. Copies of texts (cut and paste).
# ES: 4. Copias de textos (cortar y pegar).
# -----------------------------------------------------------------------------

test_that("copies are found apart from capitals, spaces, line breaks and punctuation", {
    copies <- ItemSemanticLab:::.is_copies(
        c("I feel calm.", "i  FEEL calm", "I feel calm!", "Other text", "", ""),
        c("x1", "x2", "x3", "x4", "x5", "x6"))
    expect_equal(copies, list(c("x1", "x2", "x3")))      # empty texts are never copies
})

# -----------------------------------------------------------------------------
# 5. The whole analysis: every mistake ends in results or in a clear message.
# ES: 5. El análisis completo: cada error termina en resultados o en un mensaje claro.
# -----------------------------------------------------------------------------

test_that("mistakes in the item editor stop the analysis with a clear message", {
    local_stress()
    cases <- list(
        list("an empty editor", "", "These items have no text: a1, a2, p1, p2"),
        list("only spaces and tabs", "   \n \t \n", "These items have no text"),
        list("an item missing", J(st_items[1:3]), "These items have no text: p2"),
        list("an unknown name", J(st_items, "zz: what"), "not among the items of the factors: zz"),
        list("a name with no text", J("a1:", st_items[-1]), "no text after it: a1"),
        list("two texts for one item", J(st_items, "a1: other"), "more than one text: a1"),
        list("one line pasted twice", J(st_items, st_items[1]), "written twice with the same text"),
        list("a numbered list", J(paste0(1:4, ". ", sub("^..: ", "", st_items))), "start with a number"),
        list("a line with only a colon", J(":", st_items), "There is 1 text without a name"))
    for (cs in cases) {
        out <- stress_run(cs[[2]])
        expect_false(is.null(out$error), info = cs[[1]])
        expect_match(out$error, cs[[3]], fixed = TRUE, info = cs[[1]])
    }
})

test_that("texts copied with odd characters, breaks and capitals run as if they were clean", {
    local_stress()
    clean <- stress_run(J(st_items))
    expect_null(clean$error)
    variants <- list(
        "old Mac line breaks" = paste(st_items, collapse = "\r"),
        "Windows line breaks" = paste(st_items, collapse = "\r\n"),
        "byte-order mark" = J(paste0("﻿", st_items[1]), st_items[-1]),
        "no-break spaces" = J(sub(": ", ": ", st_items)),
        "leading no-break spaces" = J(paste0(" ", st_items)),
        "zero-width space" = J(sub("a1", "a1​", st_items[1]), st_items[-1]),
        "names in capitals" = J(paste0(toupper(substr(st_items, 1, 2)), substring(st_items, 3))),
        "blank lines and spaces" = paste0("\n\n", paste(st_items, collapse = "\n\n   \n"), "\n\n"),
        "tabs after the names" = J(sub(": ", "\t", st_items)))
    for (nm in names(variants)) {
        out <- stress_run(variants[[nm]])
        expect_null(out$error, info = nm)
        expect_equal(out$link$text, clean$link$text, info = nm)
    }
})

test_that("unusual but valid texts run without errors", {
    local_stress()
    cases <- list(
        "Unicode and accents" = J("a1: Me siento ñoño y pingüino — «sí» \U0001F600",
                                  "a2: 我很高兴", "p1: مرحبا", "p2: Ελληνικά"),
        "numbers only" = J("a1: 1", "a2: 2", "p1: 3.5", "p2: 0"),
        "one character" = J("a1: x", "a2: y", "p1: .", "p2: !"),
        "words R could misread" = J("a1: NA", "a2: NULL", "p1: TRUE", "p2: -"),
        "markup and format codes" = J("a1: <b>bold</b> & <script>x</script>", "a2: **md** _x_ `c`",
                                      "p1: 100% %s %d", "p2: \\n back\\slash"),
        "extra colons" = J("a1: Note: I pursue: my goals", st_items[-1]))
    for (nm in names(cases)) {
        out <- stress_run(cases[[nm]])
        expect_null(out$error, info = nm)
        expect_equal(nrow(out$link), 4L, info = nm)
    }
})

test_that("two items with the same text are named in a warning, not shown as a finding", {
    local_stress()
    for (copy in c("p2: I energetically pursue my goals.", "p2:  i ENERGETICALLY pursue   my goals")) {
        out <- stress_run(J(st_items[1:3], copy), showKeySummary = TRUE)
        expect_null(out$error)
        expect_match(out$notices, "These items have the same text", fixed = TRUE, info = copy)
        expect_match(out$notices, "a1 = p2", fixed = TRUE, info = copy)
        expect_match(out$res$keySummary$content, "Some items have the same text (a1 = p2)", fixed = TRUE)
        # The pair of copies is marked in the table of pairs.
        # ES: El par de copias se marca en la tabla de pares.
        pairs <- out$res$pairs
        top <- as.data.frame(pairs)[1, ]
        expect_setequal(c(top$item1, top$item2), c("a1", "p2"))
        expect_match(paste(unlist(pairs$getCell(rowNo = 1, "similarity")$footnotes), collapse = " "),
                     "Same text", fixed = TRUE)
    }
})

test_that("mistakes in the definitions never stop the items, and say what is wrong", {
    local_stress()
    cases <- list(
        list("a definition pasted twice", "Agency: energy.\nAgency: energy.", "written twice with the same text"),
        list("two definitions for one factor", "Agency: energy.\nAgency: will.", "more than one definition: Agency"),
        list("the same definition for two factors", "Agency: energy to pursue goals.\nPathways: energy to pursue goals.",
             "same definition (apart from capitals, spaces or punctuation): Agency = Pathways"),
        list("the same definition apart from spaces and capitals",
             "Agency: energy to pursue goals.\nPathways:  ENERGY to pursue   goals",
             "Agency = Pathways"),
        list("a name with no text", "Agency:\nPathways: ways around a problem.", "no text: Agency"),
        list("an unknown name", "Agencyy: energy.\nPathways: ways.", "not the names of the factors: Agencyy"),
        list("a definition left over", "energy.\nways.\nmore.", "There is 1 definition without a name"),
        list("a factor without a definition", "Agency: energy to pursue.", "have no definition"))
    for (cs in cases) {
        out <- stress_run(J(st_items), defs = cs[[2]])
        expect_null(out$error, info = cs[[1]])
        expect_match(out$notices, cs[[3]], fixed = TRUE, info = cs[[1]])
    }
})

test_that("definitions for an empty box, odd factor names and old Mac breaks are handled", {
    local_stress()
    extra <- c(st_factors, list(list(label = "Other", vars = character())))
    out <- stress_run(J(st_items), defs = paste(st_defs, "Other: something else.", sep = "\n"), factors = extra)
    expect_match(out$notices, "have a definition but no items", fixed = TRUE)
    expect_true(out$res$anchors$visible)
    out <- stress_run(J(st_items), defs = "Agency: energy to pursue.\rPathways: ways around.")
    expect_equal(nrow(as.data.frame(out$res$anchors)), 2L)
    f <- list(list(label = "F", vars = c("a1", "a2")), list(label = "F", vars = c("p1", "p2")))
    out <- stress_run(J(st_items), defs = "", factors = f)
    expect_match(out$notices, "More than one factor box has the name F", fixed = TRUE)
    f <- list(list(label = "", vars = c("a1", "a2")), list(label = " ", vars = c("p1", "p2")))
    out <- stress_run(J(st_items), defs = "Factor 1: energy to pursue.\nFactor 2: ways around.", factors = f)
    expect_match(out$notices, "have no name and are called by their position: Factor 1, Factor 2", fixed = TRUE)
    expect_equal(as.data.frame(out$res$anchors)$factor, c("Factor 1", "Factor 2"))
    f <- list(list(label = "F: 1", vars = c("a1", "a2")), list(label = "Ágencia", vars = c("p1", "p2")))
    out <- stress_run(J(st_items), defs = "F: 1: energy to pursue.\nágencia: ways around.", factors = f)
    expect_equal(nrow(as.data.frame(out$res$anchors)), 2L)
})

test_that("a text longer than the model reads is pointed out, and a huge one does not fail", {
    local_stress()
    out <- stress_run(J(paste("a1:", strrep("word ", 400)), st_items[-1]))
    expect_null(out$error)
    expect_match(out$notices, "longer than the model can read (more than 300 words): a1", fixed = TRUE)
    out <- stress_run(J(paste("a1:", strrep("palabra ", 20000)), st_items[-1]))
    expect_null(out$error)
})

test_that("a scale of a thousand items runs in reasonable time", {
    skip_on_cran()
    local_stress()
    n <- 1000
    vars <- sprintf("i%04d", seq_len(n))
    words <- c("feel", "goal", "energy", "problem", "ways", "happy", "tired", "friends",
               "work", "plan", "sleep", "worry", "calm", "angry", "think", "learn")
    set.seed(1)
    txt <- vapply(seq_len(n), function(i) paste("I", paste(sample(words, 6), collapse = " ")), "")
    fac <- split(vars, rep(1:4, length.out = n))
    f <- lapply(1:4, function(k) list(label = paste0("F", k), vars = fac[[k]]))
    defs <- paste0("F", 1:4, ": a definition about ", words[1:4], " and ", words[5:8], ".", collapse = "\n")
    t0 <- proc.time()[["elapsed"]]
    out <- stress_run(paste0(vars, ": ", txt, collapse = "\n"), defs = defs, factors = f, data = data.frame())
    expect_null(out$error)
    expect_lt(proc.time()[["elapsed"]] - t0, 120)
    expect_equal(nrow(out$link), n)
})

test_that("the permutation test gives the same result as averaging the pairs", {
    set.seed(3)
    n <- 40
    E <- matrix(stats::rnorm(n * 8), n); E <- E / sqrt(rowSums(E^2))
    S <- E %*% t(E)
    f <- sample(c("a", "b", "c", NA), n, TRUE)
    wb <- ItemSemanticLab:::.is_within_between(S, f, nperm = 200)
    keep <- !is.na(f)
    Sk <- S[keep, keep]; fk <- f[keep]
    pr <- which(lower.tri(Sk), arr.ind = TRUE)
    same <- fk[pr[, 1]] == fk[pr[, 2]]
    expect_equal(wb$within, mean(Sk[pr][same]))
    expect_equal(wb$between, mean(Sk[pr][!same]))
    expect_equal(wb$n_within, sum(same))
})
