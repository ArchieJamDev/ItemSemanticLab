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
# What can be said about the similarity matrix of a scale.
# ES: Qué se puede decir de la matriz de similitud de una escala.
#
# Everything here is descriptive and comes from the matrix `S` of cosine
# similarities (and from the item texts): none of it calls the model again.
# The embedding itself is not interpretable, so these functions say how much
# and between which items the similarity is, never why (docs/DESIGN.md,
# "Resultados adicionales propuestos").
#
# ES: Todo aquí es descriptivo y sale de la matriz `S` de similitudes coseno
# (y de los textos de los ítems): nada vuelve a llamar al modelo. El embedding
# no es interpretable, así que estas funciones dicen cuánto y entre qué ítems
# se da la similitud, nunca por qué.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# .is_cutoff_value()
#
# Input: S - similarity matrix; type - "cosine" (a value of the cosine) or
#   "top" (the top percent of the pairs); value - set by the user.
# Output: the cosine above which a pair is flagged, or NA when the user has
#   not set a cutoff (value 0 or less). The module imposes no default cutoff.
#
# ES: Entrada: la matriz, el tipo de umbral («cosine» o «top», el porcentaje
# superior de los pares) y el valor que fija el usuario. Salida: el coseno a
# partir del cual se marca un par, o NA si el usuario no fijó umbral (valor 0
# o menos). El módulo no impone ningún umbral por defecto.
# -----------------------------------------------------------------------------
.is_cutoff_value <- function(S, type, value) {
    if (is.null(value) || length(value) != 1 || is.na(value) || value <= 0)
        return(NA_real_)
    sims <- S[lower.tri(S)]
    if (length(sims) == 0)
        return(NA_real_)
    if (identical(type, "top")) {
        share <- min(value, 100) / 100
        return(as.numeric(stats::quantile(sims, 1 - share, names = FALSE)))
    }
    as.numeric(value)
}

# -----------------------------------------------------------------------------
# .is_words() / .is_shared_words()
#
# The words of a text (letters only, lower case, more than three letters, without
# very common function words of English, Spanish and German) and
# the words that two texts share, with the Jaccard overlap of their sets. This
# is a clue about the surface of the texts, not an explanation of what the
# model did; it separates a similarity due to repeated words from one due to
# meaning (synonyms, paraphrases: high similarity and little overlap).
#
# ES: Las palabras de un texto (solo letras, en minúsculas, de más de tres
# letras) y las que comparten dos textos, con el solapamiento de Jaccard. Es
# una pista sobre la superficie de los textos, no una explicación de lo que
# hizo el modelo.
# -----------------------------------------------------------------------------
.is_stopwords <- c(
    # English
    "about", "after", "again", "also", "always", "because", "been", "before", "being", "both",
    "could", "does", "doing", "each", "even", "ever", "every", "from", "have", "having", "here",
    "into", "just", "like", "many", "more", "most", "much", "must", "myself", "never", "only",
    "other", "over", "same", "should", "some", "such", "than", "that", "their", "them", "then",
    "there", "these", "they", "this", "those", "through", "under", "very", "were", "what", "when",
    "where", "which", "while", "will", "with", "would", "your",
    # Spanish
    "para", "como", "pero", "porque", "cuando", "donde", "desde", "entre", "hacia", "hasta",
    "sobre", "tengo", "tiene", "tienen", "estoy", "estar", "esto", "esta", "este", "estos",
    "estas", "ellos", "ellas", "mucho", "mucha", "muchos", "muchas", "nunca", "siempre",
    "tambien", "también", "cada", "cuando", "otro", "otra", "otros", "otras", "todo", "toda",
    "todos", "todas", "ante", "bajo", "puedo", "puede", "pueden", "solo", "sólo",
    # German
    "dass", "eine", "einen", "einer", "eines", "einem", "nicht", "noch", "nur", "oder", "sich",
    "sind", "über", "unter", "auch", "aber", "wenn", "werden", "wird", "wurde", "diese",
    "dieser", "dieses", "diesen", "mein", "meine", "meinen", "meiner", "mich", "mir", "immer",
    "nie", "bin", "habe", "haben", "kann", "können", "wie", "viele", "vielen", "mehr", "sehr",
    "wenn", "dann", "weil", "alle", "alles", "jeden", "jede", "jedes")

