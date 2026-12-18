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
# .is_diagram_layout()
#
# The geometry of the path diagram (used by the diagram of the fitted factor model; the
# semantic diagram that first used it was replaced by the network of the items). In the
# style of a path diagram of a factor model: the factors are ellipses, the items rectangles below their factor,
# and the data of the arrows and arcs is the SIMILARITY of the wording, not the
# estimates of a fitted model.
#   - arrow factor -> item: mean cosine of the item with the other items of its factor;
#   - arc between two items: cosine of the pair, for the pairs at or above the
#     cutoff (when there is none, the 10 % most similar pairs);
#   - without a second-order factor, double arrow between two factors: mean
#     cosine between the items of both;
#   - with a second-order factor, arrow second-order factor -> factor: mean cosine
#     of the items of the factor with the items of the other factors.
#
# Input: S (cosine matrix), labels, factor (factor of each item, NA = none),
#   cutoff (NA = none), second (draw a second-order factor).
# Output: list(items, factors, loadings, arcs, links, top, limits) of plain data
#   frames, or NULL when there are no items.
#
# ES: La geometría del diagrama semántico, dibujado al estilo del diagrama de
# trayectorias de un modelo factorial: los factores son elipses, los ítems
# rectángulos bajo su factor, y lo que muestran las flechas y los arcos es la
# SIMILITUD de la redacción, no las estimaciones de un modelo ajustado.
# -----------------------------------------------------------------------------
.is_diagram_layout <- function(S, labels, factor, cutoff = NA_real_, second = FALSE,
                                reference = "factor") {
    n <- length(labels)
    if (n < 2)
        return(NULL)
    group <- ifelse(is.na(factor), "", as.character(factor))
    groups <- unique(group)
    gap <- 0.9
    x <- numeric(n); pos <- 0
    for (g in groups) {
        idx <- which(group == g)
        x[idx] <- pos + seq_along(idx) - 1
        pos <- pos + length(idx) + gap
    }
    items <- data.frame(item = labels, x = x, y = 0, group = group, stringsAsFactors = FALSE)

    factors <- do.call(rbind, lapply(groups, function(g) {
        idx <- which(group == g)
        data.frame(group = g, x = mean(x[idx]), y = 2.3, rx = max(0.9, 0.45 * length(idx)),
                   ry = 0.5, n = length(idx), stringsAsFactors = FALSE)
    }))
    named <- factors$group != ""

    # Reference of the arrows: the items of the own factor or all the other items.
    # ES: Referencia de las flechas: los ítems del propio factor o todos los demás.
    mean_within <- vapply(seq_len(n), function(i) {
        others <- if (identical(reference, "scale")) setdiff(seq_len(n), i)
                  else setdiff(which(group == group[i]), i)
        if (length(others) == 0) NA_real_ else mean(S[i, others])
    }, numeric(1))
    loadings <- data.frame(
        x = factors$x[match(group, factors$group)], y = 2.3 - 0.5, xend = x, yend = 0.38,
        label = mean_within, stringsAsFactors = FALSE)
    loadings <- loadings[named[match(group, factors$group)], , drop = FALSE]

    pairs <- which(lower.tri(S), arr.ind = TRUE)
    sims <- S[pairs]
    keep <- if (!is.na(cutoff)) which(sims >= cutoff)
            else order(sims, decreasing = TRUE)[seq_len(max(1, ceiling(0.10 * length(sims))))]
    arcs <- data.frame(i = pairs[keep, 2], j = pairs[keep, 1], sim = sims[keep])

    links <- NULL
    if (sum(named) >= 2 && !isTRUE(second)) {
        fp <- t(utils::combn(which(named), 2))
        links <- data.frame(
            a = fp[, 1], b = fp[, 2],
            sim = vapply(seq_len(nrow(fp)), function(k)
                mean(S[group == factors$group[fp[k, 1]], group == factors$group[fp[k, 2]]]), numeric(1)))
    }

    top <- NULL
    # Several general factors (the general constructs declared in the definitions,
    # R/hierarchy.R): a named list, general -> its factors. Each one is drawn above the
    # middle of its factors, pushed apart so that the ellipses do not overlap.
    # ES: Varios factores generales (los constructos generales declarados en las
    # definiciones): una lista con nombre, general -> sus factores. Cada uno se dibuja
    # sobre el centro de sus factores, separados para que las elipses no se solapen.
    if (is.list(second) && length(second) > 0) {
        gx <- vapply(second, function(m) mean(factors$x[factors$group %in% m]), numeric(1))
        o <- order(gx)
        for (k in seq_along(o)[-1])
            gx[o[k]] <- max(gx[o[k]], gx[o[k - 1]] + 2.6)
        node <- data.frame(group = names(second), x = unname(gx), y = 4.6, rx = 1.1, ry = 0.5,
                           stringsAsFactors = FALSE)
        edges <- do.call(rbind, lapply(seq_along(second), function(g) {
            k <- which(factors$group %in% second[[g]])
            data.frame(x = unname(gx[g]), y = 4.6 - 0.5, xend = factors$x[k], yend = 2.3 + 0.5,
                       label = NA_real_, general = names(second)[g], factor = factors$group[k],
                       stringsAsFactors = FALSE)
        }))
        top <- list(node = node, edges = edges)
    } else if (isTRUE(second) && sum(named) >= 2) {
        gx <- mean(factors$x[named])
        top <- data.frame(group = "", x = gx, y = 4.6, rx = 1.1, ry = 0.5, stringsAsFactors = FALSE)
        between <- vapply(which(named), function(k) {
            inside <- group == factors$group[k]
            if (all(inside)) NA_real_ else mean(S[inside, !inside])
        }, numeric(1))
        top <- list(node = top, edges = data.frame(
            x = gx, y = 4.6 - 0.5, xend = factors$x[named], yend = 2.3 + 0.5, label = between,
            general = "", factor = factors$group[named], stringsAsFactors = FALSE))
    }
    list(items = items, factors = factors[named, , drop = FALSE], factors_all = factors, loadings = loadings,
         arcs = arcs, links = links, top = top, named = which(named), n_groups = length(groups))
}

