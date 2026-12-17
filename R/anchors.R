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
# Construct anchors: the definition of every factor, written apart from the items.
# The definitions are embedded with the same model as the items, but they are never
# items: they do not enter the matrix between items, the network, the clusters or any
# other result of the items. They are compared with the items (item-definition
# similarity) and drawn on the network as anchors.
#
# ES: Anclas de constructo: la definición de cada factor, escrita aparte de los ítems.
# Las definiciones se incrustan con el mismo modelo que los ítems, pero nunca son
# ítems: no entran en la matriz entre ítems, la red, los grupos ni ningún otro
# resultado de los ítems. Se comparan con los ítems (similitud ítem-definición) y se
# dibujan en la red como anclas.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# .is_link_definitions()
#
# Input: x - the text of the definitions editor; factors - the names of the factor
#   boxes that hold items, in order; empty_factors - the names of the boxes that are
#   still empty.
# Output: list(defs, problems, notes). `defs` has one row per definition that was
#   linked (factor, text, how = "name" or "position"), in the order of the boxes; the
#   factors without a definition are not in it. `problems` is a list (unknown,
#   copies, repeated, extra, extra_copies, empty) that is empty when every line found
#   its factor. `notes` holds what does not stop the definitions: no_items, the
#   definitions written for a box without items, which are left out.
#
# Rules, the same as for the items: a line "factor name: definition" whose name is
# the name of a factor box (spaces allowed, case ignored) is linked by name; a line
# without a name is linked by position, the n-th such line to the n-th factor that
# has no definition yet. Nothing is guessed: names that are not factors, factors
# with two definitions, lines left over and names with no text are reported.
#
# ES: Las mismas reglas que para los ítems: una línea «nombre del factor:
# definición» cuyo nombre es el de una caja de factor (se aceptan espacios, sin
# distinguir mayúsculas) se vincula por nombre; una línea sin nombre se vincula por
# posición, la n-ésima al n-ésimo factor que aún no tiene definición. No se adivina
# nada: se informan nombres que no son factores, factores con dos definiciones,
# líneas que sobran y nombres sin texto.
# -----------------------------------------------------------------------------
.is_link_definitions <- function(x, factors, empty_factors = character()) {
    factors <- unique(as.character(factors[nzchar(trimws(factors))]))
    empty <- data.frame(factor = character(), text = character(), how = character(),
                        stringsAsFactors = FALSE)
    lines <- .is_lines(x)
    if (length(lines) == 0 || length(factors) == 0)
        return(list(defs = empty, problems = list(), notes = list()))

    matched <- rep(NA_character_, length(lines))
    body <- lines
    blank <- character()
    longest_first <- factors[order(nchar(factors), decreasing = TRUE)]
    for (i in seq_along(lines)) {
        low <- tolower(lines[i])
        for (f in longest_first) {
            if (startsWith(low, tolower(f))) {
                rest <- substring(lines[i], nchar(f) + 1)
                k <- .is_sep_length(rest)
                if (k > 0) {
                    matched[i] <- f
                    body[i] <- substring(rest, k + 1)
                    break
                }
                if (grepl("^[[:space:]]*[:.;)-]?[[:space:]]*$", rest))
                    blank <- c(blank, f)
            }
        }
    }

    problems <- list()
    other <- which(is.na(matched))
    # A short label before a colon (at most five words) is taken as a name that is not
    # a factor; a longer one is part of the definition.
    # ES: Una etiqueta corta antes de dos puntos (cinco palabras como máximo) se toma
    # como un nombre que no es un factor; una más larga es parte de la definición.
    head <- sub("^([^:]{1,60}):[[:space:]]*\\S.*$", "\\1", lines[other])
    looks_named <- head != lines[other] & lengths(strsplit(trimws(head), "[[:space:]]+")) <= 5
    looks_named <- looks_named & !trimws(lines[other]) %in% blank
    # A definition written for a factor box that has no items yet is left out, with a
    # note of its own: it is not a mistake in the definitions.
    # ES: Una definición escrita para una caja de factor que aún no tiene ítems se deja
    # fuera, con una nota propia: no es un error en las definiciones.
    no_items <- looks_named & tolower(trimws(head)) %in% tolower(empty_factors)
    notes <- list()
    if (any(no_items))
        notes$no_items <- unique(trimws(head[no_items]))
    looks_named <- looks_named & !no_items
    if (any(looks_named))
        problems$unknown <- unique(trimws(head[looks_named]))
    is_blank <- trimws(sub("[:.;)-]?[[:space:]]*$", "", lines[other])) %in% blank
    if (any(is_blank))
        problems$empty <- unique(trimws(sub("[:.;)-]?[[:space:]]*$", "", lines[other][is_blank])))
    named_ok <- matched[!is.na(matched)]
    for (f in unique(named_ok[duplicated(named_ok)])) {
        # The same factor twice with the same text is a line pasted twice.
        # ES: El mismo factor dos veces con el mismo texto es una línea pegada dos veces.
        same <- length(unique(.is_norm_text(body[which(matched == f)]))) == 1
        if (same) problems$copies <- c(problems$copies, f)
        else problems$repeated <- c(problems$repeated, f)
    }

    positional <- other[!looks_named & !is_blank & !no_items]
    free <- factors[!factors %in% named_ok]
    if (length(positional) > length(free)) {
        problems$extra <- length(positional) - length(free)
        n_copies <- sum(duplicated(.is_norm_text(lines[positional])))
        if (n_copies > 0)
            problems$extra_copies <- n_copies
    }

    if (length(problems) > 0)
        return(list(defs = empty, problems = problems, notes = notes))

    text <- rep(NA_character_, length(factors)); how <- rep(NA_character_, length(factors))
    for (i in which(!is.na(matched))) {
        k <- match(matched[i], factors)
        text[k] <- body[i]; how[k] <- "name"
    }
    k_free <- match(free, factors)[seq_along(positional)]
    text[k_free] <- lines[positional]; how[k_free] <- "position"
    keep <- !is.na(text) & nzchar(trimws(text))
    list(defs = data.frame(factor = factors[keep], text = text[keep], how = how[keep],
                           stringsAsFactors = FALSE),
         problems = list(), notes = notes)
}

