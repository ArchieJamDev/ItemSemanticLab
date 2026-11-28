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
# Synthetic test data for the item and factor boxes of the module.
# ES: Datos sintéticos de prueba para las cajas de ítems y de factores.
#
# *** These data are SIMULATED. They are not responses of real people and must
# never be used for any substantive conclusion. ***
# ES: *** Estos datos son SIMULADOS. No son respuestas de personas reales y no
# deben usarse nunca para ninguna conclusión sustantiva. ***
#
# 300 simulated respondents answer the 12 items of the CPC-12R (Hope, Efficacy,
# Resilience, Optimism; three items each) on a 1 to 5 scale, plus age and sex.
# The columns are named like the item ids of data/itemsemanticlab_cpc12r.csv
# (Ho1 ... Op3), so the item texts can be linked to them by name. Four
# correlated factors generate the answers, and one extra residual correlation
# is added between Ef3 and Re3 (the two items of that scale that the model
# finds most alike), so a later psychometric link has something to find.
# The seed is fixed: running the script again gives the same files.
#
# Usage (from the repository root): Rscript data-raw/make_test_data.R
# Output: data-raw/test-data/
#
# ES: 300 personas simuladas responden los 12 ítems de la CPC-12R en una escala
# de 1 a 5, más edad y sexo. Las columnas se llaman como los ids de los ítems
# (Ho1 ... Op3), así los textos se vinculan por nombre. Cuatro factores
# correlacionados generan las respuestas y se añade una correlación residual
# entre Ef3 y Re3, para que el enlace psicométrico posterior tenga algo que
# encontrar. La semilla es fija: ejecutar el script otra vez da los mismos
# archivos.
# -----------------------------------------------------------------------------

set.seed(20261128)

items <- read.csv("data/itemsemanticlab_cpc12r.csv", encoding = "UTF-8",
                  stringsAsFactors = FALSE)
n <- 300
ids <- items$id
factor_of <- items$factor
factors <- unique(factor_of)

# Four correlated factors (r = .5), loadings .70, answers cut into 5 categories.
phi <- matrix(0.5, 4, 4); diag(phi) <- 1
eta <- matrix(rnorm(n * 4), n, 4) %*% chol(phi)
loading <- 0.70
latent <- sapply(seq_along(ids), function(i)
    loading * eta[, match(factor_of[i], factors)] + sqrt(1 - loading^2) * rnorm(n))
colnames(latent) <- ids

# One residual correlation between Ef3 and Re3.
shared <- rnorm(n)
latent[, "Ef3"] <- latent[, "Ef3"] + 0.5 * shared
latent[, "Re3"] <- latent[, "Re3"] + 0.5 * shared

cut_points <- c(-Inf, -1.0, -0.3, 0.4, 1.1, Inf)
responses <- as.data.frame(apply(latent, 2, function(x) as.integer(cut(x, cut_points))))

age <- pmin(pmax(round(rnorm(n, 38, 11)), 18), 70)
sex <- sample(c("F", "M"), n, replace = TRUE, prob = c(0.55, 0.45))

out <- data.frame(responses, age = as.integer(age), sex = sex, stringsAsFactors = FALSE)

dir.create("data-raw/test-data", showWarnings = FALSE)
write.csv(out, "data-raw/test-data/cpc12r_SYNTHETIC_responses.csv",
          row.names = FALSE, fileEncoding = "UTF-8")

# Texts ready to paste into the editor: "id: text", one per line.
write_texts <- function(column, file)
    writeLines(paste0(items$id, ": ", items[[column]]), file, useBytes = FALSE)
write_texts("text_en", "data-raw/test-data/cpc12r_texts_en.txt")
write_texts("text_de", "data-raw/test-data/cpc12r_texts_de.txt")

cat("Written to data-raw/test-data/ (", nrow(out), "simulated respondents)\n")
