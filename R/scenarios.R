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
# Scenario mode (situational judgement items).
# ES: Modo escenario (ítems de juicio situacional).
#
# Item mode and scenario mode share the definitions and their facets; what changes
# is the unit. In item mode the unit is a statement; in scenario mode it is a
# situation (the stem) with its response options, and each option carries the
# level that the user declares for it in the principal construct (the construct of
# the factor box of the scenario). The editor of the item texts holds one block per
# scenario:
#
#   S51
#   SCENARIO: You supervise claims intake after a storm. ... What do you do?
#   A [low]: Hold every payment until an inspector has verified each claim.
#   B [mid]: Pay photograph-only claims up to a fixed limit, review a sample
#   daily, and stop the fast track if errors pass the agreed threshold.
#   C [high]: Pay all photograph-only claims today and accept the losses.
#
# The level is always the user's declaration (or the output of judges), never
# invented by the module: the module only checks whether the semantic order of the
# options follows it. Without response data everything here is a diagnosis of
# content. The rule for mistakes is the one of the rest of the module: nothing
# stops except a result that would mislead; everything else is a notice.
#
# ES: El modo ítem y el modo escenario comparten las definiciones y sus facetas; lo
# que cambia es la unidad. En modo ítem la unidad es una aseveración; en modo
# escenario es una situación (el escenario propiamente dicho) con sus opciones de respuesta, y cada opción
# lleva el nivel que el usuario declara para ella en el constructo principal (el de la
# caja de factor del escenario). El nivel es siempre una declaración del usuario (o la
# salida de jueces), nunca lo inventa el módulo: el módulo solo comprueba si el orden
# semántico de las opciones lo sigue. Sin datos de respuesta, todo aquí es diagnóstico
# de contenido. Nada detiene salvo un resultado engañoso; lo demás es un aviso.
# -----------------------------------------------------------------------------

# The reserved names of the domain anchor: a line of the definitions editor that
# starts with one of them ("Domain: insurance claims after natural disasters") is not
# a construct; it describes the setting that the scenarios share, and the stems are
# compared with it (domain saturation). Both the English and the Spanish name are
# accepted, in any capitals, whatever the language of jamovi.
# ES: Los nombres reservados del ancla de dominio: una línea del editor de definiciones
# que empieza por uno de ellos («Dominio: reclamaciones de seguros tras desastres
# naturales») no es un constructo; describe el ámbito que comparten los escenarios, y
# los escenarios se comparan con ella (saturación de dominio). Se aceptan el nombre en
# inglés y en español, con cualquier mayúscula, sea cual sea el idioma de jamovi.
.IS_DOMAIN_NAMES <- c("domain", "dominio")

# The declared levels in words, as numbers (low < mid < high). The Spanish words are
# accepted too.
# ES: Los niveles declarados con palabras, como números. También se aceptan en español.
.IS_LEVEL_WORDS <- c(low = 1, bajo = 1, baja = 1,
                     mid = 2, medium = 2, middle = 2, medio = 2, media = 2,
                     high = 3, alto = 3, alta = 3)

# Two options of a scenario are told unbalanced when the longest has at least this many
# times the words of the shortest (a long, careful option attracts the respondents
# that read it as the "right" one, whatever its level).
# ES: Dos opciones de un escenario se dicen desequilibradas cuando la más larga tiene al
# menos este número de veces las palabras de la más corta.
.is_scen_words_ratio <- 2

# The spread, across the options of a scenario, of the cosine of each option with its
# closest facet, from which their elaboration is told unbalanced: one option speaks of
# the construct much more closely than another. It is a difference of cosines of the
# model: with multilingual-e5-small the cosines between facets and texts spread over
# about 0.10, so 0.04 is close to half of that spread.
# ES: La amplitud, entre las opciones de un escenario, del coseno de cada opción con su
# faceta más cercana, desde la cual su elaboración se dice desequilibrada.
.is_scen_facet_gap <- 0.04

# -----------------------------------------------------------------------------
# .is_scen_line_type()
# The kind of each line of a scenario block: "stem" (it starts with SCENARIO:),
# "option" (a letter and the declared level in brackets, "A [low]: text", or a
# letter and a colon or a closing parenthesis, "A: text", "a) text"), "token" (a
# single word, which can be the identifier of a scenario), "blank" or "text".
# ES: El tipo de cada línea de un bloque de escenario.
# -----------------------------------------------------------------------------
# The marker that opens the scenario proper (the situation): SCENARIO:, SITUATION:,
# ESCENARIO:, SITUACIÓN: or STEM:, in any capitals, with or without the accent.
# ES: El marcador que abre el escenario propiamente dicho, con cualquier mayúscula y
# con o sin tilde.
.IS_RX_STEM <- "^(?i)(stem|scenario|situation|escenario|situaci[o\u00f3\u00d3]n)[[:space:]]*:"
.IS_RX_OPT_LEVEL <- "^([A-Za-z])[[:space:]]*\\[([^]]*)\\][[:space:]]*[:.)-]?[[:space:]]*(.*)$"
.IS_RX_OPT_PLAIN <- "^([A-Z])[[:space:]]*:[[:space:]]*(\\S.*)$|^([A-Za-z])\\)[[:space:]]*(\\S.*)$"

.is_scen_line_type <- function(lines) {
    type <- rep("text", length(lines))
    type[!nzchar(lines)] <- "blank"
    type[grepl("^[^[:space:]]+$", lines) & nchar(lines) <= 40] <- "token"
    type[grepl(.IS_RX_OPT_LEVEL, lines) | grepl(.IS_RX_OPT_PLAIN, lines)] <- "option"
    type[grepl(.IS_RX_STEM, lines, perl = TRUE)] <- "stem"
    type
}

# The level declared in brackets, as a number: list(value, kind) where kind is "word"
# (low, mid, high), "number" (-5, 0, +10, 0.5 or 0,5), "none" (no brackets or empty
# brackets) or "unknown" (anything else, which is reported).
# ES: El nivel declarado entre corchetes, como número.
.is_scen_level <- function(raw) {
    raw <- trimws(tolower(raw))
    value <- rep(NA_real_, length(raw)); kind <- rep("none", length(raw))
    word <- raw %in% names(.IS_LEVEL_WORDS)
    value[word] <- unname(.IS_LEVEL_WORDS[raw[word]]); kind[word] <- "word"
    num <- !word & grepl("^[+-]?[0-9]+([.,][0-9]+)?$", raw)
    value[num] <- as.numeric(sub(",", ".", raw[num], fixed = TRUE)); kind[num] <- "number"
    kind[!word & !num & !is.na(raw) & nzchar(raw)] <- "unknown"
    list(value = value, kind = kind)
}

