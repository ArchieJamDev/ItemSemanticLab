# -----------------------------------------------------------------------------
# ItemSemanticLab - edge cases of the Semantic Similarity analysis that do not
# need a model file.
# ES: Casos límite del análisis de Similitud semántica que no necesitan un
# archivo de modelo.
# -----------------------------------------------------------------------------

items <- data.frame(id = c("a", "b", "c"),
                    text = c("I feel hopeful.", "I feel confident.", "I am tired."),
                    stringsAsFactors = FALSE)

test_that("a model that is not in the cache is reported and nothing is computed", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = items, texts = "text", model = "e5small",
                                   allowDownload = FALSE, run = TRUE)
    status <- as.data.frame(res$status)
    expect_match(status$state, "Not downloaded")
    expect_equal(nrow(as.data.frame(res$sim)), 0)
})

test_that("the status table names the chosen model", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = items, texts = "text", model = "labse",
                                   allowDownload = FALSE, run = FALSE)
    expect_equal(as.data.frame(res$status)$model, "LaBSE")
})

test_that("a model that is not hosted yet says so when downloading is allowed", {
    withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir(), LOCALAPPDATA = "")
    res <- ItemSemanticLab::semsim(data = items, texts = "text", model = "bgem3",
                                   allowDownload = TRUE, run = FALSE)
    expect_match(as.data.frame(res$status)$state, "not hosted")
})
