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
# End-to-end check on every operating system.
# ES: Comprobación de extremo a extremo en cada sistema operativo.
#
# Runs the whole analysis on the synthetic CPC-12R responses with every option
# switched on, with the model included in the module (unpacked from its pieces
# and verified by the module's own code) and, as the second model, a model file of
# the user given as jamovi gives a File option: multilingual-MiniLM-L12, which this
# script downloads for the test only (the module itself never downloads anything).
# Also the comparison between the models, the factor model and the differential
# item functioning (lavaan and MASS), and every graphic, rendered to a file. It
# proves that the installed module works on this system with its real
# dependencies. Exits with status 1 when anything fails.
#
# Set ISL_E2E_SEED to a folder that already holds the MiniLM file to skip its
# download (local runs).
#
# ES: Ejecuta el análisis completo sobre las respuestas sintéticas de la CPC-12R con
# todas las opciones activadas, con el modelo incluido en el módulo y, como segundo
# modelo, un archivo de modelo del usuario dado como jamovi da una opción File:
# MiniLM-L12, que este script descarga solo para la prueba (el módulo nunca descarga
# nada). Termina con estado 1 si algo falla.
# -----------------------------------------------------------------------------

library(ItemSemanticLab)
ns <- asNamespace("ItemSemanticLab")

failures <- character()
check <- function(label, ok) {
    cat(sprintf("%-60s %s\n", label, if (isTRUE(ok)) "ok" else "FALLA"))
    if (!isTRUE(ok)) failures <<- c(failures, label)
}

cache <- tempfile("isl-e2e-")
dir.create(cache)
Sys.setenv(R_USER_CACHE_DIR = cache)
folder <- ns$.is_model_folder()

# The second model, as a file of the user (pinned file, checked against its SHA-256).
# ES: El segundo modelo, como archivo del usuario (archivo fijado, comprobado con su SHA-256).
minilm <- list(file = "paraphrase-multilingual-MiniLM-L12-v2-Q8_0.gguf",
               sha256 = "21b4f925a0feddfab2245df81b801df6082efde572c084c30f6d5d8cdccda61f",
               url = "https://github.com/ArchieJamDev/ItemSemanticLab-models/releases/download/v1.0.0/paraphrase-multilingual-MiniLM-L12-v2-Q8_0.gguf")
minilm_path <- file.path(cache, minilm$file)
seed <- Sys.getenv("ISL_E2E_SEED")
if (nzchar(seed)) {
    file.copy(file.path(seed, minilm$file), minilm_path)
} else {
    options(timeout = 3600)
    utils::download.file(minilm$url, minilm_path, mode = "wb", quiet = TRUE)
}
stopifnot(identical(ns$.is_sha256(minilm_path), minilm$sha256))
second_file <- list(path = minilm_path, filename = minilm$file)

# A jmvcore without OptionFile (before 28.4, as on CRAN) gets the value of the File option set by hand.
# ES: Un jmvcore sin OptionFile (anterior a 28.4, como en CRAN) recibe a mano el valor de la opción File.
has_file_option <- exists("OptionFile", envir = asNamespace("jmvcore"), inherits = FALSE)
with_file <- function(options, file) {
    if (!has_file_option)
        options$.__enclos_env__$private$..customFile <- list(value = file)
    options
}

responses <- read.csv("data-raw/test-data/cpc12r_SYNTHETIC_responses.csv")
responses$sex <- factor(responses$sex)
texts <- paste(readLines("data-raw/test-data/cpc12r_texts_en.txt", encoding = "UTF-8"), collapse = "\n")
factors <- list(
    list(label = "Hope", vars = c("Ho1", "Ho2", "Ho3")),
    list(label = "Efficacy", vars = c("Ef1", "Ef2", "Ef3")),
    list(label = "Resilience", vars = c("Re1", "Re2", "Re3")),
    list(label = "Optimism", vars = c("Op1", "Op2", "Op3")))

run_analysis <- function(second) {
    args <- list(
        factors = factors, itemsText = texts, model = "e5small", compareModel = "custom",
        run = TRUE, groupVar = "sex",
        cutoffType = "cosine", cutoffValue = 0.88,
        showResiduals = TRUE, showDif = TRUE, showFittedDiagram = TRUE, showSimResidual = TRUE,
        showModelScatter = TRUE, showNetwork = TRUE, networkScope = "both", showSfa = TRUE,
        showInterpretation = TRUE, showMethod = TRUE,
        secondOrder = second, residualCut = 0.05)
    if (has_file_option)
        args$customFile <- second_file
    options <- with_file(do.call(ns$semsimOptions$new, args), second_file)
    analysis <- ns$semsimClass$new(options = options, data = responses)
    analysis$run()
    analysis
}

an <- run_analysis(FALSE)
res <- an$results
check("the model status has one row for each model", nrow(as.data.frame(res$status)) == 2)
check("both models are ready", all(grepl("^Ready|^Your file", as.data.frame(res$status)$state)))
check("the second model is named by its filename", as.data.frame(res$status)$model[2] == minilm$file)
check("the similarity matrix has 12 rows", nrow(as.data.frame(res$sim)) == 12)
check("the pairs table has rows", nrow(as.data.frame(res$pairs)) > 0)
check("the comparison between models was computed", !is.na(as.data.frame(res$modelCompare)$rho))
check("the factor model was fitted", !is.na(as.data.frame(res$residualFit)$cfi))
check("the link with the residuals was computed", !is.na(as.data.frame(res$residualLink)$rho))
check("the semantic factor analysis was computed", as.data.frame(res$sfaFit)$nfactors == 4 && nrow(as.data.frame(res$sfaLoadings)) == 12 && nrow(as.data.frame(res$sfaCongruence)) == 4)
check("the key findings and the applied interpretation are written from the results",
      grepl("**Findings**", res$keySummary$content, fixed = TRUE) &&
          grepl("What happened.", res$interpretation$content, fixed = TRUE) &&
          grepl("The semantic similarity of the", res$method$content, fixed = TRUE))