# -----------------------------------------------------------------------------
# .is_free_definitions()
#
# The definitions as free anchors, when no item is assigned to a factor (no variable
# in the factor boxes, or a single factor that holds every item): each line is one
# definition, named by what comes before its colon ("name: definition", at most five
# words) or, without a name, called by its position (fmt, e.g. "Definition %d").
# Nothing is linked to a factor, so every item is compared with every definition.
# Output: list(defs, problems): defs as in .is_link_definitions() with how = "free";
# problems (empty, copies, repeated) is empty when every line is usable.
#
# ES: Las definiciones como anclas libres, cuando ningún ítem está asignado a un
# factor (sin variables en las cajas, o un solo factor con todos los ítems): cada
# línea es una definición, con el nombre que va antes de sus dos puntos o, sin
# nombre, con su posición. No se vincula nada a un factor, así que cada ítem se
# compara con cada definición.
# -----------------------------------------------------------------------------
.is_free_definitions <- function(x, fmt = "Definition %d") {
    empty <- data.frame(factor = character(), text = character(), how = character(),
                        stringsAsFactors = FALSE)
    lines <- .is_lines(x)
    if (length(lines) == 0)
        return(list(defs = empty, problems = list()))
    head <- sub("^([^:]{1,60}):.*$", "\\1", lines)
    named <- head != lines & lengths(strsplit(trimws(head), "[[:space:]]+")) <= 5
    body <- ifelse(named, trimws(substring(lines, nchar(head) + 2)), trimws(lines))
    name <- ifelse(named, trimws(head), sprintf(fmt, seq_along(lines)))
    problems <- list()
    if (any(!nzchar(body)))
        problems$empty <- unique(name[!nzchar(body)])
    low <- tolower(name)
    for (f in unique(low[duplicated(low)])) {
        same <- length(unique(.is_norm_text(body[low == f]))) == 1
        nm <- name[match(f, low)]
        if (same) problems$copies <- c(problems$copies, nm)
        else problems$repeated <- c(problems$repeated, nm)
    }
    if (length(problems) > 0)
        return(list(defs = empty, problems = problems))
    list(defs = data.frame(factor = name, text = body, how = "free", stringsAsFactors = FALSE),
         problems = list())
}

# Whether the definitions are free anchors (.is_free_definitions()).
# ES: Si las definiciones son anclas libres.
.is_defs_free <- function(defs) {
    !is.null(defs) && nrow(defs) > 0 && !is.null(defs$how) && all(defs$how %in% "free")
}

# -----------------------------------------------------------------------------
# .is_resolve_definitions()
#
# The definitions of the editor, linked to the factor boxes when the items are
# assigned to two or more factors (.is_link_definitions()), or free anchors when no
# item is assigned to a factor, or a single factor holds them all and there is more
# than one definition (.is_free_definitions()). Every place that reads the
# definitions uses this, so the texts sent to the model are always the same.
#
# ES: Las definiciones del editor, vinculadas a las cajas de factores cuando los
# ítems están asignados a dos o más factores, o anclas libres cuando ningún ítem está
# asignado a un factor, o un solo factor los tiene todos y hay más de una definición.
# Todos los lugares que leen las definiciones usan esta función, así que los textos
# que van al modelo son siempre los mismos.
# -----------------------------------------------------------------------------
# In scenario mode (single_free = FALSE) one factor box with scenarios keeps its link: the
# other definitions are then names that are not factors and are reported as such.
# ES: En modo escenario una sola caja con escenarios conserva su vínculo.
# The lines that declare a general construct ("general > factor, factor: definition",
# R/hierarchy.R) are taken out first and returned apart, in `hier`, so the first-order
# definitions are read exactly as without them.
# ES: Las líneas que declaran un constructo general se sacan primero y se devuelven
# aparte, en `hier`, así las definiciones de primer orden se leen igual que sin ellas.
.is_resolve_definitions <- function(x, factors, fmt = "Definition %d", single_free = TRUE) {
    h <- .is_split_hierarchy(x)
    x <- h$text
    labels_f <- .is_factor_labels(factors)
    n_lines <- length(.is_lines(x))
    free <- n_lines > 0 && (length(labels_f) == 0 ||
                            (single_free && length(labels_f) == 1 && n_lines >= 2))
    if (free)
        return(c(.is_free_definitions(x, fmt), list(notes = list(), free = TRUE, hier = h$gens)))
    c(.is_link_definitions(x, labels_f, .is_factor_labels(factors, with_items = FALSE)),
      list(free = FALSE, hier = h$gens))
}

