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
# Second-order definitions: a general construct written above some of the factors (or,
# without factors, above some of the definitions), in the editor of the definitions:
#
#     Stability > Agreeableness, Conscientiousness, Neuroticism: definition
#
# The general definition is embedded with the same model and, like every definition, it
# is never an item. It is compared with the definitions of its factors and of the other
# factors, with the items of its factors and with the items of the other factors. These
# are comparisons of the content of the texts: they cannot show that the answers have a
# hierarchical structure (a second-order factor, a bifactor model and correlated factors
# can all fit the same texts), and an abstract definition tends to be close to every
# text. So every rule here is relative (one cosine against another) and never a fixed
# value.
#
# ES: Definiciones de segundo orden: un constructo general escrito por encima de algunos
# factores (o, sin factores, de algunas definiciones), en el editor de las definiciones.
# La definición general se incrusta con el mismo modelo y, como toda definición, nunca es
# un ítem. Se compara con las definiciones de sus factores y de los demás, con los ítems
# de sus factores y con los de los demás. Son comparaciones del contenido de los textos:
# no pueden mostrar que las respuestas tengan una estructura jerárquica (un factor de
# segundo orden, un modelo bifactor y factores correlacionados pueden ajustarse a los
# mismos textos), y una definición abstracta tiende a estar cerca de todo texto. Por eso
# toda regla aquí es relativa (un coseno frente a otro) y nunca un valor fijo.
# -----------------------------------------------------------------------------

# A line of the definitions that declares a general construct: a name (at most five words,
# without a colon), ">", the names of its factors separated by commas or semicolons and,
# optionally, a colon and the general definition.
# ES: Una línea de las definiciones que declara un constructo general.
.IS_GENERAL_RX <- "^([^:>]{1,60}?)[[:space:]]*>[[:space:]]*([^:]+?)[[:space:]]*(:[[:space:]]*(.*))?$"

.is_n_words <- function(x) lengths(strsplit(trimws(x), "[[:space:]]+"))

# -----------------------------------------------------------------------------
# .is_split_hierarchy()
#
# Takes the lines that declare a general construct out of the text of the definitions
# editor, so that the first-order definitions are read exactly as before.
# Output: list(text, gens): the definitions without those lines, and one row per general
# line (general, text, NA when it has no definition) with `members`, a list of the names
# written after ">" (as written), and `nested`, whether the line has a second ">".
#
# ES: Saca del texto de las definiciones las líneas que declaran un constructo general,
# para que las definiciones de primer orden se lean exactamente como antes.
# -----------------------------------------------------------------------------
.is_split_hierarchy <- function(x) {
    lines <- .is_lines(x)
    empty <- data.frame(general = character(), text = character(), nested = logical(),
                        stringsAsFactors = FALSE)
    empty$members <- list()
    if (length(lines) == 0)
        return(list(text = "", gens = empty))
    is_gen <- rep(FALSE, length(lines))
    rows <- list()
    for (i in seq_along(lines)) {
        m <- regmatches(lines[i], regexec(.IS_GENERAL_RX, lines[i]))[[1]]
        if (length(m) == 0)
            next
        name <- trimws(m[2])
        members <- trimws(strsplit(m[3], "[,;]")[[1]])
        members <- members[nzchar(members)]
        nested <- any(grepl(">", members, fixed = TRUE))
        members <- trimws(unlist(strsplit(members, ">", fixed = TRUE)))
        members <- members[nzchar(members)]
        if (!nzchar(name) || .is_n_words(name) > 5 || length(members) == 0 || any(.is_n_words(members) > 5))
            next
        is_gen[i] <- TRUE
        text <- trimws(m[5])
        rows[[length(rows) + 1]] <- list(general = name, text = if (nzchar(text)) text else NA_character_,
                                         nested = nested, members = members)
    }
    gens <- empty
    if (length(rows) > 0) {
        gens <- data.frame(general = vapply(rows, `[[`, "", "general"),
                           text = vapply(rows, `[[`, "", "text"),
                           nested = vapply(rows, `[[`, TRUE, "nested"), stringsAsFactors = FALSE)
        gens$members <- lapply(rows, `[[`, "members")
    }
    list(text = paste(lines[!is_gen], collapse = "\n"), gens = gens)
}

