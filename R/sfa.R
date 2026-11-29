# -----------------------------------------------------------------------------
# ItemSemanticLab
# A jamovi module for the semantic similarity of scale items and its
# psychometric link.
#
# Copyright (C) 2026 Arquímedes De León Chacón Chacón
#
# This file is part of ItemSemanticLab.
#
# ItemSemanticLab is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License,
# or (at your option) any later version.
#
# ItemSemanticLab is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
# See the GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with ItemSemanticLab.
# If not, see https://www.gnu.org/licenses/.
# -----------------------------------------------------------------------------
# -----------------------------------------------------------------------------
# Semantic factor analysis (SFA).
# ES: Análisis factorial semántico (SFA).
#
# An exploratory factor analysis of the cosine matrix between the items (no responses
# are used), done with psych::fa(). The number of factors is chosen by the user: the
# retention rules designed for response data are not reliable with embedding matrices
# (a parallel analysis gave anywhere from 1 to 19 factors on the same 70 items, depending
# on the model and the reference), so none is applied automatically.
# ES: Un análisis factorial exploratorio de la matriz de cosenos entre ítems (no se usan
# respuestas), hecho con psych::fa(). El número de factores lo elige el usuario: las
# reglas de retención pensadas para respuestas no son fiables con matrices de
# incrustaciones (un análisis paralelo dio de 1 a 19 factores con los mismos 70 ítems,
# según el modelo y la referencia), así que no se aplica ninguna automáticamente.
# -----------------------------------------------------------------------------

# Greedy one-to-one matching of the semantic factors with the factors of the user, by
# Tucker's congruence. Returns, for every user factor, the semantic factor matched to it.
# ES: Emparejamiento uno a uno (voraz) de los factores semánticos con los del usuario,
# por la congruencia de Tucker. Devuelve, para cada factor del usuario, el semántico.
.is_match_factors <- function(phi) {
    match <- stats::setNames(rep(NA_integer_, nrow(phi)), rownames(phi))
    used <- integer()
    cells <- order(abs(phi), decreasing = TRUE)
    for (k in cells) {
        i <- (k - 1) %% nrow(phi) + 1
        j <- (k - 1) %/% nrow(phi) + 1
        if (is.na(match[i]) && !j %in% used) {
            match[i] <- j
            used <- c(used, j)
        }
    }
    match
}

# .is_sfa(S, factor, nfactors)
#   S         cosine matrix between the items (named by item).
#   factor    the factor each item belongs to in the user's model (NA if none).
#   nfactors  number of semantic factors to extract.
# Returns NULL when the analysis cannot be computed, with the reason in "reason".
# ES: Devuelve NULL si el análisis no se puede calcular, con el motivo en "reason".
.is_sfa <- function(S, factor, nfactors) {
    n <- nrow(S)
    nfactors <- as.integer(nfactors)
    if (n < 4)
        return(structure(list(), reason = "few_items"))
    if (nfactors < 1 || nfactors > floor(n / 2))
        return(structure(list(), reason = "nfactors"))
    warns <- character()
    fit <- withCallingHandlers(
        tryCatch(psych::fa(S, nfactors = nfactors, n.obs = NA, rotate = if (nfactors > 1) "oblimin" else "none",
                           fm = "minres", warnings = FALSE),
                 error = function(e) e),
        warning = function(w) {
            warns <<- c(warns, conditionMessage(w))
            invokeRestart("muffleWarning")
        },
        message = function(m) invokeRestart("muffleMessage"))
    if (inherits(fit, "error"))
        return(structure(list(), reason = "failed", detail = conditionMessage(fit)))
    L <- unclass(fit$loadings)
    colnames(L) <- paste0("S", seq_len(ncol(L)))
    rownames(L) <- rownames(S)
    phi <- if (!is.null(fit$Phi)) fit$Phi else diag(ncol(L))
    dimnames(phi) <- list(colnames(L), colnames(L))
    assigned <- colnames(L)[max.col(abs(L), ties.method = "first")]
    top <- L[cbind(seq_len(n), max.col(abs(L), ties.method = "first"))]
    ev <- eigen(S, symmetric = TRUE, only.values = TRUE)$values

    # Comparison with the factors of the user.
    # ES: Comparación con los factores del usuario.
    congr <- NULL; match <- NULL; agree <- NA_real_
    have <- !is.na(factor)
    ufac <- unique(factor[have])
    if (length(ufac) >= 2 && sum(have) >= 4) {
        target <- vapply(ufac, function(f) as.numeric(factor == f & have), numeric(n))
        colnames(target) <- ufac
        congr <- psych::factor.congruence(L, target)           # semantic factors x user factors
        congr <- t(congr)                                       # user factors x semantic factors
        match <- .is_match_factors(congr)
        expected <- colnames(L)[match[factor]]
        if (!anyNA(match))
            agree <- mean(assigned[have] == expected[have], na.rm = TRUE)
    }
    # KMO is a descriptive extra: if it cannot be computed (for example a singular matrix), the
    # table shows it as missing; the analysis itself does not depend on it.
    # ES: El KMO es un dato descriptivo extra: si no se puede calcular (por ejemplo, matriz
    # singular), la tabla lo muestra como ausente; el análisis no depende de él.
    kmo <- tryCatch(psych::KMO(S)$MSA, error = function(e) NA_real_)
    list(loadings = L, phi = phi, assigned = assigned, top = top,
         eigen = ev, rmsr = fit$rms, varexp = sum(fit$Vaccounted["Proportion Var", ]), kmo = kmo,
         congruence = congr, match = match, agree = agree,
         nfactors = ncol(L), warnings = unique(warns))
}