# -----------------------------------------------------------------------------
# .is_scen_blocks()
# Splits the lines of the editor into the blocks of the scenarios. A block starts
#   - at the first line;
#   - after a blank line, unless the line is an option (options may be separated
#     from their stem, or from each other, by a blank line) or the block so far is
#     only an identifier;
#   - at a SCENARIO: line when the block already has a stem or options;
#   - at a single word followed by a SCENARIO: line, or by an option with its level,
#     when the block already has a stem or options (the identifier of the next
#     scenario, written without a blank line).
# ES: Divide las líneas del editor en los bloques de los escenarios.
# -----------------------------------------------------------------------------
.is_scen_blocks <- function(lines) {
    type <- .is_scen_line_type(lines)
    nonblank <- which(type != "blank")
    if (length(nonblank) == 0)
        return(list())
    next_type <- rep("blank", length(lines))
    for (k in seq_along(nonblank)[-length(nonblank)])
        next_type[nonblank[k]] <- type[nonblank[k + 1]]
    opt_level <- grepl(.IS_RX_OPT_LEVEL, lines)
    blocks <- list(); cur <- integer()
    has_body <- function(idx) any(type[idx] %in% c("stem", "option"))
    only_id <- function(idx) length(idx) == 1 && type[idx] == "token"
    after_blank <- FALSE
    for (i in seq_along(lines)) {
        if (type[i] == "blank") {
            after_blank <- length(cur) > 0
            next
        }
        start <- length(cur) == 0 ||
            (after_blank && type[i] != "option" && !only_id(cur)) ||
            (type[i] == "stem" && has_body(cur)) ||
            (type[i] == "token" && has_body(cur) &&
                (next_type[i] == "stem" || (next_type[i] == "option" &&
                    opt_level[nonblank[match(i, nonblank) + 1]])))
        if (start && length(cur) > 0) {
            blocks[[length(blocks) + 1]] <- lines[cur]
            cur <- integer()
        }
        cur <- c(cur, i)
        after_blank <- FALSE
    }
    if (length(cur) > 0)
        blocks[[length(blocks) + 1]] <- lines[cur]
    blocks
}

# -----------------------------------------------------------------------------
# .is_scen_block()
# Reads one block: list(id, stem, marker, before, options). `id` is NA when the
# block has no identifier; `marker` says whether SCENARIO: was written; `before` says
# that lines came between the identifier and SCENARIO: (they are read as part of the
# situation); `options` is a data frame (letter, raw, level, kind, text).
# Rules (the user's specification, docs/STRESS_TESTS.md):
#   - the first line is the identifier when it is a single word, or when SCENARIO: or an
#     option comes right after it;
#   - SCENARIO: opens the situation: everything after it until the first option is the
#     situation, even over several lines;
#   - each option is a letter, the declared level in brackets and its text; a line
#     that is not an option continues the text of the option above it;
#   - without SCENARIO:, the whole block is the situation when it has no options; with
#     options, the situation is empty (the text before the options is not guessed to
#     be the situation) and the scenario is reported.
# ES: Lee un bloque. La primera línea es el identificador si es una sola palabra o si
# justo después viene SCENARIO: o una opción; SCENARIO: abre la situación, que llega hasta la
# primera opción aunque ocupe varias líneas; cada opción es una letra, el nivel entre
# corchetes y su texto, y una línea que no es opción continúa el texto de la opción de
# arriba; sin SCENARIO:, todo el bloque es la situación si no hay opciones; con opciones,
# la situación queda vacía y el escenario se informa.
# -----------------------------------------------------------------------------
.is_scen_block <- function(lines) {
    type <- .is_scen_line_type(lines)
    id <- NA_character_
    k <- 1L
    if (type[1] %in% c("token", "text") &&
        (type[1] == "token" || (length(lines) > 1 && type[2] %in% c("stem", "option")))) {
        id <- trimws(sub("[[:space:]]*[:.]$", "", lines[1]))
        if (!nzchar(id)) id <- NA_character_
        k <- 2L
    }
    rest <- if (k <= length(lines)) k:length(lines) else integer()
    stem_at <- rest[type[rest] == "stem"][1]
    opt_at <- rest[type[rest] == "option"][1]
    first_opt <- if (is.na(opt_at)) length(lines) + 1L else opt_at
    marker <- !is.na(stem_at) && stem_at < first_opt
    before <- FALSE
    stem <- ""
    no_marker_text <- FALSE
    if (marker) {
        pre <- if (stem_at > k) lines[k:(stem_at - 1)] else character()
        body <- sub(.IS_RX_STEM, "", lines[stem_at], perl = TRUE)
        after <- if (first_opt - 1 > stem_at) lines[(stem_at + 1):(first_opt - 1)] else character()
        before <- length(pre) > 0
        stem <- paste(trimws(c(pre, body, after)), collapse = " ")
    } else if (is.na(opt_at)) {
        stem <- paste(trimws(lines[rest]), collapse = " ")
    } else {
        no_marker_text <- first_opt > k
    }
    stem <- trimws(gsub("[[:space:]]+", " ", stem))

    letter <- character(); raw <- character(); text <- character()
    if (!is.na(opt_at))
        for (i in opt_at:length(lines)) {
            ln <- lines[i]
            if (type[i] == "option") {
                if (grepl(.IS_RX_OPT_LEVEL, ln)) {
                    letter <- c(letter, sub(.IS_RX_OPT_LEVEL, "\\1", ln))
                    raw <- c(raw, sub(.IS_RX_OPT_LEVEL, "\\2", ln))
                    text <- c(text, sub(.IS_RX_OPT_LEVEL, "\\3", ln))
                } else {
                    m <- regmatches(ln, regexec(.IS_RX_OPT_PLAIN, ln))[[1]]
                    letter <- c(letter, if (nzchar(m[2])) m[2] else m[4])
                    raw <- c(raw, "")
                    text <- c(text, if (nzchar(m[2])) m[3] else m[5])
                }
            } else if (type[i] == "stem") {
                # A second SCENARIO: after the options cannot happen (it opens a new block).
                next
            } else {
                text[length(text)] <- paste(text[length(text)], ln)
            }
        }
    text <- trimws(gsub("[[:space:]]+", " ", text))
    lv <- .is_scen_level(raw)
    list(id = id, stem = stem, marker = marker, before = before,
         no_marker_text = no_marker_text,
         options = data.frame(letter = toupper(letter), raw = trimws(raw), level = lv$value,
                              kind = lv$kind, text = text, stringsAsFactors = FALSE))
}

