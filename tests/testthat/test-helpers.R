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
# ItemSemanticLab - tests of the shared helpers.
# ES: Pruebas de los helpers compartidos.
#
# Nothing here needs a model file: the model cache, the catalog, the cosine
# similarity and the pairs are checked on their own.
# ES: Nada aquí necesita un archivo de modelo.
# -----------------------------------------------------------------------------

test_that("the model catalog is complete and consistent", {
    models <- ItemSemanticLab:::.is_models_table()
    expect_setequal(models$id, c("e5small", "minilm", "labse", "bgem3"))
    expect_true(all(nchar(models$sha256) == 64))
    expect_true(all(models$dim %in% c(384, 768, 1024)))
    expect_equal(ItemSemanticLab:::.is_model("e5small")$prefix, "query: ")
    expect_equal(ItemSemanticLab:::.is_model("minilm")$prefix, "")
    expect_error(ItemSemanticLab:::.is_model("nope"), "Unknown model")
})

test_that("the cache folder is a real path even without LOCALAPPDATA", {
    skip_if_not(.Platform$OS.type == "windows")
    withr::local_envvar(LOCALAPPDATA = "", R_USER_CACHE_DIR = "")
    folder <- ItemSemanticLab:::.is_cache_dir()
    expect_match(folder, "^[A-Za-z]:/")
    expect_match(folder, "ItemSemanticLab$")
    expect_equal(Sys.getenv("LOCALAPPDATA"), "")
})

test_that("a download lock left by a run that ended is stale, a live one is not", {
    dir <- withr::local_tempdir()
    lock <- file.path(dir, "m.gguf.lock")
    part <- file.path(dir, "m.gguf.part")
    stale <- ItemSemanticLab:::.is_lock_stale
    # no lock
    expect_false(stale(lock, part))
    # a lock of this very process is left over
    writeLines(c(as.character(Sys.getpid()), format(Sys.time())), lock)
    expect_true(stale(lock, part))
    # a lock without a PID and with recent activity is live; without activity it is stale
    writeLines(c("", format(Sys.time())), lock)
    expect_false(stale(lock, part))
    Sys.setFileTime(lock, Sys.time() - 600)
    expect_true(stale(lock, part, last_change = Sys.time() - 600))
    # a .part that keeps growing keeps the lock live
    writeLines("x", part)
    expect_false(stale(lock, part, last_change = Sys.time() - 600))
    skip_if(.Platform$OS.type == "windows")
    # a PID that belongs to no process
    writeLines(c(as.character(.Machine$integer.max), format(Sys.time())), lock)
    expect_true(stale(lock, part))
})

test_that("cosine similarity of normalized embeddings is symmetric with unit diagonal", {
    set.seed(1)
    E <- matrix(rnorm(5 * 8), 5, 8)
    S <- ItemSemanticLab:::.is_cosine(E)
    expect_equal(diag(S), rep(1, 5))
    expect_equal(S, t(S))
    expect_true(all(S <= 1 & S >= -1))
})

test_that("a model that is not cached and not allowed to download reports it", {
    folder <- withr::local_tempdir()
    model <- ItemSemanticLab:::.is_model("e5small")
    res <- ItemSemanticLab:::.is_ensure_model(model, folder, FALSE, FALSE)
    expect_equal(res$code, "missing")
    # A model without a download address says so (nothing is downloaded in the tests).
    unhosted <- ItemSemanticLab:::.is_model("minilm")
    unhosted$url <- NA_character_
    res <- ItemSemanticLab:::.is_ensure_model(unhosted, folder, TRUE, FALSE)
    expect_equal(res$code, "not_hosted")
})

test_that("a cached file is used and a stale download state is reported", {
    folder <- withr::local_tempdir()
    model <- ItemSemanticLab:::.is_model("e5small")
    file.create(file.path(folder, model$file))
    res <- ItemSemanticLab:::.is_ensure_model(model, folder, FALSE, FALSE)
    expect_equal(res$code, "cached")
    # Forced re-download needs the permission to download.
    assign("forced", list(), envir = ItemSemanticLab:::.is_state)
    res <- ItemSemanticLab:::.is_ensure_model(model, folder, FALSE, TRUE)
    expect_equal(res$code, "needs_allow")
})