# A quadratic Bezier curve between two points through a control point.
# ES: Una curva de Bézier cuadrática entre dos puntos, por un punto de control.
.is_bezier <- function(p0, p1, p2, n = 40) {
    t <- seq(0, 1, length.out = n)
    data.frame(x = (1 - t)^2 * p0[1] + 2 * (1 - t) * t * p1[1] + t^2 * p2[1],
               y = (1 - t)^2 * p0[2] + 2 * (1 - t) * t * p1[2] + t^2 * p2[2])
}

# The points of an ellipse.
# ES: Los puntos de una elipse.
.is_ellipse <- function(x, y, rx, ry, n = 60) {
    a <- seq(0, 2 * pi, length.out = n)
    data.frame(x = x + rx * cos(a), y = y + ry * sin(a))
}

# -----------------------------------------------------------------------------
# .is_network_layout()
#
# The network of the items, in the style of the network plots of EGAnet: the items
# are the nodes, placed so that items close in meaning are close on the page
# (classical multidimensional scaling of 1 - cosine), the edges are the pairs at or
# above the cutoff (when there is none, the 10 % most similar pairs) and their
# width and colour follow the cosine. The size of a node is the mean cosine of the
# item with all the others (its "strength"), and its colour its factor.
#
# ES: La red de los ítems, al estilo de los gráficos de red de EGAnet: los ítems
# son los nodos, ubicados de modo que los ítems cercanos en significado quedan
# cerca en la página (escalamiento multidimensional clásico de 1 - coseno), las
# aristas son los pares iguales o superiores al umbral (sin umbral, el 10 % de
# pares más similares) y su grosor y color siguen el coseno. El tamaño de un nodo es
# el coseno medio del ítem con todos los demás, y su color, su factor.
# -----------------------------------------------------------------------------
.is_network_layout <- function(S, labels, factor, cutoff = NA_real_, layout = "mds") {
    n <- length(labels)
    if (n < 3)
        return(NULL)
    group <- ifelse(is.na(factor), "", as.character(factor))
    circle <- function(position) {
        a <- 2 * pi * (position - 1) / n
        cbind(cos(a), sin(a))
    }
    xy <- switch(layout,
        circle = circle(seq_len(n)),
        factorCircle = {
            position <- integer(n)
            position[order(match(group, unique(group)))] <- seq_len(n)
            circle(position)
        },
        spring = .is_spring(S),
        {
            d <- 1 - S
            d <- (d + t(d)) / 2
            diag(d) <- 0
            d[d < 0] <- 0
            tryCatch(stats::cmdscale(stats::as.dist(d), k = 2), error = function(e) NULL)
        })
    if (is.null(xy) || ncol(xy) < 2)
        return(NULL)
    if (!layout %in% c("circle", "factorCircle"))
        for (k in 1:2) {
            r <- range(xy[, k])
            xy[, k] <- if (diff(r) > 0) (xy[, k] - mean(r)) / diff(r) * 2 else 0
        }
    if (!layout %in% c("circle", "factorCircle"))
        xy <- .is_separate(xy)
    nodes <- data.frame(item = labels, x = xy[, 1], y = xy[, 2], group = group,
                        strength = vapply(seq_len(n), function(i) mean(S[i, -i]), numeric(1)),
                        stringsAsFactors = FALSE)
    pairs <- which(lower.tri(S), arr.ind = TRUE)
    sims <- S[pairs]
    keep <- if (!is.na(cutoff)) which(sims >= cutoff)
            else order(sims, decreasing = TRUE)[seq_len(max(1, ceiling(0.10 * length(sims))))]
    edges <- data.frame(i = pairs[keep, 2], j = pairs[keep, 1], sim = sims[keep])
    edges$x <- nodes$x[edges$i]; edges$y <- nodes$y[edges$i]
    edges$xend <- nodes$x[edges$j]; edges$yend <- nodes$y[edges$j]
    list(nodes = nodes, edges = edges)
}