# -----------------------------------------------------------------------------
# .is_parse_scenarios()
#
# Input: x - the text of the item editor in scenario mode; fmt - the translated
#   template of the automatic identifier ("S%d", "E%d" in Spanish).
# Output: list(scen, notes). `scen` is a list with one entry per scenario (id,
#   named, stem, options, stop); `stop` is TRUE for a scenario that cannot be judged
#   (an empty situation): it is left out of the analysis, with a notice, and the
#   others go on. `notes` holds what the notices name (auto ids, repeated ids,
#   options without a level, unknown levels, mixed levels, equal levels, copies,
#   repeated letters, empty options, missing SCENARIO:, no options, text changed when it
#   was read).
#
# The text is cleaned first (.is_clean_text(): invisible characters, every kind of
# line break) and typographic quotes become straight ones; this never changes the
# content, so it is not reported. Text that was not valid UTF-8, which is read as
# Windows-1252 and can change accented letters, is reported.
#
# ES: Salida: una lista con una entrada por escenario (id, nombrado, escenario, opciones,
# detenido) y las notas que los avisos nombran. Un escenario con la situación vacía no
# se puede juzgar: se deja fuera con un aviso y los demás siguen. El texto se limpia
# primero y las comillas tipográficas pasan a rectas, lo que no cambia el contenido y
# no se informa; un texto que no era UTF-8 válido, que se lee como Windows-1252 y puede
# cambiar letras acentuadas, sí se informa.
# -----------------------------------------------------------------------------
.is_parse_scenarios <- function(x, fmt = "S%d") {
    notes <- list()
    raw <- if (is.null(x) || length(x) == 0 || is.na(x[1])) "" else as.character(x[1])
    if (nzchar(raw) && !validUTF8(raw))
        notes$recoded <- TRUE
    text <- .is_clean_text(raw)
    text <- gsub("[\u201c\u201d\u201e\u00ab\u00bb]", "\"", text)
    text <- gsub("[\u2018\u2019\u201a]", "'", text)
    lines <- trimws(strsplit(text, "\n", fixed = TRUE)[[1]])
    lines <- lines[seq_len(length(lines))]
    blocks <- .is_scen_blocks(lines)
    scen <- lapply(blocks, .is_scen_block)
    if (length(scen) == 0)
        return(list(scen = list(), notes = notes))

    # Identifiers: the missing ones are numbered by position; repeated ones are made unique.
    # ES: Identificadores: los que faltan se numeran por posición; los repetidos se hacen únicos.
    ids <- vapply(scen, function(s) s$id, character(1))
    named <- !is.na(ids)
    auto <- sprintf(fmt, seq_along(scen))
    ids[!named] <- auto[!named]
    if (any(!named))
        notes$auto <- ids[!named]
    dup <- unique(ids[duplicated(ids)])
    if (length(dup) > 0) {
        notes$repeated <- dup
        ids <- make.unique(ids, sep = "_")
    }

    for (j in seq_along(scen)) {
        s <- scen[[j]]
        s$id <- ids[j]; s$named <- named[j]
        op <- s$options
        id <- ids[j]
        # Options with no text are dropped.
        # ES: Las opciones sin texto se quitan.
        empty_opt <- !nzchar(op$text)
        if (any(empty_opt)) {
            notes$empty_options <- c(notes$empty_options, paste(id, op$letter[empty_opt]))
            op <- op[!empty_opt, , drop = FALSE]
        }
        if (anyDuplicated(op$letter) > 0) {
            notes$repeated_letters <- c(notes$repeated_letters, id)
            op$letter <- make.unique(op$letter, sep = "_")
        }
        s$stop <- !nzchar(s$stem) && nrow(op) > 0
        if (!nzchar(s$stem) && nrow(op) == 0)
            s$stop <- TRUE
        if (s$stop)
            notes$empty_stem <- c(notes$empty_stem, id)
        if (isTRUE(s$no_marker_text) || (!s$marker && nrow(op) > 0))
            notes$no_marker <- c(notes$no_marker, id)
        if (isTRUE(s$before))
            notes$before_stem <- c(notes$before_stem, id)
        if (!s$stop && nrow(op) == 0)
            notes$no_options <- c(notes$no_options, id)
        if (nrow(op) > 0) {
            if (any(op$kind == "unknown"))
                notes$unknown_levels <- c(notes$unknown_levels,
                                          paste0(id, " ", op$letter[op$kind == "unknown"], " [", op$raw[op$kind == "unknown"], "]"))
            no_level <- op$kind %in% c("none", "unknown")
            if (any(no_level) && !all(no_level))
                notes$no_level <- c(notes$no_level, paste(id, op$letter[no_level & op$kind == "none"]))
            if (all(no_level))
                notes$no_levels_at_all <- c(notes$no_levels_at_all, id)
            kinds <- unique(op$kind[!no_level])
            if (all(c("word", "number") %in% kinds))
                notes$mixed <- c(notes$mixed, id)
            lv <- op$level[!no_level]
            if (length(lv) >= 2 && length(unique(lv)) == 1 && length(kinds) == 1)
                notes$equal_levels <- c(notes$equal_levels, id)
            norm <- .is_norm_text(op$text)
            for (k in unique(norm[duplicated(norm)]))
                notes$copies <- c(notes$copies, paste0(id, " ", paste(op$letter[norm == k], collapse = " = ")))
        }
        s$options <- op
        scen[[j]] <- s
    }
    # A scenario without SCENARIO: is named once, with what to write.
    # ES: Un escenario sin ESCENARIO: se nombra una vez, con lo que hay que escribir.
    notes$empty_stem <- setdiff(notes$empty_stem, notes$no_marker)
    if (length(notes$empty_stem) == 0) notes$empty_stem <- NULL
    notes$no_level <- notes$no_level[!grepl(" $", notes$no_level)]
    if (length(notes$no_level) == 0) notes$no_level <- NULL
    list(scen = scen, notes = notes)
}

# The translated notices of .is_parse_scenarios(), one sentence (or two) per kind of
# problem, each naming the scenarios and options concerned and what the module does.
# ES: Los avisos traducidos de .is_parse_scenarios(), cada uno con los escenarios y
# opciones afectados y lo que hace el módulo.
.is_scen_notes_text <- function(notes, .) {
    j <- function(x) paste(utils::head(unique(x), 20), collapse = ", ")
    msg <- character()
    if (isTRUE(notes$recoded))
        msg <- c(msg, .("The scenario texts were not valid UTF-8 and were read as Windows-1252: check that the accented letters are right."))
    if (!is.null(notes$auto))
        msg <- c(msg, sprintf(.("These scenarios have no identifier on their first line and were numbered by position: %s."), j(notes$auto)))
    if (!is.null(notes$repeated))
        msg <- c(msg, sprintf(.("These scenario identifiers are repeated and were made unique: %s."), j(notes$repeated)))
    if (!is.null(notes$empty_stem))
        msg <- c(msg, sprintf(.("These scenarios are empty (no text after SCENARIO:), so they are left out: without the scenario there is no demand of the construct to judge, and any figure would mislead: %s."), j(notes$empty_stem)))
    if (!is.null(notes$no_marker))
        msg <- c(msg, sprintf(.("These scenarios have response options but no SCENARIO: line, so the scenario is empty: %s. Write SCENARIO: before the text of the scenario."), j(notes$no_marker)))
    if (!is.null(notes$before_stem))
        msg <- c(msg, sprintf(.("In these scenarios there are lines between the identifier and SCENARIO:, which were read as part of the scenario: %s."), j(notes$before_stem)))
    if (!is.null(notes$no_options))
        msg <- c(msg, sprintf(.("These scenarios have no response options, so the scenario is analysed as an item and there is no diagnosis of the options: %s."), j(notes$no_options)))
    if (!is.null(notes$empty_options))
        msg <- c(msg, sprintf(.("These options have no text and were left out: %s."), j(notes$empty_options)))
    if (!is.null(notes$repeated_letters))
        msg <- c(msg, sprintf(.("In these scenarios two options have the same letter, so the letters were made unique: %s."), j(notes$repeated_letters)))
    if (!is.null(notes$unknown_levels))
        msg <- c(msg, sprintf(.("These levels are not low, mid, high or a number, so the options are left out of the check of the order: %s."), j(notes$unknown_levels)))
    if (!is.null(notes$no_level))
        msg <- c(msg, sprintf(.("These options have no declared level: they enter the profiles and the similarity between options, but not the check of the order: %s."), j(notes$no_level)))
    if (!is.null(notes$no_levels_at_all))
        msg <- c(msg, sprintf(.("In these scenarios no option has a declared level, so the order is not checked: %s."), j(notes$no_levels_at_all)))
    if (!is.null(notes$mixed))
        msg <- c(msg, sprintf(.("These scenarios mix levels in words (low, mid, high) and numbers, which are not on one scale, so their order is not checked: %s. Use one kind of level in each scenario."), j(notes$mixed)))
    if (!is.null(notes$equal_levels))
        msg <- c(msg, sprintf(.("In these scenarios every option has the same declared level, so there is no order to check: %s."), j(notes$equal_levels)))
    if (!is.null(notes$copies))
        msg <- c(msg, sprintf(.("These options have the same text (apart from capitals, spaces or punctuation), probably pasted twice: %s. Their similarity of 1 is the copy, not a finding."), j(notes$copies)))
    msg
}