# -----------------------------------------------------------------------------
# .is_join_generals()
#
# The second-order definitions have a box of their own (option generalsText), under the
# construct definitions; the lines with ">" that are still written in the box of the
# definitions (files from 1.7.0) are read too. Each line of the second-order box must
# declare a general construct ("general > factor, factor: general definition"); those
# lines are added at the end of the text of the definitions, so everything else reads
# them as before.
# Input: defs - the text of the definitions box; gens - the text of the second-order box.
# Output: list(text, bad): the text of the definitions with the general lines added, and
#   the lines of the second-order box that do not declare a general construct (they are
#   left out and reported).
#
# ES: Las definiciones de segundo orden tienen una caja propia (opción generalsText),
# debajo de las definiciones de constructo; las líneas con «>» que siguen escritas en la
# caja de las definiciones (archivos de 1.7.0) también se leen. Cada línea de la caja de
# segundo orden debe declarar un constructo general; esas líneas se añaden al final del
# texto de las definiciones, así todo lo demás las lee como antes. Las que no declaran
# un general se dejan fuera y se informan.
# -----------------------------------------------------------------------------
.is_join_generals <- function(defs, gens) {
    defs <- if (is.null(defs)) "" else defs
    lines <- .is_lines(if (is.null(gens)) "" else gens)
    if (length(lines) == 0)
        return(list(text = defs, bad = character()))
    ok <- vapply(lines, function(l) nrow(.is_split_hierarchy(l)$gens) == 1, TRUE, USE.NAMES = FALSE)
    text <- paste(c(if (nzchar(trimws(defs))) defs, lines[ok]), collapse = "\n")
    list(text = text, bad = lines[!ok])
}

# The translated notice for the lines of the second-order box that do not declare a
# general construct. ES: El aviso traducido para esas líneas.
.is_join_message <- function(bad, .) {
    if (length(bad) == 0)
        return(character())
    sprintf(.("These lines of the second-order definitions do not declare a general construct and are left out: %s. Write each one as \"general > factor, factor: general definition\"."),
            paste(sprintf("\"%s\"", utils::head(bad, 5)), collapse = "; "))
}

# -----------------------------------------------------------------------------
# .is_check_hierarchy()
#
# Input: gens (.is_split_hierarchy()); names - the first-order constructs it can point to:
#   the factor boxes with items, or the free definitions.
# Output: list(gens, problems). The members are written as the names of `names` (case
#   ignored). `problems` (unknown, nested, same_name, repeated, shared, few) is empty when
#   the hierarchy can be used; nothing is guessed, so with any problem the hierarchy is
#   left out and the first-order definitions go on as before.
#
# ES: Comprueba la jerarquía: los miembros deben ser los nombres de los factores (o de las
# definiciones libres); no se adivina nada, así que con cualquier problema la jerarquía
# se deja fuera y las definiciones de primer orden siguen como antes.
# -----------------------------------------------------------------------------
.is_check_hierarchy <- function(gens, names) {
    problems <- list()
    if (is.null(gens) || nrow(gens) == 0)
        return(list(gens = gens, problems = problems))
    low <- tolower(names)
    glow <- tolower(gens$general)
    if (any(gens$nested) || any(vapply(gens$members, function(m) any(tolower(m) %in% glow), TRUE)))
        problems$nested <- unique(gens$general[gens$nested |
                                   vapply(gens$members, function(m) any(tolower(m) %in% glow), TRUE)])
    same <- gens$general[glow %in% low]
    if (length(same) > 0)
        problems$same_name <- unique(same)
    if (any(duplicated(glow)))
        problems$repeated <- unique(gens$general[duplicated(glow)])
    unknown <- unique(unlist(lapply(gens$members, function(m) m[!tolower(m) %in% c(low, glow)])))
    if (length(unknown) > 0)
        problems$unknown <- unknown
    gens$members <- lapply(gens$members, function(m) unique(names[match(tolower(m), low)][!is.na(match(tolower(m), low))]))
    all_m <- unlist(gens$members)
    if (any(duplicated(all_m)))
        problems$shared <- unique(all_m[duplicated(all_m)])
    few <- gens$general[lengths(gens$members) < 2]
    if (length(few) > 0 && is.null(problems$unknown) && is.null(problems$nested))
        problems$few <- few
    list(gens = gens, problems = problems)
}

