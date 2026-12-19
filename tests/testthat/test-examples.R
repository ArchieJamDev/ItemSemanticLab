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
# ItemSemanticLab - practice kits of the Data Library (data/*_boxes.csv and
# docs/examples/): every dataset of 0000.yaml exists, the kits hold what
# data-raw/make_example_boxes.R writes, and the module reads every box without a
# notice (the AOT-SJT as 16 scenarios of three options low, mid and high; the BFI
# as 25 named items, five definitions and seven reversed items).
#
# ES: Juegos de práctica de la biblioteca de datos: cada conjunto de 0000.yaml
# existe, los juegos tienen lo que escribe el script y el módulo lee cada caja sin
# avisos.
# -----------------------------------------------------------------------------

ex_file <- function(...) testthat::test_path("..", "..", ...)
ex_read <- function(...) utils::read.csv(ex_file(...), stringsAsFactors = FALSE, encoding = "UTF-8",
                                         na.strings = character())
filled <- function(x) x[nzchar(x)]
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

test_that("the plain text files of docs/examples are the columns of the kits", {
    kits <- list(`aot-sjt` = "itemsemanticlab_aot_sjt_boxes.csv", `bfi-25` = "itemsemanticlab_bfi_boxes.csv")
    for (k in names(kits)) {
        csv <- ex_read("data", kits[[k]])
        for (col in names(csv)) {
            txt <- readLines(ex_file("docs", "examples", paste0(k, "_", col, ".txt")), encoding = "UTF-8", warn = FALSE)
            n <- max(which(nzchar(csv[[col]])))
            expect_identical(txt, csv[[col]][seq_len(n)], info = paste(k, col))
        }
    }
})

test_that("the AOT-SJT kit is read as 16 scenarios of three options, without notices", {
    tidy <- ex_read("data", "itemsemanticlab_aot_sjt.csv")
    expect_equal(length(unique(tidy$id)), 16L)
    expect_equal(as.vector(table(tidy$facet[tidy$part == "scenario"])[c("SearchQuantity", "SearchDirection",
                                                                         "OverconfidenceAvoidance")]), c(4L, 7L, 5L))
    expect_true(all(nzchar(tidy$text)))
    kit <- ex_read("data", "itemsemanticlab_aot_sjt_boxes.csv")
    p <- ItemSemanticLab:::.is_parse_scenarios(box_text(kit$item_texts))
    expect_length(p$scen, 16L)
    expect_length(p$notes, 0L)
    expect_identical(vapply(p$scen, function(s) s$id, ""), sprintf("AOT%02d", 1:16))
    for (s in p$scen) {
        expect_false(isTRUE(s$stop))
        expect_identical(s$options$letter, c("A", "B", "C"))
        expect_identical(s$options$level, c(1, 2, 3))
    }
    defs <- ItemSemanticLab:::.is_free_definitions(box_text(filled(kit$construct_definitions)))
    expect_length(defs$problems, 0L)
    expect_equal(nrow(defs$defs), 3L)
    # Every scenario is in exactly one facet of the guide for the panel Semantic Factors.
    fac <- filled(kit$semantic_factors)
    ids <- trimws(unlist(strsplit(sub("^[^:]+:", "", fac), ",")))
    expect_setequal(ids, sprintf("AOT%02d", 1:16))
    expect_false(anyDuplicated(ids) > 0)
    expect_setequal(sub(":.*$", "", fac), sub(":.*$", "", filled(kit$construct_definitions)))
})

test_that("the BFI kit gives 25 named items, five definitions and the seven reversed items", {
    kit <- ex_read("data", "itemsemanticlab_bfi_boxes.csv")
    items <- ItemSemanticLab:::.is_parse_items(box_text(filled(kit$item_texts)))
    expect_equal(nrow(items), 25L)
    expect_true(all(items$named))
    resp <- ex_read("data", "itemsemanticlab_bfi.csv")
    expect_true(all(items$id %in% names(resp)))
    defs <- ItemSemanticLab:::.is_free_definitions(box_text(filled(kit$construct_definitions)))
    expect_length(defs$problems, 0L)
    expect_equal(nrow(defs$defs), 5L)
    expect_identical(filled(kit$negatively_worded_items), c("A1", "C4", "C5", "E1", "E2", "O2", "O5"))
})
