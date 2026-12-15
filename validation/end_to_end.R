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
# and verified by the module's own code), the only model it offers. Also the
# factor model and the differential item functioning (lavaan and MASS), and every
# graphic, rendered to a file. It proves that the installed module works on this
# system with its real dependencies. Exits with status 1 when anything fails.
#
# ES: Ejecuta el análisis completo sobre las respuestas sintéticas de la CPC-12R con
# todas las opciones activadas, con el modelo incluido en el módulo, el único que
# ofrece. Termina con estado 1 si algo falla.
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
        factors = factors, itemsText = texts, model = "e5small",
        run = TRUE, groupVar = "sex",
        cutoffType = "cosine", cutoffValue = 0.88,
        showResiduals = TRUE, showDif = TRUE, showFittedDiagram = TRUE, showSimResidual = TRUE,
        showNetwork = TRUE, networkScope = "both", showSfa = TRUE,
        secondOrder = second, residualCut = 0.05)
    options <- do.call(ns$semsimOptions$new, args)
    analysis <- ns$semsimClass$new(options = options, data = responses)
    analysis$run()
    analysis
}

an <- run_analysis(FALSE)
res <- an$results
check("the model status has one row, the included model",
      identical(as.data.frame(res$status)$model, "multilingual-e5-small"))
check("the model is ready", grepl("^Ready", as.data.frame(res$status)$state))
check("the similarity matrix has 12 rows", nrow(as.data.frame(res$sim)) == 12)
check("the pairs table has rows", nrow(as.data.frame(res$pairs)) > 0)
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

# An analysis saved by 1.2.0 or earlier with "Your own model (.gguf file)" opens with the
# included model and gives the same matrix.
# ES: Un análisis guardado con «Tu propio modelo» por la 1.2.0 o anterior se abre con el
# modelo incluido y da la misma matriz.
old_options <- ns$semsimOptions$new(factors = factors, itemsText = texts, run = TRUE)
old_model <- old_options$option("model"); old_model$value <- "custom"
old <- ns$semsimClass$new(options = old_options, data = responses)
old$init()
old$run()
S_old <- as.matrix(as.data.frame(old$results$sim)[, -1])
S_cat <- as.matrix(as.data.frame(an$results$sim)[, -1])
check("an analysis saved with an own model opens with the included model",
      identical(old$options$model, "e5small") &&
          isTRUE(all.equal(unname(S_old), unname(S_cat), tolerance = 1e-6)))

if (length(failures) > 0) {
    cat("\nFailed checks:\n"); cat(paste0(" - ", failures), sep = "\n")
    quit(status = 1)
}
cat("\nEnd-to-end check passed.\n")