# The translated message that describes the problems of .is_free_definitions().
# ES: El mensaje traducido que describe los problemas de .is_free_definitions().
.is_free_definitions_message <- function(problems, .) {
    msg <- character()
    if (!is.null(problems$empty))
        msg <- c(msg, sprintf(.("These definitions have a name but no text: %s."),
                              paste(problems$empty, collapse = ", ")))
    if (!is.null(problems$copies))
        msg <- c(msg, sprintf(.("These definitions are written twice with the same text, probably pasted twice: %s. Delete one of the copies."),
                              paste(problems$copies, collapse = ", ")))
    if (!is.null(problems$repeated))
        msg <- c(msg, sprintf(.("More than one definition has the name %s. Give each definition a name of its own."),
                              paste(problems$repeated, collapse = ", ")))
    paste(msg, collapse = " ")
}

# The translated message that describes the problems of .is_link_definitions().
# ES: El mensaje traducido que describe los problemas de .is_link_definitions().
.is_definitions_message <- function(problems, .) {
    msg <- character()
    if (!is.null(problems$unknown))
        msg <- c(msg, sprintf(.("These names in the definitions are not the names of the factors: %s. Write each definition as \"factor name: definition\", with the name of its factor box."),
                              paste(problems$unknown, collapse = ", ")))
    if (!is.null(problems$empty))
        msg <- c(msg, sprintf(.("These factors have a name in the definitions but no text: %s."),
                              paste(problems$empty, collapse = ", ")))
    if (!is.null(problems$copies))
        msg <- c(msg, sprintf(.("These factors have their definition written twice with the same text, probably pasted twice: %s. Delete one of the copies."),
                              paste(problems$copies, collapse = ", ")))
    if (!is.null(problems$repeated))
        msg <- c(msg, sprintf(.("These factors have more than one definition: %s."),
                              paste(problems$repeated, collapse = ", ")))
    if (!is.null(problems$extra)) {
        msg <- c(msg, if (problems$extra == 1)
                .("There is 1 definition without a name and no factor left for it.")
            else sprintf(.("There are %d definitions without a name and no factor left for them."),
                         problems$extra))
        if (!is.null(problems$extra_copies))
            msg <- c(msg, sprintf(.("%d of the definitions without a name repeat a text written above: check that no block of text was pasted twice."),
                                  problems$extra_copies))
    }
    paste(msg, collapse = " ")
}

# -----------------------------------------------------------------------------
# .is_guess_lang()
#
# A rough guess of the language of some texts from their most common short words
# (articles, prepositions, pronouns), for the check that the definitions are in the
# language of the items. It needs no package and no connection. It returns NA when
# the texts are too short or no language stands out, so that it never warns without
# evidence.
#
# ES: Una estimación aproximada del idioma de unos textos a partir de sus palabras
# cortas más comunes (artículos, preposiciones, pronombres), para comprobar que las
# definiciones están en el idioma de los ítems. No necesita paquetes ni conexión.
# Devuelve NA si los textos son demasiado cortos o ningún idioma destaca, para no
# avisar nunca sin evidencia.
# -----------------------------------------------------------------------------
.is_lang_words <- list(
    en = c("the", "and", "of", "to", "a", "in", "is", "i", "my", "it", "that", "for", "with", "on", "as", "are", "be", "or", "by", "an", "am", "me", "not", "this", "when", "feel", "can", "think", "their", "person", "ability", "ways", "goals", "many", "get", "out"),
    es = c("el", "la", "de", "que", "y", "en", "los", "las", "un", "una", "por", "con", "para", "se", "me", "mi", "es", "lo", "del", "al", "no", "como", "su", "sus", "yo", "siento", "muy", "m\u00e1s", "cuando", "puedo", "tengo", "soy", "estoy", "muchas", "formas", "persona", "capacidad", "metas", "pensar"),
    pt = c("o", "a", "de", "que", "e", "em", "os", "as", "um", "uma", "por", "com", "para", "se", "me", "meu", "minha", "do", "da", "dos", "das", "no", "na", "eu", "sinto", "n\u00e3o"),
    de = c("der", "die", "das", "und", "ich", "zu", "in", "den", "mit", "nicht", "ist", "ein", "eine", "es", "sich", "auf", "f\u00fcr", "von", "mich", "mir", "mein", "meine", "wenn", "bin", "dem", "des"),
    fr = c("le", "la", "les", "de", "des", "et", "je", "un", "une", "du", "en", "est", "que", "pour", "pas", "dans", "me", "ma", "mon", "au", "avec", "sur", "qui", "se", "suis", "ne"),
    it = c("il", "la", "di", "che", "e", "un", "una", "per", "con", "non", "sono", "mi", "lo", "gli", "le", "del", "della", "nel", "nella", "io", "si", "ho", "al", "mio", "mia", "come")
)