# -----------------------------------------------------------------------------
# .is_split_domain()
# Takes the domain anchor out of the text of the definitions editor: the lines whose
# name is a reserved name (.IS_DOMAIN_NAMES). Returns list(text, domain, repeated):
# the definitions without those lines, the text of the first domain line (NA when
# there is none) and whether there was more than one.
# ES: Saca el ancla de dominio del texto de las definiciones: las líneas cuyo nombre es
# un nombre reservado. Devuelve las definiciones sin esas líneas, el texto de la
# primera línea de dominio y si había más de una.
# -----------------------------------------------------------------------------
.is_split_domain <- function(x) {
    lines <- .is_lines(x)
    rx <- paste0("^(", paste(.IS_DOMAIN_NAMES, collapse = "|"), ")[[:space:]]*:[[:space:]]*")
    is_dom <- grepl(rx, lines, ignore.case = TRUE)
    domain <- trimws(sub(rx, "", lines[is_dom], ignore.case = TRUE))
    domain <- domain[nzchar(domain)]
    list(text = paste(lines[!is_dom], collapse = "\n"),
         domain = if (length(domain) > 0) domain[1] else NA_character_,
         repeated = length(domain) > 1,
         empty = any(is_dom) && length(domain) == 0)
}

# -----------------------------------------------------------------------------
# .is_scen_link_text()
# The scenarios written as item lines, to link them to the variables of the factor
# boxes with the rules of the items (.is_link_items()): a named scenario becomes
# "id: #k" and one numbered by position becomes "#k", so that the linked texts give
# back the position k of each scenario.
# ES: Los escenarios escritos como líneas de ítems, para vincularlos a las variables
# con las reglas de los ítems: el texto vinculado devuelve la posición de cada uno.
# -----------------------------------------------------------------------------
.is_scen_link_text <- function(scen) {
    lines <- vapply(seq_along(scen), function(k) {
        s <- scen[[k]]
        if (isTRUE(s$named)) paste0(s$id, ": #", k) else paste0("#", k)
    }, character(1))
    paste(lines, collapse = "\n")
}

# -----------------------------------------------------------------------------
# .is_scen_principal()
# The principal construct of each scenario: with variables, the label of the factor
# box of its variable (and its definition, when the box has one); without variables,
# the definition whose name is the label of a factor box (when exactly one label is
# a definition), or the only definition there is. NA when there is none.
# ES: El constructo principal de cada escenario: con variables, el nombre de la caja de
# su variable; sin variables, la definición cuyo nombre es el nombre de una caja (si
# exactamente uno lo es), o la única definición que hay. NA si no hay ninguno.
# -----------------------------------------------------------------------------
.is_scen_principal <- function(n, factor_of, defs, box_labels) {
    if (!is.null(factor_of))
        return(as.character(factor_of))
    if (is.null(defs) || nrow(defs) == 0)
        return(rep(NA_character_, n))
    hit <- defs$factor[tolower(defs$factor) %in% tolower(box_labels)]
    own <- if (length(hit) == 1) hit else if (nrow(defs) == 1) defs$factor[1] else NA_character_
    rep(own, n)
}

# -----------------------------------------------------------------------------
# .is_scen_declared()
# The factors of the scenarios declared without response data, in the boxes of
# "Factors of the scenarios" (option scenFactors): one box per construct definition,
# named as it, with the identifiers of its scenarios. A scenario can be in more than one
# box.
#
# Input: boxes - the value of the option (a list of list(label, vars), each var a term);
#   ids - the identifiers of the scenarios analysed; def_names - the names of the
#   construct definitions.
# Output: NULL when no box holds a scenario (nothing declared: everything works as
#   without the boxes); otherwise list(sets, unknown, missing, unassigned): `sets` has,
#   for each scenario, the names of its definitions (empty without any); `unknown` the
#   boxes with scenarios whose name is no definition (left out); `missing` the
#   identifiers in the boxes that are not scenarios of the editor (left out);
#   `unassigned` the scenarios that are in no box.
# ES: Los factores de los escenarios declarados sin datos de respuesta, en las cajas de
# «Factores de los escenarios»: una caja por definición de constructo, con su nombre y los
# identificadores de sus escenarios. Un escenario puede estar en más de una caja. NULL si
# ninguna caja tiene escenarios (no hay nada declarado). Si no, los conjuntos de
# definiciones de cada escenario, las cajas cuyo nombre no es una definición, los
# identificadores que no son escenarios del editor y los escenarios sin caja.
# -----------------------------------------------------------------------------
.is_scen_declared <- function(boxes, ids, def_names) {
    if (is.null(boxes) || length(boxes) == 0)
        return(NULL)
    def_names <- if (is.null(def_names)) character() else as.character(def_names)
    labels <- character(); members <- list()
    for (b in boxes) {
        lab <- if (is.null(b$label) || length(b$label) == 0) "" else trimws(as.character(b$label[1]))
        v <- unique(trimws(as.character(unlist(b$vars))))
        v <- v[!is.na(v) & nzchar(v)]
        if (length(v) == 0)
            next
        labels <- c(labels, lab); members[[length(members) + 1]] <- v
    }
    if (length(members) == 0)
        return(NULL)
    hit <- match(tolower(labels), tolower(def_names))
    unknown <- unique(labels[is.na(hit)])
    missing <- setdiff(unique(unlist(members[!is.na(hit)])), ids)
    sets <- lapply(ids, function(id) {
        k <- which(!is.na(hit) & vapply(members, function(m) id %in% m, logical(1)))
        unique(def_names[hit[k]])
    })
    names(sets) <- NULL
    list(sets = sets, unknown = unknown, missing = missing,
         unassigned = ids[lengths(sets) == 0])
}

# The messages about the declared factors of the scenarios (.is_scen_declared()).
# ES: Los mensajes sobre los factores declarados de los escenarios.
.is_scen_declared_message <- function(decl, .) {
    if (is.null(decl))
        return(character())
    out <- character()
    if (length(decl$unknown) > 0)
        out <- c(out, sprintf(.("These boxes of Factors of the scenarios have scenarios but no construct definition with their name, so they are left out: %s. Each box takes the name of a definition."),
                              paste(ifelse(nzchar(decl$unknown), decl$unknown, "\"\""), collapse = ", ")))
    if (length(decl$missing) > 0)
        out <- c(out, sprintf(.("These scenarios of Factors of the scenarios are not in the item editor, so they are left out: %s."),
                              paste(decl$missing, collapse = ", ")))
    if (length(decl$unassigned) > 0)
        out <- c(out, sprintf(.("These scenarios are in no box of Factors of the scenarios, so they have no own definition: %s."),
                              paste(decl$unassigned, collapse = ", ")))
    out
}

