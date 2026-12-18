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
# One regression test for each thing jamovi's reviewers asked of this module or
# of its sibling modules (EGAnetLab, MokkenLab, AssumptionsLab, PLSsemLab,
# FiabilityLab), as MokkenLab and PLSsemLab do in their own test-audit.R. A
# failure here means a change brought back something jamovi already rejected.
# ES: Una prueba de regresión por cada cosa que los revisores de jamovi pidieron a
# este módulo o a sus módulos hermanos, como hacen MokkenLab y PLSsemLab en su
# test-audit.R. Un fallo aquí significa que un cambio trajo de vuelta algo que
# jamovi ya rechazó.
# -----------------------------------------------------------------------------

`%||%` <- function(a, b) if (is.null(a)) b else a
repo_file <- function(...) testthat::test_path("..", "..", ...)
read_yaml <- function(...) yaml::read_yaml(repo_file(...))
r_sources <- function() {
    files <- setdiff(list.files(repo_file("R"), pattern = "\\.R$", full.names = TRUE),
                     repo_file("R", "semsim.h.R"))
    stats::setNames(lapply(files, readLines, encoding = "UTF-8", warn = FALSE), basename(files))
}
# Every element of semsim.r.yaml, nested ones included.
# ES: Cada elemento de semsim.r.yaml, también los anidados.
results_flat <- function(items) {
    out <- list()
    for (it in items) {
        out[[length(out) + 1]] <- it
        if (is.list(it$items))
            out <- c(out, results_flat(it$items))
    }
    out
}
# Every element of a results object, nested ones included.
# ES: Cada elemento de un objeto de resultados, también los anidados.
elements_flat <- function(items) {
    out <- list()
    for (it in items) {
        out[[length(out) + 1]] <- it
        if (inherits(it, "Group") || inherits(it, "Array"))
            out <- c(out, elements_flat(it$items))
    }
    out
}

test_that("the module description has at most 500 characters and ends with the manual (EGAnetLab #54)", {
    skip_if_not_installed("yaml")
    desc <- trimws(read_yaml("jamovi", "0000.yaml")$description)
    expect_lte(nchar(desc), 500)
    expect_match(desc, "https://imetric.es/index.php/en/itemsemanticlab$")
})

test_that("the menu icon has a single route, menuIcons, and a clean SVG (MokkenLab #15, EGAnetLab #50, PLSsemLab #8)", {
    skip_if_not_installed("yaml")
    meta <- read_yaml("jamovi", "0000.yaml")
    expect_null(meta$icon)
    expect_length(meta$menuIcons, 1)
    svg <- paste(readLines(repo_file("jamovi", meta$menuIcons[[1]]), warn = FALSE), collapse = "\n")
    expect_match(svg, "viewBox=\"0 0 74 44\"", fixed = TRUE)
    expect_false(grepl("metadata|c2pa|inkscape|sodipodi", svg))
    widths <- as.numeric(regmatches(svg, gregexpr("(?<=stroke-width=\")[0-9.]+", svg, perl = TRUE))[[1]])
    expect_true(all(widths >= 2 & widths <= 4))
})

test_that("inst/CITATION takes the version from DESCRIPTION (EGAnetLab #50)", {
    cit <- paste(readLines(repo_file("inst", "CITATION"), encoding = "UTF-8", warn = FALSE), collapse = "\n")
    expect_match(cit, "meta$Version", fixed = TRUE)
})

test_that("no package of Imports is checked with requireNamespace() (FiabilityLab #7, AssumptionsLab 1.8.1)", {
    src <- unlist(r_sources())
    calls <- regmatches(src, regexpr("requireNamespace\\(['\"][A-Za-z0-9.]+", src))
    pkgs <- unique(sub("requireNamespace\\(['\"]", "", calls))
    # jmvcore is the idiom of the generated class definition (semsim.b.R).
    expect_true(all(pkgs %in% "jmvcore"), info = paste(pkgs, collapse = ", "))
})