.is_guess_lang <- function(texts) {
    words <- tolower(unlist(strsplit(enc2utf8(paste(texts, collapse = " ")), "[^\\p{L}]+", perl = TRUE)))
    words <- words[nzchar(words)]
    if (length(words) < 8)
        return(NA_character_)
    # A word shared by several languages counts less (1 / number of languages), so the
    # words that only one language uses decide.
    # ES: Una palabra compartida por varios idiomas cuenta menos (1 / número de idiomas),
    # así deciden las palabras que solo usa un idioma.
    shared <- table(unlist(.is_lang_words))
    score <- vapply(.is_lang_words, function(sw) {
        hit <- words[words %in% sw]
        sum(1 / as.numeric(shared[hit])) / length(words)
    }, numeric(1))
    best <- sort(score, decreasing = TRUE)
    # Enough common words of the best language, and clearly more than of the second one.
    # ES: Suficientes palabras comunes del mejor idioma, y claramente más que del segundo.
    if (best[1] < 0.06 || best[1] < 1.4 * best[2])
        return(NA_character_)
    names(best)[1]
}

# -----------------------------------------------------------------------------
# .is_anchor_fit()
#
# Input: D - item-by-definition cosine matrix (rows the items, columns the
#   definitions); factor - the factor of every item (NA when it has none);
#   defs - the factors whose definitions are the columns of D, in that order.
# Output: list(table, confusion, candidates, agree):
#   table      one row per item: own (cosine with the definition of its factor, NA
#              when its factor has no definition), closest other definition and its
#              cosine, margin (own minus closest other) and `nearest` (the definition
#              with the largest cosine); gap, the cosine of the nearest
#              definition minus the one of the second (NA with one definition).
#   confusion  counts of the items of each factor (rows) by nearest definition
#              (columns), for the items whose factor has a definition.
#   candidates the rows of `table` whose margin is below zero: items closer to the
#              definition of another factor than to the one of their own.
#   agree      the share of items whose nearest definition is their own.
#
# ES: Salida: una fila por ítem con su coseno con la definición de su factor, la
# definición ajena más cercana y su coseno, el margen (propia menos ajena más
# cercana) y la definición más cercana; la matriz de confusión semántica (factor
# asignado por definición más cercana); los candidatos a mala asignación (margen
# negativo: más cerca de otra definición que de la propia); y la proporción de
# ítems cuya definición más cercana es la propia.
# -----------------------------------------------------------------------------
.is_anchor_fit <- function(D, factor, defs) {
    n <- nrow(D); k <- ncol(D)
    own <- rep(NA_real_, n); other <- rep(NA_character_, n); other_sim <- rep(NA_real_, n)
    nearest <- defs[max.col(D, ties.method = "first")]
    for (i in seq_len(n)) {
        j <- match(factor[i], defs)
        if (!is.na(j))
            own[i] <- D[i, j]
        rest <- if (is.na(j)) seq_len(k) else setdiff(seq_len(k), j)
        if (length(rest) > 0) {
            b <- rest[which.max(D[i, rest])]
            other[i] <- defs[b]; other_sim[i] <- D[i, b]
        }
    }
    # The difference between the closest definition and the second one: with free
    # anchors it says how clearly an item lands on one definition.
    # ES: La diferencia entre la definición más cercana y la segunda: con anclas
    # libres dice con qué claridad cae un ítem en una definición.
    gap <- if (k >= 2) apply(D, 1, function(v) { v <- sort(v, decreasing = TRUE); v[1] - v[2] })
           else rep(NA_real_, n)
    table <- data.frame(own = own, other = other, other_sim = other_sim,
                        margin = own - other_sim, nearest = nearest, gap = gap,
                        stringsAsFactors = FALSE)
    has <- !is.na(own)
    confusion <- if (k >= 2 && any(has))
        table(factor(factor[has], levels = defs), factor(nearest[has], levels = defs))
    candidates <- which(has & !is.na(table$margin) & table$margin < 0)
    candidates <- candidates[order(table$margin[candidates])]
    list(table = table, confusion = confusion, candidates = candidates,
         agree = if (k >= 2 && any(has)) mean(nearest[has] == factor[has]) else NA_real_)
}