# Whether the closest definition of each scenario is none of its own (its own
# definitions are written in `factor`, separated by commas when there are several).
# ES: Si la definición más cercana de cada escenario no es ninguna de las suyas.
.is_scen_away <- function(st) {
    if (is.null(st) || nrow(st) == 0)
        return(logical())
    mine <- strsplit(st$factor, ", ", fixed = TRUE)
    out <- nzchar(st$factor) & !is.na(st$own) & !is.na(st$nearest)
    out & !mapply(function(n, m) n %in% m, st$nearest, mine, USE.NAMES = FALSE)
}

# The cosine from which two options of different declared level are told almost the
# same text: the model sees no difference of content between them, so it cannot tell
# their levels apart and the order is not checked in that scenario. Paraphrases of one
# sentence reach about 0.95 with multilingual-e5-small; texts that differ in what they
# say rarely pass 0.93.
# ES: El coseno desde el cual dos opciones de distinto nivel declarado se dicen casi el
# mismo texto: el modelo no ve diferencia de contenido entre ellas, así que no puede
# distinguir sus niveles y el orden no se comprueba en ese escenario.
.is_scen_same_cut <- 0.96

# The fewest options with a contrast of poles from which Spearman's correlation is
# computed; with fewer, only whether the order is coherent is said.
# ES: El mínimo de opciones con contraste de polos desde el cual se calcula la
# correlación de Spearman; con menos, solo se dice si el orden es coherente.
.is_scen_min_rho <- 4L

# -----------------------------------------------------------------------------
# .is_scen_order()
#
# Input: O - the option-option cosine matrix of one scenario; level - the declared
#   level of each option (NA without one); kind - "word", "number", "none" or
#   "unknown" for each option.
# Output: list(contrast, to_high, to_low, wrong, close, rho, n_rho, orders, why).
#
# The poles are the scenario's own options declared at the highest and at the lowest
# level. An option is never compared with itself: its closeness to a pole is its mean
# cosine with the other options of that pole (leave one out), so an option that is
# alone at its level of a pole has no closeness to its own pole and no contrast; it
# defines the pole. Without this, every pole option would be closest to its own pole
# by construction (its cosine with itself is 1) and the check would always succeed.
#
# The order is coherent when, for every two options of different level, the one of
# lower level is at least as close to the low pole and at most as close to the high
# pole as the one of higher level (each comparison uses only the options that have
# that closeness). With three options declared low, mid and high this says that the
# middle option is closer to each pole than the two poles are to each other: it lies
# between them. `wrong` lists the pairs (lower, higher) that break it.
#
# Spearman's correlation of the contrast with the level is computed only with
# .is_scen_min_rho options with a contrast or more: with fewer there are too few
# possible orders for a correlation to mean anything (`orders` is how many distinct
# orders the declared levels allow). `close` lists the pairs of options of different
# level whose cosine reaches .is_scen_same_cut; then `why` is "close" and the order is
# not judged. `why` is also "one", "mixed", "levels" or "equal" when there is nothing
# to check.
#
# ES: Los polos son las propias opciones del escenario declaradas en el nivel más alto
# y en el más bajo. Una opción nunca se compara consigo misma: su cercanía a un polo es
# su coseno medio con las otras opciones de ese polo, así que una opción sola en su
# nivel de polo no tiene cercanía a su propio polo ni contraste; define el polo. Sin
# esto, cada opción de polo quedaría más cerca de su propio polo por construcción (su
# coseno consigo misma es 1) y la comprobación siempre saldría bien. El orden es
# coherente cuando, para cada dos opciones de distinto nivel, la de nivel más bajo está
# al menos tan cerca del polo bajo y como mucho tan cerca del polo alto como la de nivel
# más alto. Con tres opciones bajo, medio y alto, esto dice que la opción del medio está
# más cerca de cada polo que los dos polos entre sí: queda entre ellos. La correlación de
# Spearman solo se calcula con .is_scen_min_rho opciones con contraste o más.
# -----------------------------------------------------------------------------
.is_scen_order <- function(O, level, kind) {
    n <- length(level)
    out <- list(contrast = rep(NA_real_, n), to_high = rep(NA_real_, n), to_low = rep(NA_real_, n),
                wrong = list(), close = list(), rho = NA_real_, n_rho = 0L, orders = NA_real_,
                why = NA_character_)
    has <- !is.na(level)
    if (n < 2) { out$why <- "one"; return(out) }
    if (all(c("word", "number") %in% kind)) { out$why <- "mixed"; return(out) }
    if (sum(has) < 2) { out$why <- "levels"; return(out) }
    if (length(unique(level[has])) < 2) { out$why <- "equal"; return(out) }
    k <- which(has)
    groups <- table(level[k])
    out$orders <- factorial(length(k)) / prod(factorial(as.numeric(groups)))
    hi <- k[level[k] == max(level[k])]; lo <- k[level[k] == min(level[k])]
    loo <- function(i, set) { s <- setdiff(set, i); if (length(s) == 0) NA_real_ else mean(O[i, s]) }
    out$to_high <- vapply(seq_len(n), loo, numeric(1), set = hi)
    out$to_low <- vapply(seq_len(n), loo, numeric(1), set = lo)
    out$contrast <- out$to_high - out$to_low
    out$contrast[!has] <- NA_real_
    for (a in k) for (b in k)
        if (level[a] < level[b] && O[a, b] >= .is_scen_same_cut)
            out$close[[length(out$close) + 1]] <- c(a, b)
    for (a in k) for (b in k) {
        if (level[a] >= level[b])
            next
        bad_low <- !is.na(out$to_low[a]) && !is.na(out$to_low[b]) && out$to_low[a] < out$to_low[b]
        bad_high <- !is.na(out$to_high[a]) && !is.na(out$to_high[b]) && out$to_high[a] > out$to_high[b]
        if (bad_low || bad_high)
            out$wrong[[length(out$wrong) + 1]] <- c(a, b)
    }
    r <- k[!is.na(out$contrast[k])]
    out$n_rho <- length(r)
    if (length(r) >= .is_scen_min_rho && length(unique(level[r])) >= 2 && stats::sd(out$contrast[r]) > 0)
        out$rho <- suppressWarnings(stats::cor(level[r], out$contrast[r], method = "spearman"))
    if (length(out$close) > 0)
        out$why <- "close"
    out
}