test_that("visibility is declared in .r.yaml: no result is switched on from R (AssumptionsLab 1.8.1, 1.8.2)", {
    skip_if_not_installed("yaml")
    r <- read_yaml("jamovi", "semsim.r.yaml")
    flat <- results_flat(r$items)
    hidden <- vapply(flat, function(it) identical(it$visible, FALSE), logical(1))
    # Only the progress bar of the membership judgement starts hidden: it is shown
    # while the model runs.
    # ES: Solo la barra de progreso del juicio de pertenencia empieza oculta.
    expect_equal(vapply(flat[hidden], `[[`, "", "name"), "nliProgress")
    src <- unlist(r_sources())
    on <- grep("setVisible\\(TRUE\\)", src, value = TRUE)
    # The link table with a problem and the progress bar are the only exceptions.
    # ES: La tabla de vínculo con un problema y la barra de progreso son las únicas
    # excepciones.
    expect_length(on, 2)
    expect_true(all(grepl("tbl\\$setVisible|bar\\$setVisible", on)))
})

test_that("guides are native Text results, off by default, with no HTML or inline styles (AssumptionsLab #15, PLSsemLab 1.2.0)", {
    skip_if_not_installed("yaml")
    a <- read_yaml("jamovi", "semsim.a.yaml")
    defaults <- stats::setNames(lapply(a$options, `[[`, "default"), vapply(a$options, `[[`, "", "name"))
    expect_false(defaults$showGuides)
    expect_false(defaults$showChoicesGuide)
    flat <- results_flat(read_yaml("jamovi", "semsim.r.yaml")$items)
    types <- stats::setNames(vapply(flat, function(it) it$type %||% "", ""), vapply(flat, `[[`, "", "name"))
    expect_equal(names(types)[types == "Html"], "nliProgress")
    guides <- c("intro", "choicesGuide", grep("^guide", names(types), value = TRUE))
    expect_true(all(types[guides] == "Text"))
    src <- r_sources()
    styled <- grep("style=", unlist(src[setdiff(names(src), "nli.R")]), value = TRUE)
    expect_length(styled, 0)
})

test_that("no translatable text carries HTML (EGAnetLab audits, AssumptionsLab 1.8.1)", {
    src <- unlist(r_sources())
    literals <- unlist(regmatches(src, gregexpr("\\.\\(\"([^\"\\\\]|\\\\.)*\"\\)", src)))
    expect_false(any(grepl("<[a-zA-Z/][^>]*>", literals)), info = paste(literals[grepl("<[a-zA-Z/]", literals)], collapse = " | "))
})

test_that("option titles fit the panel (EGAnetLab 1.0.9, PLSsemLab #15)", {
    skip_if_not_installed("yaml")
    a <- read_yaml("jamovi", "semsim.a.yaml")
    titles <- vapply(a$options, function(o) o$title %||% "", "")
    expect_true(all(nchar(titles) <= 45), info = paste(titles[nchar(titles) > 45], collapse = " | "))
})

