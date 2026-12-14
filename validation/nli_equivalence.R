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
# Validation of the membership judgement by NLI (R/nli.R).
#
# 1. The included NLI model (encoder in GGUF run by edgemodelr, head applied in
#    R) gives the probabilities of the original model: the reference values below
#    were computed with transformers from MoritzLaurer/multilingual-MiniLMv2-L12-
#    mnli-xnli (commit 0d55db361c5f291640208c51ff8c181146aa8eff), float32, on pairs
#    written for this check. The tolerance (0.05) covers the Q8_0 quantisation.
# 2. The table of the analysis equals a direct calculation with edgemodelr. The
#    tolerance (0.01) covers that llama.cpp may give slightly different numbers
#    (about 0.002 here) when the same pair goes through the model with other pairs.
#
# ES: Validación del juicio de pertenencia por NLI. 1. El modelo incluido da las
# probabilidades del modelo original (valores de referencia calculados con
# transformers sobre pares escritos para esta prueba; tolerancia 0,05 por la
# cuantización Q8_0). 2. La tabla del análisis es igual al cálculo directo.
# -----------------------------------------------------------------------------

library(ItemSemanticLab)

cache <- tempfile("isl-cache-")
dir.create(cache)
Sys.setenv(R_USER_CACHE_DIR = cache)

failed <- 0L
check <- function(label, ok) {
    cat(sprintf("%-70s %s\n", label, if (ok) "OK" else "FAILED"))
    if (!ok) failed <<- failed + 1L
}

base <- c(en = "I feel nervous before speaking in front of a group.",
          es = "Me siento nervioso antes de hablar frente a un grupo.")
ref <- data.frame(
    lang = rep(c("en", "es"), each = 4),
    kind = rep(c("paraphrase", "negation", "vocabulary", "recipe"), 2),
    hypothesis = c("Talking to an audience makes me anxious.",
                   "I never feel nervous before speaking in front of a group.",
                   "I read about groups of researchers who study the nervous system.",
                   "Mix the flour with two eggs and bake it for twenty minutes.",
                   "Hablar ante un público me pone ansioso.",
                   "Nunca me siento nervioso antes de hablar frente a un grupo.",
                   "Leo sobre grupos de investigadores que estudian el sistema nervioso.",
                   "Mezcla la harina con dos huevos y hornéala veinte minutos."),
    entailment    = c(0.9523, 0.0005, 0.0036, 0.0008, 0.9946, 0.0007, 0.0032, 0.0006),
    neutral       = c(0.0433, 0.0023, 0.9679, 0.8265, 0.0033, 0.0012, 0.9959, 0.9345),
    contradiction = c(0.0044, 0.9972, 0.0285, 0.1727, 0.0021, 0.9981, 0.0009, 0.0649),
    stringsAsFactors = FALSE)

model <- ItemSemanticLab:::.is_nli_model("mminilm12")
ensured <- ItemSemanticLab:::.is_ensure_model(model)
check("the NLI model file is verified (SHA-256)",
      ensured$code %in% c("ready", "verified"))
head <- ItemSemanticLab:::.is_nli_head(model)
check("the classification head matches its SHA-256", !is.null(head))

run <- ItemSemanticLab:::.is_nli_run(ensured$path, head, unname(base[ref$lang]), ref$hypothesis)
diff <- max(abs(run$P - as.matrix(ref[, c("entailment", "neutral", "contradiction")])))
cat(sprintf("largest difference with the original model: %.4f\n", diff))
check("probabilities equal those of the original model (tolerance 0.05)", diff < 0.05)
check("same most probable label as the original model",
      identical(unname(max.col(run$P)),
                unname(max.col(as.matrix(ref[, c("entailment", "neutral", "contradiction")])))))

# The analysis against a direct calculation (same pairs, same order).
items <- c(a1 = "I feel nervous before speaking in front of a group.",
           a2 = "I never feel nervous before speaking in front of a group.",
           s1 = "I enjoy spending time with other people.",
           s2 = "I like going to parties with friends.")
defs <- c(Anxiety = "Feeling nervous or worried in social situations.",
          Sociability = "Enjoying the company of other people.")
d <- data.frame(a1 = 1:5, a2 = c(2, 1, 3, 5, 4), s1 = c(5, 4, 3, 2, 1), s2 = c(4, 5, 2, 3, 1))
res <- semsim(data = d,
              factors = list(list(label = "Anxiety", vars = c("a1", "a2")),
                             list(label = "Sociability", vars = c("s1", "s2"))),
              itemsText = paste(names(items), items, sep = ": ", collapse = "\n"),
              definitionsText = paste(names(defs), defs, sep = ": ", collapse = "\n"),
              model = "e5small", nli = TRUE, nliOthers = 0, nliHypothesis = "definition", run = TRUE)
tb <- res$nliTable$asDF
own <- c(1, 1, 2, 2)
direct <- ItemSemanticLab:::.is_nli_run(ensured$path, head, unname(items), unname(defs[own]))$P
check("own probabilities of the table equal the direct calculation (0.01)",
      isTRUE(all.equal(unname(as.matrix(tb[, c("ent", "neu", "con")])), unname(direct), tolerance = 0.01)))

# With facets: the probabilities of the table are those of the own facet with the
# highest entailment, judged directly.
# ES: Con facetas: las probabilidades de la tabla son las de la faceta propia con mayor
# implicación, juzgada directamente.
# The table judges the facets of every item in one run, the direct calculation item by item:
# llama.cpp gives slightly different numbers when the texts decoded together change (here up
# to 0.012), so the tolerance is 0.02; the facet chosen must be the same.
# ES: La tabla juzga todas las facetas en una ejecución y el cálculo directo ítem por ítem;
# llama.cpp da números algo distintos cuando cambian los textos decodificados juntos (aquí
# hasta 0,012), así que la tolerancia es 0,02; la faceta elegida debe ser la misma.
fdefs <- c(Anxiety = "Feeling nervous before speaking in public; worrying about the future.",
           Sociability = "Enjoying the company of other people; going out with friends.")
res <- semsim(data = d,
              factors = list(list(label = "Anxiety", vars = c("a1", "a2")),
                             list(label = "Sociability", vars = c("s1", "s2"))),
              itemsText = paste(names(items), items, sep = ": ", collapse = "\n"),
              definitionsText = paste(names(fdefs), fdefs, sep = ": ", collapse = "\n"),
              model = "e5small", nli = TRUE, nliOthers = 0, nliHypothesis = "facet", nliFacets = 0,
              run = TRUE)
tb <- res$nliTable$asDF
facets <- list(c("Feeling nervous before speaking in public", "worrying about the future"),
               c("Enjoying the company of other people", "going out with friends"))
direct <- t(sapply(seq_along(items), function(i) {
    P <- ItemSemanticLab:::.is_nli_run(ensured$path, head, rep(unname(items[i]), 2), facets[[own[i]]])$P
    P[which.max(P[, "entailment"]), ]
}))
check("with facets, the table equals the own facet implied most (0.02)",
      max(abs(as.matrix(tb[, c("ent", "neu", "con")]) - direct)) < 0.02 && identical(as.numeric(tb$facet), c(1, 1, 1, 1)))

if (failed > 0L)
    quit(status = 1)
cat("All comparisons passed.\n")