# -----------------------------------------------------------------------------
# .is_scen_fit()
#
# Input: scen - the scenarios that are analysed (no stopped ones); C - the cosine
#   matrix of all the texts that were embedded; at - the positions in C of the
#   stems (at$stem), of the options of each scenario (at$opt, a list), of the
#   definitions (at$def), of the facets (at$facet) and of the domain anchor
#   (at$domain, NA without one); defs, facets - the definitions and their facets;
#   own - the principal construct of each scenario (NA when unknown).
# Output: list(stems, options, order, pairs), the rows of the four tables of
#   scenario mode, as data frames.
#
# What is computed (docs/DESIGN.md, scenario mode):
#   - stem: the cosine with its own definition, the closest definition, its cosine
#     and the difference with the second; the cosine with the domain anchor and
#     the domain saturation (the cosine with the domain minus the cosine with its
#     own definition, or with the closest one when it has none: above zero the
#     situation speaks more of the setting than of the construct);
#   - option: the cosine with its own definition, its closest facet of that
#     definition (of all the definitions without one) and its cosine, the closest
#     definition of another construct and its cosine (contamination when it is
#     closer than the own one), and the contrast of poles: the mean cosine with the
#     options declared at the highest level minus the mean cosine with those at the
#     lowest level (the poles are the scenario's own options: the syntax of the
#     definitions does not change);
#   - set of options: Spearman's rank correlation of the contrast with the declared
#     level and the pairs of options in the wrong order; the words of the shortest
#     and longest option and the spread of the closeness to the facets, from which
#     the elaboration is told unbalanced; the option-option cosines.
#
# ES: Lo que se calcula: del escenario, el coseno con su definición, la definición más
# cercana, su coseno y la diferencia con la segunda, y el coseno con el ancla de dominio
# y la saturación de dominio (coseno con el dominio menos coseno con su definición: por
# encima de cero, la situación habla más del ámbito que del constructo); de cada
# opción, el coseno con su definición, su faceta más cercana y su coseno, la definición
# más cercana de otro constructo (contaminación si está más cerca que la propia) y el
# contraste de polos (coseno medio con las opciones del nivel más alto menos coseno
# medio con las del más bajo); del conjunto, la correlación de Spearman del contraste
# con el nivel declarado y los pares fuera de orden, las palabras de la opción más
# corta y la más larga, la amplitud de la cercanía a las facetas y los cosenos entre
# opciones.
# -----------------------------------------------------------------------------
.is_scen_fit <- function(scen, C, at, defs, facets, own) {
    nd <- if (is.null(defs)) 0L else nrow(defs)
    # `own` is one name per scenario (NA without one) or, with the factors declared in
    # Factors of the scenarios, a list with the names of each scenario (several or none).
    # With several, the own definition of a text is the closest of them, and only the
    # others are candidates for contamination.
    # ES: `own` es un nombre por escenario o, con los factores declarados, una lista con
    # los nombres de cada uno. Con varios, la definición propia de un texto es la más
    # cercana de ellas y solo las demás son candidatas a contaminación.
    sets <- lapply(if (is.list(own)) own else as.list(own), function(x) {
        x <- as.character(x); x[!is.na(x) & nzchar(x)] })
    principal <- rep(NA_character_, length(scen))
    stems <- vector("list", length(scen)); options <- list(); order <- list(); pairs <- list()
    for (j in seq_along(scen)) {
        s <- scen[[j]]
        mine <- if (j <= length(sets)) sets[[j]] else character()
        o_k <- if (nd > 0) match(mine, defs$factor) else integer()
        o_k <- o_k[!is.na(o_k)]
        st <- at$stem[j]
        dsim <- if (nd > 0) C[st, at$def] else numeric()
        own_sim <- if (length(o_k) > 0) max(dsim[o_k]) else NA_real_
        o <- if (length(o_k) > 0) defs$factor[o_k[which.max(dsim[o_k])]]
             else if (length(mine) > 0) mine[1] else NA_character_
        principal[j] <- o
        near <- NA_character_; near_sim <- NA_real_; gap <- NA_real_
        if (nd > 0) {
            ord <- order(dsim, decreasing = TRUE)
            near <- defs$factor[ord[1]]; near_sim <- dsim[ord[1]]
            if (nd >= 2) gap <- dsim[ord[1]] - dsim[ord[2]]
        }
        dom <- if (!is.na(at$domain)) C[st, at$domain] else NA_real_
        ref <- if (!is.na(own_sim)) own_sim else near_sim
        stems[[j]] <- data.frame(id = s$id, factor = paste(mine, collapse = ", "),
                                 words = .is_word_count(s$stem), own = own_sim,
                                 nearest = near, nearestSim = near_sim, margin = gap,
                                 domain = dom, saturation = dom - ref,
                                 options = nrow(s$options), stringsAsFactors = FALSE)
        op <- s$options
        n_op <- nrow(op)
        if (n_op == 0)
            next
        oi <- at$opt[[j]]
        # Facets of the own definition (of all the definitions without one).
        # ES: Facetas de la definición propia (de todas, sin definición propia).
        f_rows <- if (nrow(facets) == 0) integer()
                  else if (length(o_k) > 0) which(facets$factor %in% defs$factor[o_k]) else seq_len(nrow(facets))
        best_f <- rep(NA_character_, n_op); best_fs <- rep(NA_real_, n_op)
        if (length(f_rows) > 0) {
            Fo <- matrix(C[oi, at$facet[f_rows]], nrow = n_op)
            w <- apply(Fo, 1, which.max)
            best_fs <- Fo[cbind(seq_len(n_op), w)]
            lab <- if (length(o_k) == 1) as.character(facets$facet[f_rows])
                   else paste0(facets$factor[f_rows], " ", facets$facet[f_rows])
            best_f <- lab[w]
        }
        own_op <- if (length(o_k) > 0) apply(matrix(C[oi, at$def[o_k]], nrow = n_op), 1, max)
                  else rep(NA_real_, n_op)
        oth <- rep(NA_character_, n_op); oth_s <- rep(NA_real_, n_op)
        others <- if (length(o_k) > 0) setdiff(seq_len(nd), o_k) else integer()
        if (length(others) > 0) {
            Mo <- matrix(C[oi, at$def[others]], nrow = n_op)
            w <- apply(Mo, 1, which.max)
            oth <- defs$factor[others][w]; oth_s <- Mo[cbind(seq_len(n_op), w)]
        }
        # Contrast of poles and order (.is_scen_order()).
        # ES: Contraste de polos y orden.
        has_lv <- !is.na(op$level)
        O <- C[oi, oi, drop = FALSE]
        ord <- .is_scen_order(O, op$level, op$kind)
        options[[j]] <- data.frame(id = s$id, letter = op$letter,
                                   level = ifelse(nzchar(op$raw), op$raw, ""),
                                   words = .is_word_count(op$text), own = own_op,
                                   facet = best_f, facetSim = best_fs, other = oth, otherSim = oth_s,
                                   contaminated = !is.na(oth_s) & !is.na(own_op) & oth_s > own_op,
                                   contrast = ord$contrast, text = op$text, stringsAsFactors = FALSE)
        rho <- ord$rho; why <- ord$why
        wrong <- vapply(ord$wrong, function(w) paste0(op$letter[w[1]], " / ", op$letter[w[2]]), character(1))
        close <- vapply(ord$close, function(w) paste0(op$letter[w[1]], " = ", op$letter[w[2]]), character(1))
        words <- .is_word_count(op$text)
        ratio <- if (min(words) > 0) max(words) / min(words) else NA_real_
        frange <- if (all(is.na(best_fs)) || n_op < 2) NA_real_ else diff(range(best_fs, na.rm = TRUE))
        order[[j]] <- data.frame(id = s$id, n = n_op, nLevel = sum(has_lv), rho = rho,
                                 nRho = ord$n_rho, orders = ord$orders,
                                 wrong = paste(wrong, collapse = ", "), why = why,
                                 close = paste(close, collapse = ", "),
                                 wordsMin = min(words), wordsMax = max(words), ratio = ratio,
                                 facetRange = frange,
                                 longer = !is.na(ratio) && ratio >= .is_scen_words_ratio,
                                 facets = !is.na(frange) && frange >= .is_scen_facet_gap,
                                 stringsAsFactors = FALSE)
        if (n_op >= 2) {
            norm <- .is_norm_text(op$text)
            for (a in seq_len(n_op - 1)) for (b in (a + 1):n_op)
                pairs[[length(pairs) + 1]] <- data.frame(id = s$id, a = op$letter[a], b = op$letter[b],
                                                         similarity = O[a, b], same = norm[a] == norm[b],
                                                         stringsAsFactors = FALSE)
        }
    }
    bind <- function(x) if (length(x) == 0) NULL else do.call(rbind, x[!vapply(x, is.null, logical(1))])
    list(stems = bind(stems), options = bind(options), order = bind(order), pairs = bind(pairs),
         principal = principal)
}