test_that("the Spanish catalogue and es.json agree and nothing is untranslated (AssumptionsLab #24)", {
    skip_if_not_installed("jsonlite")
    po <- readLines(repo_file("jamovi", "i18n", "es.po"), encoding = "UTF-8", warn = FALSE)
    js <- jsonlite::fromJSON(repo_file("inst", "i18n", "es.json"), simplifyVector = FALSE)$locale_data$messages
    js <- js[names(js) != ""]
    # msgid and msgstr can span several quoted lines.
    # ES: msgid y msgstr pueden ocupar varias líneas entre comillas.
    unq <- function(x) gsub("\\\\\"", "\"", gsub("\\\\n", "\n", sub("^\"(.*)\"$", "\\1", x)))
    ids <- character(); strs <- character(); cur <- NULL
    for (ln in po) {
        if (startsWith(ln, "msgid ")) { cur <- "id"; ids <- c(ids, unq(sub("^msgid ", "", ln))) }
        else if (startsWith(ln, "msgstr ")) { cur <- "str"; strs <- c(strs, unq(sub("^msgstr ", "", ln))) }
        else if (startsWith(ln, "\"") && identical(cur, "id")) ids[length(ids)] <- paste0(ids[length(ids)], unq(ln))
        else if (startsWith(ln, "\"") && identical(cur, "str")) strs[length(strs)] <- paste0(strs[length(strs)], unq(ln))
    }
    keep <- nzchar(ids)
    ids <- ids[keep]; strs <- strs[keep]
    expect_false(any(duplicated(ids)))
    expect_true(all(nzchar(strs)), info = paste(ids[!nzchar(strs)], collapse = " | "))
    expect_setequal(names(js), ids)
    expect_equal(vapply(js[ids], function(x) x[[1]], ""), stats::setNames(strs, ids))
})

test_that("the model size is a number (EGAnetLab audits, AssumptionsLab #5)", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = "a: I feel hopeful.\nb: I feel calm.",
                                   model = "e5small", run = FALSE)
    status <- as.data.frame(res$status)
    expect_true(is.numeric(status$size))
    expect_gt(status$size[1], 50)
})

test_that(".init() lays out the tables with the header of the data only (PLSsemLab 0.7.1)", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    hope <- list(list(label = "Agency", vars = c("a1", "a2")), list(label = "Pathways", vars = c("p1", "p2")))
    items <- "a1: I energetically pursue my goals.\na2: I meet the goals that I set.\np1: I can think of many ways out.\np2: There are lots of ways around any problem."
    header <- data.frame(a1 = numeric(), a2 = numeric(), p1 = numeric(), p2 = numeric())
    opts <- ItemSemanticLab:::semsimOptions$new(factors = hope, itemsText = items, model = "e5small", run = FALSE)
    a <- ItemSemanticLab:::semsimClass$new(options = opts, data = header)
    expect_no_error(a$init())
    expect_equal(a$results$summary$rowCount, 4L)
    expect_equal(a$results$sim$rowCount, 4L)
})

test_that("the saved state stays small with 70 items (PLSsemLab 0.7.7: under 2 MB)", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    spi <- utils::read.csv(repo_file("data", "itemsemanticlab_spi.csv"), stringsAsFactors = FALSE)
    items <- paste0(spi$id, ": ", spi$text, collapse = "\n")
    facs <- lapply(unique(spi$factor), function(f) list(label = f, vars = spi$id[spi$factor == f]))
    defs <- paste0(unique(spi$factor), ": how ", tolower(unique(spi$factor)), " a person is.", collapse = "\n")
    res <- ItemSemanticLab::semsim(data = data.frame(), factors = facs, itemsText = items, model = "e5small",
                                   run = TRUE, definitionsText = defs, showNetwork = TRUE)
    bytes <- 0
    for (it in elements_flat(res$items)) {
        st <- tryCatch(it$state, error = function(e) NULL)
        if (!is.null(st))
            bytes <- bytes + length(serialize(st, NULL))
    }
    expect_gt(bytes, 0)
    expect_lt(bytes, 2e6)
})

test_that("no method of the analysis is very long (MokkenLab and EGAnetLab audits)", {
    src <- readLines(repo_file("R", "semsim.b.R"), encoding = "UTF-8", warn = FALSE)
    starts <- grep("^        \\.[A-Za-z]+ = function", src)
    ends <- c(starts[-1] - 1, length(src))
    len <- stats::setNames(ends - starts + 1, sub("^\\s+(\\.[A-Za-z]+) = function.*", "\\1", src[starts]))
    expect_lte(len[[".run"]], 125)
    expect_true(all(len <= 200), info = paste(names(len)[len > 200], collapse = ", "))
})
