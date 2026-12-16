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
# Items worded in the negative (reversed), declared by the user.
# ES: Ítems redactados en negativo (inversos), declarados por el usuario.
#
# The user may declare which items are worded in the negative (option negItems, the names
# of the items under the item texts). The
# module never guesses it, and no score is recoded: the polarity only changes how some
# results are read. The cosine of two texts does not know their direction ("I enjoy
# parties" and "I avoid parties" speak of the same thing), so:
#   - a pair of items of opposite directions is "similar in topic, opposite in
#     direction", not a candidate for redundancy (pairs and groups);
#   - a negation can move an item away from the definition of its factor in the
#     embeddings, so a reversed candidate for misassignment is marked as such;
#   - a facet whose only close items are reversed is said to be covered only by
#     reversed items;
#   - a semantic factor made mostly of reversed items of different factors may come
#     from the negative wording rather than from the content;
#   - in NLI a reversed item is expected to contradict its own definition, and one that
#     implies it is the real alarm (R/nli.R).
# docs/MODEL.md (Items worded in the negative) gives the figures of the test with the
# public BFI-25 that decided these rules.
#
# ES: El usuario puede declarar qué ítems están redactados en negativo. El módulo
# nunca lo deduce y no se recodifica ningún puntaje: la polaridad solo cambia la
# lectura de algunos resultados. El coseno de dos textos no conoce su sentido, así
# que: un par de sentidos opuestos es «similar en tema, opuesto en sentido», no un
# candidato a redundancia; una negación puede alejar un ítem de la definición de su
# factor, así que un candidato a mala asignación inverso se marca como tal; una
# faceta cuyos únicos ítems cercanos son inversos se dice cubierta solo por ítems
# inversos; un factor semántico formado sobre todo por ítems inversos de factores
# distintos puede venir de la redacción negativa y no del contenido; y en NLI se
# espera que un ítem inverso contradiga su definición, y uno que la implica es la
# verdadera alarma.
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# .is_reversed()
#
# Input: items - the names of the items, in the order of the analysis (the variables, or
#   the names of the lines of the editor in the texts-only mode); neg - the negItems
#   option: the names chosen in its list (Terms, one name per term) or, from R, one
#   string of names separated by commas, semicolons or spaces. A name matches its item exactly or, failing
#   that, without regard to case.
# Output: list(rev, declared, ignored): `rev` is TRUE for the items declared reversed;
#   `declared` are their names, in the order of the items; `ignored` are the declared
#   names that are not items (they are left out with a notice).
# ES: Entrada: los nombres de los ítems (las variables, o los nombres de las líneas del
# editor sin variables) y la opción negItems: los nombres elegidos en su lista (Terms, un
# nombre por término) o, desde R, una cadena de nombres separados por comas, punto y coma
# o espacios. Un nombre coincide
# con su ítem exactamente o, si no, sin distinguir mayúsculas. Salida: `rev`, `declared`
# y `ignored` (los nombres declarados que no son ítems, que se dejan fuera con un aviso).
# -----------------------------------------------------------------------------
.is_split_names <- function(x) {
    # The option comes from a list of items (Terms: one name per term), so each name is
    # kept whole, even with spaces; a single string (from R) is split at commas,
    # semicolons or spaces.
    # ES: La opción viene de una lista de ítems (Terms: un nombre por término), así que
    # cada nombre se conserva entero, aunque tenga espacios; una sola cadena (desde R)
    # se separa por comas, punto y coma o espacios.
    if (is.list(x) || length(x) > 1)
        w <- trimws(as.character(unlist(x)))
    else {
        x <- paste(as.character(unlist(x)), collapse = ",")
        w <- trimws(strsplit(x, "[,;[:space:]]+")[[1]])
    }
    unique(w[!is.na(w) & nzchar(w)])
}

.is_reversed <- function(items, neg) {
    neg <- .is_split_names(neg)
    items <- as.character(items)
    hit <- match(neg, items)
    loose <- is.na(hit)
    hit[loose] <- match(tolower(neg[loose]), tolower(items))
    rev <- seq_along(items) %in% hit[!is.na(hit)]
    list(rev = rev, declared = items[rev], ignored = neg[is.na(hit)])
}

# The direction of the pairs of items i and j: "same" or "opposite"; NA when nothing
# was declared (rev NULL or all FALSE).
# ES: El sentido de los pares de ítems i y j: "same" u "opposite"; NA si no se declaró
# nada.
.is_direction <- function(rev, i, j) {
    if (is.null(rev) || !any(rev))
        return(rep(NA_character_, length(i)))
    ifelse(rev[i] == rev[j], "same", "opposite")
}

