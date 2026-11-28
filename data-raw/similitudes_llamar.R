# ItemSemanticLab prototype: item similarity matrices computed in R only (llamaR / llama.cpp).
# Usage: Rscript data-raw/similitudes_llamar.R <gguf_dir> <out_dir>
args <- commandArgs(trailingOnly = TRUE)
gguf_dir <- args[1]; out_dir <- args[2]
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
suppressPackageStartupMessages(library(llamaR))

spi <- read.csv("data/itemsemanticlab_spi.csv", encoding = "UTF-8")
cpc <- read.csv("data/itemsemanticlab_cpc12r.csv", encoding = "UTF-8")

desc <- function(v) sprintf("len=%d, NA=%d, zeros=%d, range=[%.4f, %.4f]", length(v),
                            sum(is.na(v)), sum(v == 0, na.rm = TRUE),
                            suppressWarnings(min(v, na.rm = TRUE)), suppressWarnings(max(v, na.rm = TRUE)))

# Three ways of asking llamaR for an embedding; the first that gives a usable vector is used.
strategies <- list(
  embed_llamar = function(f) function(texts) {
    m <- embed_llamar(texts, model = f, normalize = TRUE); as.matrix(m) },
  ctx_noncausal = function(f) { model <- llama_load_model(f)
    ctx <- llama_new_context(model, embedding = TRUE); llama_set_causal_attn(ctx, FALSE)
    function(texts) t(vapply(texts, function(s) as.numeric(llama_embeddings(ctx, s)),
                             numeric(length(llama_embeddings(ctx, texts[1]))))) },
  ctx_default = function(f) { model <- llama_load_model(f)
    ctx <- llama_new_context(model, embedding = TRUE)
    function(texts) t(vapply(texts, function(s) as.numeric(llama_embeddings(ctx, s)),
                             numeric(length(llama_embeddings(ctx, texts[1]))))) }
)

# edgemodelr (same llama.cpp engine, different bindings). Its API is discovered at run time.
if (requireNamespace("edgemodelr", quietly = TRUE)) {
  ns <- asNamespace("edgemodelr"); ex <- getNamespaceExports("edgemodelr")
  loaders <- intersect(c("edge_load_model", "edge_load", "load_model"), ex)
  embedders <- grep("embed", ex, value = TRUE)
  message("edgemodelr loaders: ", paste(loaders, collapse = ", "), " | embedders: ", paste(embedders, collapse = ", "))
  for (em in embedders) local({
    em_fn <- get(em, envir = ns); ld <- if (length(loaders)) get(loaders[1], envir = ns) else NULL
    strategies[[paste0("edgemodelr_", em)]] <<- function(f) {
      ctx <- if (!is.null(ld)) tryCatch(ld(f, embedding = TRUE), error = function(e) ld(f)) else f
      one <- function(s) {
        out <- tryCatch(em_fn(ctx, s), error = function(e) em_fn(s, ctx))
        as.numeric(if (is.list(out)) out[[1]] else out)
      }
      function(texts) t(vapply(texts, one, numeric(length(one(texts[1])))))
    }
  })
}

usable <- function(m) is.matrix(m) && !anyNA(m) && all(rowSums(m^2) > 0)
save_sim <- function(A, B, ids_a, ids_b, file) {
  A <- A / sqrt(rowSums(A^2)); B <- B / sqrt(rowSums(B^2))
  S <- A %*% t(B); dimnames(S) <- list(ids_a, ids_b)
  write.csv(round(S, 6), file.path(out_dir, file))
}

log <- c()
for (f in list.files(gguf_dir, pattern = "\\.gguf$", full.names = TRUE)) {
  short <- sub("-f16\\.gguf$", "", basename(f))
  enc <- NULL
  for (nm in names(strategies)) {
    msg <- tryCatch({
      fn <- strategies[[nm]](f); probe <- fn(spi$text[1:3])
      d <- desc(as.numeric(probe))
      if (usable(probe)) { enc <- fn; sprintf("  %s/%s: OK (%s, dim %s)", short, nm, d, paste(dim(probe), collapse = "x")) }
      else sprintf("  %s/%s: unusable (%s)", short, nm, d)
    }, error = function(err) sprintf("  %s/%s: ERROR %s", short, nm, conditionMessage(err)))
    log <- c(log, msg); message(msg)
    if (!is.null(enc)) { log <- c(log, sprintf("USING %s for %s", nm, short)); break }
  }
  if (is.null(enc)) { log <- c(log, sprintf("FAILED %s", short)); next }
  e <- enc(spi$text)
  save_sim(e, e, spi$id, spi$id, sprintf("R_sim_spi_en_%s.csv", short))
  en <- enc(cpc$text_en); de <- enc(cpc$text_de)
  save_sim(en, en, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en_%s.csv", short))
  save_sim(de, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_de_%s.csv", short))
  save_sim(en, de, cpc$id, cpc$id, sprintf("R_sim_cpc12r_en-de_%s.csv", short))
  log <- c(log, sprintf("OK %s (dim=%d)", short, ncol(e)))
}
writeLines(c(log, capture.output(sessionInfo())), file.path(out_dir, "log_R.txt"))
message(paste(log, collapse = "\n"))
if (!any(startsWith(log, "OK"))) quit(status = 1)