.is_words <- function(x) {
    w <- strsplit(gsub("[^[:alpha:]]+", " ", tolower(x)), " ", fixed = TRUE)[[1]]
    w <- unique(w[nchar(w) > 3])
    w[!w %in% .is_stopwords]
}

.is_shared_words <- function(a, b) {
    wa <- .is_words(a); wb <- .is_words(b)
    shared <- intersect(wa, wb)
    union_size <- length(union(wa, wb))
    list(words = shared,
         overlap = if (union_size == 0) 0 else length(shared) / union_size)
}

# -----------------------------------------------------------------------------
# .is_item_summary()
#
# One row per item: mean similarity with the rest of the scale, the highest
# similarity and with which item, the z score of the mean, the number of words
# and whether the item is atypical (z below -2, only with 10 items or more:
# with fewer the z is unstable). A description, not a test.
#
# ES: Una fila por ítem: similitud media con el resto de la escala, la
# similitud más alta y con qué ítem, la puntuación z de la media, el número de
# palabras y si el ítem es atípico (z menor que -2, solo con 10 ítems o más).
# Es una descripción, no una prueba.
# -----------------------------------------------------------------------------
.is_item_summary <- function(S, labels, factor, texts) {
    n <- nrow(S)
    off <- S
    diag(off) <- NA
    mean_rest <- rowMeans(off, na.rm = TRUE)
    max_rest  <- apply(off, 1, max, na.rm = TRUE)
    partner   <- labels[apply(off, 1, which.max)]
    spread <- stats::sd(mean_rest)
    z <- if (n >= 3 && is.finite(spread) && spread > 0)
        (mean_rest - mean(mean_rest)) / spread else rep(NA_real_, n)
    words <- vapply(strsplit(trimws(texts), "[[:space:]]+"), length, integer(1))
    atypical <- n >= 10 & !is.na(z) & z < -2
    data.frame(item = labels, factor = factor, mean = mean_rest, max = max_rest,
               partner = partner, z = z, words = words, atypical = atypical,
               stringsAsFactors = FALSE)
}

# -----------------------------------------------------------------------------
# .is_pair_table()
#
# The most similar pairs (at most `top`), or, when the user set a cutoff, the
# pairs at or above it. Each pair says whether its items are in the same
# factor (within) or in different factors (between), and the words they share.
#
# ES: Los pares más similares (como máximo `top`) o, si el usuario fijó un
# umbral, los pares iguales o por encima de él. Cada par indica si sus ítems
# son del mismo factor (dentro) o de factores distintos (entre) y las palabras
# que comparten.
# -----------------------------------------------------------------------------
.is_pair_table <- function(S, labels, factor, texts, top, cutoff = NA_real_) {
    idx <- which(lower.tri(S), arr.ind = TRUE)
    empty <- data.frame(item1 = character(), item2 = character(),
                        similarity = numeric(), relation = character(),
                        overlap = numeric(), shared = character(),
                        stringsAsFactors = FALSE)
    if (nrow(idx) == 0)
        return(empty)
    sims <- S[idx]
    ord <- order(sims, decreasing = TRUE)
    if (!is.na(cutoff))
        ord <- ord[sims[ord] >= cutoff]
    ord <- ord[seq_len(min(top, length(ord)))]
    if (length(ord) == 0)
        return(empty)
    i <- idx[ord, 2]; j <- idx[ord, 1]
    relation <- ifelse(is.na(factor[i]) | is.na(factor[j]), NA_character_,
                       ifelse(factor[i] == factor[j], "within", "between"))
    shared <- lapply(seq_along(ord), function(k) .is_shared_words(texts[i[k]], texts[j[k]]))
    data.frame(item1 = labels[i], item2 = labels[j], similarity = sims[ord],
               relation = relation,
               overlap = vapply(shared, function(s) s$overlap, numeric(1)),
               shared = vapply(shared, function(s) paste(s$words, collapse = ", "), character(1)),
               stringsAsFactors = FALSE)
}