# The items declared reversed for a note or the reproducibility record: their names
# separated by commas, or the translated "none".
# ES: Los ítems declarados inversos para una nota o el registro: sus nombres separados
# por comas, o «ninguno» traducido.
.is_reversed_list <- function(declared, .) {
    if (length(declared) == 0) .("none") else paste(declared, collapse = ", ")
}

# -----------------------------------------------------------------------------
# .is_agree_by_direction()
#
# The items closest to the definition of their own factor, counted apart for the
# positively worded items and for the reversed ones (only items whose factor has a
# definition). Output: list(pos, n_pos, rev, n_rev), counts.
# ES: Los ítems más cercanos a la definición de su factor, contados aparte para los
# redactados en positivo y para los inversos.
# -----------------------------------------------------------------------------
.is_agree_by_direction <- function(fit, factor, rev) {
    has <- !is.na(fit$table$own)
    hit <- has & fit$table$nearest == factor
    list(pos = sum(hit & !rev, na.rm = TRUE), n_pos = sum(has & !rev),
         rev = sum(hit & rev, na.rm = TRUE), n_rev = sum(has & rev))
}

# -----------------------------------------------------------------------------
# .is_sfa_wording()
#
# Semantic factors that may come from the negative wording: at least three items
# assigned to them, at least three quarters of them declared reversed, and those
# reversed items from two or more factors of the user (reversed items of one factor
# together are that factor, not the wording). Output: a character vector with one
# entry per such factor, "S2 (A1, C4, E1)".
# ES: Factores semánticos que pueden venir de la redacción negativa: al menos tres
# ítems asignados, al menos tres cuartas partes declarados inversos, y esos ítems
# inversos de dos o más factores del usuario (los inversos de un solo factor juntos
# son ese factor, no la redacción).
# -----------------------------------------------------------------------------
.is_sfa_wording <- function(assigned, factor, rev, labels) {
    if (is.null(rev) || !any(rev) || is.null(assigned))
        return(character())
    out <- character()
    for (s in sort(unique(assigned))) {
        m <- which(assigned == s)
        r <- m[rev[m]]
        if (length(m) >= 3 && length(r) >= 0.75 * length(m) &&
            length(unique(stats::na.omit(factor[r]))) >= 2)
            out <- c(out, sprintf("%s (%s)", s, paste(labels[r], collapse = ", ")))
    }
    out
}

# -----------------------------------------------------------------------------
# .is_nli_reading()
#
# How the membership judgement of each item is read with its declared polarity.
# Input: tb - the table of .is_nli_fit() (ent: the highest entailment with the own
#   definition, among its facets; contradicts: the highest contradiction reached the
#   cut); rev - the items declared reversed; cut - the entailment from which an item
#   implies its definition (the option "High entailment from", 0.5 by default: at least as
#   probable as the other two labels together).
# Output: one value per item:
#   "expected"  reversed and contradicts its own definition without implying it: what
#               a reversed item should do, so it is not flagged;
#   "implies"   reversed and implies its own definition without contradicting it: the
#               real alarm (the wording is not negative, or the item was marked by
#               mistake);
#   "both"      reversed and implies one part of its definition while it contradicts
#               another: read it;
#   "neutral"   reversed and neither: the model does not read the item against its
#               definition;
#   NA          not declared reversed, or no own definition.
# ES: Cómo se lee el juicio de cada ítem con su polaridad declarada: "expected" (inverso
# que contradice su definición sin implicarla: lo esperado, no se marca), "implies"
# (inverso que implica su definición sin contradecirla: la verdadera alarma), "both"
# (implica una parte y contradice otra: leerlo), "neutral" (ni lo uno ni lo otro).
# -----------------------------------------------------------------------------
.is_nli_reading <- function(tb, rev, cut = 0.5) {
    out <- rep(NA_character_, nrow(tb))
    if (is.null(rev) || !any(rev))
        return(out)
    has <- rev & !is.na(tb$ent)
    implies <- tb$ent >= cut
    con <- tb$contradicts %in% TRUE
    out[has & con & !implies] <- "expected"
    out[has & implies & !con] <- "implies"
    out[has & implies & con] <- "both"
    out[has & !implies & !con] <- "neutral"
    out
}
