# -----------------------------------------------------------------------------
# ItemSemanticLab
# A jamovi module for the semantic similarity of scale items and its
# psychometric link.
#
# Copyright (C) 2026 Arquímedes De León Chacón Chacón
#
# This file is part of ItemSemanticLab; see the GNU General Public License
# v3.0 or later in the LICENSE file.
# -----------------------------------------------------------------------------
# -----------------------------------------------------------------------------
# ItemSemanticLab - practice data of the Data Library (data/*.omv and the kits of
# docs/examples/): every dataset of 0000.yaml exists, the .omv files hold an
# analysis with the texts of the kits, and the module reads every box without a
# notice (the AOT-SJT as 16 scenarios of three options low, mid and high; the BFI
# as 25 named items, five definitions and seven reversed items).
#
# ES: Datos de práctica de la biblioteca de datos: cada conjunto de 0000.yaml
# existe, los .omv llevan un análisis con los textos de los juegos y el módulo lee
# cada caja sin avisos.
# -----------------------------------------------------------------------------

ex_file <- function(...) testthat::test_path("..", "..", ...)
ex_read <- function(...) utils::read.csv(ex_file(...), stringsAsFactors = FALSE, encoding = "UTF-8",
                                         na.strings = character())
box_text <- function(x) paste(x, collapse = "\n")

test_that("every dataset of the Data Library is in data/ and described in data/README.md", {
    yml <- yaml::read_yaml(ex_file("jamovi", "0000.yaml"))
    readme <- paste(readLines(ex_file("data", "README.md"), encoding = "UTF-8", warn = FALSE), collapse = "\n")
    for (d in yml$datasets) {
        expect_true(file.exists(ex_file("data", d$path)), info = d$path)
        expect_true(grepl(d$path, readme, fixed = TRUE), info = d$path)
        expect_lt(nchar(d$name), 80)
    }
})

kit <- function(prefix, box) readLines(ex_file("docs", "examples", paste0(prefix, "_", box, ".txt")),
                                     encoding = "UTF-8", warn = FALSE)

# The analysis saved in an .omv of data/: a jamovi archive with the data and one Semantic Similarity
# analysis whose options hold the texts of the kit (protobuf stores strings as they are).
# ES: El análisis guardado en un .omv de data/: un archivo de jamovi con los datos y un análisis
# cuyas opciones llevan los textos del juego.
omv_analysis <- function(name) {
    path <- ex_file("data", name)
    entries <- utils::unzip(path, list = TRUE)$Name
    expect_true(all(c("meta", "metadata.json", "data.bin") %in% entries), info = name)
    an <- grep("^01 semsim/analysis$", entries, value = TRUE)
    expect_length(an, 1L)
    dir <- withr::local_tempdir(.local_envir = parent.frame())
    utils::unzip(path, files = an, exdir = dir)
    readBin(file.path(dir, an), "raw", file.size(file.path(dir, an)))
}
has_text <- function(blob, text) length(grepRaw(charToRaw(enc2utf8(text)), blob, fixed = TRUE)) > 0

test_that("the .omv files hold the data and an analysis with the texts of the kits", {
    aot <- omv_analysis("ItemSemanticLab_AOT-SJT.omv")
    expect_true(has_text(aot, "ItemSemanticLab"))
    expect_true(has_text(aot, box_text(kit("aot-sjt", "item_texts"))))
    expect_true(has_text(aot, box_text(kit("aot-sjt", "construct_definitions"))))
    bfi <- omv_analysis("ItemSemanticLab_BFI-25.omv")
    expect_true(has_text(bfi, box_text(kit("bfi-25", "item_texts"))))
    expect_true(has_text(bfi, box_text(kit("bfi-25", "construct_definitions"))))
})

test_that("the AOT-SJT kit is read as 16 scenarios of three options, without notices", {
    tidy <- ex_read("data", "itemsemanticlab_aot_sjt.csv")
    expect_equal(length(unique(tidy$id)), 16L)
    expect_equal(as.vector(table(tidy$facet[tidy$part == "scenario"])[c("SearchQuantity", "SearchDirection",
                                                                         "OverconfidenceAvoidance")]), c(4L, 7L, 5L))
    expect_true(all(nzchar(tidy$text)))
    p <- ItemSemanticLab:::.is_parse_scenarios(box_text(kit("aot-sjt", "item_texts")))
    expect_length(p$scen, 16L)
    expect_length(p$notes, 0L)
    expect_identical(vapply(p$scen, function(s) s$id, ""), sprintf("AOT%02d", 1:16))
    for (s in p$scen) {
        expect_false(isTRUE(s$stop))
        expect_identical(s$options$letter, c("A", "B", "C"))
        expect_identical(s$options$level, c(1, 2, 3))
    }
    defs <- ItemSemanticLab:::.is_free_definitions(box_text(kit("aot-sjt", "construct_definitions")))
    expect_length(defs$problems, 0L)
    expect_equal(nrow(defs$defs), 3L)
    # Every scenario is in exactly one facet of the guide for the panel Semantic Factors.
    fac <- kit("aot-sjt", "semantic_factors")
    ids <- trimws(unlist(strsplit(sub("^[^:]+:", "", fac), ",")))
    expect_setequal(ids, sprintf("AOT%02d", 1:16))
    expect_false(anyDuplicated(ids) > 0)
    expect_setequal(sub(":.*$", "", fac), sub(":.*$", "", kit("aot-sjt", "construct_definitions")))
})

test_that("the BFI kit gives 25 named items, five definitions and the seven reversed items", {
    items <- ItemSemanticLab:::.is_parse_items(box_text(kit("bfi-25", "item_texts")))
    expect_equal(nrow(items), 25L)
    expect_true(all(items$named))
    resp <- ex_read("data", "itemsemanticlab_bfi.csv")
    expect_true(all(items$id %in% names(resp)))
    defs <- ItemSemanticLab:::.is_free_definitions(box_text(kit("bfi-25", "construct_definitions")))
    expect_length(defs$problems, 0L)
    expect_equal(nrow(defs$defs), 5L)
    expect_identical(kit("bfi-25", "negatively_worded_items"), c("A1", "C4", "C5", "E1", "E2", "O2", "O5"))
})