# -----------------------------------------------------------------------------
# .is_spring()
#
# Spring layout (Fruchterman and Reingold, 1991): every pair of nodes repels, and the
# pairs attract with a force that grows with their similarity (rescaled to 0-1), so
# similar items end up close. It starts from a circle, so the result is always the
# same for the same matrix.
#
# ES: Disposición de resorte (Fruchterman y Reingold, 1991): todos los pares de nodos
# se repelen, y los pares se atraen con una fuerza que crece con su similitud
# (reescalada a 0-1), así que los ítems parecidos quedan cerca. Parte de un círculo,
# así que el resultado es siempre el mismo para la misma matriz.
# -----------------------------------------------------------------------------
.is_spring <- function(S, iter = 300) {
    n <- nrow(S)
    off <- S[lower.tri(S)]
    W <- if (diff(range(off)) > 0) (S - min(off)) / diff(range(off)) else matrix(1, n, n)
    diag(W) <- 0
    W[W < 0] <- 0
    a <- 2 * pi * (seq_len(n) - 1) / n
    x <- cos(a); y <- sin(a)
    k <- 2 / sqrt(n)
    for (it in seq_len(iter)) {
        dx <- outer(x, x, "-"); dy <- outer(y, y, "-")
        dd <- pmax(sqrt(dx^2 + dy^2), 1e-3)
        f <- k^2 / dd - W * dd^2 / k
        diag(f) <- 0
        fx <- rowSums(f * dx / dd); fy <- rowSums(f * dy / dd)
        len <- sqrt(fx^2 + fy^2); len[len == 0] <- 1
        step <- pmin(len, 0.2 * (1 - it / iter))
        x <- x + fx / len * step
        y <- y + fy / len * step
    }
    cbind(x, y)
}

