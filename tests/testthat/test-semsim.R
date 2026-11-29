# -----------------------------------------------------------------------------
# ItemSemanticLab - edge cases of the Semantic Similarity analysis that do not
# need a model file.
# ES: Casos límite del análisis de Similitud semántica que no necesitan un
# archivo de modelo.
# -----------------------------------------------------------------------------

items <- paste(c("a: I feel hopeful.", "b: I feel confident.", "c: I am tired."), collapse = "\n")

test_that("a model that is not in the cache is reported and nothing is computed", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "e5small",
                                   allowDownload = FALSE, run = TRUE)
    status <- as.data.frame(res$status)
    expect_match(status$state, "Not downloaded")
    expect_equal(nrow(as.data.frame(res$sim)), 0)
})

test_that("the status table names the chosen model", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = data.frame(), itemsText = items, model = "labse",
                                   allowDownload = FALSE, run = FALSE)
    expect_equal(as.data.frame(res$status)$model, "LaBSE")
})

test_that("every model of the catalog has a download address in the models repository", {
    models <- ItemSemanticLab:::.is_models_table()
    expect_false(anyNA(models$url))
    expect_true(all(startsWith(models$url, "https://github.com/ArchieJamDev/ItemSemanticLab-models/releases/download/")))
    expect_equal(basename(models$url), models$file)
})