# The translated message that describes the problems of .is_check_hierarchy().
# ES: El mensaje traducido que describe los problemas de .is_check_hierarchy().
.is_hierarchy_message <- function(problems, free, .) {
    j <- function(x) paste(x, collapse = ", ")
    msg <- character()
    if (!is.null(problems$unknown))
        msg <- c(msg, sprintf(if (free) .("These names after > are not the names of the definitions: %s. Write each general construct as \"general > definition, definition: general definition\", with the names of the definitions.")
                              else .("These names after > are not the names of the factors: %s. Write each general construct as \"general > factor, factor: general definition\", with the names of the factor boxes."),
                              j(problems$unknown)))
    if (!is.null(problems$nested))
        msg <- c(msg, sprintf(.("These general constructs are placed under another general construct: %s. Only two levels are read: a general construct groups first-order factors."), j(problems$nested)))
    if (!is.null(problems$same_name))
        msg <- c(msg, sprintf(.("These general constructs have the name of a first-order construct: %s. Give each general construct a name of its own."), j(problems$same_name)))
    if (!is.null(problems$repeated))
        msg <- c(msg, sprintf(.("More than one general construct has the name %s. Give each one a name of its own."), j(problems$repeated)))
    if (!is.null(problems$shared))
        msg <- c(msg, sprintf(.("These constructs are under more than one general construct: %s. Put each one under a single general construct."), j(problems$shared)))
    if (!is.null(problems$few))
        msg <- c(msg, sprintf(.("These general constructs group fewer than two constructs: %s. A general construct needs at least two."), j(problems$few)))
    paste(c(msg, .("The second-order definitions are left out until this is fixed; the first-order definitions are analysed as usual.")),
          collapse = " ")
}

# -----------------------------------------------------------------------------
# .is_general_defs()
#
# Input: GD - general-by-definition cosine matrix (rows the general definitions,
#   columns the first-order definitions); DD - definition-by-definition cosine matrix;
#   gens - the generals with a definition, in the order of the rows of GD; defs - the
#   names of the first-order definitions, in the order of the columns.
# Output: list(table, summary):
#   table    one row per general and first-order definition: member (the definition is
#            one of its constructs), cosine, and `nearest`, the general closest to that
#            definition (NA with one general).
#   summary  one row per general: members with a definition, mean cosine with them and
#            with the other definitions (NA without others), the cosine with the centre
#            of its definitions, its farthest member and its closest other definition,
#            and the flags `not_closer` (it is not closer to its own definitions, on
#            average, than to the others) and `outsider` (another definition is closer
#            to it than one of its own).
#
# The centre is the mean of the embeddings of its definitions; since the embeddings
# have length 1, its cosine with the general is sum(cos(g, d)) / sqrt(sum(cos(d, d'))),
# so it comes from the cosines alone.
#
# ES: El centro es la media de las incrustaciones de sus definiciones; como las
# incrustaciones tienen longitud 1, su coseno con el general sale solo de los cosenos.
# -----------------------------------------------------------------------------
.is_general_defs <- function(GD, DD, gens, defs) {
    GD <- matrix(GD, nrow = nrow(gens), ncol = length(defs))
    DD <- matrix(DD, nrow = length(defs), ncol = length(defs))
    k <- nrow(gens)
    nearest <- if (k >= 2) gens$general[apply(GD, 2, which.max)] else rep(NA_character_, length(defs))
    table <- do.call(rbind, lapply(seq_len(k), function(g) {
        data.frame(general = gens$general[g], definition = defs,
                   member = defs %in% gens$members[[g]], cosine = GD[g, ], nearest = nearest,
                   stringsAsFactors = FALSE)
    }))
    summary <- do.call(rbind, lapply(seq_len(k), function(g) {
        mem <- which(defs %in% gens$members[[g]])
        oth <- setdiff(seq_along(defs), mem)
        center <- if (length(mem) > 0) sum(GD[g, mem]) / sqrt(sum(DD[mem, mem])) else NA_real_
        w <- if (length(mem) > 0) mem[which.min(GD[g, mem])] else NA_integer_
        o <- if (length(oth) > 0) oth[which.max(GD[g, oth])] else NA_integer_
        data.frame(general = gens$general[g], n = length(mem),
                   mean_members = if (length(mem) > 0) mean(GD[g, mem]) else NA_real_,
                   mean_others = if (length(oth) > 0) mean(GD[g, oth]) else NA_real_,
                   center = center,
                   weakest = if (!is.na(w)) defs[w] else NA_character_,
                   weakest_sim = if (!is.na(w)) GD[g, w] else NA_real_,
                   outsider = if (!is.na(o)) defs[o] else NA_character_,
                   outsider_sim = if (!is.na(o)) GD[g, o] else NA_real_,
                   stringsAsFactors = FALSE)
    }))
    summary$not_closer <- !is.na(summary$mean_others) & !is.na(summary$mean_members) &
        summary$mean_members <= summary$mean_others
    summary$outsider_closer <- !is.na(summary$outsider_sim) & !is.na(summary$weakest_sim) &
        summary$outsider_sim > summary$weakest_sim
    # A first-order definition that is closer to another general than to its own.
    # ES: Una definición de primer orden más cerca de otro general que del suyo.
    table$elsewhere <- table$member & !is.na(table$nearest) & table$nearest != table$general
    list(table = table, summary = summary)
}