test_that("item lines are parsed as 'id: text' or as plain text", {
    parsed <- ItemSemanticLab:::.is_parse_items(
        "Ho1: I feel hopeful.\n\n  Ho2 :  I feel confident.  \nI feel: unsure\r\nAm tired", "Item %d")
    expect_equal(parsed$id, c("Ho1", "Ho2", "Item 3", "Item 4"))
    expect_equal(parsed$text, c("I feel hopeful.", "I feel confident.",
                                "I feel: unsure", "Am tired"))
    expect_equal(nrow(ItemSemanticLab:::.is_parse_items("", "Item %d")), 0)
    expect_equal(nrow(ItemSemanticLab:::.is_parse_items(NULL, "Item %d")), 0)
    expect_equal(nrow(ItemSemanticLab:::.is_parse_items("  \n \n", "Item %d")), 0)
})

test_that("texts are linked to the variables by name, by position or both", {
    link <- ItemSemanticLab:::.is_link_items("Ef1: c\nfirst\nsecond", c("Ho1", "Ho2", "Ef1"))
    expect_equal(length(link$problems), 0)
    expect_equal(link$items$variable, c("Ho1", "Ho2", "Ef1"))
    expect_equal(link$items$text, c("first", "second", "c"))
    expect_equal(link$items$how, c("position", "position", "name"))

    # Only positions: the order of the Items box is the order of the lines.
    link <- ItemSemanticLab:::.is_link_items("one\ntwo", c("B", "A"))
    expect_equal(link$items$variable, c("B", "A"))
    expect_equal(link$items$text, c("one", "two"))

    # Variable names with spaces are accepted, in any order.
    link <- ItemSemanticLab:::.is_link_items("item two: b\nitem one: a", c("item one", "item two"))
    expect_equal(link$items$text, c("a", "b"))
    expect_equal(link$items$how, c("name", "name"))

    # Without variables the lines are the items.
    link <- ItemSemanticLab:::.is_link_items("Ho1: a\nb", character(), "Item %d")
    expect_equal(link$items$variable, c("Ho1", "Item 2"))
    expect_equal(link$items$how, c("id", "id"))
})

test_that("an incomplete link reports exactly what is wrong and guesses nothing", {
    f <- ItemSemanticLab:::.is_link_items
    expect_equal(f("Zz: a\nHo1: b", c("Ho1", "Ho2"))$problems$unknown, "Zz")
    expect_equal(f("Ho1: a\nHo1: b", c("Ho1", "Ho2"))$problems$repeated, "Ho1")
    expect_equal(f("a\nb\nc", c("Ho1", "Ho2"))$problems$extra, 1)
    expect_equal(f("a", c("Ho1", "Ho2", "Ef1"))$problems$missing, c("Ho2", "Ef1"))
    expect_null(f("a", c("Ho1", "Ho2"))$items)
    msg <- ItemSemanticLab:::.is_link_message(f("a", c("Ho1", "Ho2"))$problems, identity)
    expect_match(msg, "Ho2")
})

test_that("the factor of every variable is the first box that holds it", {
    factors <- list(list(label = "Hope", vars = c("Ho1", "Ho2")),
                    list(label = "Efficacy", vars = c("Ef1", "Ho1")))
    expect_equal(ItemSemanticLab:::.is_factor_of(c("Ho1", "Ef1", "Op1"), factors, "(none)"),
                 c("Hope", "Efficacy", "(none)"))
})

test_that("the items are the variables of the factor boxes, factor by factor, each once", {
    factors <- list(list(label = "Hope", vars = c("Ho1", "Ho2")),
                    list(label = "Efficacy", vars = c("Ef1", "Ho2", "Ef2")),
                    list(label = "Empty", vars = character()))
    expect_equal(ItemSemanticLab:::.is_factor_variables(factors), c("Ho1", "Ho2", "Ef1", "Ef2"))
    expect_equal(ItemSemanticLab:::.is_factor_variables(list()), character())
    expect_equal(ItemSemanticLab:::.is_factor_variables(
        list(list(label = "Factor 1", vars = c("b", "a")))), c("b", "a"))
})

# ---- teaching texts ----------------------------------------------------------
# ES: Textos didácticos.