# The reading of the order of one scenario, in words.
# ES: La lectura del orden de un escenario, en palabras.
.is_scen_order_text <- function(row, .) {
    if (!is.na(row$why))
        return(switch(row$why,
                      one = .("Not checked: one option"),
                      mixed = .("Not checked: words and numbers mixed"),
                      levels = .("Not checked: fewer than two declared levels"),
                      equal = .("Not checked: every level is the same"),
                      close = sprintf(.("Not checked: options of different level almost identical (%s)"), row$close)))
    if (nzchar(row$wrong))
        return(sprintf(.("Not coherent: %s out of order"), row$wrong))
    .("Coherent with the declared levels")
}

# The reading of the balance of the options of one scenario, in words.
# ES: La lectura del equilibrio de las opciones de un escenario, en palabras.
.is_scen_balance_text <- function(row, .) {
    out <- character()
    if (isTRUE(row$longer))
        out <- c(out, sprintf(.("longest option %.1f times the shortest"), row$ratio))
    if (isTRUE(row$facets))
        out <- c(out, sprintf(.("closeness to the facets differs by %.2f"), row$facetRange))
    if (length(out) == 0)
        return(if (row$n < 2) "" else .("Balanced"))
    paste0(.("Unbalanced: "), paste(out, collapse = "; "))
}

# The texts embedded in scenario mode, in order: stems, options, definitions, facets
# that are not a whole definition, domain anchor. The key of the cache of the matrix
# is computed from them, before and after the button.
# ES: Los textos que se incrustan en modo escenario, en orden; la clave de la caché de
# la matriz se calcula con ellos, antes y después del botón.
.is_scen_texts <- function(scen, defs, facets, domain) {
    stems <- vapply(scen, function(s) s$stem, character(1))
    opts <- unlist(lapply(scen, function(s) s$options$text), use.names = FALSE)
    deftx <- if (is.null(defs)) character() else defs$text
    extra <- setdiff(unique(facets$text), deftx)
    texts <- c(stems, opts, deftx, extra, if (!is.na(domain)) domain)
    n_s <- length(stems)
    at <- list(stem = seq_len(n_s))
    pos <- n_s
    at$opt <- lapply(scen, function(s) {
        k <- nrow(s$options)
        idx <- if (k > 0) pos + seq_len(k) else integer()
        pos <<- pos + k
        idx
    })
    at$def <- pos + seq_along(deftx)
    at$facet <- pos + match(facets$text, c(deftx, extra))
    at$domain <- if (!is.na(domain)) length(texts) else NA_integer_
    list(texts = texts, at = at)
}

# -----------------------------------------------------------------------------
# .is_scen_findings()
# The key findings of scenario mode, short sentences written from the results (no
# general teaching): contaminated options, orders not followed, unbalanced
# elaboration, situations closer to the domain than to the construct, situations
# whose closest definition is not their own.
# ES: Los hallazgos clave del modo escenario, oraciones breves escritas con los
# resultados.
# -----------------------------------------------------------------------------
.is_scen_findings <- function(fit, ., order = FALSE) {
    out <- character()
    st <- fit$stems; op <- fit$options; or <- fit$order
    if (!is.null(st) && nrow(st) > 0) {
        out <- c(out, sprintf(.("%d scenarios analysed."), nrow(st)))
        away <- st$id[.is_scen_away(st)]
        if (length(away) > 0)
            out <- c(out, sprintf(.("Scenarios closer to another definition than to their own construct: %s."),
                                  paste(away, collapse = ", ")))
        if (!is.null(st$closer)) {
            gcl <- st$id[st$closer %in% TRUE]
            if (length(gcl) > 0)
                out <- c(out, sprintf(.("Scenarios closer to the definition of their general construct than to the definition of their principal construct: %s."),
                                      paste(gcl, collapse = ", ")))
        }
        sat <- st$id[!is.na(st$saturation) & st$saturation > 0]
        if (length(sat) > 0)
            out <- c(out, sprintf(.("Scenarios closer to the domain than to the construct (domain saturation): %s."),
                                  paste(sat, collapse = ", ")))
    }
    if (!is.null(op) && nrow(op) > 0) {
        cont <- op[op$contaminated, , drop = FALSE]
        if (nrow(cont) > 0)
            out <- c(out, sprintf(.("Options closer to another construct than to their own (possible contamination): %s."),
                                  paste0(cont$id, " ", cont$letter, " (", cont$other, ")", collapse = ", ")))
    }
    if (!is.null(or) && nrow(or) > 0) {
        bad <- or[is.na(or$why) & nzchar(or$wrong), , drop = FALSE]
        good <- or[is.na(or$why) & !nzchar(or$wrong), , drop = FALSE]
        if (order && nrow(good) + nrow(bad) > 0)
            out <- c(out, sprintf(.("Order of the options coherent with the declared levels in %d of %d scenarios checked (coherence of content, not of the real level)."),
                                  nrow(good), nrow(good) + nrow(bad)))
        if (order && nrow(bad) > 0)
            out <- c(out, sprintf(.("Options out of order: %s."),
                                  paste0(bad$id, " (", bad$wrong, ")", collapse = ", ")))
        close <- or$id[!is.na(or$why) & or$why == "close"]
        if (order && length(close) > 0)
            out <- c(out, sprintf(.("Options of different level almost identical, so the levels cannot be told apart: %s."),
                                  paste(close, collapse = ", ")))
        unb <- or$id[or$longer | or$facets]
        if (length(unb) > 0)
            out <- c(out, sprintf(.("Options with unbalanced elaboration: %s."), paste(unb, collapse = ", ")))
    }
    out
}