# -----------------------------------------------------------------------------
# .is_fit_layout()
#
# The geometry of the diagram of the fitted factor model: the same shapes as the
# semantic diagram, but the arrows carry the standardized loadings, the double
# arrows between factors their correlations (or, with a second-order factor, its
# loadings), and the dashed arcs under the items the residual correlations at or
# above `cut`; the colour of an arc is the similarity of the wording of its pair.
#
# ES: La geometría del diagrama del modelo factorial ajustado: las mismas formas que
# el diagrama semántico, pero las flechas llevan las cargas estandarizadas, las
# flechas dobles entre factores sus correlaciones (o, con factor de segundo orden,
# sus cargas) y los arcos discontinuos bajo los ítems las correlaciones residuales
# iguales o superiores a `cut`; el color del arco es la similitud de la redacción
# del par.
# -----------------------------------------------------------------------------
.is_fit_layout <- function(S, labels, factor, R, loadings, fcor, second_o, cut) {
    sec <- if (is.null(second_o)) FALSE
           else if (is.null(second_o$general) || all(second_o$general %in% c("", NA))) TRUE
           else { gn <- unique(second_o$general); stats::setNames(lapply(gn, function(g) second_o$factor[second_o$general == g]), gn) }
    base <- .is_diagram_layout(S, labels, factor, cutoff = Inf, second = sec)
    if (is.null(base) || is.null(loadings) || nrow(base$factors) == 0)
        return(NULL)
    f_x <- stats::setNames(base$factors$x, base$factors$group)
    items <- base$items
    ld <- loadings[loadings$item %in% seq_len(nrow(items)), , drop = FALSE]
    ld <- data.frame(x = f_x[ld$factor], y = 2.3 - 0.5, xend = items$x[ld$item], yend = 0.38,
                     label = ld$est, stringsAsFactors = FALSE)
    pairs <- which(lower.tri(R), arr.ind = TRUE)
    res <- R[pairs]
    keep <- which(.is_residual_rule(res, cut))
    arcs <- data.frame(i = pairs[keep, 2], j = pairs[keep, 1], res = res[keep], sim = S[pairs][keep])
    links <- NULL
    if (!is.null(fcor) && nrow(fcor) > 0) {
        fa <- base$factors_all
        links <- data.frame(a = match(fcor$fa, fa$group), b = match(fcor$fb, fa$group), est = fcor$est)
        links <- links[stats::complete.cases(links) & links$a < links$b, , drop = FALSE]
    }
    top <- NULL
    if (!is.null(second_o) && !is.null(base$top)) {
        edges <- base$top$edges
        gen <- if (is.null(second_o$general)) rep("", nrow(second_o)) else second_o$general
        edges$label <- second_o$est[match(paste(edges$general, edges$factor), paste(gen, second_o$factor))]
        top <- list(node = base$top$node, edges = edges)
    }
    list(items = items, factors = base$factors, factors_all = base$factors_all, loadings = ld,
         arcs = arcs, links = links, top = top)
}
# -----------------------------------------------------------------------------
# .is_separate()
#
# Pushes apart the nodes that are closer than `min_dist`, so that no label hides
# another one. The positions move as little as possible and the result is always the
# same for the same input. Coincident nodes are moved along fixed angles.
#
# ES: Separa los nodos que están más cerca que `min_dist`, para que ninguna etiqueta
# tape a otra. Las posiciones se mueven lo menos posible y el resultado es siempre el
# mismo para la misma entrada. Los nodos que coinciden se mueven según ángulos fijos.
#
# With more than `max_n` nodes it does nothing: a square of side 2 holds only about
# 200 circles of diameter 0.13, so the nodes cannot be separated anyway, and the
# loop over all the pairs would take minutes with a thousand items.
# ES: Con más de `max_n` nodos no hace nada: un cuadrado de lado 2 solo contiene unos
# 200 círculos de diámetro 0.13, así que los nodos no se pueden separar de todos
# modos, y el ciclo sobre todos los pares tardaría minutos con mil ítems.
# -----------------------------------------------------------------------------
.is_separate <- function(xy, min_dist = 0.13, iter = 120, max_n = 200L) {
    n <- nrow(xy)
    if (n < 2 || n > max_n)
        return(xy)
    for (it in seq_len(iter)) {
        moved <- FALSE
        for (i in seq_len(n - 1))
            for (j in (i + 1):n) {
                dx <- xy[j, 1] - xy[i, 1]; dy <- xy[j, 2] - xy[i, 2]
                dd <- sqrt(dx^2 + dy^2)
                if (dd < min_dist) {
                    if (dd < 1e-9) {
                        a <- 2 * pi * ((i * 7 + j) %% 13) / 13
                        ux <- cos(a); uy <- sin(a)
                    } else {
                        ux <- dx / dd; uy <- dy / dd
                    }
                    push <- (min_dist - dd) / 2
                    xy[i, ] <- xy[i, ] - c(ux, uy) * push
                    xy[j, ] <- xy[j, ] + c(ux, uy) * push
                    moved <- TRUE
                }
            }
        if (!moved)
            break
    }
    xy
}
