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
#
# `rev` (optional) says which items the user declared worded in the negative; then
# `direction` says whether the two items of the pair go the same way ("same") or
# opposite ways ("opposite"): a pair of an item and a reversed item can be close in
# topic while its answers go in opposite directions, so it is not a duplicate. NA
# when nothing was declared.
# ES: `rev` (opcional) dice qué ítems declaró el usuario redactados en negativo;
# entonces `direction` dice si los dos ítems del par van en el mismo sentido
# ("same") o en sentidos opuestos ("opposite"): un ítem y un ítem inverso pueden
# estar cerca en tema aunque sus respuestas vayan al revés, así que no son un
# duplicado. NA si no se declaró nada.
# -----------------------------------------------------------------------------
.is_pair_table <- function(S, labels, factor, texts, top, cutoff = NA_real_, rev = NULL) {
    idx <- which(lower.tri(S), arr.ind = TRUE)
    empty <- data.frame(item1 = character(), item2 = character(),
                        similarity = numeric(), relation = character(),
                        overlap = numeric(), shared = character(),
                        direction = character(), stringsAsFactors = FALSE)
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
               direction = .is_direction(rev, i, j),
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
.is_within_between <- function(S, factor, seed = 1234, nperm = 2000, checkpoint = function() NULL) {
    keep <- which(!is.na(factor))
    if (length(unique(factor[keep])) < 2)
        return(NULL)
    S <- S[keep, keep, drop = FALSE]
    f <- factor[keep]
    pairs <- which(lower.tri(S), arr.ind = TRUE)
    sims <- S[pairs]
    # The difference is computed by sums of whole columns, not pair by pair: G =
    # rowsum(S0, f) adds the cosines of each column by factor (S0 is S with a zero
    # diagonal), and the sum within factors is the sum of G[factor of j, j] over the
    # items j, divided by 2. It gives the same value as averaging the pairs, but the
    # 2000 permutations of a scale of a thousand items take seconds instead of minutes.
    # ES: La diferencia se calcula con sumas de columnas enteras, no par por par: G =
    # rowsum(S0, f) suma los cosenos de cada columna por factor (S0 es S con la
    # diagonal en cero), y la suma dentro de los factores es la suma de
    # G[factor de j, j] sobre los ítems j, dividida entre 2. Da el mismo valor que
    # promediar los pares, pero las 2000 permutaciones de una escala de mil ítems
    # tardan segundos y no minutos.
    S0 <- S
    diag(S0) <- 0
    n <- length(f)
    n_pairs <- n * (n - 1) / 2
    total <- sum(S0) / 2
    difference <- function(f) {
        size <- tabulate(match(f, unique(f)))
        n_within <- sum(size * (size - 1) / 2)
        if (n_within == 0 || n_within == n_pairs)
            return(NA_real_)
        G <- rowsum(S0, f, reorder = FALSE)
        within <- sum(G[cbind(match(f, rownames(G)), seq_len(n))]) / 2
        within / n_within - (total - within) / (n_pairs - n_within)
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
    perm <- .is_permute(nperm, function() difference(sample(f)), checkpoint)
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
#
# With `rev` (the items declared reversed), `mixed` says that the group joins items
# of both directions: it is a group of the same topic, not of duplicates, so it is
# never a candidate for redundancy (.fillGroups()).
# ES: Con `rev` (los ítems declarados inversos), `mixed` dice que el grupo une ítems
# de ambos sentidos: es un grupo del mismo tema, no de duplicados, así que nunca es
# candidato a redundancia.
# -----------------------------------------------------------------------------
.is_redundant_groups <- function(S, labels, cutoff, rev = NULL) {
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
        pairs <- sub[lower.tri(sub)]
        list(items = labels[members], size = length(members),
             mean = mean(pairs), min = min(pairs), density = mean(pairs >= cutoff),
             complete = all(pairs >= cutoff),
             mixed = !is.null(rev) && length(unique(rev[members])) > 1)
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
# .is_residual_rule()
#
# The one rule that decides which residual correlations are "high": the absolute value
# at or above the value chosen. The table, the counts and the diagram all use it, so
# they never disagree.
# ES: La única regla que decide qué correlaciones residuales son «altas»: el valor
# absoluto igual o superior al valor elegido. La tabla, los conteos y el diagrama la
# usan, así que nunca discrepan.
# -----------------------------------------------------------------------------
.is_residual_rule <- function(res, cut)
    !is.na(res) & abs(res) >= cut

# -----------------------------------------------------------------------------
# .is_check_texts()
#
# Quick checks of the item texts before reading the similarity: exact duplicates, very
# short or very long texts, strange characters and negations (a possible reversed item,
# whose similarity with its non-negated twin is high although the answers go the other
# way). Returns a character vector with one sentence for each problem found.
# ES: Comprobaciones rápidas de los textos de los ítems antes de leer la similitud:
# duplicados exactos, textos muy cortos o muy largos, caracteres extraños y negaciones
# (un posible ítem invertido, cuya similitud con su gemelo sin negación es alta aunque
# las respuestas vayan al revés). Devuelve una frase por cada problema hallado.
# -----------------------------------------------------------------------------
.is_check_texts <- function(texts, labels, ., rev = NULL) {
    out <- character()
    norm <- tolower(gsub("[[:space:]]+", " ", gsub("[[:punct:]]", "", trimws(texts))))
    dup <- unique(labels[duplicated(norm) | duplicated(norm, fromLast = TRUE)])
    if (length(dup) > 0)
        out <- c(out, sprintf(.("Items with exactly the same text: %s."), paste(dup, collapse = ", ")))
    n_words <- lengths(strsplit(trimws(texts), "[[:space:]]+"))
    short <- labels[n_words < 3]; long <- labels[n_words > 40]
    if (length(short) > 0)
        out <- c(out, sprintf(.("Very short items (fewer than 3 words): %s. A short text gives little for the model to read."), paste(short, collapse = ", ")))
    if (length(long) > 0)
        out <- c(out, sprintf(.("Very long items (more than 40 words): %s. Check that they ask a single thing."), paste(long, collapse = ", ")))
    odd <- labels[grepl("[[:cntrl:]]", texts) | grepl(intToUtf8(65533), texts, fixed = TRUE)]
    if (length(odd) > 0)
        out <- c(out, sprintf(.("Items with strange characters: %s. The text may have been damaged when it was copied."), paste(odd, collapse = ", ")))
    has_neg <- grepl("\\b(not|no|never|neither|without|nobody|nothing|nunca|jam\u00e1s|nada|nadie|sin|nicht|kein|keine|nie)\\b|n't\\b",
                     tolower(texts), perl = TRUE)
    # With items declared reversed, only the negations that were not declared are named,
    # and the note points to the declaration (the module never declares them itself).
    # ES: Con ítems declarados inversos, solo se nombran las negaciones no declaradas, y
    # la nota remite a la declaración (el módulo nunca las declara por su cuenta).
    if (!is.null(rev) && any(rev)) {
        neg <- labels[has_neg & !rev]
        if (length(neg) > 0)
            out <- c(out, sprintf(.("Items with a negation that are not declared reversed: %s. If they are worded in the negative, declare them in Negatively Worded Items."), paste(neg, collapse = ", ")))
    } else {
        neg <- labels[has_neg]
        if (length(neg) > 0)
            out <- c(out, sprintf(.("Items with a negation, possible reversed items: %s. An item and its negation are very close in meaning, so check them before comparing the similarity with correlations."), paste(neg, collapse = ", ")))
    }
    out
}
