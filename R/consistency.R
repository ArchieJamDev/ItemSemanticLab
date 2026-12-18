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

# -----------------------------------------------------------------------------
# Semantic consistency of the factors (Report content, "Semantic consistency").
# ES: Consistencia semántica de los factores.
#
# The logic of psych::alpha() applied to the matrix of the texts: for each factor of
# the user, the standardized-alpha formula k * r / (1 + (k - 1) * r) with the mean
# similarity r of its items; for each item, its similarity with the rest of its factor
# (psych's r.drop: the sum of its similarities with the rest over the square root of
# the sum of the matrix of the rest) and the consistency of the factor without it.
#
# What it is not: the cosines of a general model are not correlations between answers
# (with multilingual-e5-small, any two of the 25 items of psych::bfi are 0.76 to 0.97,
# so the formula gives 0.96 or more for every factor), and no calibration turns them
# into correlations: in the evaluation of the module with psych::bfi a calibrated
# "synthetic alpha" missed the empirical alpha by 0.17 on average and did not tell
# the factors apart. So:
#   - the matrix is always centered on the mean item of the analysis (.is_center_cosine()),
#     which removes what all the texts share; the values depend on which items are in
#     the analysis, and the notes say how many;
#   - no sign is changed for the items declared reversed: the embeddings compare the
#     topic, not the direction (with this model, flipping gives impossible values);
#   - the result is a description of the wording, read inside one analysis, never a
#     reliability, an "expected alpha" or a value to compare with 0.70.
# Only factors with three items or more are computed (with two items there is no rest
# to compare with). Second-order constructs are not computed: only the factor boxes.
#
# ES: La lógica de psych::alpha() aplicada a la matriz de los textos: para cada factor
# del usuario, la fórmula del alfa estandarizado k * r / (1 + (k - 1) * r) con la
# similitud media r de sus ítems; para cada ítem, su similitud con el resto de su
# factor (el r.drop de psych) y la consistencia del factor sin él. Los cosenos de un
# modelo general no son correlaciones entre respuestas y ninguna calibración los
# convierte en ellas, así que la matriz siempre se centra sobre el ítem medio, no se
# cambia el signo de los ítems inversos y el resultado describe la redacción: nunca es
# una fiabilidad ni un «alfa esperado». Solo factores con tres ítems o más.
# -----------------------------------------------------------------------------

# Fewest items of a factor for its consistency.
# ES: Mínimo de ítems de un factor para su consistencia.
.is_consistency_min <- 3L

# The standardized-alpha formula on a (centered) similarity matrix: NA when the mean
# similarity is so negative that the formula has no meaning (its denominator <= 0).
# ES: La fórmula del alfa estandarizado sobre una matriz de similitud (centrada): NA si
# la similitud media es tan negativa que la fórmula no tiene sentido.
.is_std_consistency <- function(M) {
    k <- nrow(M)
    if (k < 2)
        return(NA_real_)
    r <- mean(M[upper.tri(M)])
    den <- 1 + (k - 1) * r
    if (!is.finite(den) || den <= 0)
        return(NA_real_)
    k * r / den
}

# The similarity of item i with the rest of its factor, as psych's r.drop on a
# correlation matrix: NA when the rest has no positive total.
# ES: La similitud del ítem i con el resto de su factor, como el r.drop de psych sobre
# una matriz de correlaciones: NA si el resto no tiene un total positivo.
.is_item_rest <- function(M, i) {
    rest <- setdiff(seq_len(nrow(M)), i)
    tot <- sum(M[rest, rest])
    if (!is.finite(tot) || tot <= 0)
        return(NA_real_)
    sum(M[i, rest]) / sqrt(tot)
}

