# ItemSemanticLab prototype: item similarity matrices computed in R only (llamaR / llama.cpp).
# Usage: Rscript scripts/similitudes_llamar.R <gguf_dir> <out_dir>
args <- commandArgs(trailingOnly = TRUE)
gguf_dir <- args[1]; out_dir <- args[2]
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
suppressPackageStartupMessages(library(llamaR))

spi <- read.csv("items/items_spi.csv", encoding = "UTF-8")
cpc <- read.csv("items/items_cpc12r.csv", encoding = "UTF-8")

embed <- function(ctx, texts) {
  # One text at a time: the default context holds a single sequence.
  m <- t(vapply(texts, function(s) as.numeric(llama_embeddings(ctx, s)),
                numeric(llama_embeddings(ctx, texts[1]) |> length())))
  m / sqrt(rowSums(m^2))
}
save_sim <- function(A, B, ids_a, ids_b, file) {
  S <- A %*% t(B); dimnames(S) <- list(ids_a, ids_b)
  write.csv(round(S, 6), file.path(out_dir, file))
}

log <- c()
for (f in list.files(gguf_dir, pattern = "\\.gguf$", full.names = TRUE)) {
  short <- sub("-f16\\.gguf$", "", basename(f))
  res <- tryCatch({
    model <- llama_load_model(f)
    ctx <- llama_new_context(model, embedding = TRUE)
    e <- embed(ctx, spi$text)
    save_sim(e, e, spi$id, spi$id, sprintf("R_sim_spi_en_%s.csv", short))
    en <- embed(ctx, cpc$text_en); de <- embed(ctx, cpc$text_de)
    save_sim(en, en, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en_%s.csv", short))
    save_sim(de, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_de_%s.csv", short))
    save_sim(en, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en-de_%s.csv", short))
    sprintf("OK %s (dim=%d)", short, ncol(e))
  }, error = function(err) sprintf("FAILED %s: %s", short, conditionMessage(err)))
  log <- c(log, res); message(res)
}
writeLines(c(log, capture.output(sessionInfo())), file.path(out_dir, "log_R.txt"))
if (!any(startsWith(log, "OK"))) quit(status = 1)