# -----------------------------------------------------------------------------
# .is_anchor_positions()
#
# Where the anchors go on the network: each definition is placed at the mean position
# of the three items closest to it in meaning (whatever their factor), so the
# anchor shows where the definition lands among the items. The layout of the items
# is not changed by the anchors.
#
# ES: Dónde van las anclas en la red: cada definición se coloca en la posición media
# de los tres ítems más cercanos a ella en significado (de cualquier factor), así el
# ancla muestra dónde cae la definición entre los ítems. Las anclas no cambian la
# disposición de los ítems.
# -----------------------------------------------------------------------------
.is_anchor_positions <- function(nodes, D, defs, top = 3) {
    if (is.null(D) || length(defs) == 0 || nrow(D) != nrow(nodes))
        return(NULL)
    xy <- t(vapply(seq_along(defs), function(j) {
        near <- order(D[, j], decreasing = TRUE)[seq_len(min(top, nrow(D)))]
        c(mean(nodes$x[near]), mean(nodes$y[near]))
    }, numeric(2)))
    data.frame(factor = defs, x = xy[, 1], y = xy[, 2], stringsAsFactors = FALSE)
}

# -----------------------------------------------------------------------------
# .is_anchor_spread()
#
# The labels of the anchors are boxes wider than an item, so where two definitions land
# near each other, or a definition lands on an item, the boxes overlap or hide it. Each
# box is moved, one after the other, to the free place closest to where its definition
# lands: the candidate places lie on rings around it, and the place chosen overlaps the
# fewest boxes already placed, then the fewest items, then is the closest. The size of a
# box is estimated in the units of the layout from the length of its name (`cex` scales
# it). Items never move. Returns `anchors` with the new x and y.
#
# ES: Las etiquetas de las anclas son recuadros más anchos que un ítem, así que donde
# dos definiciones caen cerca, o una definición cae sobre un ítem, los recuadros se
# solapan o lo tapan. Cada recuadro se mueve, uno tras otro, al lugar libre más cercano
# a donde cae su definición: el que solapa menos recuadros ya colocados, luego menos
# ítems, y luego el más cercano. Los ítems nunca se mueven.
# -----------------------------------------------------------------------------
.is_anchor_spread <- function(anchors, nodes, cex = 1) {
    if (is.null(anchors) || nrow(anchors) == 0 || nrow(nodes) == 0)
        return(anchors)
    xr <- diff(range(c(nodes$x, anchors$x))); yr <- diff(range(c(nodes$y, anchors$y)))
    if (!is.finite(xr) || xr <= 0) xr <- 1
    if (!is.finite(yr) || yr <= 0) yr <- 1
    hw <- cex * (0.012 * nchar(anchors$factor) + 0.02) * xr   # half width of each box
    hh <- cex * 0.03 * yr                                      # half height
    rx <- 0.035 * xr; ry <- 0.035 * yr                         # radius of an item
    ang <- seq(0, 2 * pi, length.out = 17)[-17]
    rings <- seq(0, 0.4, by = 0.04)
    cand <- do.call(rbind, lapply(rings, function(r)
        if (r == 0) c(0, 0) else cbind(r * xr * cos(ang), r * yr * sin(ang))))
    lo_x <- min(nodes$x) - 0.05 * xr; hi_x <- max(nodes$x) + 0.05 * xr
    lo_y <- min(nodes$y) - 0.05 * yr; hi_y <- max(nodes$y) + 0.05 * yr
    placed <- integer(0)
    for (j in seq_len(nrow(anchors))) {
        x <- anchors$x[j] + cand[, 1]; y <- anchors$y[j] + cand[, 2]
        score <- vapply(seq_along(x), function(c) {
            boxes <- sum(abs(anchors$x[placed] - x[c]) < hw[placed] + hw[j] &
                         abs(anchors$y[placed] - y[c]) < hh + hh)
            items <- sum(abs(nodes$x - x[c]) < hw[j] + rx & abs(nodes$y - y[c]) < hh + ry)
            outside <- x[c] < lo_x || x[c] > hi_x || y[c] < lo_y || y[c] > hi_y
            1000 * boxes + 10 * items + 100 * outside +
                sqrt(((x[c] - anchors$x[j]) / xr)^2 + ((y[c] - anchors$y[j]) / yr)^2)
        }, numeric(1))
        best <- which.min(score)
        anchors$x[j] <- x[best]; anchors$y[j] <- y[best]
        placed <- c(placed, j)
    }
    anchors
}

# The names of the factor boxes that hold items, in order and once each: the factors that
# a definition can be linked to. With with_items = FALSE, the names of the boxes that are
# still empty, so that a definition written for one of them gets its own message.
# ES: Los nombres de las cajas de factores que tienen ítems, en orden y una vez cada uno:
# los factores a los que se puede vincular una definición. Con with_items = FALSE, los
# nombres de las cajas aún vacías, para que una definición escrita para una de ellas
# reciba su propio mensaje.
.is_factor_labels <- function(factors, with_items = TRUE) {
    if (length(factors) == 0)
        return(character())
    labels <- .is_box_labels(factors)
    used <- vapply(factors, function(f) any(nzchar(as.character(f$vars))), logical(1))
    if (with_items) unique(labels[used]) else setdiff(unique(labels[!used]), labels[used])
}

