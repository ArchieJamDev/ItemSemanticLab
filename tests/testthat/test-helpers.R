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
})

test_that("cosine similarity of normalized embeddings is symmetric with unit diagonal", {
    set.seed(1)
    E <- matrix(rnorm(5 * 8), 5, 8)
    S <- ItemSemanticLab:::.is_cosine(E)
    expect_equal(diag(S), rep(1, 5))
    expect_equal(S, t(S))
    expect_true(all(S <= 1 & S >= -1))
})

test_that("the most similar pairs are ranked and limited", {
    S <- matrix(c(1, .9, .2,
                  .9, 1, .5,
                  .2, .5, 1), 3, 3)
    pairs <- ItemSemanticLab:::.is_top_pairs(S, c("a", "b", "c"), 2)
    expect_equal(nrow(pairs), 2)
    expect_equal(pairs$similarity, c(.9, .5))
    expect_equal(pairs$item1[1], "a")
    expect_equal(pairs$item2[1], "b")
    expect_equal(nrow(ItemSemanticLab:::.is_top_pairs(S, c("a", "b", "c"), 50)), 3)
})

test_that("a model that is not cached and not allowed to download reports it", {
    folder <- withr::local_tempdir()
    model <- ItemSemanticLab:::.is_model("e5small")
    res <- ItemSemanticLab:::.is_ensure_model(model, folder, FALSE, FALSE)
    expect_equal(res$code, "missing")
    res <- ItemSemanticLab:::.is_ensure_model(ItemSemanticLab:::.is_model("minilm"),
                                              folder, TRUE, FALSE)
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