# -----------------------------------------------------------------------------
# .is_within_between()
#
# Mean similarity of the pairs inside the same factor and of the pairs from
# different factors, their difference and a permutation p value (two sided):
# the factor labels are shuffled among the items. Items without a factor are
# left out. Returns NULL when there are not two factors with a pair each.
# The seed is exposed in the interface and the random state is restored.
#
# ES: Similitud media de los pares dentro de un mismo factor y de los pares de
# factores distintos, su diferencia y un valor p de permutación (bilateral): se
# barajan las etiquetas de factor entre los ítems. Los ítems sin factor quedan
# fuera. Devuelve NULL si no hay dos factores con un par cada uno. La semilla
# se muestra en la interfaz y el estado aleatorio se restaura.
# -----------------------------------------------------------------------------
.is_within_between <- function(S, factor, seed = 1234, nperm = 2000) {
    keep <- which(!is.na(factor))
    if (length(unique(factor[keep])) < 2)
        return(NULL)
    S <- S[keep, keep, drop = FALSE]
    f <- factor[keep]
    pairs <- which(lower.tri(S), arr.ind = TRUE)
    sims <- S[pairs]
    difference <- function(f) {
        same <- f[pairs[, 1]] == f[pairs[, 2]]
        if (!any(same) || all(same))
            return(NA_real_)
        mean(sims[same]) - mean(sims[!same])
    }
    observed <- difference(f)
    if (is.na(observed))
        return(NULL)
    same <- f[pairs[, 1]] == f[pairs[, 2]]

    had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
    old_seed <- if (had_seed) get(".Random.seed", envir = globalenv()) else NULL
    on.exit({
        if (had_seed) assign(".Random.seed", old_seed, envir = globalenv())
        else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
            rm(".Random.seed", envir = globalenv())
    }, add = TRUE)
    set.seed(seed)
    perm <- replicate(nperm, difference(sample(f)))
    perm <- perm[!is.na(perm)]
    list(within = mean(sims[same]), between = mean(sims[!same]),
         difference = observed,
         p = (1 + sum(abs(perm) >= abs(observed) - 1e-12)) / (length(perm) + 1),
         n_within = sum(same), n_between = sum(!same))
}

# -----------------------------------------------------------------------------
# .is_redundant_groups()
#
# Groups of near-redundant items: the connected components of the graph whose
# edges are the pairs at or above the cutoff (so items that resemble the same
# others end up together, not only loose pairs). Needs a cutoff.
#
# ES: Grupos de ítems casi redundantes: los componentes conexos del grafo cuyas
# aristas son los pares iguales o por encima del umbral (así los ítems que se
# parecen a los mismos otros quedan juntos, no solo pares sueltos). Necesita un
# umbral.
# -----------------------------------------------------------------------------
.is_redundant_groups <- function(S, labels, cutoff) {
    if (is.na(cutoff))
        return(NULL)
    n <- nrow(S)
    adjacent <- S >= cutoff
    diag(adjacent) <- FALSE
    component <- rep(NA_integer_, n)
    current <- 0L
    for (start in seq_len(n)) {
        if (!is.na(component[start]))
            next
        current <- current + 1L
        queue <- start
        component[start] <- current
        while (length(queue) > 0) {
            node <- queue[1]; queue <- queue[-1]
            neighbours <- which(adjacent[node, ] & is.na(component))
            component[neighbours] <- current
            queue <- c(queue, neighbours)
        }
    }
    groups <- lapply(unique(component), function(g) which(component == g))
    groups <- groups[vapply(groups, length, integer(1)) >= 2]
    lapply(groups, function(members) {
        sub <- S[members, members, drop = FALSE]
        list(items = labels[members], size = length(members),
             mean = mean(sub[lower.tri(sub)]))
    })
}