# The translated name of a language code of .is_guess_lang().
# ES: El nombre traducido de un código de idioma de .is_guess_lang().
.is_lang_name <- function(code, .) {
    switch(code,
           en = .("English"), es = .("Spanish"), pt = .("Portuguese"),
           de = .("German"), fr = .("French"), it = .("Italian"), code)
}

# -----------------------------------------------------------------------------
# .is_split_definition()
#
# The facets of a definition, for the coverage: the definition is cut at every
# semicolon, and at every full stop, question mark or exclamation mark that is
# followed by a capital letter or a number (so "e.g. something" is not cut). The
# pieces keep their words and lose the final full stop, semicolon, colon or comma. A definition with no such
# mark is one facet. The user decides the facets by writing them as sentences or
# separating them with semicolons; nothing else is guessed (commas and "and" are
# not cut, since they also join the words of a single facet). A question or
# exclamation mark stays with its facet.
#
# ES: Las facetas de una definición, para la cobertura: la definición se corta en cada
# punto y coma, y en cada punto, signo de interrogación o de exclamación seguido de
# mayúscula o número (así «p. ej. algo» no se corta). Los trozos conservan sus
# palabras y pierden el punto, punto y coma, dos puntos o coma final. Una definición sin esas marcas es una
# faceta. El usuario decide las facetas escribiéndolas como oraciones o separándolas
# con punto y coma; no se adivina nada más (no se corta en comas ni en «y», que
# también unen las palabras de una misma faceta). Un signo de interrogación o de
# exclamación queda con su faceta.
# -----------------------------------------------------------------------------
.is_split_definition <- function(text) {
    text <- trimws(enc2utf8(as.character(text)))
    if (length(text) != 1 || is.na(text) || !nzchar(text))
        return(character())
    parts <- strsplit(text, "(?<=;)\\s*|(?<=[.!?])\\s+(?=[\\p{Lu}\\p{N}\"'¿¡(])", perl = TRUE)[[1]]
    parts <- trimws(sub("[[:space:].;:,]+$", "", parts))
    # A conjunction that opens the last part of a list ("...; and a sense of duty") is
    # not part of the facet.
    # ES: Una conjunción que abre la última parte de una lista («...; y el sentido del
    # deber») no es parte de la faceta.
    parts <- sub("^(and|or|y|e|o|u|und|oder|et|ou|ed)[[:space:]]+", "", parts, ignore.case = TRUE)
    parts[nzchar(parts) & grepl("\\p{L}", parts, perl = TRUE)]
}

# The facets of all the definitions, one row each: factor, facet (its number inside
# the definition) and text.
# ES: Las facetas de todas las definiciones, una fila cada una: factor, número de la
# faceta dentro de la definición y texto.
.is_definition_facets <- function(defs) {
    rows <- lapply(seq_len(nrow(defs)), function(j) {
        p <- .is_split_definition(defs$text[j])
        if (length(p) == 0)
            return(NULL)
        data.frame(factor = defs$factor[j], facet = seq_along(p), text = p,
                   stringsAsFactors = FALSE)
    })
    out <- do.call(rbind, rows)
    if (is.null(out))
        out <- data.frame(factor = character(), facet = integer(), text = character(),
                          stringsAsFactors = FALSE)
    out
}

# The margin under which a covered facet is called covered narrowly: its closest
# item of the factor and its closest item of the other factors are nearly tied, so a
# change in the wording of one item, or another model, can uncover it. It is a
# difference of cosines of the model: with multilingual-e5-small the cosines between
# facets and items spread over about 0.10, so 0.01 is a tenth of that spread.
# ES: El margen por debajo del cual una faceta cubierta se dice cubierta por poco: su
# ítem más cercano del factor y el de los demás factores casi empatan, así que un
# cambio en la redacción de un ítem, u otro modelo, puede dejarla sin cubrir.
.is_coverage_narrow <- 0.01

