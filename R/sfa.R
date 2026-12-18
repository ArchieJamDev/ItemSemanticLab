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

# .is_center_cosine(S): the cosine matrix centered on the mean item and put on the scale of a
# correlation (NULL when an item is the mean item itself, which cannot be scaled).
# ES: La matriz de cosenos centrada sobre el ítem medio y puesta en la escala de una correlación
# (NULL si un ítem es el propio ítem medio, que no se puede escalar).
.is_center_cosine <- function(S) {
    n <- nrow(S)
    H <- diag(n) - matrix(1 / n, n, n)
    Sc <- H %*% S %*% H
    d <- diag(Sc)
    if (!all(d > 1e-10))
        return(NULL)
    out <- Sc / sqrt(outer(d, d))
    out <- (out + t(out)) / 2
    dimnames(out) <- dimnames(S)
    out
}

# .is_sfa(S, factor, nfactors)
#   S         cosine matrix between the items (named by item).
#   factor    the factor each item belongs to in the user's model (NA if none).
#   nfactors  number of semantic factors to extract.
# Returns NULL when the analysis cannot be computed, with the reason in "reason".
# ES: Devuelve NULL si el análisis no se puede calcular, con el motivo en "reason".
.is_sfa <- function(S, factor, nfactors, center = FALSE) {
    n <- nrow(S)
    centered <- FALSE
    nfactors <- as.integer(nfactors)
    if (n < 4)
        return(structure(list(), reason = "few_items"))
    if (nfactors < 1 || nfactors > floor(n / 2))
        return(structure(list(), reason = "nfactors"))
    # Centering on the mean item removes what all the texts share (the first component of an
    # embedding matrix is a general "all of them are about the same topic" factor). It is the
    # Gram matrix of the embeddings minus their mean vector, put on the scale of a correlation.
    # ES: Centrar sobre el ítem medio quita lo que comparten todos los textos (el primer componente de
    # una matriz de incrustaciones es un factor general de «todos hablan del mismo tema»). Es la matriz
    # de Gram de las incrustaciones menos su vector medio, puesta en la escala de una correlación.
    if (isTRUE(center)) {
        Sc <- .is_center_cosine(S)
        if (!is.null(Sc)) {
            S <- Sc
            centered <- TRUE
        }
    }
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
        # Tucker's congruence at full precision (psych::factor.congruence() rounds to two decimals).
        # ES: Congruencia de Tucker con toda la precisión (psych::factor.congruence() redondea a dos decimales).
        congr <- t(crossprod(L, target) / sqrt(outer(colSums(L^2), colSums(target^2))))   # user factors x semantic factors
        dimnames(congr) <- list(colnames(target), colnames(L))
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
    list(loadings = L, phi = phi, assigned = assigned, top = top, omega = .is_sfa_omega(L, assigned),
         eigen = ev, rmsr = fit$rms, varexp = sum(fit$Vaccounted["Proportion Var", ]), kmo = kmo,
         congruence = congr, match = match, agree = agree,
         nfactors = ncol(L), centered = centered, warnings = unique(warns))
}

# -----------------------------------------------------------------------------
# .is_sfa_omega()
#
# Input: L - the loadings of the semantic factor analysis (items by semantic factors,
#   rows named by item); assigned - the semantic factor of each item (its highest
#   loading).
# Output: one row per semantic factor: factor, k (items whose highest loading is on
#   it), members, omega and `heywood` (a loading of 1 or more, which leaves no unique
#   part).
#
# The omega that semanticfa reports among its diagnostics (Yanitski & Westbury): a
# one-factor omega, (sum of the loadings)^2 / ((sum of the loadings)^2 + sum of
# (1 - loading^2)) (McDonald, 1999), over the items whose highest loading is on the
# factor. Absolute loadings are used, since the sign of a factor is arbitrary. It is
# descriptive: it rises with the number of items, it is computed on the similarities of
# the texts and not on answers, and it is not the hierarchical omega. Fewer than three
# items give no omega.
# ES: El omega que semanticfa informa entre sus diagnósticos: un omega de un factor sobre
# los ítems cuya carga más alta está en el factor, con las cargas en valor absoluto. Es
# descriptivo: sube con el número de ítems, se calcula con las similitudes de los textos y
# no con respuestas, y no es el omega jerárquico. Con menos de tres ítems no hay omega.
# -----------------------------------------------------------------------------
.is_sfa_omega <- function(L, assigned) {
    rows <- lapply(seq_len(ncol(L)), function(j) {
        idx <- which(assigned == colnames(L)[j])
        l <- abs(L[idx, j])
        heywood <- any(l >= 1)
        om <- if (length(idx) >= .is_consistency_min && !heywood)
            sum(l)^2 / (sum(l)^2 + sum(1 - l^2)) else NA_real_
        data.frame(factor = colnames(L)[j], k = length(idx), members = paste(rownames(L)[idx], collapse = ", "),
                   omega = om, heywood = heywood, stringsAsFactors = FALSE)
    })
    out <- do.call(rbind, rows)
    rownames(out) <- NULL
    out
}