# -----------------------------------------------------------------------------
# .is_general_items()
#
# Input: G - item-by-general cosine matrix (the generals with a definition); own - the
#   cosine of every item with the definition of its own first-order construct (NA when
#   it has none); construct - the first-order construct of every item (its factor or,
#   with free definitions, the definition it lands on clearly; NA when none); gens -
#   the generals, in the order of the columns of G.
# Output: one row per item under a general: item (its position), construct, general,
#   own, cosine with its general, diff (own minus general; NA without own), closer (the
#   item is closer to the general than to its own construct), and, with two or more
#   generals, the closest other general and its cosine, and `elsewhere` (closer to
#   another general than to its own).
#
# ES: Una fila por ítem que está bajo un general: su coseno con la definición propia,
# con su general y la diferencia; si está más cerca del general que de su constructo, y
# con dos o más generales, si está más cerca de otro general que del suyo.
# -----------------------------------------------------------------------------
.is_general_items <- function(G, own, construct, gens) {
    G <- matrix(G, ncol = nrow(gens))
    general_of <- rep(NA_character_, length(construct))
    for (g in seq_len(nrow(gens)))
        general_of[!is.na(construct) & construct %in% gens$members[[g]]] <- gens$general[g]
    rows <- which(!is.na(general_of))
    if (length(rows) == 0)
        return(NULL)
    col <- match(general_of[rows], gens$general)
    gsim <- G[cbind(rows, col)]
    other <- rep(NA_character_, length(rows)); other_sim <- rep(NA_real_, length(rows))
    if (nrow(gens) >= 2)
        for (r in seq_along(rows)) {
            rest <- setdiff(seq_len(nrow(gens)), col[r])
            b <- rest[which.max(G[rows[r], rest])]
            other[r] <- gens$general[b]; other_sim[r] <- G[rows[r], b]
        }
    out <- data.frame(item = rows, construct = construct[rows], general = general_of[rows],
                      own = own[rows], gen = gsim, diff = own[rows] - gsim,
                      other = other, other_sim = other_sim, stringsAsFactors = FALSE)
    out$closer <- !is.na(out$diff) & out$diff < 0
    out$elsewhere <- !is.na(out$other_sim) & out$other_sim > out$gen
    out
}