# -----------------------------------------------------------------------------
# .is_cluster() / .is_dendro_segments()
#
# Hierarchical clustering of the items (distance 1 - cosine, average linkage)
# and the segments to draw its dendrogram with ggplot.
#
# ES: Agrupamiento jerárquico de los ítems (distancia 1 - coseno, enlace
# promedio) y los segmentos para dibujar su dendrograma con ggplot.
# -----------------------------------------------------------------------------
.is_cluster <- function(S) {
    if (nrow(S) < 2)
        return(NULL)
    d <- 1 - S
    d <- (d + t(d)) / 2
    diag(d) <- 0
    d[d < 0] <- 0
    stats::hclust(stats::as.dist(d), method = "average")
}

.is_dendro_segments <- function(hc, labels) {
    n <- length(hc$order)
    position <- numeric(n)
    position[hc$order] <- seq_len(n)
    node_x <- numeric(nrow(hc$merge))
    pieces <- vector("list", nrow(hc$merge))
    for (k in seq_len(nrow(hc$merge))) {
        xs <- numeric(2); ys <- numeric(2)
        for (j in 1:2) {
            m <- hc$merge[k, j]
            if (m < 0) { xs[j] <- position[-m]; ys[j] <- 0 }
            else       { xs[j] <- node_x[m];    ys[j] <- hc$height[m] }
        }
        node_x[k] <- mean(xs)
        h <- hc$height[k]
        pieces[[k]] <- data.frame(x = c(xs[1], xs[1], xs[2]), y = c(ys[1], h, h),
                                  xend = c(xs[1], xs[2], xs[2]), yend = c(h, h, ys[2]))
    }
    list(segments = do.call(rbind, pieces),
         labels = data.frame(x = seq_len(n), label = labels[hc$order],
                             stringsAsFactors = FALSE))
}

# -----------------------------------------------------------------------------
# .is_compare_models()
#
# How much two models agree about the same items.
# Input: S1, S2 - cosine matrices of the same items (same order); labels;
#   top - share of the pairs that counts as "the most similar".
# Output: list(rho, n_pairs, top_k, top_shared, items) where `items` has, for
#   each item, the Spearman correlation of its row in both models and its most
#   similar partner in each (NA for the correlation when fewer than 3 partners).
#
# ES: Cuánto coinciden dos modelos sobre los mismos ítems. Entrada: S1 y S2,
# matrices coseno de los mismos ítems (mismo orden); labels; top, la proporción
# de pares que cuenta como «los más similares». Salida: rho (Spearman entre las
# similitudes de todos los pares), pares, k de los más similares, cuántos
# coinciden, y por ítem la correlación de su fila en ambos modelos y su pareja
# más similar en cada uno.
# -----------------------------------------------------------------------------
.is_compare_models <- function(S1, S2, labels, top = 0.10) {
    n <- nrow(S1)
    lo <- lower.tri(S1)
    v1 <- S1[lo]; v2 <- S2[lo]
    rho <- if (length(v1) >= 3 && stats::sd(v1) > 0 && stats::sd(v2) > 0)
        suppressWarnings(stats::cor(v1, v2, method = "spearman")) else NA_real_
    k <- max(1L, as.integer(ceiling(top * length(v1))))
    top1 <- order(v1, decreasing = TRUE)[seq_len(k)]
    top2 <- order(v2, decreasing = TRUE)[seq_len(k)]
    partner <- function(S, i) { s <- S[i, ]; s[i] <- -Inf; labels[which.max(s)] }
    items <- data.frame(
        item = labels,
        rho = vapply(seq_len(n), function(i) {
            a <- S1[i, -i]; b <- S2[i, -i]
            if (length(a) >= 3 && stats::sd(a) > 0 && stats::sd(b) > 0)
                suppressWarnings(stats::cor(a, b, method = "spearman")) else NA_real_
        }, numeric(1)),
        partner1 = vapply(seq_len(n), function(i) partner(S1, i), ""),
        partner2 = vapply(seq_len(n), function(i) partner(S2, i), ""),
        stringsAsFactors = FALSE)
    list(rho = rho, n_pairs = length(v1), top_k = k,
         top_shared = length(intersect(top1, top2)), items = items)
}