check("the reproducibility code is valid R", {
    # A Preformatted result: the code as it is, line by line.
    # ES: Un resultado Preformatted: el código tal cual, línea por línea.
    code <- res$reproducibilityCode$content
    nchar(code) > 200 && length(strsplit(code, "\n", fixed = TRUE)[[1]]) > 5 &&
        !inherits(try(parse(text = code), silent = TRUE), "try-error")
})
check("the differential item functioning has 12 rows", nrow(as.data.frame(res$dif)) == 12 &&
          !anyNA(as.data.frame(res$dif)$chi2))
check("one network for each factor", length(res$semNetworkFactors$items) == 4)
check("the item summary has 12 rows", nrow(as.data.frame(res$summary)) == 12)

private <- an$.__enclos_env__$private
draw <- function(label, fun, image) {
    file <- tempfile(fileext = ".png")
    grDevices::png(file, width = 700, height = 500)
    ok <- tryCatch(isTRUE(fun(image, ggplot2::theme_classic(), NULL)), error = function(e) {
        cat("   error:", conditionMessage(e), "\n"); FALSE })
    grDevices::dev.off()
    check(paste("graphic:", label), ok && file.exists(file) && file.size(file) > 3000)
}
draw("heat map", private$.heatmap, res$heatmap)
draw("dendrogram", private$.dendrogram, res$dendrogram)
draw("network of all the items", private$.semnetwork, res$semNetwork)
draw("network of one factor", private$.semnetwork, res$semNetworkFactors$get(key = "Hope"))
draw("diagram of the factor model", private$.cfadiagram, res$cfaDiagram)
draw("similarity against residuals", private$.simresidual, res$simResidualPlot)
draw("one model against the other", private$.modelscatter, res$modelScatter)

# A second-order factor, and the results shown again from memory without the button.
an2 <- run_analysis(TRUE)
draw("diagram with a second-order factor", an2$.__enclos_env__$private$.cfadiagram, an2$results$cfaDiagram)

options <- ns$semsimOptions$new(factors = factors, itemsText = texts, model = "e5small", run = FALSE,
                                cutoffType = "cosine", cutoffValue = 0.88, showResiduals = TRUE, groupVar = "sex")
again <- ns$semsimClass$new(options = options, data = responses)
# jamovi gives a new run the states of the results it keeps; here the state of the heat map
# (the similarity matrices) is handed over the same way.
# ES: jamovi entrega a una ejecución nueva los estados de los resultados que conserva; aquí se
# pasa del mismo modo el estado del mapa de calor (las matrices de similitud).
again$init()
again$results$heatmap$setState(an$results$heatmap$state)
again$run()
# .init() lays out the 12 rows anyway, so the check is on the values.
# ES: .init() crea las 12 filas de todos modos, así que se comprueban los valores.
check("results come back from memory without pressing the button",
      nrow(as.data.frame(again$results$sim)) == 12 && !anyNA(as.data.frame(again$results$sim)$c1))

# A model file of the user: the same file as the catalog model must give the same matrix.
# ES: Un archivo de modelo del usuario: el mismo archivo que un modelo del catálogo debe dar la misma matriz.
own_path <- file.path(folder, ns$.is_model("e5small")$file)
# The file is given as jamovi gives a File option: its copy in the session and the name the user
# chose. A jmvcore without OptionFile (before 28.4, as on CRAN) gets the value set by hand.
# ES: El archivo se da como jamovi da una opción File: su copia en la sesión y el nombre que eligió
# el usuario. Un jmvcore sin OptionFile (anterior a 28.4, como en CRAN) recibe el valor a mano.
own_file <- list(path = own_path, filename = "my-e5-copy.gguf")
own_args <- list(factors = factors, itemsText = texts, model = "custom",
                 prefix = ns$.is_model("e5small")$prefix, run = TRUE, showRepro = TRUE, showMethod = TRUE)
if (has_file_option)
    own_args$customFile <- own_file
own_options <- with_file(do.call(ns$semsimOptions$new, own_args), own_file)
own <- ns$semsimClass$new(options = own_options, data = responses)
own$run()
S_own <- as.matrix(as.data.frame(own$results$sim)[, -1])
S_cat <- as.matrix(as.data.frame(an$results$sim)[, -1])
check("a model file of the user gives the same matrix as the catalog model",
      isTRUE(all.equal(unname(S_own), unname(S_cat), tolerance = 1e-6)))
check("the own model is named by its filename, not by the session path",
      as.data.frame(own$results$status)$model == "my-e5-copy.gguf" &&
          grepl("path/to/my-e5-copy.gguf", own$results$reproducibilityCode$content, fixed = TRUE) &&
          grepl("384 dimensions", own$results$method$content, fixed = TRUE))
check("the reproducibility record holds the SHA-256 of the file",
      grepl(substr(ns$.is_sha256(own_path), 1, 16), own$results$reproducibility$content, fixed = TRUE))

if (length(failures) > 0) {
    cat("\nFailed checks:\n"); cat(paste0(" - ", failures), sep = "\n")
    quit(status = 1)
}
cat("\nEnd-to-end check passed.\n")
