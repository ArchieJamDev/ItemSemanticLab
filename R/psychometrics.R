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
# The psychometric link: what the answers of the respondents say about the
# items whose wording is similar. Two pieces:
#   1. the residual correlations of a confirmatory factor model (lavaan), which
#      show local dependence, compared with the similarity of the wording;
#   2. differential item functioning (DIF) by a grouping variable, by ordinal
#      logistic regression.
# None of this calls the embedding model: it only needs the cosine matrix `S`.
#
# ES: El vínculo psicométrico: qué dicen las respuestas de los participantes
# sobre los ítems de redacción similar. Dos piezas: (1) las correlaciones
# residuales de un modelo factorial confirmatorio (lavaan), que muestran
# dependencia local, comparadas con la similitud de la redacción; (2) el
# funcionamiento diferencial de los ítems (DIF) según una variable de
# agrupación, por regresión logística ordinal. Nada de esto llama al modelo de
# incrustación: solo necesita la matriz coseno `S`.
# -----------------------------------------------------------------------------

# Run `code` with a given seed and restore the random state of the session.
# ES: Ejecutar `code` con una semilla dada y restaurar el estado aleatorio.
.is_with_seed <- function(seed, code) {
    had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
    old_seed <- if (had_seed) get(".Random.seed", envir = globalenv()) else NULL
    on.exit({
        if (had_seed) assign(".Random.seed", old_seed, envir = globalenv())
        else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
            rm(".Random.seed", envir = globalenv())
    }, add = TRUE)
    set.seed(seed)
    force(code)
}