# -----------------------------------------------------------------------------
# .is_coverage()
#
# Input: Fc - facet-by-item cosine matrix (rows the facets, columns the items);
#   facets - the rows of .is_definition_facets(); factor - the factor of each item;
#   labels - the names of the items.
# Output: one row per facet with the closest item of its own factor and its cosine,
#   the closest item of the other factors and its cosine, the margin (own minus
#   other) and `uncovered`: TRUE when no item of the factor is closer to the facet
#   than the closest item of another factor (margin below zero). It is NA when there
#   are no items of other factors to compare with.
#
# Why this rule: the cosines of a model are not on a fixed scale (with
# multilingual-e5-small almost every pair of texts is between 0.75 and 0.92), so
# a fixed cosine cannot say "close". The items of the other factors are the
# reference that the scale itself gives: a facet whose closest item belongs to
# another factor has no item of its own that speaks of it more than the rest of the
# scale does. It is the same rule as the candidates for misassignment, seen from
# the side of the definition.
#
# ES: Salida: una fila por faceta con el ítem más cercano de su factor y su coseno, el
# ítem más cercano de los demás factores y su coseno, el margen (propio menos ajeno) y
# `uncovered`: TRUE cuando ningún ítem del factor está más cerca de la faceta que el
# ítem más cercano de otro factor (margen menor que cero); NA si no hay ítems de otros
# factores con qué comparar. Solo cuentan como «demás factores» los que tienen
# definición: los ítems de un factor sin definición no pertenecen a ningún constructo
# y no sirven de referencia para ninguna faceta. Por qué esta regla: los cosenos de un modelo no tienen
# una escala fija, así que un coseno fijo no puede decir «cerca». Los ítems de los
# demás factores son la referencia que da la propia escala. Es la misma regla que la
# de los candidatos a mala asignación, vista desde la definición.
#
# With `rev` (the items declared reversed), `own_rev` says that the closest item of
# the factor is reversed and `only_rev` that the facet is covered but only thanks to
# reversed items: no positively worded item of the factor is closer to it than the
# closest item of another factor. A facet represented only by negations is
# represented differently from one with items that affirm it.
# ES: Con `rev` (los ítems declarados inversos), `own_rev` dice que el ítem más
# cercano del factor es inverso y `only_rev` que la faceta está cubierta pero solo
# gracias a ítems inversos. Una faceta representada solo por negaciones está
# representada de otro modo que una con ítems que la afirman.
# -----------------------------------------------------------------------------
.is_coverage <- function(Fc, facets, factor, labels, narrow = .is_coverage_narrow, rev = NULL) {
    n <- nrow(facets)
    own_item <- rep(NA_character_, n); own_sim <- rep(NA_real_, n)
    other_item <- rep(NA_character_, n); other_sim <- rep(NA_real_, n)
    pos_sim <- rep(NA_real_, n); own_rev <- rep(FALSE, n)
    for (j in seq_len(n)) {
        own <- which(factor == facets$factor[j])
        rest <- which(factor %in% facets$factor & factor != facets$factor[j])
        if (length(own) > 0) {
            b <- own[which.max(Fc[j, own])]
            own_item[j] <- labels[b]; own_sim[j] <- Fc[j, b]
            if (!is.null(rev)) {
                own_rev[j] <- isTRUE(rev[b])
                pos <- own[!rev[own]]
                if (length(pos) > 0)
                    pos_sim[j] <- max(Fc[j, pos])
            }
        }
        if (length(rest) > 0) {
            b <- rest[which.max(Fc[j, rest])]
            other_item[j] <- labels[b]; other_sim[j] <- Fc[j, b]
        }
    }
    margin <- own_sim - other_sim
    # Covered only by reversed items: covered, but no positively worded item of the
    # factor would cover it (there is none, or it is farther than the closest item of
    # another factor).
    # ES: Cubierta solo por ítems inversos: cubierta, pero ningún ítem del factor
    # redactado en positivo la cubriría (no hay ninguno, o está más lejos que el ítem
    # más cercano de otro factor).
    only_rev <- if (is.null(rev)) rep(FALSE, n)
                else !is.na(margin) & margin >= 0 & (is.na(pos_sim) | pos_sim < other_sim)
    data.frame(factor = facets$factor, facet = facets$facet, text = facets$text,
               own_item = own_item, own_sim = own_sim,
               other_item = other_item, other_sim = other_sim,
               margin = margin, uncovered = margin < 0,
               narrow = margin >= 0 & margin < narrow,
               own_rev = own_rev, only_rev = only_rev,
               stringsAsFactors = FALSE)
}