# -----------------------------------------------------------------------------
# .is_consistency()
#
# Input: S - cosine matrix between the items (rows and columns in the order of
#   `labels`); factor - the factor of each item (NA = none); labels - the item labels.
# Output: list(factors, items, n_center), or an empty list (with attribute "reason") when
#   nothing can be computed: "factors" (no factor with three items or more) or
#   "center" (the matrix cannot be centered). `factors`: factor, k, mean (mean centered
#   similarity), consistency. `items`: item (row in S), label, factor, rest,
#   without, change (without minus consistency of the factor).
#
# ES: Salida: list(factors, items, n_center), o una lista vacía (con el atributo "reason") cuando
# no se puede calcular nada.
# -----------------------------------------------------------------------------
.is_consistency <- function(S, factor, labels = rownames(S)) {
    fac <- unique(stats::na.omit(factor))
    fac <- fac[vapply(fac, function(f) sum(factor == f, na.rm = TRUE) >= .is_consistency_min, logical(1))]
    if (length(fac) == 0)
        return(structure(list(), reason = "factors"))
    C <- .is_center_cosine(S)
    if (is.null(C))
        return(structure(list(), reason = "center"))
    frows <- list(); irows <- list()
    for (f in fac) {
        idx <- which(factor == f)
        M <- C[idx, idx, drop = FALSE]
        cons <- .is_std_consistency(M)
        frows[[f]] <- data.frame(factor = f, k = length(idx), mean = mean(M[upper.tri(M)]),
                                 consistency = cons, stringsAsFactors = FALSE)
        for (m in seq_along(idx)) {
            without <- .is_std_consistency(M[-m, -m, drop = FALSE])
            irows[[length(irows) + 1]] <- data.frame(
                item = idx[m], label = labels[idx[m]], factor = f, rest = .is_item_rest(M, m),
                without = without, change = without - cons, stringsAsFactors = FALSE)
        }
    }
    items <- do.call(rbind, irows)
    items <- items[order(items$item), , drop = FALSE]
    rownames(items) <- NULL
    factors <- do.call(rbind, frows)
    rownames(factors) <- NULL
    list(factors = factors, items = items, n_center = nrow(S))
}

# -----------------------------------------------------------------------------
# .is_consistency_coverage()
#
# Input: cons - the result of .is_consistency(); Fc, facets, factor, labels - as for
#   .is_coverage(); cov - the coverage with every item (.is_coverage()); rev - the
#   items declared reversed (or NULL).
# Output: `cons` with the columns `lost` (the facets of the own factor that are
#   covered with the item and have no close item of the factor without it) and
#   `narrowed` (covered with room with it, covered narrowly without it) in `items`,
#   each a list of facet rows, `tradeoff` (removing the item raises the consistency
#   and loses a facet), and `facets` / `covered` in `factors`.
#
# This is the balance between consistency and coverage: a factor can become more
# consistent by dropping the item that is the only one close to a facet, which raises
# the number by narrowing the construct. Only the own factor is looked at: removing an
# item can only make the facets of the other factors easier to cover.
#
# ES: El equilibrio entre consistencia y cobertura: un factor puede volverse más
# consistente al quitar el único ítem cercano a una faceta, lo que sube el número
# estrechando el constructo. Solo se mira el propio factor.
# -----------------------------------------------------------------------------
.is_consistency_coverage <- function(cons, Fc, facets, factor, labels, cov, rev = NULL) {
    it <- cons$items
    it$lost <- replicate(nrow(it), integer(0), simplify = FALSE)
    it$narrowed <- replicate(nrow(it), integer(0), simplify = FALSE)
    for (r in seq_len(nrow(it))) {
        i <- it$item[r]
        own <- which(facets$factor == it$factor[r])
        if (length(own) == 0)
            next
        without <- .is_coverage(Fc[, -i, drop = FALSE], facets, factor[-i], labels[-i],
                                rev = if (!is.null(rev)) rev[-i])
        was_cov <- cov$uncovered[own] %in% FALSE
        it$lost[[r]] <- own[was_cov & without$uncovered[own] %in% TRUE]
        it$narrowed[[r]] <- own[was_cov & cov$narrow[own] %in% FALSE & without$narrow[own] %in% TRUE]
    }
    it$tradeoff <- it$change > 0 & lengths(it$lost) > 0
    it$tradeoff[is.na(it$tradeoff)] <- FALSE
    fa <- cons$factors
    fa$facets <- vapply(fa$factor, function(f) sum(facets$factor == f), integer(1))
    fa$covered <- vapply(fa$factor, function(f) sum(facets$factor == f & cov$uncovered %in% FALSE), integer(1))
    fa$facets[fa$facets == 0] <- NA_integer_
    fa$covered[is.na(fa$facets)] <- NA_integer_
    cons$items <- it
    cons$factors <- fa
    cons
}

# The factors that a short note names: "Extraversion (0.31)".
# ES: Los factores que nombra una nota breve.
.is_consistency_list <- function(fa) {
    paste(sprintf("%s (%s)", fa$factor, ifelse(is.na(fa$consistency), "-", sprintf("%.2f", fa$consistency))),
          collapse = ", ")
}