# -----------------------------------------------------------------------------
# .is_cfa_residuals()
#
# Input: data - data frame with one column per item (same order as `labels`);
#   labels; factor - factor of each item (NA = in no factor); ordinal - treat the
#   items as ordered categories (WLSMV, polychoric) or as continuous (MLR).
# Output: list(R = matrix of residual correlations (items by items, in the order
#   of `labels`, NA for items outside the model), fit = named vector with CFI,
#   TLI, RMSEA and SRMR, n = number of respondents used, factors = number of
#   factors). Fails with an error whose message says why (the caller turns it
#   into a Category A message).
#
# ES: Entrada: data (una columna por ítem, en el orden de `labels`), labels,
# factor de cada ítem (NA = sin factor), ordinal (categorías ordenadas con
# WLSMV y policóricas, o continuas con MLR). Salida: matriz de correlaciones
# residuales, índices de ajuste, n y número de factores. Falla con un mensaje
# que dice por qué.
# -----------------------------------------------------------------------------
# With `hier`, the general constructs declared in the definitions (R/hierarchy.R), the
# second-order part follows them (.is_general_model()): one general factor per general
# construct, over its factors only; without it, one general factor over every factor.
# ES: Con `hier`, los constructos generales declarados en las definiciones, la parte de
# segundo orden los sigue: un factor general por constructo general, solo sobre sus
# factores; sin él, un factor general sobre todos los factores.
.is_cfa_residuals <- function(data, labels, factor, ordinal = TRUE, second = FALSE, checkpoint = function() NULL,
                              hier = NULL) {
    if (!requireNamespace("lavaan", quietly = TRUE))
        stop("The package lavaan is not installed.", call. = FALSE)
    k <- length(labels)
    use <- which(!is.na(factor))
    d <- data[, use, drop = FALSE]
    names(d) <- paste0("v", use)
    d <- d[stats::complete.cases(d), , drop = FALSE]
    if (nrow(d) < 30)
        stop(sprintf("Only %d respondents have all the items answered; at least 30 are needed.", nrow(d)),
             call. = FALSE)
    fac <- unique(factor[use])
    if (any(table(factor[use]) < 2) || length(use) < 3)
        stop("Each factor needs at least two items (three in a single factor).", call. = FALSE)
    model <- paste(vapply(seq_along(fac), function(j)
        paste0("F", j, " =~ ", paste(paste0("v", use[factor[use] == fac[j]]), collapse = " + ")), ""),
        collapse = "\n")
    # A second-order factor needs at least three first-order factors.
    # ES: Un factor de segundo orden necesita al menos tres factores de primer orden.
    gm <- if (isTRUE(second) && !is.null(hier)) .is_general_model(hier, fac)
    second <- isTRUE(second) && (if (!is.null(hier)) !is.null(gm) else length(fac) >= 3)
    if (second && !is.null(gm))
        model <- paste(c(model, gm$lines), collapse = "\n")
    else if (second)
        model <- paste0(model, "\nG =~ ", paste0("F", seq_along(fac), collapse = " + "))
    for (nm in names(d))
        d[[nm]] <- if (ordinal) ordered(d[[nm]]) else as.numeric(d[[nm]])
    warns <- character()
    checkpoint()
    fit <- withCallingHandlers(
        tryCatch(
            if (ordinal) lavaan::cfa(model, data = d, ordered = names(d), estimator = "WLSMV", std.lv = TRUE)
            else lavaan::cfa(model, data = d, estimator = "MLR", std.lv = TRUE),
            error = function(e) stop(paste("The factor model could not be fitted:", conditionMessage(e)), call. = FALSE)),
        warning = function(w) {
            warns <<- c(warns, conditionMessage(w))
            invokeRestart("muffleWarning")
        })
    checkpoint()
    if (!isTRUE(lavaan::lavInspect(fit, "converged")))
        stop("The factor model did not converge.", call. = FALSE)
    # Every call that works on the fitted model can warn: all the warnings are kept.
    # ES: Toda llamada que trabaja con el modelo ajustado puede avisar: se conservan todos.
    collect <- function(expr) withCallingHandlers(expr, warning = function(w) {
        warns <<- c(warns, conditionMessage(w))
        invokeRestart("muffleWarning")
    })
    res <- collect(lavaan::lavResiduals(fit, type = "cor.bentler", summary = FALSE)$cov)
    R <- matrix(NA_real_, k, k, dimnames = list(labels, labels))
    R[use, use] <- as.matrix(res)[names(d), names(d)]
    fm <- collect(lavaan::fitMeasures(fit))
    pick <- function(base) {
        for (suffix in c(".scaled", ".robust", ""))
            if (paste0(base, suffix) %in% names(fm))
                return(unname(fm[[paste0(base, suffix)]]))
        NA_real_
    }
    # The standardized solution, for the path diagram: loadings of the items, correlations
    # between the factors (or loadings of the second-order factor).
    # ES: La solución estandarizada, para el diagrama de trayectorias: cargas de los
    # ítems, correlaciones entre factores (o cargas del factor de segundo orden).
    std <- tryCatch(collect(lavaan::standardizedSolution(fit)), error = function(e) NULL)
    loadings <- fcor <- second_o <- NULL
    if (!is.null(std)) {
        fn <- paste0("F", seq_along(fac))
        lo <- std[std$op == "=~" & std$lhs %in% fn & startsWith(std$rhs, "v"), , drop = FALSE]
        loadings <- data.frame(item = as.integer(sub("^v", "", lo$rhs)),
                               factor = fac[match(lo$lhs, fn)], est = lo$est.std, stringsAsFactors = FALSE)
        if (second) {
            gl <- if (!is.null(gm)) gm$gens$latent else "G"
            g <- std[std$op == "=~" & std$lhs %in% gl, , drop = FALSE]
            second_o <- data.frame(factor = fac[match(g$rhs, fn)], est = g$est.std,
                                   general = if (!is.null(gm)) gm$gens$general[match(g$lhs, gl)] else "",
                                   stringsAsFactors = FALSE)
        } else {
            cv <- std[std$op == "~~" & std$lhs %in% fn & std$rhs %in% fn & std$lhs != std$rhs, , drop = FALSE]
            if (nrow(cv) > 0)
                fcor <- data.frame(fa = fac[match(cv$lhs, fn)], fb = fac[match(cv$rhs, fn)],
                                   est = cv$est.std, stringsAsFactors = FALSE)
        }
    }
    list(R = R,
         fit = c(cfi = pick("cfi"), tli = pick("tli"), rmsea = pick("rmsea"), srmr = unname(fm[["srmr"]])),
         n = nrow(d), factors = length(fac), loadings = loadings, fcor = fcor, second = second_o,
         warnings = unique(warns))
}

# -----------------------------------------------------------------------------
# .is_mantel()
#
# Association between the similarity matrix and the matrix of residual
# correlations: Spearman correlation of the pairs and a permutation p value
# (one sided, "greater") in which the ITEMS are shuffled (rows and columns of
# one matrix together), because the pairs share items and are not independent.
# Items outside the model (NA residuals) are left out.
#
# ES: Asociación entre la matriz de similitud y la de correlaciones residuales:
# correlación de Spearman de los pares y un valor p de permutación (unilateral,
# «mayor») en el que se barajan los ÍTEMS (filas y columnas de una matriz a la
# vez), porque los pares comparten ítems y no son independientes.
# -----------------------------------------------------------------------------
.is_mantel <- function(S, R, seed = 1234, nperm = 2000, checkpoint = function() NULL) {
    keep <- which(rowSums(!is.na(R)) > 0)
    S <- S[keep, keep, drop = FALSE]; R <- R[keep, keep, drop = FALSE]
    n <- nrow(S)
    lo <- lower.tri(S)
    if (n < 4 || stats::sd(S[lo]) == 0 || stats::sd(R[lo], na.rm = TRUE) == 0)
        return(NULL)
    # The only warning that cor() can give here is a zero standard deviation, which both
    # matrices have been checked not to have; the shuffled matrix has the same values, so the
    # warning cannot appear and a missing correlation is dropped below.
    # ES: El único aviso que puede dar cor() aquí es una desviación estándar cero, y ya se
    # comprobó que ninguna matriz la tiene; la matriz barajada tiene los mismos valores, así
    # que el aviso no puede aparecer y una correlación ausente se descarta más abajo.
    rho_of <- function(Rm) stats::cor(S[lo], Rm[lo], method = "spearman")
    observed <- rho_of(R)
    perm <- .is_with_seed(seed, .is_permute(nperm, function() { p <- sample(n); rho_of(R[p, p]) }, checkpoint))
    perm <- perm[!is.na(perm)]
    list(rho = observed, p = (1 + sum(perm >= observed - 1e-12)) / (length(perm) + 1),
         n_pairs = sum(lo), n_items = n)
}