test_that("teaching texts cite authors in prose and never with bracket numbers", {
    lang <- new.env(parent = emptyenv())
    lang$tr <- function(text) text
    tab <- ItemSemanticLab:::.is_text_table(lang$tr)
    strings <- unlist(tab, use.names = FALSE)
    expect_true(length(strings) > 60)
    expect_false(any(grepl(r"(\[[0-9]+\])", strings)))
    # every author-year citation is followed by "see references"
    cited <- strings[grepl(r"(\([^()]*[A-Z][a-z]+[^()]*(19|20)[0-9]{2}[^()]*\))", strings, perl = TRUE)]
    expect_true(all(grepl("see references", cited)))
    # the sections of the table are all reachable through .is_text()
    expect_true(nzchar(ItemSemanticLab:::.is_text(lang, "guide", "matrix")[1]))
    expect_true(nzchar(ItemSemanticLab:::.is_text(lang, "key", "u_model")))
})

test_that("blocks of teaching text are escaped HTML with a heading", {
    lang <- new.env(parent = emptyenv())
    lang$tr <- function(text) text
    html <- ItemSemanticLab:::.is_guide_block(lang, "matrix")
    expect_match(html, "<h3")
    expect_match(html, "<ul")
    expect_equal(ItemSemanticLab:::.is_fmt_p(0.0004), "< .001")
    expect_equal(ItemSemanticLab:::.is_fmt_p(0.0071), "= .007")
})

test_that("every model of the catalog has facts for the models table", {
    lang <- function(x) x
    models <- ItemSemanticLab:::.is_models_table()
    for (id in models$id) {
        facts <- ItemSemanticLab:::.is_model_facts(id, lang)
        expect_true(nzchar(facts$languages), info = id)
        expect_true(facts$tokens >= 128, info = id)
    }
    expect_equal(ItemSemanticLab:::.is_model_facts("bgem3", lang)$tokens, 8192L)
})

test_that("a model file of the user is checked without downloading anything", {
    ns <- asNamespace("ItemSemanticLab")
    none <- ns$.is_model("custom", "", "")
    expect_true(none$custom)
    expect_equal(ns$.is_ensure_model(none, tempdir(), FALSE, FALSE)$code, "custom_empty")
    gone <- ns$.is_model("custom", file.path(tempdir(), "nothing.gguf"), "")
    expect_equal(ns$.is_ensure_model(gone, tempdir(), FALSE, FALSE)$code, "custom_missing")
    txt <- tempfile(fileext = ".txt"); writeLines("x", txt)
    expect_equal(ns$.is_ensure_model(ns$.is_model("custom", txt, ""), tempdir(), FALSE, FALSE)$code, "custom_ext")
    gg <- tempfile(fileext = ".gguf"); writeLines("x", gg)
    m <- ns$.is_model("custom", gg, "query: ")
    expect_equal(ns$.is_ensure_model(m, tempdir(), FALSE, FALSE)$code, "custom")
    expect_equal(m$prefix, "query: ")
    # the cache key changes when the file changes
    k1 <- ns$.is_sim_key("a", m, "")
    Sys.sleep(1.1); writeLines("yy", gg)
    expect_false(identical(k1, ns$.is_sim_key("a", ns$.is_model("custom", gg, "query: "), "")))
})

test_that("the permutation draws equal replicate() and call the checkpoint", {
    ns <- asNamespace("ItemSemanticLab")
    set.seed(5); a <- replicate(450, mean(sample(10, 3)))
    calls <- 0
    set.seed(5); b <- ns$.is_permute(450, function() mean(sample(10, 3)), function() calls <<- calls + 1)
    expect_equal(a, b)
    expect_equal(calls, 3)                      # draws 1, 201 and 401
})

test_that("a restart request of jamovi is passed on and any other error is not", {
    ns <- asNamespace("ItemSemanticLab")
    restart <- structure(class = c("error", "condition"), list(message = "restart", call = NULL, code = "restart"))
    expect_error(ns$.is_keep_restart(restart), "restart")
    other <- simpleError("boom")
    expect_identical(ns$.is_keep_restart(other), other)
    # inside a tryCatch that turns errors into values, a restart still stops the run
    res <- tryCatch(tryCatch(stop(restart), error = function(e) { ns$.is_keep_restart(e); "swallowed" }),
                    error = function(e) "stopped")
    expect_equal(res, "stopped")
})

