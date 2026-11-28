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
# Numerical equivalence with direct edgemodelr calls.
# ES: Equivalencia numérica con llamadas directas a edgemodelr.
#
# Downloads the test model (multilingual-e5-small Q8_0) to a temporary cache
# folder through the module's own download code (SHA-256 verified), computes
# the item embeddings with direct edgemodelr calls, and checks that the
# similarity matrix and the list of most similar pairs the module reports are
# the same. Exits with status 1 when any comparison fails.
#
# ES: Descarga el modelo de prueba a una caché temporal con el propio código
# de descarga del módulo (con SHA-256 verificado), calcula las incrustaciones
# con llamadas directas a edgemodelr y comprueba que la matriz de similitud y
# la lista de pares más similares del módulo coinciden. Termina con estado 1
# si alguna comparación falla.
# -----------------------------------------------------------------------------

library(ItemSemanticLab)

cache <- tempfile("isl-cache-")
dir.create(cache)
Sys.setenv(R_USER_CACHE_DIR = cache)

items <- read.csv("data/itemsemanticlab_cpc12r.csv", encoding = "UTF-8")
model <- ItemSemanticLab:::.is_model("e5small")
folder <- ItemSemanticLab:::.is_cache_dir()

# Direct edgemodelr calls, written independently of the module's helpers.
ensured <- ItemSemanticLab:::.is_ensure_model(model, folder,
                                              allow_download = TRUE, redownload = FALSE)
stopifnot(ensured$code %in% c("downloaded", "cached"))
ctx <- edgemodelr::edge_load_model(ensured$path, embeddings = TRUE)
E <- do.call(rbind, lapply(items$text_en, function(x)
    as.numeric(edgemodelr::edge_embeddings(ctx, paste0("query: ", x), normalize = TRUE))))
direct <- E %*% t(E)
edgemodelr::edge_free_model(ctx)

res <- semsim(vars = character(), itemsText = paste(items$id, items$text_en, sep = ": ", collapse = "\n"),
              model = "e5small",
              topN = 5, run = TRUE)
S <- as.matrix(as.data.frame(res$sim)[, -1])
dimnames(S) <- NULL

failed <- 0L
check <- function(label, ok) {
    cat(sprintf("%-60s %s\n", label, if (ok) "OK" else "FAILED"))
    if (!ok) failed <<- failed + 1L
}
check("similarity matrix equals the direct calculation (tolerance 1e-6)",
      isTRUE(all.equal(S, unname(direct), tolerance = 1e-6)))
check("diagonal is 1", isTRUE(all.equal(diag(S), rep(1, nrow(S)), tolerance = 1e-6)))

pairs <- as.data.frame(res$pairs)
idx <- which(lower.tri(direct), arr.ind = TRUE)
top <- order(direct[idx], decreasing = TRUE)[1:5]
check("most similar pairs equal the direct ranking",
      isTRUE(all.equal(pairs$similarity, direct[idx][top], tolerance = 1e-6)) &&
      identical(pairs$item1, items$id[idx[top, 2]]) &&
      identical(pairs$item2, items$id[idx[top, 1]]))

if (failed > 0L)
    quit(status = 1)
cat("All comparisons passed.\n")