# -----------------------------------------------------------------------------
# .is_dif()
#
# Differential item functioning by ordinal logistic regression (Zumbo, 1999):
# for each item, three proportional-odds models of the item on the matching
# score (the sum of the OTHER items), the group, and their interaction. The
# likelihood-ratio tests give uniform DIF (group), non-uniform DIF (interaction)
# and the overall test (2 df for two groups). The effect size is the increase in
# Nagelkerke's R2 (Jodoin & Gierl, 2001: < .035 negligible, .035-.07 moderate,
# > .07 large). p values are adjusted with Holm across the items.
#
# Input: data (one column per item), group (vector, same length), labels.
# Output: data frame with item, chi2 (overall), df, p, p_holm, delta_r2 and
#   size ("A", "B", "C"); NA values when an item could not be modelled.
#
# ES: Funcionamiento diferencial de los ítems por regresión logística ordinal
# (Zumbo, 1999): para cada ítem, tres modelos de odds proporcionales sobre la
# puntuación de emparejamiento (suma de los OTROS ítems), el grupo y su
# interacción. Las pruebas de razón de verosimilitud dan DIF uniforme, no
# uniforme y global. El tamaño del efecto es el aumento de R² de Nagelkerke
# (Jodoin y Gierl, 2001). Los valores p se ajustan con Holm entre ítems.
# -----------------------------------------------------------------------------
.is_dif <- function(data, group, labels, checkpoint = function() NULL) {
    ok <- stats::complete.cases(data) & !is.na(group)
    d <- data[ok, , drop = FALSE]
    g <- droplevels(factor(group[ok]))
    k <- ncol(d)
    out <- data.frame(item = labels, chi2 = NA_real_, df = NA_real_, p = NA_real_,
                      p_holm = NA_real_, delta_r2 = NA_real_, size = NA_character_,
                      stringsAsFactors = FALSE)
    warns <- character()
    nagelkerke <- function(ll0, ll1, n) {
        cs <- 1 - exp((2 / n) * (ll0 - ll1))
        cs / (1 - exp((2 / n) * ll0))
    }
    for (i in seq_len(k)) {
        checkpoint()
        y <- ordered(d[[i]])
        rest <- rowSums(d[, -i, drop = FALSE])
        m <- data.frame(y = y, t = as.numeric(scale(rest)), g = g)
        r <- tryCatch({
            fit <- function(f) withCallingHandlers(MASS::polr(f, data = m, Hess = FALSE, method = "logistic"),
                                                  warning = function(w) {
                                                      warns <<- c(warns, conditionMessage(w))
                                                      invokeRestart("muffleWarning")
                                                  })
            f1 <- fit(y ~ t); f3 <- fit(y ~ t * g)
            n <- nrow(m)
            ll <- function(f) as.numeric(-0.5 * f$deviance)
            # log-likelihood of the null (thresholds only)
            f0 <- fit(y ~ 1)
            chi2 <- f1$deviance - f3$deviance
            df <- length(coef(f3)) - length(coef(f1))
            c(chi2 = chi2, df = df, p = stats::pchisq(chi2, df, lower.tail = FALSE),
              dr2 = nagelkerke(ll(f0), ll(f3), n) - nagelkerke(ll(f0), ll(f1), n))
        }, error = function(e) { .is_keep_restart(e); NULL })
        if (!is.null(r)) {
            out$chi2[i] <- r[["chi2"]]; out$df[i] <- r[["df"]]; out$p[i] <- r[["p"]]
            out$delta_r2[i] <- r[["dr2"]]
            out$size[i] <- if (r[["dr2"]] < 0.035) "A" else if (r[["dr2"]] < 0.07) "B" else "C"
        }
    }
    out$p_holm <- stats::p.adjust(out$p, method = "holm")
    attr(out, "warnings") <- unique(warns)
    out
}