# -----------------------------------------------------------------------------
# .is_scen_method_text()
# The Method paragraph of scenario mode, written from what the run did.
# Input: . - translator; i - list(n, n_options, model, dim, edgemodelr, prefix,
#   n_defs, domain (logical)).
# ES: El párrafo de Método del modo escenario, escrito con lo que hizo la ejecución.
# -----------------------------------------------------------------------------
.is_scen_method_text <- function(., i) {
    parts <- sprintf(.("The content of %d situational judgement scenarios (%d response options) was examined as the cosine between the embeddings of their texts, obtained on a local computer with the model %s (%d dimensions; edgemodelr %s)."),
                     as.integer(i$n), as.integer(i$n_options), i$model, as.integer(i$dim), i$edgemodelr)
    if (nzchar(i$prefix))
        parts <- c(parts, sprintf(.("Every text was preceded by the prefix \"%s\"."), i$prefix))
    if (i$n_defs > 0)
        parts <- c(parts, sprintf(.("Each scenario and each option was compared with %d construct definitions and their facets (sentences and clauses separated by semicolons); an option closer to another definition than to that of its principal construct was flagged as possible contamination."),
                                  as.integer(i$n_defs)))
    if (isTRUE(i$domain))
        parts <- c(parts, .("Each scenario was also compared with a description of the domain, and a scenario closer to the domain than to its construct was flagged as saturated by the domain."))
    if (isTRUE(i$order))
        parts <- c(parts, .("The levels of the options were declared by the user in the principal construct. For each option, a contrast of poles was computed as its mean cosine with the other options declared at the highest level minus its mean cosine with the other options declared at the lowest level (an option was never compared with itself), and Spearman's rank correlation between that contrast and the declared level was computed for scenarios with four or more options with a contrast; the order was called coherent when no option of lower level was closer to the high pole, or farther from the low pole, than an option of higher level."))
    parts <- c(parts, .("The elaboration of the options was compared through their length in words and the spread of their closeness to the facets. No response data were used: these results describe the coherence of the content of the texts, not their validity."))
    paste(parts, collapse = " ")
}

# -----------------------------------------------------------------------------
# .is_scen_repro_code()
# The equivalent R code of scenario mode: the texts that were embedded, the cosine
# matrix, and, for each scenario with declared levels, the contrast of poles and
# Spearman's correlation with the level.
# ES: El código R equivalente del modo escenario.
# -----------------------------------------------------------------------------
.is_scen_repro_code <- function(scen, defs, domain, model_path, prefix, sha256 = NA_character_, order = FALSE,
                                gens = NULL) {
    lab <- function(s) c(paste0(s$id, " scenario"),
                         if (nrow(s$options) > 0) paste0(s$id, " ", s$options$letter))
    texts <- unlist(lapply(scen, function(s) c(s$stem, s$options$text)), use.names = FALSE)
    labels <- unlist(lapply(scen, lab), use.names = FALSE)
    if (!is.null(defs) && nrow(defs) > 0) {
        texts <- c(texts, defs$text); labels <- c(labels, paste0("Definition: ", defs$factor))
    }
    if (!is.na(domain)) {
        texts <- c(texts, domain); labels <- c(labels, "Domain")
    }
    if (!is.null(gens) && nrow(gens) > 0) {
        texts <- c(texts, gens$text); labels <- c(labels, paste0("General: ", gens$general))
    }
    code <- c(
        "library(edgemodelr)",
        "",
        if (!is.null(gens) && nrow(gens) > 0)
            "# The scenarios, their options, the definitions, the domain and the general definitions."
        else "# The scenarios, their options, the definitions and the domain.",
        paste0("texts <- ", .is_r_chr(texts, labels)),
        "",
        if (!is.na(sha256)) paste0("# SHA-256 of the model file: ", sha256),
        paste0("model_file <- ", encodeString(model_path, quote = "\"")),
        "ctx <- edge_load_model(model_file, embeddings = TRUE)",
        paste0("E <- do.call(rbind, lapply(texts, function(x) as.numeric(edge_embeddings(ctx, paste0(",
               encodeString(prefix, quote = "\""), ", x), normalize = TRUE))))"),
        "edge_free_model(ctx)",
        "E <- E / sqrt(rowSums(E^2))",
        "C <- E %*% t(E)",
        "dimnames(C) <- list(names(texts), names(texts))")
    if (!order)
        return(code)
    code <- c(code, "",
              "# Closeness to a pole: mean cosine with the OTHER options of that pole.",
              "loo <- function(i, set) { s <- setdiff(set, i); if (length(s) == 0) NA else mean(C[i, s]) }")
    for (s in scen) {
        op <- s$options
        ok <- !is.na(op$level)
        if (nrow(op) < 2 || sum(ok) < 2 || length(unique(op$level[ok])) < 2 ||
            all(c("word", "number") %in% op$kind))
            next
        o <- paste0(s$id, " ", op$letter)
        hi <- o[ok & op$level == max(op$level[ok])]; lo <- o[ok & op$level == min(op$level[ok])]
        code <- c(code, "",
                  paste0("# ", s$id, ": contrast of poles and Spearman with the declared level."),
                  paste0("o <- ", .is_r_chr(o)),
                  paste0("level <- ", paste0("c(", paste(ifelse(ok, format(op$level), "NA"), collapse = ", "), ")")),
                  paste0("contrast <- sapply(o, loo, set = ", .is_r_chr(hi), ") - sapply(o, loo, set = ",
                         .is_r_chr(lo), ")"),
                  "contrast",
                  "cor(level, contrast, method = \"spearman\", use = \"complete.obs\")")
    }
    code
}

# -----------------------------------------------------------------------------
# .is_scen_general()
#
# The general constructs (R/hierarchy.R) in scenario mode: the general of each scenario
# is the general its principal construct is under. Input: C - the cosine matrix of the
# texts; at - their places (.is_scen_texts()), with `gen`, the places of the general
# definitions; gens - the generals with a definition; own - the principal construct of
# each scenario; stems, options - the tables of .is_scen_fit().
# Output: list(stems, options): `stems` with general, genSim (cosine of the scenario
# with its general), genDiff (cosine with its own definition minus cosine with its
# general) and closer (the scenario is closer to its general than to its principal
# construct); `options` with genSim and closer. Rows without a general keep NA.
#
# ES: Los constructos generales en modo escenario: el general de cada escenario es el
# general bajo el que está su constructo principal. Se compara el coseno del escenario
# (y de cada opción) con su definición propia y con la definición general.
# -----------------------------------------------------------------------------
.is_scen_general <- function(C, at, gens, own, stems, options) {
    gen_of <- rep(NA_character_, length(own))
    for (g in seq_len(nrow(gens)))
        gen_of[!is.na(own) & own %in% gens$members[[g]]] <- gens$general[g]
    k <- match(gen_of, gens$general)
    stems$general <- gen_of
    stems$genSim <- ifelse(is.na(k), NA_real_, C[cbind(at$stem, at$gen[ifelse(is.na(k), 1L, k)])])
    stems$genDiff <- stems$own - stems$genSim
    stems$closer <- !is.na(stems$genDiff) & stems$genDiff < 0
    if (!is.null(options) && nrow(options) > 0) {
        oi <- unlist(at$opt)
        j <- match(options$id, stems$id)
        ko <- k[j]
        options$genSim <- ifelse(is.na(ko), NA_real_, C[cbind(oi, at$gen[ifelse(is.na(ko), 1L, ko)])])
        options$closer <- !is.na(options$genSim) & !is.na(options$own) & options$genSim > options$own
    }
    list(stems = stems, options = options)
}