# -----------------------------------------------------------------------------
# .is_general_coverage()
#
# Input: Fg - facet-by-item cosine matrix (rows the facets of the general definitions);
#   facets - the facets (factor = the general, facet, text); construct - the first-order
#   construct of every item (NA when none); gens; labels; narrow - the margin under which
#   a covered facet is covered narrowly; rev - the items declared reversed (or NULL).
# Output: one row per facet, as .is_coverage(): the closest item of the constructs of the
#   general, the closest item of the other constructs, the margin and the flags. Without
#   items outside the general there is no reference, so the margin is NA.
#
# ES: Cada faceta de una definición general con su ítem más cercano de los constructos
# del general y de los demás constructos. Sin ítems fuera del general no hay referencia,
# así que el margen queda ausente.
# -----------------------------------------------------------------------------
.is_general_coverage <- function(Fg, facets, construct, gens, labels, narrow = .is_coverage_narrow, rev = NULL) {
    n <- nrow(facets)
    Fg <- matrix(Fg, nrow = n)
    own_item <- rep(NA_character_, n); own_sim <- rep(NA_real_, n); own_rev <- rep(FALSE, n)
    other_item <- rep(NA_character_, n); other_sim <- rep(NA_real_, n)
    for (j in seq_len(n)) {
        mem <- gens$members[[match(facets$factor[j], gens$general)]]
        own <- which(!is.na(construct) & construct %in% mem)
        rest <- which(!is.na(construct) & !construct %in% mem)
        if (length(own) > 0) {
            b <- own[which.max(Fg[j, own])]
            own_item[j] <- labels[b]; own_sim[j] <- Fg[j, b]
            own_rev[j] <- !is.null(rev) && isTRUE(rev[b])
        }
        if (length(rest) > 0) {
            b <- rest[which.max(Fg[j, rest])]
            other_item[j] <- labels[b]; other_sim[j] <- Fg[j, b]
        }
    }
    margin <- own_sim - other_sim
    data.frame(general = facets$factor, facet = facets$facet, text = facets$text,
               own_item = own_item, own_sim = own_sim, own_rev = own_rev,
               other_item = other_item, other_sim = other_sim, margin = margin,
               uncovered = !is.na(margin) & margin < 0,
               narrow = !is.na(margin) & margin >= 0 & margin < narrow,
               stringsAsFactors = FALSE)
}

# -----------------------------------------------------------------------------
# .is_general_model()
#
# The second-order part of a factor model for lavaan from the declared generals: one
# line "Gk =~ F1 + F2 ..." per general, with the first-order factors that are in the
# model (`fac`, named F1, F2, ... in that order). A general with fewer than two of them
# is left out; a single general with only two factors is not identified, so it is left
# out too. Output: list(lines, gens) with the generals kept (general, latent name,
# members), or NULL when none is kept.
#
# ES: La parte de segundo orden de un modelo factorial para lavaan a partir de los
# generales declarados. Un general con menos de dos factores se deja fuera; un único
# general con solo dos factores no está identificado, así que también se deja fuera.
# -----------------------------------------------------------------------------
.is_general_model <- function(hier, fac) {
    if (is.null(hier) || nrow(hier) == 0)
        return(NULL)
    keep <- list()
    for (g in seq_len(nrow(hier))) {
        m <- intersect(hier$members[[g]], fac)
        if (length(m) >= 2)
            keep[[length(keep) + 1]] <- list(general = hier$general[g], members = m)
    }
    if (length(keep) == 0 || (length(keep) == 1 && length(keep[[1]]$members) < 3))
        return(NULL)
    lines <- vapply(seq_along(keep), function(g)
        paste0("G", g, " =~ ", paste0("F", match(keep[[g]]$members, fac), collapse = " + ")), "")
    gens <- data.frame(general = vapply(keep, `[[`, "", "general"), latent = paste0("G", seq_along(keep)),
                       stringsAsFactors = FALSE)
    gens$members <- lapply(keep, `[[`, "members")
    list(lines = lines, gens = gens)
}

# -----------------------------------------------------------------------------
# .is_general_positions()
#
# Where the general constructs go on the network: at the mean position of the anchors of
# their constructs that are drawn or, when none is, among the three items closest to the
# general definition. Output: data.frame(factor, x, y), one row per general, or NULL.
#
# ES: Dónde van los constructos generales en la red: en la posición media de las anclas
# de sus constructos que se dibujan o, si no se dibuja ninguna, entre los tres ítems más
# cercanos a la definición general.
# -----------------------------------------------------------------------------
.is_general_positions <- function(nodes, anchors, G, gens, top = 3) {
    if (is.null(G) || is.null(gens) || length(gens$general) == 0 || nrow(G) != nrow(nodes))
        return(NULL)
    xy <- t(vapply(seq_along(gens$general), function(g) {
        mem <- if (!is.null(anchors)) which(anchors$factor %in% gens$members[[g]]) else integer(0)
        if (length(mem) > 0)
            return(c(mean(anchors$x[mem]), mean(anchors$y[mem])))
        near <- order(G[, g], decreasing = TRUE)[seq_len(min(top, nrow(G)))]
        c(mean(nodes$x[near]), mean(nodes$y[near]))
    }, numeric(2)))
    data.frame(factor = gens$general, x = xy[, 1], y = xy[, 2], stringsAsFactors = FALSE)
}