test_that("a slow result is computed once while its inputs do not change, and errors are not kept", {
    ns <- asNamespace("ItemSemanticLab")
    runs <- 0
    key <- ns$.is_memo_key("test", data.frame(a = 1:3), c("x", "y"))
    f <- function() { runs <<- runs + 1; list(value = runs) }
    # A stand-in for a results element: it only needs $state and $setState().
    el <- new.env()
    el$state <- NULL
    el$setState <- function(s) el$state <- s
    expect_equal(ns$.is_memo(el, key, f())$value, 1)
    expect_equal(ns$.is_memo(el, key, f())$value, 1)
    expect_equal(runs, 1)
    other <- ns$.is_memo_key("test", data.frame(a = 1:4), c("x", "y"))
    expect_equal(ns$.is_memo(el, other, f())$value, 2)
    bad <- ns$.is_memo_key("bad")
    expect_error(ns$.is_memo(el, bad, stop("boom")), "boom")
    expect_null(el$state[[bad]])
    expect_length(el$state, 2)
})

test_that("the lines of the editor are linked by name with a colon, a period, a parenthesis, a tab or a hyphen", {
    link <- ItemSemanticLab:::.is_link_items
    vars <- c("A06", "A02", "R01r", "O03")
    txt <- paste(c("R01r.\tCuando me doy cuenta: me dificulta.", "A06. Me siento confiado.",
                   "O03) Siempre me fijo.", "A02 - Me siento confiado respecto."), collapse = "\n")
    r <- link(txt, vars)
    expect_length(r$problems, 0)
    expect_equal(r$items$variable, vars)
    expect_equal(r$items$how, rep("name", 4))
    expect_equal(r$items$text[1:2], c("Me siento confiado.", "Me siento confiado respecto."))
    expect_equal(r$items$text[3], "Cuando me doy cuenta: me dificulta.")
    # the longest name wins: A0 does not take the line of A06
    r2 <- link("A06. uno\nA0. dos", c("A0", "A06"))
    expect_equal(r2$items$text, c("dos", "uno"))
    # a text that starts with a word and a period is a text, not a name
    r3 <- link("Hello. This is a text.\nAnother text", c("x1", "x2"))
    expect_equal(r3$items$how, c("position", "position"))
    # a name with a digit that is not a variable is reported
    r4 <- link("Z9. unknown\nA06: known", c("A06", "A02"))
    expect_equal(r4$problems$unknown, "Z9")
    # no variables: the same names are the labels
    p <- ItemSemanticLab:::.is_parse_items("R06.\tFirst\nR07) Second\nplain text", "Item %d")
    expect_equal(p$id, c("R06", "R07", "Item 3"))
    expect_equal(p$text, c("First", "Second", "plain text"))
})

test_that("R code as html keeps its lines and its indentation, and gives the code back", {
    ns <- asNamespace("ItemSemanticLab")
    code <- c("f <- function(x) {", "    if (x < 1 && x > 0) \"a & b\"", "}")
    h <- ns$.is_code_html(code)
    expect_equal(lengths(regmatches(h, gregexpr("<li>", h, fixed = TRUE))), 3)
    expect_true(grepl(paste0(strrep("\u00a0", 4), "if"), h, fixed = TRUE))
    expect_false(grepl("&nbsp;", h, fixed = TRUE))
    back <- sub("</li></ul>$", "", sub("^<ul[^>]*><li>", "", h))
    back <- gsub("\u00a0", " ", gsub("</li>\n<li>", "\n", back, fixed = TRUE))
    back <- gsub("&amp;", "&", gsub("&gt;", ">", gsub("&lt;", "<", gsub("&quot;", "\"", back, fixed = TRUE), fixed = TRUE), fixed = TRUE), fixed = TRUE)
    expect_equal(strsplit(back, "\n", fixed = TRUE)[[1]], code)
})

test_that("the user's model comes from the chosen file first, then from the typed path", {
    path <- ItemSemanticLab:::.is_custom_path
    src <- ItemSemanticLab:::.is_custom_source
    both <- list(customFile = list(path = "/session/m.gguf", filename = "m.gguf"), customPath = "D:/models/m.gguf")
    expect_equal(path(both), "/session/m.gguf")
    expect_equal(src(both), "file")
    typed <- list(customFile = NULL, customPath = "  D:/models/m.gguf ")
    expect_equal(path(typed), "D:/models/m.gguf")
    expect_equal(src(typed), "path")
    none <- list(customFile = "", customPath = "")
    expect_equal(path(none), "")
    expect_equal(src(none), "")
})