# -----------------------------------------------------------------------------
# .is_def_pairs()
#
# Input: DD - definition-by-definition cosine matrix; defs - the factors, in the
#   order of DD; cut - the cosine from which two definitions are called very close.
# Output: one row per pair of definitions (a, b, cosine, close), the closest first.
#
# The cut is a cosine, so it belongs to a model. It was calibrated with
# multilingual-e5-small on pairs of definitions written for this purpose: pairs of
# definitions of constructs known to overlap (neuroticism and negative affectivity,
# emotional exhaustion and fatigue, efficacy and self-efficacy) were between 0.89
# and 0.92, pairs of distinct constructs between 0.81 and 0.89; the default (0.90)
# sits between them, and the user can change it (and must, for another model). Two
# definitions of distinct constructs written with the same template ("The tendency
# to ... It includes ...") reached 0.90 too: a shared template and shared words also
# bring definitions closer, which is worth knowing before collecting data.
#
# ES: Salida: una fila por par de definiciones (a, b, coseno, muy cercanas), las más
# cercanas primero. El corte es un coseno, así que depende del modelo. Se calibró con
# multilingual-e5-small en pares de definiciones escritas para ello: pares de
# constructos que se sabe que se solapan quedaron entre 0,89 y 0,92, pares de
# constructos distintos entre 0,81 y 0,89; el valor por defecto (0,90) queda entre
# ellos, y el usuario puede cambiarlo (y debe hacerlo con otro modelo). Dos
# definiciones de constructos distintos escritas con la misma plantilla también
# llegaron a 0,90: una plantilla y palabras compartidas también acercan las
# definiciones, algo que conviene saber antes de recoger datos.
# -----------------------------------------------------------------------------
.is_def_pairs <- function(DD, defs, cut = 0.90) {
    k <- length(defs)
    if (k < 2)
        return(data.frame(a = character(), b = character(), cosine = numeric(),
                          close = logical(), stringsAsFactors = FALSE))
    ij <- which(upper.tri(DD), arr.ind = TRUE)
    ij <- ij[order(ij[, 1], ij[, 2]), , drop = FALSE]
    out <- data.frame(a = defs[ij[, 1]], b = defs[ij[, 2]], cosine = DD[ij],
                      stringsAsFactors = FALSE)
    out$close <- is.finite(cut) & cut > 0 & out$cosine >= cut
    out[order(-out$cosine), , drop = FALSE]
}

# -----------------------------------------------------------------------------
# .is_def_checks()
#
# The checks of each definition that depend on its text: very short (fewer than 8
# words: a label, not a definition, and labels look alike to the model: with
# multilingual-e5-small "Conscientiousness." and "Agreeableness." have a cosine of
# 0.92, more than definitions of overlapping constructs), very long (more than 80
# words: the embedding averages many ideas, so every item looks a little close to
# it and the facets weigh less), unequal lengths (the longest at least three times
# the shortest: a long text and a short one are not compared on equal terms) and
# the language, when it can be guessed and differs from the one of the items.
# Input: defs (factor, text); lang_items, the language of the items (NA if unknown).
# Output: a data frame (factor, words, short, long, lang), and `unequal` as an
#   attribute.
#
# ES: Las comprobaciones de cada definición que dependen de su texto: muy corta (menos
# de 8 palabras: una etiqueta, no una definición, y las etiquetas se parecen entre sí
# para el modelo), muy larga (más de 80 palabras: la incrustación promedia muchas
# ideas, así que todos los ítems le parecen algo cercanos y las facetas pesan menos),
# longitudes desiguales (la más larga al menos tres veces la más corta) y el idioma,
# cuando se puede estimar y es distinto del de los ítems.
# -----------------------------------------------------------------------------
.is_def_short <- 8L
.is_def_long <- 80L

.is_def_checks <- function(defs, lang_items = NA_character_) {
    words <- vapply(defs$text, function(x)
        length(strsplit(trimws(x), "[[:space:]]+")[[1]]), integer(1), USE.NAMES = FALSE)
    lang <- vapply(defs$text, .is_guess_lang, character(1), USE.NAMES = FALSE)
    lang[is.na(lang_items) | lang == lang_items] <- NA_character_
    out <- data.frame(factor = defs$factor, words = words,
                      short = words < .is_def_short, long = words > .is_def_long,
                      lang = lang, stringsAsFactors = FALSE)
    attr(out, "unequal") <- length(words) >= 2 && min(words) > 0 && max(words) >= 3 * min(words)
    out
}

# The text of the "Check" column of the definitions table, from one row of
# .is_def_checks().
# ES: El texto de la columna «Comprobación» de la tabla de definiciones.
.is_def_check_text <- function(row, .) {
    out <- c(if (isTRUE(row$short)) .("Very short"),
             if (isTRUE(row$long)) .("Very long"),
             if (!is.na(row$lang)) sprintf(.("In %s?"), .is_lang_name(row$lang, .)))
    if (length(out) == 0) "" else paste(out, collapse = "; ")
}

# A text cut to at most `n` characters, at a space, with an ellipsis when it was cut.
# ES: Un texto recortado a `n` caracteres como máximo, en un espacio, con puntos
# suspensivos si se recortó.
# The facets covered narrowly, as a list for a note or a finding: factor, the start
# of the facet and its margin.
# ES: Las facetas cubiertas por poco, en lista para una nota o un hallazgo.
.is_narrow_list <- function(cov, .) {
    paste(sprintf("%s: \"%s\" (%s %.4f)", cov$factor, .is_shorten(cov$text, 60), .("margin"), cov$margin),
          collapse = "; ")
}

.is_shorten <- function(x, n = 60) {
    vapply(x, function(t) {
        if (nchar(t) <= n)
            return(t)
        cut <- substr(t, 1, n)
        sp <- regexpr("[[:space:]][^[:space:]]*$", cut)
        if (sp > n / 2)
            cut <- substr(cut, 1, sp - 1)
        paste0(cut, "…")
    }, character(1), USE.NAMES = FALSE)
}
