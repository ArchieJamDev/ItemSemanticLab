# ItemSemanticLab prototype: item similarity matrices computed in R only (edgemodelr / llama.cpp).
# Reads <gguf_dir>/manifest.csv (file, prefix) written by data-raw/build_models.py.
# Usage: Rscript data-raw/similitudes_edgemodelr.R <gguf_dir> <out_dir>
args <- commandArgs(trailingOnly = TRUE)
gguf_dir <- args[1]; out_dir <- args[2]
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
suppressPackageStartupMessages(library(edgemodelr))

spi <- read.csv("data/itemsemanticlab_spi.csv", encoding = "UTF-8")
cpc <- read.csv("data/itemsemanticlab_cpc12r.csv", encoding = "UTF-8")
man <- read.csv(file.path(gguf_dir, "manifest.csv"), encoding = "UTF-8",
                colClasses = "character", na.strings = character())
man <- man[man$status == "ok", ]

save_sim <- function(A, B, ids_a, ids_b, file) {
  A <- A / sqrt(rowSums(A^2)); B <- B / sqrt(rowSums(B^2))
  S <- A %*% t(B); dimnames(S) <- list(ids_a, ids_b)
  write.csv(round(S, 6), file.path(out_dir, file))
}

log <- c()
for (k in seq_len(nrow(man))) {
  f <- file.path(gguf_dir, man$file[k]); short <- man$model[k]; prefix <- man$prefix[k]
  res <- tryCatch({
    t0 <- Sys.time()
    ctx <- edge_load_model(f, embedding = TRUE)
    one <- function(s) { out <- edge_embeddings(ctx, paste0(prefix, s), normalize = TRUE)
                         as.numeric(if (is.list(out)) out[[1]] else out) }
    enc <- function(texts) t(vapply(texts, one, numeric(length(one(texts[1])))))
    e <- enc(spi$text)
    if (anyNA(e) || any(rowSums(e^2) == 0)) stop("zero or NA embeddings")
    save_sim(e, e, spi$id, spi$id, sprintf("R_sim_spi_en_%s.csv", short))
    en <- enc(cpc$text_en); de <- enc(cpc$text_de)
    save_sim(en, en, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en_%s.csv", short))
    save_sim(de, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_de_%s.csv", short))
    save_sim(en, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en-de_%s.csv", short))
    try(edge_free_model(ctx), silent = TRUE)
    sprintf("OK %s (dim=%d, %.1f s)", short, ncol(e), as.numeric(difftime(Sys.time(), t0, units = "secs")))
  }, error = function(err) sprintf("FAILED %s: %s", short, conditionMessage(err)))
  log <- c(log, res); message(res)
}
writeLines(c(log, capture.output(sessionInfo())), file.path(out_dir, "log_R.txt"))
if (!any(startsWith(log, "OK"))) quit(status = 1)
