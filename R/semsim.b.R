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
# Semantic Similarity analysis.
# ES: Análisis de Similitud semántica.
#
# Computes the cosine similarity between the items of a scale with one local
# sentence-embedding model, included in the module or chosen by the user. The
# model is checked on every run (nothing is downloaded), but the embeddings are
# only computed when the user presses "Activate calculations" (an `Action`
# option, which fires one calculation).
#
# ES: Calcula la similitud coseno entre los ítems de una escala con un modelo
# local de incrustación de oraciones, incluido en el módulo o elegido por el
# usuario. El modelo se revisa en cada ejecución (no se descarga nada), pero las
# incrustaciones solo se calculan cuando el usuario pulsa «Activar cálculos» (una opción `Action`, que dispara un solo
# cálculo).
# -----------------------------------------------------------------------------
semsimClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "semsimClass",
    inherit = semsimBase,
    public = list(
        # With no variable required (the texts-only mode) jmvcore fails to read a
        # data set without columns, so an empty data frame is returned instead.
        # ES: Sin ninguna variable requerida (modo solo textos) jmvcore falla al leer
        # un conjunto de datos sin columnas, así que se devuelve un data frame vacío.
        readDataset = function(headerOnly = FALSE) {
            if (length(self$options$varsRequired) == 0)
                return(data.frame())
            super$readDataset(headerOnly)
        }
    ),
    private = list(
        .noteN = 0L,
        # The groups of items whose texts are copies of each other in this run
        # (.is_copies()); the pairs table and the interpretation mark them.
        # ES: Los grupos de ítems cuyos textos son copias entre sí en esta ejecución; la
        # tabla de pares y la interpretación los señalan.
        .copies = list(),
        # The dimension of the embeddings behind each matrix, by the key of the matrix; it is
        # saved next to the matrices in the state of the model status table.
        # ES: La dimensión de las incrustaciones de cada matriz, por la clave de la matriz; se
        # guarda junto a las matrices en el estado de la tabla de estado del modelo.
        .dims = list(),
        # How long this run took to embed the texts with each model (or that it reused the
        # saved similarities), and when the run started; they go in the reproducibility record.
        # ES: Cuánto tardó esta ejecución en obtener las incrustaciones con cada modelo (o que
        # reutilizó las similitudes guardadas), y cuándo empezó; van al registro de reproducibilidad.
        .timing = list(),
        .t0 = NA_real_,

        # A message of the run that the user should see (joining the model, repeated
        # identifiers): a note of the status table.
        # Versions and times are not shown: the versions are in the reproducibility record.
        # ES: Un mensaje de la ejecución que el usuario debe ver: una nota de la tabla de
        # estado. Las versiones y los tiempos no se muestran: las versiones están en el
        # registro de reproducibilidad.
        .note = function(text) {
            private$.noteN <- private$.noteN + 1L
            self$results$status$setNote(paste0("run", private$.noteN), text, init = FALSE)
        },

        .setStatus = function(model, text, path, key = 1) {
            size <- if (file.exists(path)) file.size(path) else NA
            self$results$status$addRow(rowKey = key, values = list(
                model  = model$name,
                size   = if (is.na(size)) NaN else size / 1e6,
                state  = text))
        },

        # Fill the link table, or explain what is wrong with the link.
        # ES: Llenar la tabla de vínculo, o explicar qué falla en el vínculo.
        # `factor`: the factor of each row when it does not come from the factor boxes
        # (situational judgement items with Semantic factors); "" for none.
        # ES: `factor`: el factor de cada fila cuando no sale de las cajas de factores.
        .fillLink = function(linked, problem, ., rev = NULL, factor = NULL) {
            tbl <- self$results$link
            if (nzchar(problem)) {
                # The note of a table with no rows is not shown: the explanation
                # goes in a row.
                # ES: La nota de una tabla sin filas no se muestra: la explicación va
                # en una fila.
                tbl$setVisible(TRUE)   # a problem is always shown
                tbl$addRow(rowKey = 1, values = list(variable = "-", text = problem))
                return(invisible(NULL))
            }
            items <- linked$items
            if (is.null(items) || nrow(items) == 0)
                return(invisible(NULL))
            factor <- if (is.null(factor)) .is_factor_of(items$variable, self$options$factors, .("(none)"))
                      else ifelse(is.na(factor) | !nzchar(factor), .("(none)"), factor)
            how <- c(name = .("By name"), position = .("By position"), id = .("By its own name"))
            for (i in seq_len(nrow(items)))
                tbl$addRow(rowKey = i, values = list(
                    variable = items$variable[i], factor = factor[i],
                    rev = if (isTRUE(rev[i])) .("Yes") else "",
                    how = unname(how[items$how[i]]), text = items$text[i]))
        },

        # The factor of each scenario of the link table when it comes from Semantic factors
        # (no variables in the factor boxes): `sets` gives the definitions of each scenario
        # (by identifier); the note says where the factors come from.
        # ES: El factor de cada escenario en la tabla de vínculo cuando sale de Factores
        # semánticos; la nota dice de dónde salen.
        .scenLinkFactor = function(ids, sets, .) {
            f <- vapply(ids, function(id) {
                k <- match(id, names(sets))
                if (is.na(k) || length(sets[[k]]) == 0) "" else paste(sets[[k]], collapse = ", ")
            }, character(1), USE.NAMES = FALSE)
            self$results$link$setNote("source", .("The factors of the scenarios come from Semantic factors (in Semantic Model), because the factor boxes have no variables."), init = FALSE)
            f
        },

        # The items declared worded in the negative (R/polarity.R), by their names in the
        # item texts: the variables, or the names of the lines without variables.
        # ES: Los ítems declarados redactados en negativo, por sus nombres en los textos: las
        # variables, o los nombres de las líneas sin variables.
        .polarity = function(items) {
            if (is.null(items) || nrow(items) == 0)
                return(list(rev = logical(), declared = character(), ignored = character()))
            .is_reversed(items$variable, self$options$negItems)
        },

        # The columns that say which items are reversed, shown only when some item was
        # declared.
        # ES: Las columnas que dicen qué ítems son inversos, visibles solo si se declaró
        # alguno.
        .showRevColumns = function(show) {
            cols <- list(link = "rev", summary = "rev", pairs = "direction", defSim = "rev",
                         misassigned = "rev", sfaLoadings = "rev", nliTable = "rev",
                         consistencyItems = "rev")
            for (t in names(cols))
                self$results[[t]]$getColumn(cols[[t]])$setVisible(isTRUE(show))
        },

        # A note under a table with a text that does not change with the data: only with the
        # option Help. NULL also takes out the note that jamovi restored from the last run.
        # ES: Una nota bajo una tabla con un texto que no cambia con los datos: solo con la
        # opción Ayudas. NULL también quita la nota que jamovi restauró de la última ejecución.
        .helpNote = function(tbl, key, text) {
            tbl$setNote(key, if (isTRUE(self$options$showGuides)) text, init = FALSE)
        },

        # The teaching blocks, which only depend on the options: the introduction, the
        # "How to read ..." before each table and "About your choices" (R/texts.R). Their
        # visibility is in jamovi/semsim.r.yaml, except for the guides of the definitions
        # and of NLI, which follow their tables (.prepareAnchors(), .prepareNli()).
        # ES: Los bloques didácticos, que solo dependen de las opciones: la introducción,
        # el «Cómo leer ...» antes de cada tabla y «Acerca de sus elecciones». Su
        # visibilidad está en jamovi/semsim.r.yaml, salvo las guías de las definiciones y
        # de NLI, que siguen a sus tablas.
        .setGuides = function(vars, linked, .) {
            res <- self$results
            o <- self$options
            label <- .("Guide: %s")
            if (!isTRUE(o$showGuides))
                return(invisible(NULL))
            g <- .is_guide_text("intro", .)
            .is_set_guide(res$intro, g$title, g$items, label = label)
            for (name in names(.IS_GUIDES)) {
                g <- .is_guide_text(.IS_GUIDES[[name]], .)
                .is_set_guide(res[[name]], g$title, g$items, label = label)
            }
            how <- if (is.null(linked) || is.null(linked$items)) character() else linked$items$how
            model <- tryCatch(.is_model(o$model), error = function(e) NULL)
            if (is.null(model))
                return(invisible(NULL))
            n_factors <- sum(vapply(o$factors, function(f) length(f$vars) > 0, logical(1)))
            has_cutoff <- !is.null(o$cutoffValue) && !is.na(o$cutoffValue) && o$cutoffValue > 0
            ch <- .is_choices_text(o, vars, length(how), sum(how == "name"), n_factors, model,
                                   has_cutoff, .)
            .is_set_guide(res$choicesGuide, ch$title, paragraphs = ch$intro,
                          pairs = ch$pairs, label = label)
        },

        # The structure of the results that only depends on the options: the link table,
        # the rows and columns of the matrix, the items of the summary and of the agreement
        # between models, and one network for each factor. The labels come from the factor
        # boxes and the item texts, so no data row is needed, and the tables show the items
        # before the button is pressed. .run() fills in the values.
        # ES: La estructura de los resultados que solo depende de las opciones: la tabla de
        # vínculo, las filas y columnas de la matriz, los ítems del resumen y del acuerdo
        # entre modelos, y una red por factor. Las etiquetas salen de las cajas de factores
        # y de los textos de los ítems, así que no hace falta ninguna fila de datos, y las
        # tablas muestran los ítems antes de pulsar el botón. .run() llena los valores.
        .init = function() {
            lang <- .is_lang(self$options)
            . <- lang$tr
            if (isTRUE(self$options$scenarioMode))
                return(private$.initScenarios(.))
            vars <- .is_factor_variables(self$options$factors)
            linked <- tryCatch(.is_link_items(self$options$itemsText, vars, .("Item %d")),
                               error = function(e) NULL)
            private$.setGuides(vars, linked, .)
            if (is.null(linked))
                return()
            problem <- if (length(linked$problems) > 0) .is_link_message(linked$problems, .) else ""
            pol <- private$.polarity(linked$items)
            private$.showRevColumns(any(pol$rev))
            private$.fillLink(linked, problem, ., rev = pol$rev)
            items <- linked$items
            if (nzchar(problem) || is.null(items) || nrow(items) < 2)
                return()
            labels <- make.unique(items$variable, sep = "_")
            factor <- if (length(vars) > 0) .is_factor_of(items$variable, self$options$factors, NA_character_)
                      else rep(NA_character_, length(labels))

            private$.prepareSim(labels)
            defs <- .is_resolve_definitions(private$.defsText(), self$options$factors,
                                            .("Definition %d"))$defs
            free <- .is_defs_free(defs)
            # Free anchors (no item assigned to a factor): no item has an own definition.
            # ES: Anclas libres (ningún ítem asignado a un factor): ningún ítem tiene
            # definición propia.
            factor_def <- if (free) rep(NA_character_, length(labels)) else factor
            private$.prepareAnchors(defs, labels, factor_def, ., texts = items$text)
            private$.prepareGenerals(private$.hierarchy(.), defs, .)
            private$.prepareNli(if (free) defs[0, ] else defs, labels, factor, rev = pol$rev)
            private$.prepareConsistency(labels, factor, ., rev = pol$rev)
            summary <- self$results$summary
            for (i in seq_along(labels))
                summary$addRow(rowKey = i, values = list(
                    item = labels[i], factor = if (is.na(factor[i])) "" else factor[i],
                    rev = if (isTRUE(pol$rev[i])) .("Yes") else ""))
            levels_f <- unique(stats::na.omit(factor))
            if (length(levels_f) >= 2) {
                arr <- self$results$semNetworkFactors
                for (f in levels_f)
                    if (sum(factor == f, na.rm = TRUE) >= 3) {
                        arr$addItem(key = f)
                        arr$get(key = f)$setTitle(sprintf(.("Network of the factor %s"), f))
                    }
            }
        },

        # Build the matrix table (columns and rows, labelled with the items); it is called
        # from .init() and again from .run(), which keeps what is already there.
        # ES: Construir la tabla de la matriz (columnas y filas con los ítems); se llama
        # desde .init() y de nuevo desde .run(), que conserva lo que ya existe.
        .prepareSim = function(labels) {
            sim <- self$results$sim
            labels <- utils::head(labels, max(2L, self$options$maxMatrix))
            have <- vapply(sim$columns, function(col) col$name, character(1))
            for (i in seq_along(labels)) {
                nm <- paste0("c", i)
                if (!nm %in% have)
                    sim$addColumn(name = nm, title = labels[i], type = "number", format = "zto")
                else
                    sim$getColumn(nm)$setTitle(labels[i])
            }
            keys <- unlist(sim$rowKeys)
            for (i in seq_along(labels)) {
                if (!i %in% keys)
                    sim$addRow(rowKey = i, values = list(item = labels[i]))
                else
                    sim$setRow(rowKey = i, values = list(item = labels[i]))
            }
        },

        # The construct anchors (R/anchors.R): the tables are shown only when there are
        # definitions; their rows (the items, the factors) and the columns of the
        # definitions come from the options, so they are laid out before the button.
        # ES: Las anclas de constructo: las tablas solo se muestran si hay definiciones; sus
        # filas (ítems, factores) y las columnas de las definiciones salen de las opciones,
        # así que se disponen antes del botón.
        .prepareAnchors = function(defs, labels, factor, ., texts = NULL) {
            k <- nrow(defs)
            n_factors <- length(unique(stats::na.omit(factor)))
            free <- .is_defs_free(defs)
            # Visibility follows the options in semsim.r.yaml; R only hides what the
            # definitions make not applicable (it never shows what an option hides).
            # ES: La visibilidad sigue a las opciones en semsim.r.yaml; R solo oculta lo que
            # las definiciones vuelven no aplicable (nunca muestra lo que oculta una opción).
            res <- self$results
            hide <- function(...) for (nm in c(...)) res[[nm]]$setVisible(FALSE)
            if (k == 0)
                hide("anchors", "guideAnchors", "defSim")
            if (k < 2 || free)
                hide("confusion", "misassigned")
            # Free anchors: the columns say what they hold without factors (the closest
            # definition and its difference with the second one), and the own definition
            # is hidden, since no item has one.
            # ES: Anclas libres: las columnas dicen lo que contienen sin factores (la
            # definición más cercana y su diferencia con la segunda), y la definición
            # propia se oculta, porque ningún ítem la tiene.
            at <- self$results$anchors
            at$getColumn("factor")$setTitle(if (free) .("Definition") else .("Factor"))
            at$getColumn("items")$setTitle(if (free) .("Closest items") else .("Items"))
            at$getColumn("how")$setVisible(!free)
            ds <- self$results$defSim
            ds$getColumn("own")$setVisible(!free)
            ds$getColumn("factor")$setVisible(!free)
            ds$getColumn("other")$setTitle(if (free) .("Closest definition") else .("Closest other definition"))
            ds$getColumn("margin")$setTitle(if (free) .("Difference with the second") else .("Margin"))
            # Coverage needs two factors with a definition and items (.fillCoverage()).
            # ES: La cobertura necesita dos factores con definición e ítems.
            n_defined <- length(intersect(stats::na.omit(factor), defs$factor))
            if (k == 0 || n_defined < 2)
                hide("coverage")
            if (k < 2)
                hide("defPairs")
            if (k == 0)
                return(invisible(NULL))
            checks <- .is_def_checks(defs, if (!is.null(texts)) .is_guess_lang(texts) else NA_character_)
            at$deleteRows()
            for (j in seq_len(k))
                at$addRow(rowKey = j, values = list(
                    factor = defs$factor[j], items = if (free) NA_integer_ else sum(factor == defs$factor[j], na.rm = TRUE),
                    words = checks$words[j],
                    how = if (identical(defs$how[j], "name")) .("By name") else .("By position"),
                    text = defs$text[j], check = .is_def_check_text(checks[j, ], .)))
            # The facets of the definitions (coverage) and the pairs of definitions
            # (discrimination) also come from the options.
            # ES: Las facetas de las definiciones (cobertura) y los pares de definiciones
            # (discriminación) también salen de las opciones.
            facets <- .is_definition_facets(defs)
            cv <- self$results$coverage
            cv$deleteRows()
            for (r in seq_len(nrow(facets)))
                cv$addRow(rowKey = r, values = list(factor = facets$factor[r], facet = facets$text[r]))
            if (k >= 2) {
                dp <- self$results$defPairs
                dp$deleteRows()
                pairs <- utils::combn(k, 2)
                for (r in seq_len(ncol(pairs)))
                    dp$addRow(rowKey = r, values = list(a = defs$factor[pairs[1, r]], b = defs$factor[pairs[2, r]]))
            }
            have <- vapply(ds$columns, function(col) col$name, character(1))
            for (j in seq_len(k)) {
                nm <- paste0("d", j)
                if (!nm %in% have)
                    ds$addColumn(name = nm, title = defs$factor[j], type = "number",
                                 superTitle = .("Cosine with the definition of"), index = 2 + j)
                else
                    ds$getColumn(nm)$setTitle(defs$factor[j])
            }
            ds$deleteRows()
            for (i in seq_along(labels))
                ds$addRow(rowKey = i, values = list(
                    item = labels[i], factor = if (is.na(factor[i])) "" else factor[i]))
            if (k >= 2 && !free) {
                cf <- self$results$confusion
                have <- vapply(cf$columns, function(col) col$name, character(1))
                for (j in seq_len(k)) {
                    nm <- paste0("n", j)
                    if (!nm %in% have)
                        cf$addColumn(name = nm, title = defs$factor[j], type = "integer",
                                     superTitle = .("Closest definition"), index = 1 + j)
                    else
                        cf$getColumn(nm)$setTitle(defs$factor[j])
                }
                cf$deleteRows()
                for (j in seq_len(k))
                    cf$addRow(rowKey = j, values = list(factor = defs$factor[j]))
            }
            invisible(NULL)
        },

        # The definitions of this run: linked to the factors, checked (problems, factors
        # without items, language) and reported as notices. Returns the linked
        # definitions (none when there is a problem, so that the items are analysed anyway).
        # ES: Las definiciones de esta ejecución: vinculadas a los factores, revisadas
        # (problemas, factores sin ítems, idioma) e informadas como avisos. Devuelve las
        # definiciones vinculadas (ninguna si hay un problema, para que los ítems se
        # analicen igual).
        .textNotices = function(copies, with_factors, texts, labels, .) {
            notes <- character()
            # The model reads at most 512 tokens of a text (about 300 words); the rest
            # is silently left out, so a text pasted with a whole paragraph is shown.
            # ES: El modelo lee como máximo 512 tokens de un texto (unas 300 palabras);
            # el resto se omite sin aviso, así que se señala un texto pegado con un
            # párrafo entero.
            too_long <- labels[.is_word_count(texts) > .is_max_words]
            if (length(too_long) > 0)
                notes <- c(notes, sprintf(.("These items are longer than the model can read (more than %d words): %s. The model reads only about the first 512 tokens of a text and leaves out the rest. Check that a whole paragraph was not pasted as one item."),
                                          .is_max_words, paste(utils::head(too_long, 20), collapse = ", ")))
            if (length(copies) > 0)
                notes <- c(notes, sprintf(.("These items have the same text (apart from capitals, spaces or punctuation), probably pasted twice: %s. Their cosine of 1 is the copy, not a finding: correct the text of one of them or remove it."),
                                          paste(vapply(copies, paste, character(1), collapse = " = "), collapse = "; ")))
            if (with_factors) {
                lp <- .is_factor_label_problems(self$options$factors)
                if (length(lp$repeated) > 0)
                    notes <- c(notes, sprintf(.("More than one factor box has the name %s, so their items are taken as one factor. Give each factor a name of its own."),
                                              paste(lp$repeated, collapse = ", ")))
                if (length(lp$empty) > 0)
                    notes <- c(notes, sprintf(.("Some factor boxes have no name and are called by their position: %s. Give each factor its name."),
                                              paste(lp$empty, collapse = ", ")))
            }
            if (length(notes) > 0)
                .is_insert_notices(self$results, self$options, notes, tag = "islTexts")
        },

        .definitions = function(texts, ., x = private$.defsText(), single_free = TRUE) {
            empty <- data.frame(factor = character(), text = character(), how = character(),
                                stringsAsFactors = FALSE)
            if (length(.is_lines(x)) == 0)
                return(empty)
            labels_f <- .is_factor_labels(self$options$factors)
            linked <- .is_resolve_definitions(x, self$options$factors, .("Definition %d"),
                                              single_free = single_free)
            # Free anchors: no item is assigned to a factor, so each definition is
            # compared with every item; only the checks of the definitions themselves
            # apply (problems, copies, language).
            # ES: Anclas libres: ningún ítem está asignado a un factor, así que cada
            # definición se compara con todos los ítems; solo se aplican las
            # comprobaciones de las propias definiciones.
            if (isTRUE(linked$free)) {
                if (length(linked$problems) > 0) {
                    .is_insert_notices(self$results, self$options,
                                       paste(.is_free_definitions_message(linked$problems, .),
                                             .("The items are analysed without the definitions until this is fixed.")),
                                       tag = "islDefs")
                    return(empty)
                }
                defs <- linked$defs
                notes <- character()
                copies <- .is_copies(defs$text, defs$factor)
                if (length(copies) > 0)
                    notes <- c(notes, sprintf(.("These definitions have the same text (apart from capitals, spaces or punctuation): %s. The cosine of 1 between them is the copy, not a finding: write each definition with a text of its own."),
                                              paste(vapply(copies, paste, character(1), collapse = " = "), collapse = "; ")))
                lang_items <- .is_guess_lang(texts)
                lang_defs <- .is_guess_lang(defs$text)
                if (!is.na(lang_items) && !is.na(lang_defs) && lang_items != lang_defs)
                    notes <- c(notes, sprintf(.("The definitions seem to be written in another language than the items (%s against %s). Write them in the language of the items: a multilingual model also places texts closer when they share a language."),
                                              .is_lang_name(lang_defs, .), .is_lang_name(lang_items, .)))
                if (length(notes) > 0)
                    .is_insert_notices(self$results, self$options, notes, tag = "islDefsCheck")
                return(defs)
            }
            if (!is.null(linked$notes$no_items))
                .is_insert_notices(self$results, self$options,
                                   sprintf(.("These factors have a definition but no items, so their definitions are left out: %s. Put items in the factor or delete its definition."),
                                           paste(linked$notes$no_items, collapse = ", ")),
                                   tag = "islDefsEmpty")
            if (length(linked$problems) > 0) {
                .is_insert_notices(self$results, self$options,
                                   paste(.is_definitions_message(linked$problems, .),
                                         .("The items are analysed without the definitions until this is fixed.")),
                                   tag = "islDefs")
                return(empty)
            }
            defs <- linked$defs
            missing <- setdiff(labels_f, defs$factor)
            notes <- character()
            if (length(missing) > 0)
                notes <- c(notes, sprintf(.("These factors have no definition, so their items have no own definition to compare with: %s."),
                                          paste(missing, collapse = ", ")))
            # Two factors with the same definition (a definition pasted under the wrong
            # name) cannot be told apart: their cosine of 1 is the copy, not a finding.
            # ES: Dos factores con la misma definición (una definición pegada bajo el
            # nombre equivocado) no se pueden distinguir: su coseno de 1 es la copia, no
            # un hallazgo.
            copies <- .is_copies(defs$text, defs$factor)
            if (length(copies) > 0)
                notes <- c(notes, sprintf(.("These factors have the same definition (apart from capitals, spaces or punctuation): %s. Their items cannot be told apart by the definitions and the cosine of 1 between them is the copy, not a finding: write a definition of its own for each factor."),
                                          paste(vapply(copies, paste, character(1), collapse = " = "), collapse = "; ")))
            lang_items <- .is_guess_lang(texts)
            lang_defs <- .is_guess_lang(defs$text)
            if (!is.na(lang_items) && !is.na(lang_defs) && lang_items != lang_defs)
                notes <- c(notes, sprintf(.("The definitions seem to be written in another language than the items (%s against %s). Write them in the language of the items: a multilingual model also places texts closer when they share a language."),
                                          .is_lang_name(lang_defs, .), .is_lang_name(lang_items, .)))
            if (length(notes) > 0)
                .is_insert_notices(self$results, self$options, notes, tag = "islDefsCheck")
            defs
        },

        # The item-definition similarity, the semantic confusion matrix and the candidates
        # for misassignment. Returns the result of .is_anchor_fit() for the interpretation.
        # ES: La similitud ítem-definición, la matriz de confusión semántica y los
        # candidatos a mala asignación.
        .fillAnchors = function(D, defs, labels, factor, texts, ., Fc = NULL, DD = NULL, rev = NULL) {
            k <- nrow(defs)
            if (is.null(rev))
                rev <- rep(FALSE, length(labels))
            private$.prepareAnchors(defs, labels, factor, ., texts = texts)
            fit <- .is_anchor_fit(D, factor, defs$factor)
            fit$checks <- .is_def_checks(defs, .is_guess_lang(texts))
            fit$rev <- rev
            private$.noteDefChecks(fit$checks, .)
            fit$coverage <- if (!is.null(Fc)) private$.fillCoverage(Fc, defs, labels, factor, ., rev = rev)
            fit$pairs <- if (!is.null(DD) && k >= 2) private$.fillDefPairs(DD, defs, .)
            tb <- fit$table
            if (.is_defs_free(defs))
                return(private$.fillFreeAnchors(fit, D, defs, labels, ., rev = rev))
            ds <- self$results$defSim
            for (i in seq_along(labels)) {
                vals <- c(as.list(stats::setNames(D[i, ], paste0("d", seq_len(k)))),
                          list(own = tb$own[i],
                               other = if (k >= 2 && !is.na(tb$other[i])) tb$other[i] else "",
                               otherSim = if (k >= 2) tb$other_sim[i] else NA_real_,
                               margin = tb$margin[i], rev = if (isTRUE(rev[i])) .("Yes") else ""))
                ds$setRow(rowKey = i, values = vals)
            }
            if (k < 2)
                return(fit)
            cf <- self$results$confusion
            conf <- fit$confusion
            for (j in seq_len(k)) {
                f <- defs$factor[j]
                n_f <- sum(conf[f, ])
                vals <- c(as.list(stats::setNames(as.integer(conf[f, ]), paste0("n", seq_len(k)))),
                          list(n = as.integer(n_f), agree = if (n_f > 0) conf[f, f] / n_f else NA_real_))
                cf$setRow(rowKey = j, values = vals)
            }
            if (is.finite(fit$agree))
                cf$setNote("total", sprintf(.("%d of %d items (%s) are closest to the definition of their own factor."),
                                            as.integer(round(fit$agree * sum(conf))), as.integer(sum(conf)),
                                            sprintf("%.0f %%", 100 * fit$agree)), init = FALSE)
            # With reversed items, the same count apart for each direction: a negation can
            # move an item away from its definition in the embeddings.
            # ES: Con ítems inversos, el mismo recuento por sentido: una negación puede alejar
            # un ítem de su definición en las incrustaciones.
            if (any(rev) && is.finite(fit$agree)) {
                byd <- .is_agree_by_direction(fit, factor, rev)
                fit$by_direction <- byd
                cf$setNote("direction", sprintf(.("Positively worded items: %d of %d closest to their own definition; items declared reversed: %d of %d. A negation can move an item away from its definition in the embeddings, which compare the topic and not the direction."),
                                                byd$pos, byd$n_pos, byd$rev, byd$n_rev), init = FALSE)
            }
            mt <- self$results$misassigned
            mt$deleteRows()
            for (i in fit$candidates)
                mt$addRow(rowKey = i, values = list(
                    item = labels[i], factor = factor[i], rev = if (isTRUE(rev[i])) .("Yes") else "",
                    own = tb$own[i], other = tb$other[i],
                    otherSim = tb$other_sim[i], margin = tb$margin[i], text = texts[i]))
            if (length(fit$candidates) == 0)
                mt$setNote("none", .("No item is closer to the definition of another factor than to the definition of its own."), init = FALSE)
            # Reversed candidates stay in the table, marked: the negative wording can
            # explain their distance from the own definition.
            # ES: Los candidatos inversos siguen en la tabla, marcados: la redacción negativa
            # puede explicar su distancia de la definición propia.
            rc <- fit$candidates[rev[fit$candidates]]
            if (length(rc) > 0)
                mt$setNote("rev", sprintf(.("Candidates declared reversed (%s): the negative wording can move an item away from the definition of its factor, so their distance may come from the wording and not from the content. Read them, or check them with the membership judgement (NLI), before moving them to another factor."),
                                          paste(labels[rc], collapse = ", ")), init = FALSE)
            fit
        },

        # Free anchors (no item assigned to a factor): each item with its closest
        # definition and the difference with the second one; the definitions table counts
        # the items that land clearly on each definition. An item whose difference is
        # under .is_coverage_narrow (the same mark as a narrow coverage) has no clear
        # definition and is not counted. Returns `fit` with `free`, `clear_nearest` (the
        # closest definition, NA when not clear) and `unclear` (their rows).
        # ES: Anclas libres: cada ítem con su definición más cercana y la diferencia con
        # la segunda; la tabla de las definiciones cuenta los ítems que caen con claridad
        # en cada una. Un ítem con una diferencia menor que .is_coverage_narrow no tiene
        # definición clara y no se cuenta.
        .fillFreeAnchors = function(fit, D, defs, labels, ., rev = NULL) {
            k <- nrow(defs)
            tb <- fit$table
            unclear <- if (k >= 2) which(tb$gap < .is_coverage_narrow) else integer(0)
            clear_nearest <- tb$nearest
            clear_nearest[unclear] <- NA_character_
            fit$free <- TRUE
            fit$clear_nearest <- clear_nearest
            fit$unclear <- unclear
            fit$counts <- table(factor(clear_nearest, levels = defs$factor))
            ds <- self$results$defSim
            for (i in seq_along(labels)) {
                vals <- c(as.list(stats::setNames(D[i, ], paste0("d", seq_len(k)))),
                          list(other = tb$nearest[i], otherSim = tb$other_sim[i],
                               margin = if (k >= 2) tb$gap[i] else NA_real_,
                               rev = if (isTRUE(rev[i])) .("Yes") else ""))
                ds$setRow(rowKey = i, values = vals)
            }
            at <- self$results$anchors
            for (j in seq_len(k))
                at$setRow(rowKey = j, values = list(items = as.integer(fit$counts[[defs$factor[j]]])))
            at$setNote("free", .("No item is assigned to a factor, so each definition is compared with every item, as a free anchor. Closest items: the items that land on that definition more clearly than on any other. Without the factor of each item there is no own definition, so the confusion matrix, the candidates for misassignment, the coverage and the membership judgement are not computed."),
                       init = FALSE)
            if (length(unclear) > 0)
                ds$setNote("unclear", sprintf(.("Items without a clear closest definition (difference with the second under %.2f), not counted in any definition: %s."),
                                              .is_coverage_narrow, paste(labels[unclear], collapse = ", ")), init = FALSE)
            if (k >= 2)
                private$.helpNote(ds, "free", .("The differences between definitions are usually small (a few hundredths): read the closest definition as a description of the wording, not as evidence that an item belongs to a construct."))
            fit
        },

        # Notes under the definitions table on the length and the language of each
        # definition (they depend on the texts, so they are always shown).
        # ES: Notas bajo la tabla de definiciones sobre la longitud y el idioma de cada
        # definición (dependen de los textos, así que se muestran siempre).
        .noteDefChecks = function(checks, .) {
            at <- self$results$anchors
            if (any(checks$short))
                at$setNote("short", sprintf(.("Very short definitions (fewer than %d words): %s. A label is not a definition: short texts look alike to the model, so their cosines with the items and with each other are inflated. Write what the construct is and what it includes."),
                                            .is_def_short, paste(checks$factor[checks$short], collapse = ", ")), init = FALSE)
            if (any(checks$long))
                at$setNote("long", sprintf(.("Very long definitions (more than %d words): %s. The embedding of a long text averages many ideas, so every item seems somewhat close to it. Keep the facets that define the construct."),
                                           .is_def_long, paste(checks$factor[checks$long], collapse = ", ")), init = FALSE)
            if (isTRUE(attr(checks, "unequal")))
                at$setNote("unequal", sprintf(.("The longest definition has %d words and the shortest %d: texts of very different length are not compared on equal terms, so write the definitions with a similar length."),
                                              max(checks$words), min(checks$words)), init = FALSE)
            if (any(!is.na(checks$lang)))
                at$setNote("lang", sprintf(.("These definitions seem to be written in another language than the items: %s."),
                                           paste(sprintf("%s (%s)", checks$factor[!is.na(checks$lang)],
                                                         vapply(checks$lang[!is.na(checks$lang)], .is_lang_name, "", .)),
                                                 collapse = ", ")), init = FALSE)
            invisible(NULL)
        },

        # Coverage: every facet of each definition with its closest item of the own factor
        # and of the other factors (R/anchors.R, .is_coverage()). It needs items of two or
        # more factors, since the items of the other factors are the reference.
        # ES: Cobertura: cada faceta de cada definición con su ítem más cercano del propio
        # factor y de los demás factores. Necesita ítems de dos o más factores, porque los
        # ítems de los demás factores son la referencia.
        .fillCoverage = function(Fc, defs, labels, factor, ., rev = NULL) {
            # Two factors with a definition and items: items of a factor without a
            # definition are not a reference (.is_coverage()).
            # ES: Dos factores con definición e ítems: los ítems de un factor sin
            # definición no son referencia.
            if (length(intersect(stats::na.omit(factor), defs$factor)) < 2)
                return(NULL)
            facets <- .is_definition_facets(defs)
            cov <- .is_coverage(Fc, facets, factor, labels, rev = if (any(rev)) rev)
            cv <- self$results$coverage
            # A reversed closest item is marked "(R)"; a facet that only reversed items
            # cover says so in its status.
            # ES: Un ítem más cercano inverso se marca «(R)»; una faceta que solo cubren
            # ítems inversos lo dice en su estado.
            for (r in seq_len(nrow(cov)))
                cv$setRow(rowKey = r, values = list(
                    ownItem = if (is.na(cov$own_item[r])) ""
                              else if (isTRUE(cov$own_rev[r])) paste(cov$own_item[r], "(R)") else cov$own_item[r],
                    ownSim = cov$own_sim[r],
                    otherItem = if (is.na(cov$other_item[r])) "" else cov$other_item[r], otherSim = cov$other_sim[r],
                    margin = cov$margin[r],
                    status = paste(c(if (isTRUE(cov$uncovered[r])) .("No close item of its factor"),
                                     if (isTRUE(cov$narrow[r])) .("Covered narrowly"),
                                     if (isTRUE(cov$only_rev[r])) .("Covered only by reversed items")),
                                   collapse = "; ")))
            n_unc <- sum(cov$uncovered, na.rm = TRUE)
            cv$setNote("total", if (n_unc > 0)
                sprintf(.("%d of %d facets have no item of their factor closer to them than the closest item of another factor: candidates for facets without representation."),
                        as.integer(n_unc), nrow(cov))
                else .("Every facet has an item of its factor closer to it than any item of the other factors."), init = FALSE)
            nar <- which(cov$narrow %in% TRUE)
            cv$setNote("narrow", if (length(nar) > 0)
                sprintf(.("Facets covered narrowly (margin under %.2f, their closest items of the factor and of the other factors nearly tie): %s."),
                        .is_coverage_narrow, .is_narrow_list(cov[nar, , drop = FALSE], .))
                else NULL, init = FALSE)
            only <- which(cov$only_rev %in% TRUE)
            cv$setNote("rev", if (length(only) > 0)
                sprintf(.("Facets covered only by items declared reversed (R): %s. They are represented by items that deny them, not by items that affirm them: consider adding a positively worded item."),
                        paste(sprintf("%s: \"%s\"", cov$factor[only], .is_shorten(cov$text[only], 60)), collapse = "; "))
                else NULL, init = FALSE)
            single <- setdiff(defs$factor, facets$factor[facets$facet > 1])
            if (length(single) > 0)
                cv$setNote("single", sprintf(.("These definitions are a single facet: %s. To check each part, write the parts as sentences or separate them with semicolons."),
                                             paste(single, collapse = ", ")), init = FALSE)
            cov
        },

        # The rows of the semantic consistency, from the options: one for each factor with
        # three items or more and one for each of its items. Returns those factors.
        # ES: Las filas de la consistencia semántica, desde las opciones: una por factor con
        # tres ítems o más y una por cada uno de sus ítems. Devuelve esos factores.
        .prepareConsistency = function(labels, factor, ., rev = NULL) {
            ct <- self$results$consistency
            ci <- self$results$consistencyItems
            ct$deleteRows()
            ci$deleteRows()
            fac <- unique(stats::na.omit(factor))
            fac <- fac[vapply(fac, function(f) sum(factor == f, na.rm = TRUE) >= .is_consistency_min, logical(1))]
            for (j in seq_along(fac))
                ct$addRow(rowKey = j, values = list(factor = fac[j], k = sum(factor == fac[j], na.rm = TRUE)))
            for (i in which(factor %in% fac))
                ci$addRow(rowKey = i, values = list(item = labels[i], factor = factor[i],
                                                    rev = if (isTRUE(rev[i])) .("Yes") else ""))
            fac
        },

        # Semantic consistency (R/consistency.R): the formula of the standardized alpha on
        # the cosines centered on the mean item, the similarity of each item with the rest of
        # its factor and the consistency without it; with definitions, the facets that each
        # item is needed for. Returns the result for the key findings and the method.
        # ES: Consistencia semántica: la fórmula del alfa estandarizado sobre los cosenos
        # centrados en el ítem medio, la similitud de cada ítem con el resto de su factor y
        # la consistencia sin él; con definiciones, las facetas para las que hace falta cada
        # ítem.
        .fillConsistency = function(S, labels, factor, ., Fc = NULL, facets = NULL, cov = NULL, rev = NULL) {
            if (is.null(rev))
                rev <- rep(FALSE, length(labels))
            fac <- private$.prepareConsistency(labels, factor, ., rev = rev)
            if (length(fac) == 0)
                return(NULL)
            ct <- self$results$consistency
            ci <- self$results$consistencyItems
            cons <- .is_consistency(S, factor, labels)
            if (is.null(cons$factors)) {
                ct$setNote("na", .("The similarities could not be centered on the mean item (an item is the mean item itself), so the consistency is not computed."), init = FALSE)
                return(NULL)
            }
            with_cov <- !is.null(cov) && !is.null(Fc) && !is.null(facets) && nrow(facets) > 0
            if (with_cov)
                cons <- .is_consistency_coverage(cons, Fc, facets, factor, labels, cov, rev = if (any(rev)) rev)
            ct$getColumn("covered")$setVisible(with_cov)
            ct$getColumn("facets")$setVisible(with_cov)
            ci$getColumn("lost")$setVisible(with_cov)
            fa <- cons$factors
            for (j in seq_len(nrow(fa)))
                ct$setRow(rowKey = j, values = list(
                    mean = fa$mean[j], consistency = fa$consistency[j],
                    covered = if (with_cov) fa$covered[j] else NA_integer_,
                    facets = if (with_cov) fa$facets[j] else NA_integer_))
            it <- cons$items
            for (r in seq_len(nrow(it))) {
                lost <- if (with_cov) it$lost[[r]] else integer(0)
                narrowed <- if (with_cov) it$narrowed[[r]] else integer(0)
                # The status only marks what touches the coverage: with small, noisy values a
                # positive change alone is common, and it is already in its column.
                # ES: El estado solo marca lo que toca la cobertura: con valores pequeños y
                # ruidosos un cambio positivo solo es frecuente, y ya está en su columna.
                up <- isTRUE(it$change[r] > 0)
                ci$setRow(rowKey = it$item[r], values = list(
                    rest = it$rest[r], without = it$without[r], change = it$change[r],
                    lost = if (length(lost) > 0) paste(.is_shorten(facets$text[lost], 50), collapse = "; ") else "",
                    status = paste(c(if (up && length(lost) > 0) .("Raises the consistency if removed, but leaves facets without a close item"),
                                     if (length(narrowed) > 0) .("Leaves facets covered narrowly if removed")),
                                   collapse = "; ")))
            }
            private$.helpNote(ct, "basis", sprintf(.("Same formula as the standardized alpha, applied to the similarities of the texts centered on the mean of the %d items of the analysis: it describes the wording and does not estimate the reliability of the answers. Compare the factors of this analysis with each other, not with a fixed value."),
                                        as.integer(cons$n_center)))
            neg <- which(fa$consistency < 0)
            if (length(neg) > 0)
                ct$setNote("negative", sprintf(.("Consistency below zero (%s): on average its items are less similar to each other than to the mean item of the analysis, so their wording does not gather around a common content."),
                                               paste(fa$factor[neg], collapse = ", ")), init = FALSE)
            few <- setdiff(unique(stats::na.omit(factor)), fa$factor)
            if (length(few) > 0)
                ct$setNote("few", sprintf(.("Factors with fewer than three items have no consistency: %s."),
                                          paste(few, collapse = ", ")), init = FALSE)
            rev_in <- which(rev & factor %in% fa$factor)
            if (length(rev_in) > 0)
                ct$setNote("rev", sprintf(.("No sign was changed for the items declared reversed (%s): the similarity compares the topic of the texts, not their direction."),
                                          paste(labels[rev_in], collapse = ", ")), init = FALSE)
            gap <- if (with_cov) which(!is.na(fa$facets) & fa$covered < fa$facets) else integer(0)
            if (length(gap) > 0)
                ct$setNote("coverage", sprintf(.("Read the consistency with the coverage: %s. A high consistency with facets left out may come from a narrow set of items."),
                                               paste(sprintf(.("%s has %d of %d facets of its definition covered"), fa$factor[gap],
                                                             as.integer(fa$covered[gap]), as.integer(fa$facets[gap])), collapse = "; ")), init = FALSE)
            trade <- if (with_cov) which(it$tradeoff) else integer(0)
            if (length(trade) > 0)
                ci$setNote("tradeoff", sprintf(.("Removing these items would raise the consistency of their factor but leave facets of its definition without a close item: %s. The consistency would rise by narrowing the construct."),
                                               paste(it$label[trade], collapse = ", ")), init = FALSE)
            cons
        },

        # Discrimination: the cosine of every pair of definitions, marked when it reaches
        # the cut (R/anchors.R, .is_def_pairs()), the closest pairs first.
        # ES: Discriminación: el coseno de cada par de definiciones, marcado cuando alcanza
        # el corte, los pares más cercanos primero.
        .fillDefPairs = function(DD, defs, .) {
            cut <- self$options$defPairCut
            pairs <- .is_def_pairs(DD, defs$factor, cut)
            dp <- self$results$defPairs
            dp$deleteRows()
            for (r in seq_len(nrow(pairs)))
                dp$addRow(rowKey = r, values = list(
                    a = pairs$a[r], b = pairs$b[r], cosine = pairs$cosine[r],
                    status = if (isTRUE(pairs$close[r])) .("Very close") else ""))
            close <- pairs[pairs$close, , drop = FALSE]
            if (isTRUE(cut > 0))
                dp$setNote("total", if (nrow(close) > 0)
                    sprintf(if (.is_defs_free(defs)) .("Pairs of definitions with a cosine of %.2f or more: %s. These definitions already overlap, before any data: make explicit what sets each one apart, or consider whether they describe one construct.")
                            else .("Pairs of definitions with a cosine of %.2f or more: %s. These factors already overlap in their definitions, before any data: make explicit what sets each one apart, or consider whether they are one construct."),
                            cut, paste(sprintf("%s - %s", close$a, close$b), collapse = "; "))
                    else sprintf(.("No pair of definitions reaches a cosine of %.2f."), cut), init = FALSE)
            pairs
        },

        # ---------------------------------------------------------------------
        # Second-order definitions (R/hierarchy.R).
        # ES: Definiciones de segundo orden.
        # ---------------------------------------------------------------------

        # The general constructs declared in the definitions ("general > factor, factor:
        # definition"), checked against the factor boxes with items or, with free
        # definitions, against the names of the definitions. Returns NULL when there is
        # none or the hierarchy has a problem (said in a notice when `notify`), otherwise
        # the generals (general, text, members) with the attribute `free`.
        # ES: Los constructos generales declarados en las definiciones, comprobados con las
        # cajas de factores con ítems o, con definiciones libres, con los nombres de las
        # definiciones. Devuelve NULL si no hay ninguno o la jerarquía tiene un problema.
        # The text of the definitions with the lines of the box of the second-order
        # definitions added at the end (.is_join_generals() in R/hierarchy.R).
        # ES: El texto de las definiciones con las líneas de la caja de las definiciones
        # de segundo orden añadidas al final.
        .defsText = function() {
            .is_join_generals(self$options$definitionsText, self$options$generalsText)$text
        },

        .hierarchy = function(., notify = FALSE) {
            if (notify) {
                bad <- .is_join_generals(self$options$definitionsText, self$options$generalsText)$bad
                if (length(bad) > 0)
                    .is_insert_notices(self$results, self$options, .is_join_message(bad, .), tag = "islGenLines")
            }
            r <- .is_resolve_definitions(private$.defsText(), self$options$factors,
                                         .("Definition %d"))
            h <- r$hier
            if (is.null(h) || nrow(h) == 0)
                return(NULL)
            free <- isTRUE(r$free)
            names <- if (free) r$defs$factor else .is_factor_labels(self$options$factors)
            # Free definitions with a problem of their own are already reported, and
            # without them there is nothing to check the hierarchy against.
            # ES: Las definiciones libres con un problema propio ya se informan, y sin
            # ellas no hay con qué comprobar la jerarquía.
            if (length(names) == 0)
                return(NULL)
            chk <- .is_check_hierarchy(h, names)
            if (length(chk$problems) > 0) {
                if (notify)
                    .is_insert_notices(self$results, self$options,
                                       .is_hierarchy_message(chk$problems, free, .), tag = "islGen")
                return(NULL)
            }
            structure(chk$gens, free = free)
        },

        # The tables of the second-order definitions, laid out from the options (the
        # generals, their constructs and their definitions), so they are shown before the
        # button. Returns whether they are shown.
        # ES: Las tablas de las definiciones de segundo orden, dispuestas desde las opciones,
        # para que se vean antes del botón. Devuelve si se muestran.
        .prepareGenerals = function(hier, defs, .) {
            res <- self$results
            show <- !is.null(hier) && nrow(hier) > 0 && isTRUE(self$options$showGenerals)
            has_text <- show && any(!is.na(hier$text))
            # The options decide in semsim.r.yaml; R only hides what does not apply.
            # ES: Las opciones deciden en semsim.r.yaml; R solo oculta lo que no aplica.
            if (!show) {
                res$genSummary$setVisible(FALSE)
                res$guideGenerals$setVisible(FALSE)
            }
            if (!has_text || nrow(defs) == 0)
                res$genDefs$setVisible(FALSE)
            if (!has_text) {
                res$genItems$setVisible(FALSE)
                res$genCoverage$setVisible(FALSE)
            }
            if (!show)
                return(FALSE)
            free <- isTRUE(attr(hier, "free"))
            gs <- res$genSummary
            gs$getColumn("members")$setTitle(if (free) .("Its definitions") else .("Its factors"))
            gs$deleteRows()
            for (g in seq_len(nrow(hier)))
                gs$addRow(rowKey = g, values = list(
                    general = hier$general[g], members = paste(hier$members[[g]], collapse = ", "),
                    text = if (is.na(hier$text[g])) "" else hier$text[g]))
            gd <- res$genDefs
            gd$getColumn("nearest")$setVisible(sum(!is.na(hier$text)) >= 2)
            res$genItems$getColumn("construct")$setTitle(if (free) .("Closest definition") else .("Factor"))
            two <- sum(!is.na(hier$text)) >= 2
            res$genItems$getColumn("other")$setVisible(two)
            res$genItems$getColumn("otherSim")$setVisible(two)
            TRUE
        },

        # The second-order results after the embeddings: G (items by generals with a
        # definition), GD (generals by first-order definitions), DD, Fg (facets of the
        # general definitions by items); `construct` is the first-order construct of each
        # item (its factor or, with free definitions, the definition it lands on clearly)
        # and `own` its cosine with that definition. Returns a list for the
        # interpretation, or NULL.
        # ES: Los resultados de segundo orden después de las incrustaciones; `construct` es
        # el constructo de primer orden de cada ítem (su factor o, con definiciones libres,
        # la definición en la que cae con claridad) y `own` su coseno con esa definición.
        .fillGenerals = function(hier, G, GD, DD, Fg, gfacets, defs, labels, construct, own, ., rev = NULL) {
            if (!private$.prepareGenerals(hier, defs, .))
                return(NULL)
            res <- self$results
            free <- isTRUE(attr(hier, "free"))
            if (is.null(rev))
                rev <- rep(FALSE, length(labels))
            gs <- res$genSummary
            no_text <- hier$general[is.na(hier$text)]
            if (length(no_text) > 0)
                gs$setNote("notext", sprintf(.("These general constructs have no definition, so they are only used in the second-order factor model of the diagram: %s. Write \"general > factors: definition\" to compare them with the texts."),
                                             paste(no_text, collapse = ", ")), init = FALSE)
            gens <- hier[!is.na(hier$text), , drop = FALSE]
            out <- list(gens = gens, free = free)
            if (nrow(gens) == 0 || is.null(G))
                return(out)
            rows <- match(gens$general, hier$general)

            # 1. Each general against the first-order definitions.
            # ES: 1. Cada general frente a las definiciones de primer orden.
            if (nrow(defs) > 0 && !is.null(GD)) {
                gdf <- .is_general_defs(GD, DD, gens, defs$factor)
                out$defs <- gdf
                s <- gdf$summary
                for (g in seq_len(nrow(s)))
                    gs$setRow(rowKey = rows[g], values = list(
                        meanMembers = s$mean_members[g], meanOthers = s$mean_others[g], center = s$center[g]))
                nc <- s$general[s$not_closer]
                gs$setNote("closer", if (length(nc) > 0)
                    sprintf(.("These general definitions are not closer, on average, to the definitions under them than to the other definitions: %s. As written, they do not describe their own constructs better than the rest."),
                            paste(nc, collapse = ", "))
                    else NULL, init = FALSE)
                oc <- which(s$outsider_closer)
                gs$setNote("outsider", if (length(oc) > 0)
                    sprintf(.("A definition that is not under the general construct is closer to it than one that is: %s."),
                            paste(sprintf(.("%s (%s closer than %s)"), s$general[oc], s$outsider[oc], s$weakest[oc]), collapse = "; "))
                    else NULL, init = FALSE)
                tb <- gdf$table
                gd <- res$genDefs
                gd$deleteRows()
                for (r in seq_len(nrow(tb)))
                    gd$addRow(rowKey = r, values = list(
                        general = tb$general[r], definition = tb$definition[r],
                        member = if (tb$member[r]) .("Yes") else .("No"), cosine = tb$cosine[r],
                        nearest = if (is.na(tb$nearest[r])) "" else tb$nearest[r]))
                el <- tb[tb$elsewhere, , drop = FALSE]
                gd$setNote("elsewhere", if (nrow(el) > 0)
                    sprintf(.("These definitions are closer to another general definition than to the one they are under: %s."),
                            paste(sprintf("%s (%s)", el$definition, el$nearest), collapse = ", "))
                    else NULL, init = FALSE)
            }

            # 2. The items of its constructs against their own definition and the general.
            # ES: 2. Los ítems de sus constructos frente a su definición propia y el general.
            it <- .is_general_items(G, own, construct, gens)
            out$items <- it
            gi <- res$genItems
            gi$getColumn("rev")$setVisible(any(rev))
            gi$deleteRows()
            if (!is.null(it)) {
                for (r in seq_len(nrow(it))) {
                    i <- it$item[r]
                    gi$addRow(rowKey = r, values = list(
                        item = labels[i], construct = it$construct[r], general = it$general[r],
                        rev = if (isTRUE(rev[i])) .("Yes") else "",
                        own = it$own[r], gen = it$gen[r], diff = it$diff[r],
                        other = if (is.na(it$other[r])) "" else it$other[r], otherSim = it$other_sim[r],
                        status = paste(c(if (is.na(it$own[r])) .("No own definition"),
                                         if (isTRUE(it$closer[r])) .("Closer to the general"),
                                         if (isTRUE(it$elsewhere[r])) .("Closer to another general")),
                                       collapse = "; ")))
                }
                cl <- it$item[it$closer]
                gi$setNote("closer", if (length(cl) > 0)
                    sprintf(.("Items closer to the definition of their general construct than to the definition of their own construct: %s. Their wording may be too broad for their construct; read them again before deciding anything."),
                            paste(labels[cl], collapse = ", "))
                    else if (any(!is.na(it$own)))
                        .("Every item is closer to the definition of its own construct than to the definition of its general construct.")
                    else NULL, init = FALSE)
                if (any(rev[it$item]) && any(!is.na(it$own))) {
                    has <- !is.na(it$own)
                    rv <- rev[it$item]
                    gi$setNote("direction", sprintf(.("Closer to the general: %d of %d positively worded items and %d of %d items declared reversed. A negation can move an item away from its own definition in the embeddings, which compare the topic and not the direction."),
                                                    sum(it$closer & !rv), sum(has & !rv), sum(it$closer & rv), sum(has & rv)), init = FALSE)
                }
                ew <- it$item[it$elsewhere]
                gi$setNote("elsewhere", if (length(ew) > 0)
                    sprintf(.("Items closer to another general definition than to the general definition of their construct: %s."),
                            paste(labels[ew], collapse = ", "))
                    else NULL, init = FALSE)
                if (free)
                    gi$setNote("free", .("Without factors, the construct of an item is the definition it lands on clearly; items without a clear closest definition are not in this table."), init = FALSE)
            }

            # 3. The facets of each general definition, against the items of its constructs
            #    and of the other constructs.
            # ES: 3. Las facetas de cada definición general, frente a los ítems de sus
            #    constructos y de los demás.
            cg <- res$genCoverage
            cg$deleteRows()
            if (!is.null(Fg) && nrow(gfacets) > 0) {
                cov <- .is_general_coverage(Fg, gfacets, construct, gens, labels, rev = if (any(rev)) rev)
                out$coverage <- cov
                for (r in seq_len(nrow(cov)))
                    cg$addRow(rowKey = r, values = list(
                        general = cov$general[r], facet = cov$text[r],
                        ownItem = if (is.na(cov$own_item[r])) ""
                                  else if (isTRUE(cov$own_rev[r])) paste(cov$own_item[r], "(R)") else cov$own_item[r],
                        ownSim = cov$own_sim[r],
                        otherItem = if (is.na(cov$other_item[r])) "" else cov$other_item[r],
                        otherSim = cov$other_sim[r], margin = cov$margin[r],
                        status = paste(c(if (isTRUE(cov$uncovered[r])) .("No close item of its constructs"),
                                         if (isTRUE(cov$narrow[r])) .("Covered narrowly")),
                                       collapse = "; ")))
                unc <- which(cov$uncovered)
                cg$setNote("total", if (all(is.na(cov$margin)))
                    .("Every construct is under this general, so there are no items outside it to compare the facets with: the table only gives the closest item of its constructs.")
                    else if (length(unc) > 0)
                        sprintf(.("Facets of the general definitions with no item of their constructs closer to them than the closest item of the other constructs: %s."),
                                paste(sprintf("%s: \"%s\"", cov$general[unc], .is_shorten(cov$text[unc], 60)), collapse = "; "))
                    else .("Every facet of the general definitions has an item of its constructs closer to it than any item of the other constructs."),
                    init = FALSE)
            }
            out
        },

        # The table of the membership judgement (R/nli.R): one row per item, laid out from
        # the options so that the items are shown before the button. Shown only when the
        # option is on and there are definitions.
        # ES: La tabla del juicio de pertenencia: una fila por ítem, dispuesta desde las
        # opciones para que los ítems se vean antes del botón. Solo con la opción activada
        # y con definiciones.
        # The table of the items declared reversed: their probabilities with the own
        # definition, the other definition they contradict most and a reading in words.
        # ES: La tabla de los ítems declarados inversos: sus probabilidades con la
        # definición propia, la otra definición que más contradicen y una lectura en palabras.
        .fillNliReversed = function(tb, rev, labels, .) {
            rtbl <- self$results$nliReversed
            revs <- which(rev %in% TRUE)
            if (length(revs) == 0)
                return(invisible(NULL))
            for (i in revs) {
                reading <- tb$reading[i]
                words <- if (is.na(reading)) .("No own definition")
                    else switch(reading,
                        expected = .("Contradicts its definition: the negative wording reverses it, as expected."),
                        implies = .("Implies its definition: check whether it is really worded in the negative or was declared by mistake."),
                        both = .("Implies one part of its definition and contradicts another: the item may mix two ideas."),
                        neutral = .("Neither implies nor contradicts its definition: the model did not read the negation; read the item."),
                        "")
                if (!is.na(reading) && !is.na(tb$other_con[i]) && !is.na(tb$con[i]) &&
                    tb$other_con[i] >= tb$con[i] && tb$other_con[i] >= as.numeric(self$options$nliContradiction))
                    words <- paste(words, sprintf(.("It contradicts %s at least as much, so the contradiction does not point to its own definition."),
                                                  tb$other_con_def[i]))
                rtbl$setRow(rowKey = i, values = list(
                    ent = tb$ent[i], neu = tb$neu[i], con = tb$con[i],
                    otherCon = if (is.na(tb$other_con_def[i])) "" else tb$other_con_def[i],
                    otherConP = tb$other_con[i],
                    reading = words))
            }
            rtbl$setNote("cut", sprintf(.("Implies: entailment from %.2f (High entailment from). Contradicts: contradiction from %.2f (High contradiction from). The probabilities are those of the item with its own definition; the item's scores are not recoded."),
                                        as.numeric(self$options$nliEntailment), as.numeric(self$options$nliContradiction)),
                         init = FALSE)
            invisible(NULL)
        },

        .prepareNli = function(defs, labels, factor, rev = NULL) {
            show <- isTRUE(self$options$nli) && nrow(defs) > 0
            tbl <- self$results$nliTable
            # The options decide in semsim.r.yaml; without definitions there is nothing to judge.
            # ES: Las opciones deciden en semsim.r.yaml; sin definiciones no hay nada que juzgar.
            if (!show) {
                tbl$setVisible(FALSE)
                self$results$guideNli$setVisible(FALSE)
            }
            # The items declared reversed get a table of their own under the judgement,
            # which says in words how their negative wording was read.
            # ES: Los ítems declarados inversos tienen una tabla propia bajo el juicio, que
            # dice en palabras cómo se leyó su redacción negativa.
            revs <- if (is.null(rev)) integer(0) else which(rev %in% TRUE)
            rtbl <- self$results$nliReversed
            if (!show || length(revs) == 0)
                rtbl$setVisible(FALSE)
            if (!show)
                return(invisible(NULL))
            tbl$deleteRows()
            for (i in seq_along(labels))
                tbl$addRow(rowKey = i, values = list(
                    item = labels[i], factor = if (is.na(factor[i])) "" else factor[i]))
            rtbl$deleteRows()
            for (i in revs)
                rtbl$addRow(rowKey = i, values = list(
                    item = labels[i], factor = if (is.na(factor[i])) "" else factor[i]))
            invisible(NULL)
        },

        # The membership judgement by NLI (R/nli.R). The pairs (each item with its own
        # definition and the closest other ones in the embeddings) are judged only when the
        # button is pressed, unless the same pairs were judged before: the result is kept
        # in the state of the table (numbers only, never the texts). While the pairs are
        # judged a progress bar is shown and jamovi's checkpoint runs between calls of the
        # model. Returns the result of .is_nli_fit() with the agreement with the embeddings,
        # or NULL.
        # ES: El juicio de pertenencia por NLI. Los pares se juzgan solo al pulsar el botón,
        # salvo que ya se hayan juzgado: el resultado se guarda en el estado de la tabla
        # (solo números, nunca los textos). Mientras se juzgan se muestra una barra de
        # progreso y el checkpoint de jamovi corre entre llamadas al modelo.
        .fillNli = function(D, defs, labels, factor, texts, nli_model, ensured, ., Fc = NULL, rev = NULL) {
            o <- self$options
            if (is.null(rev))
                rev <- rep(FALSE, length(labels))
            tbl <- self$results$nliTable
            private$.prepareNli(defs, labels, factor, rev = rev)
            if (!isTRUE(o$nli) || nrow(defs) == 0)
                return(NULL)
            rtbl <- self$results$nliReversed
            not_ready <- function(msg) {
                for (i in seq_along(labels))
                    tbl$setRow(rowKey = i, values = list(flag = .("Not computable")))
                for (i in which(rev))
                    rtbl$setRow(rowKey = i, values = list(reading = .("Not computable")))
                tbl$setNote("ready", msg, init = FALSE)
                NULL
            }
            head <- if (!is.null(ensured) && ensured$code %in% c("ready", "verified")) .is_nli_head(nli_model)
            if (is.null(head))
                return(not_ready(.("The NLI model is not ready (see the status table), so the membership judgement was not computed.")))

            lang_items <- .is_guess_lang(texts)
            hyps <- .is_nli_hypotheses(defs, o$nliHypothesis, lang_items)
            units <- .is_nli_units(defs, o$nliHypothesis, lang_items)
            facet_mode <- identical(o$nliHypothesis, "facet")
            pairs <- .is_nli_pairs(D, factor, defs$factor, o$nliOthers)
            pairs <- pairs[pairs$def %in% units$def, , drop = FALSE]
            ex <- .is_nli_expand(pairs, units, Fc, if (facet_mode) o$nliFacets else 0L)
            premises <- texts[pairs$item[ex$pair]]
            hyp_pairs <- units$text[ex$unit]
            key <- .is_nli_key(premises, hyp_pairs, nli_model)
            kept <- tryCatch(tbl$state, error = function(e) NULL)
            P <- if (is.list(kept) && identical(kept$key, key)) kept$P
            seconds <- if (is.list(kept) && identical(kept$key, key)) kept$seconds
            reused <- !is.null(P)
            if (is.null(P)) {
                if (!isTRUE(o$run))
                    return(not_ready(sprintf(.("Press \"Activate calculations\" to judge the %d pairs of items and definitions."), nrow(ex))))
                bar <- self$results$nliProgress
                bar$setVisible(TRUE)
                run <- tryCatch(
                    .is_nli_run(ensured$path, head, premises, hyp_pairs,
                                checkpoint = function() private$.checkpoint(flush = FALSE),
                                progress = function(done, total) {
                                    bar$setContent(.is_nli_progress_html(done, total, .))
                                    private$.checkpoint(flush = TRUE)
                                }),
                    error = function(e) {
                        .is_keep_restart(e)
                        e
                    })
                bar$setVisible(FALSE)
                if (inherits(run, "error"))
                    return(not_ready(sprintf(.("The NLI model failed: %s"), conditionMessage(run))))
                P <- run$P
                seconds <- run$seconds
                tbl$setState(list(key = key, P = P, seconds = seconds))
            }

            col <- .is_nli_collapse(pairs, units, ex, P)
            fit <- .is_nli_fit(col$pairs, col$P, factor, defs$factor, texts, hyps, o$nliContradiction, rev = rev,
                               entailment = o$nliEntailment)
            fit$n_judged <- nrow(ex)
            tb <- fit$table
            for (i in seq_along(labels)) {
                many <- facet_mode && sum(units$def == match(factor[i], defs$factor)) > 1
                # A declared reversed item is read with its polarity (.is_nli_reading()):
                # contradicting its definition is what is expected, implying it is the alarm.
                # ES: Un ítem declarado inverso se lee con su polaridad: contradecir su
                # definición es lo esperado, implicarla es la alarma.
                reading <- tb$reading[i]
                flags <- c(if (isTRUE(rev[i])) (if (!is.na(reading)) switch(reading,
                               expected = .("Reversed: contradicts its definition, as expected"),
                               implies = .("Declared reversed, but implies its own definition"),
                               both = if (many && !is.na(tb$facet[i]) && !is.na(tb$con_facet[i]))
                                          sprintf(.("Declared reversed: implies facet %d and contradicts facet %d of its definition"), tb$facet[i], tb$con_facet[i])
                                      else .("Declared reversed: implies and contradicts its definition"),
                               NULL))
                           else if (isTRUE(tb$contradicts[i]))
                               if (many && !is.na(tb$con_facet[i])) sprintf(.("Contradicts facet %d of its own definition"), tb$con_facet[i])
                               else .("Contradicts its own definition"),
                           if (!isTRUE(rev[i]) && isTRUE(tb$margin[i] < 0)) .("Another definition is more probable"),
                           if (i %in% fit$overlap) sprintf(.("Shares words with the hypothesis (%s)"), tb$shared[i]),
                           if (is.na(tb$ent[i])) .("No own definition"))
                tbl$setRow(rowKey = i, values = list(
                    rev = if (isTRUE(rev[i])) .("Yes") else "",
                    ent = tb$ent[i], neu = tb$neu[i], con = tb$con[i], facet = tb$facet[i],
                    other = if (is.na(tb$other[i])) "" else tb$other[i],
                    otherEnt = tb$other_ent[i], margin = tb$margin[i],
                    flag = paste(flags, collapse = "; ")))
            }
            private$.fillNliReversed(tb, rev, labels, .)
            others <- as.integer(o$nliOthers)
            tbl$setNote("pairs", if (others <= 0 || others >= nrow(defs) - 1)
                sprintf(.("%d pairs judged: each item with every definition."), fit$n_judged)
            else
                sprintf(.("%d pairs judged: each item with the definition of its own factor and the %d closest other definitions in the embeddings."),
                        fit$n_judged, others),
                init = FALSE)
            per_def <- as.integer(o$nliFacets)
            tbl$setNote("facets", if (facet_mode)
                (if (is.na(per_def) || per_def <= 0)
                    .("Each definition was read facet by facet, every facet: the probabilities are those of the facet that the item implies most (Facet), and a contradiction is flagged with any facet.")
                else
                    sprintf(.("Each definition was read facet by facet, the %d facets closest to the item in the embeddings: the probabilities are those of the facet that the item implies most (Facet), and a contradiction is flagged with any facet."), per_def)),
                init = FALSE)

            # Cautions that depend on this run, short and switchable (the fixed ones are in
            # the help panel): flagged items, shared words, the language of the hypotheses
            # and low entailments, which point to the wording of the hypotheses.
            # ES: Advertencias que dependen de esta ejecución, breves y desactivables (las
            # fijas están en el panel de ayuda): ítems marcados, palabras compartidas, idioma
            # de las hipótesis e implicaciones bajas, que señalan la redacción de las hipótesis.
            show <- isTRUE(o$nliCautions)
            flagged <- which((tb$contradicts %in% TRUE & !rev) | (tb$margin < 0 & !rev) |
                             seq_along(labels) %in% c(fit$overlap, fit$rev_implies, fit$rev_both))
            # How the items declared reversed were read: always shown when there are some,
            # since it says what the table means for them.
            # ES: Cómo se leyeron los ítems declarados inversos: siempre que los haya, porque
            # dice qué significa la tabla para ellos.
            tbl$setNote("rev", if (fit$n_rev > 0)
                paste(c(sprintf(.("Items declared reversed: %d. %d contradict their own definition, as expected for a negatively worded item. They are left out of the agreement and of the comparison with the other definitions: a negative item implies no definition, and a negative statement contradicts several definitions at once, so neither probability chooses a definition for them."),
                                as.integer(fit$n_rev), length(fit$rev_expected)),
                        if (length(fit$rev_implies) > 0)
                            sprintf(.("Declared reversed but implying their own definition: %s. Check whether they are really worded in the negative, or whether they were declared by mistake."),
                                    paste(labels[fit$rev_implies], collapse = ", ")),
                        if (length(fit$rev_both) > 0)
                            sprintf(.("Declared reversed, implying one part of their definition and contradicting another: %s. Read them: the item may mix two ideas."),
                                    paste(labels[fit$rev_both], collapse = ", "))),
                      collapse = " ")
                else NULL, init = FALSE)
            # Items not declared reversed that contradict their definition: the declaration
            # is the user's, so the module only points to it.
            # ES: Ítems no declarados inversos que contradicen su definición: la declaración
            # es del usuario, así que el módulo solo la señala.
            tbl$setNote("undeclared", if (show && any(rev) && length(fit$contradict) > 0)
                sprintf(.("Items not declared reversed that contradict their own definition: %s. If they are worded in the negative, declare them in Negatively Worded Items; if not, check their wording or their factor."),
                        paste(labels[fit$contradict], collapse = ", ")), init = FALSE)
            tbl$setNote("review", if (show && length(flagged) > 0)
                sprintf(.("Read the %d marked items before deciding anything about them: this is evidence about their content, not a certification of their validity."),
                        length(flagged)), init = FALSE)
            tbl$setNote("overlap", if (show && length(fit$overlap) > 0)
                sprintf(.("Items that share several words with their hypothesis (%s): small NLI models can take shared vocabulary for entailment."),
                        paste(labels[fit$overlap], collapse = ", ")), init = FALSE)
            lang_hyps <- .is_guess_lang(hyps)
            tbl$setNote("lang", if (show && identical(o$nliHypothesis, "label") && !is.na(lang_items) && !lang_items %in% c("en", "es"))
                .("The sentence \"This item measures {factor}.\" is only written in English and Spanish: it was used in English, while the items seem to be in another language. Use the facets or the whole definition, written in the language of the items.")
            else if (show && !is.na(lang_hyps) && !is.na(lang_items) && lang_hyps != lang_items)
                sprintf(.("The hypotheses seem to be written in %s and the items in %s: the judgement needs both in the same language."),
                        .is_lang_name(lang_hyps, .), .is_lang_name(lang_items, .)), init = FALSE)
            med <- stats::median(tb$ent, na.rm = TRUE)
            tbl$setNote("wording", if (show && is.finite(med) && med < 0.5)
                sprintf(.("Most items get a low entailment with their own definition (median %.2f): the result depends on how the hypotheses are worded, so compare it with shorter, concrete hypotheses before drawing conclusions."),
                        med), init = FALSE)
            fit$agree_emb <- .is_nli_agree_embeddings(col$pairs, col$P, D, factor, defs$factor, rev = rev)
            fit$hyps <- hyps
            fit$units <- units
            fit$seconds <- seconds
            fit$reused <- reused
            fit$lang <- lang_items
            fit
        },

        # No empty tables (jamovi, EGAnetLab 1.0.x): a table without rows, a plot without
        # its data, a text without content or an array without visible items is hidden,
        # and so is the guide of results that are all hidden. It runs at the end of every
        # run, so the results come back as soon as there is something to show: before
        # the items are written, with a problem in the link, without factors, without
        # the data of the items, or before the calculation. It only hides: what the
        # options hide stays hidden, and nothing hidden here is shown again.
        # ES: Sin tablas vacías: una tabla sin filas, un gráfico sin sus datos, un texto
        # sin contenido o una matriz sin elementos visibles se oculta, y también la guía
        # de resultados que están todos ocultos. Se ejecuta al final de cada ejecución,
        # así que los resultados vuelven en cuanto hay algo que mostrar. Solo oculta.
        .hideEmpty = function() {
            res <- self$results
            empty <- function(item) {
                if (inherits(item, "Table"))
                    return(item$rowCount == 0)
                if (inherits(item, "Image"))
                    return(is.null(item$state))
                if (inherits(item, "Array"))
                    return(!any(vapply(item$items, function(x) isTRUE(x$visible) && !empty(x), logical(1))))
                if (inherits(item, "Html") || inherits(item, "Preformatted") || inherits(item, "Text")) {
                    content <- item$content
                    return(is.null(content) || !nzchar(paste(content, collapse = "")))
                }
                FALSE
            }
            hidden <- function(name) {
                item <- tryCatch(res[[name]], error = function(e) NULL)
                is.null(item) || !isTRUE(item$visible)
            }
            for (item in res$items) {
                if (inherits(item, "Notice") || identical(item$name, "status") || !isTRUE(item$visible))
                    next
                if (item$name %in% names(.IS_GUIDE_OF))
                    next
                if (empty(item))
                    item$setVisible(FALSE)
            }
            # The guide of the choices follows the items: without them there are no choices.
            # ES: La guía de las elecciones sigue a los ítems: sin ellos no hay elecciones.
            if (hidden("sim") && hidden("scenStems"))
                res$choicesGuide$setVisible(FALSE)
            for (g in names(.IS_GUIDE_OF)) {
                item <- tryCatch(res[[g]], error = function(e) NULL)
                if (!is.null(item) && isTRUE(item$visible) &&
                    (empty(item) || all(vapply(.IS_GUIDE_OF[[g]], hidden, logical(1)))))
                    item$setVisible(FALSE)
            }
            invisible(NULL)
        },

        # Step 0 of .run(): the link between the variables of the factor boxes and the
        # texts of the editor, the declared polarity and their notices. Returns
        # list(vars, linked, problem, pol).
        # ES: Paso 0 de .run(): el vínculo entre las variables y los textos, la polaridad
        # declarada y sus avisos.
        .linkTexts = function(.) {
            # 0. Link between the variables of the "Items" box and the texts of the
            #    editor. It is shown even before the model is ready.
            # ES: Vínculo entre las variables de la caja «Items» y los textos del
            # editor. Se muestra incluso antes de que el modelo esté listo.
            vars    <- .is_factor_variables(self$options$factors)
            linked  <- .is_link_items(self$options$itemsText, vars, .("Item %d"))
            problem <- if (length(linked$problems) > 0) .is_link_message(linked$problems, .) else ""
            pol     <- private$.polarity(linked$items)
            private$.showRevColumns(any(pol$rev))
            private$.fillLink(linked, problem, ., rev = pol$rev)
            # Declared names that are not items are ignored, with a notice that says how to
            # write them (only when the link of the texts has no problem of its own).
            # ES: Los nombres declarados que no son ítems se ignoran, con un aviso que dice
            # cómo escribirlos (solo si el vínculo de los textos no tiene un problema propio).
            if (length(pol$ignored) > 0 && !nzchar(problem))
                .is_insert_notices(self$results, self$options,
                                   sprintf(.("These items were chosen as negatively worded but are no longer items of the analysis, so they were ignored: %s. Take them out of Negatively Worded Items."),
                                           paste(pol$ignored, collapse = ", ")), tag = "islRev")
            # Without variables only the lines with a name can be chosen as negatively
            # worded; when some lines have one and others not, the format is probably
            # wrong, so the lines without a name are pointed out.
            # ES: Sin variables solo las líneas con nombre se pueden elegir como redactadas
            # en negativo; si unas tienen nombre y otras no, el formato probablemente está
            # mal, así que se señalan las líneas sin nombre.
            if (length(vars) == 0 && !nzchar(problem)) {
                parsed <- .is_parse_items(self$options$itemsText)
                unnamed <- which(!parsed$named)
                if (length(unnamed) > 0 && any(parsed$named))
                    .is_insert_notices(self$results, self$options,
                                       sprintf(.("Lines %s of the item texts have no name, so they are not offered in the list of negatively worded items. Write each line as \"name: text\" (for example \"A1: I am the life of the party.\")."),
                                               paste(utils::head(unnamed, 20), collapse = ", ")), tag = "islNoName")
            }
            list(vars = vars, linked = linked, problem = problem, pol = pol)
        },

        # Steps 3b and 4 of .run(): the construct definitions, their facets and the
        # general definitions are embedded with the items in the same call of the model,
        # but kept apart. Returns the texts and the matrices: S (items), D (items by
        # definitions), DD, Fc (facets by items), G, GD and Fg (general definitions).
        # ES: Pasos 3b y 4 de .run(): las definiciones, sus facetas y las definiciones
        # generales se incrustan con los ítems en la misma llamada, pero aparte.
        .embedTexts = function(model, ensured, texts, prefix, .) {
            # 3b. Construct definitions (anchors): embedded with the items in the same call
            #     of the model, but kept apart: S is the matrix of the items only, and D the
            #     cosines of the items with the definitions.
            # ES: Definiciones de constructo (anclas): se incrustan con los ítems en la misma
            #     llamada al modelo, pero se mantienen aparte: S es la matriz de los ítems
            #     solamente, y D los cosenos de los ítems con las definiciones.
            defs <- private$.definitions(texts, .)
            # The facets of the definitions (coverage) are embedded too, after them; a
            # definition that is a single facet is not embedded twice.
            # ES: Las facetas de las definiciones (cobertura) también se incrustan, después
            # de ellas; una definición que es una sola faceta no se incrusta dos veces.
            facets <- .is_definition_facets(defs)
            extra <- setdiff(unique(facets$text), defs$text)
            # The general definitions (R/hierarchy.R) and their facets go last, so the
            # texts of the first-order definitions keep their places.
            # ES: Las definiciones generales y sus facetas van al final, así los textos de
            # las definiciones de primer orden conservan su lugar.
            hier <- private$.hierarchy(., notify = TRUE)
            gens_t <- if (!is.null(hier)) hier[!is.na(hier$text), , drop = FALSE] else NULL
            gfacets <- .is_definition_facets(if (!is.null(gens_t)) data.frame(factor = gens_t$general, text = gens_t$text,
                                                                             stringsAsFactors = FALSE)
                                             else defs[0, ])
            more <- setdiff(unique(c(gens_t$text, gfacets$text)), c(defs$text, extra))
            pool <- c(defs$text, extra, more)
            all_texts <- c(texts, pool)
            n_items <- length(texts)
            only_items <- seq_len(n_items)
            only_defs <- n_items + seq_len(nrow(defs))
            only_facets <- n_items + match(facets$text, pool)
            only_gens <- n_items + match(gens_t$text, pool)
            only_gfacets <- n_items + match(gfacets$text, pool)

            # 4. Embeddings (kept in memory per texts, model and prefix).
            S_all <- private$.similarity(model, ensured$path, all_texts, prefix, .)
            S <- S_all[only_items, only_items, drop = FALSE]
            D <- if (nrow(defs) > 0) S_all[only_items, only_defs, drop = FALSE]
            DD <- if (nrow(defs) > 0) S_all[only_defs, only_defs, drop = FALSE]
            Fc <- if (nrow(facets) > 0) S_all[only_facets, only_items, drop = FALSE]
            G <- if (length(only_gens) > 0) S_all[only_items, only_gens, drop = FALSE]
            GD <- if (length(only_gens) > 0 && nrow(defs) > 0) S_all[only_gens, only_defs, drop = FALSE]
            Fg <- if (nrow(gfacets) > 0) S_all[only_gfacets, only_items, drop = FALSE]
            list(defs = defs, facets = facets, hier = hier, gens_t = gens_t, gfacets = gfacets, all_texts = all_texts, S_all = S_all, S = S, D = D, DD = DD, Fc = Fc, G = G, GD = GD, Fg = Fg)
        },

        # Step 5 of .run(): every table, plot state and text from the similarity matrix.
        # ES: Paso 5 de .run(): cada tabla, estado de gráfico y texto a partir de la matriz.
        .fillResults = function(lang, model, ensured, checked, items, vars, pol, texts, labels, prefix, em, .) {
            defs <- em$defs
            facets <- em$facets
            hier <- em$hier
            gens_t <- em$gens_t
            gfacets <- em$gfacets
            all_texts <- em$all_texts
            S_all <- em$S_all
            S <- em$S
            D <- em$D
            DD <- em$DD
            Fc <- em$Fc
            G <- em$G
            GD <- em$GD
            Fg <- em$Fg
            private$.fillSim(S, labels, .)

            # What else the matrix says (docs/DESIGN.md, additional results).
            factor <- if (length(vars) > 0)
                .is_factor_of(items$variable, self$options$factors, NA_character_)
            else rep(NA_character_, length(labels))
            # With a single factor (a scale that is not dimensional) there is no
            # within / between to compare.
            # ES: Con un solo factor (escala no dimensional) no hay dentro / entre
            # que comparar.
            factor_cmp <- if (length(unique(stats::na.omit(factor))) >= 2) factor
                          else rep(NA_character_, length(labels))
            cutoff <- .is_cutoff_value(S, self$options$cutoffType, self$options$cutoffValue)
            hc <- .is_cluster(S)

            # The polarity declared by the user (R/polarity.R): it changes how some results
            # are read, never the cosines. With nothing declared every result is as before.
            # ES: La polaridad declarada por el usuario: cambia la lectura de algunos
            # resultados, nunca los cosenos. Sin nada declarado todo queda como antes.
            rev <- pol$rev
            if (length(rev) != length(labels))
                rev <- rep(FALSE, length(labels))
            private$.fillSummary(S, labels, factor, texts, ., rev = rev, declared = pol$declared)
            private$.fillPairs(S, labels, factor_cmp, texts, cutoff, ., rev = rev)
            wb <- private$.fillWithinBetween(S, factor_cmp, ., declared = any(!is.na(factor)))
            private$.fillGroups(S, labels, cutoff, ., rev = rev)
            sfa <- if (isTRUE(self$options$showSfa)) private$.fillSfa(S, labels, factor, ., rev = rev)
            psy <- private$.fillPsychometrics(S, labels, items, factor, cutoff, .)
            # Free anchors (no item assigned to a factor): no item has an own definition,
            # and the membership judgement, which needs it, is not run.
            # ES: Anclas libres: ningún ítem tiene definición propia, y el juicio de
            # pertenencia, que la necesita, no se ejecuta.
            free <- .is_defs_free(defs)
            factor_def <- if (free) rep(NA_character_, length(labels)) else factor
            anchors <- if (nrow(defs) > 0) private$.fillAnchors(D, defs, labels, factor_def, texts, ., Fc = Fc, DD = DD, rev = rev)
            nli <- private$.fillNli(D, if (free) defs[0, ] else defs, labels, factor, texts, checked$nli_model, checked$ensured_nli, ., Fc = Fc, rev = rev)
            # Second-order definitions: the first-order construct of each item is its
            # factor or, with free definitions, the definition it lands on clearly.
            # ES: Definiciones de segundo orden: el constructo de primer orden de cada ítem
            # es su factor o, con definiciones libres, la definición en la que cae con claridad.
            construct <- if (free) { if (!is.null(anchors)) anchors$clear_nearest else rep(NA_character_, length(labels)) }
                         else factor
            own <- if (nrow(defs) > 0) D[cbind(seq_along(labels), match(construct, defs$factor))]
                   else rep(NA_real_, length(labels))
            generals <- private$.fillGenerals(hier, G, GD, DD, Fg, gfacets, defs, labels, construct, own, ., rev = rev)
            # Semantic consistency, crossed with the coverage of the facets (R/consistency.R).
            # ES: Consistencia semántica, cruzada con la cobertura de las facetas.
            cons <- if (isTRUE(self$options$showConsistency))
                private$.fillConsistency(S, labels, factor, ., Fc = Fc, facets = facets,
                                         cov = if (!is.null(anchors) && !free) anchors$coverage, rev = rev)
            .is_insert_notices(self$results, self$options, psy$warnings)

            private$.setPlotStates(S, labels, factor, cutoff, hc, all_texts, prefix, model, .,
                                   S_all = S_all, D = D, defs = defs$factor,
                                   nearest = if (free && !is.null(anchors)) anchors$clear_nearest,
                                   gens = gens_t, G = G)
            # Quick checks of the texts (duplicates, length, negations), as notes of the item summary.
            # ES: Comprobaciones rápidas de los textos, como notas del resumen de los ítems.
            checks <- .is_check_texts(texts, labels, ., rev = rev)
            for (k in seq_along(checks))
                self$results$summary$setNote(paste0("check", k), checks[k], init = FALSE)

            if (isTRUE(self$options$showRepro) || isTRUE(self$options$showMethod))
                private$.fillRepro(lang, labels, texts, factor, prefix, model, ensured, cutoff, wb, psy, defs,
                                   nli = nli, nli_model = checked$nli_model, nli_path = checked$ensured_nli$path,
                                   declared = pol$declared, gens = if (isTRUE(self$options$showGenerals)) gens_t,
                                   cons = cons)
            if (isTRUE(self$options$showKeySummary) || isTRUE(self$options$showInterpretation))
                private$.interpret(lang, model, S, labels, factor, texts, cutoff, wb, psy, sfa, anchors, nli, rev = rev,
                                   generals = generals, cons = cons)
        },

        .run = function() {

            # Whatever way the run ends (results, a missing item, an error), the results
            # with nothing to show are hidden at the end (see .hideEmpty()).
            # ES: Termine como termine la ejecución, los resultados sin nada que mostrar se
            # ocultan al final.
            on.exit(private$.hideEmpty(), add = TRUE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            private$.noteN <- 0L
            private$.dims <- list()
            private$.timing <- list()
            private$.t0 <- proc.time()[["elapsed"]]
            if (isTRUE(self$options$scenarioMode))
                return(private$.runScenarios(lang, .))

            # Every run rebuilds its tables from scratch: rows that jamovi restored from
            # an earlier run (options that do not clear a table) must not be added twice.
            # ES: Cada ejecución reconstruye sus tablas desde cero: las filas que jamovi
            # restauró de una ejecución anterior no deben añadirse dos veces.
            # The rows that .init() built from the options (summary and agreement by item)
            # stay until the calculation goes ahead, so that the items are shown before it.
            # ES: Las filas que .init() construyó con las opciones (resumen y acuerdo por
            # ítem) se quedan hasta que el cálculo sigue, para que los ítems se vean antes.
            for (nm in c("status", "link", "pairs", "withinBetween", "groups",
                         "residualFit", "residualLink", "residualPairs", "dif",
                         "sfaFit", "sfaEigen", "sfaLoadings", "sfaCongruence", "sfaOmega"))
                self$results[[nm]]$deleteRows()

            model <- .is_model(self$options$model)

            # 0. Link between the variables and the texts (.linkTexts()).
            # ES: Vínculo entre las variables y los textos.
            lk      <- private$.linkTexts(.)
            vars    <- lk$vars
            linked  <- lk$linked
            problem <- lk$problem
            pol     <- lk$pol

            # 1. Check the included model (its SHA-256, before its first use).
            # ES: Comprobar el modelo incluido (su SHA-256, antes de su primer uso).
            checked <- private$.checkModels(model, .)
            if (!checked$ok)
                return()
            ensured <- checked$ensured

            # 2. The button starts the calculation (see .readyWithoutButton()).
            # ES: El botón inicia el cálculo (ver .readyWithoutButton()).
            if (!isTRUE(self$options$run) && !private$.readyWithoutButton(model, linked, problem, .))
                return()

            self$results$summary$deleteRows()

            # 3. Item texts, linked to the variables (Category A when the link is
            #    incomplete: the message says exactly what is missing).
            if (nzchar(problem))
                jmvcore::reject(problem, code = "link_problem")
            items <- linked$items
            if (nrow(items) < 2)
                jmvcore::reject(.("Write at least two items in the editor, one per line, as \"name: text\"."),
                                code = "few_texts")
            texts  <- items$text
            labels <- make.unique(items$variable, sep = "_")
            prefix <- if (nzchar(self$options$prefix)) self$options$prefix else model$prefix
            if (anyDuplicated(items$variable) > 0)
                private$.note(.("Repeated identifiers were made unique."))
            # Texts pasted twice under two names, and factor boxes with the same name or
            # none: the analysis goes on, but the user is told before reading anything,
            # because a copy gives a cosine of 1 that looks like a finding.
            # ES: Textos pegados dos veces con dos nombres, y cajas de factor con el mismo
            # nombre o sin nombre: el análisis sigue, pero se avisa antes de leer nada,
            # porque una copia da un coseno de 1 que parece un hallazgo.
            private$.copies <- .is_copies(texts, labels)
            private$.textNotices(private$.copies, length(vars) > 0, texts, labels, .)

            # 3b-4. Definitions, facets and general definitions, embedded with the items
            #       in one call of the model (.embedTexts()).
            # ES: Definiciones, facetas y definiciones generales, incrustadas con los ítems
            #     en una llamada al modelo.
            em <- private$.embedTexts(model, ensured, texts, prefix, .)

            # 5. Tables, plots and texts (.fillResults()).
            # ES: Tablas, gráficos y textos.
            private$.fillResults(lang, model, ensured, checked, items, vars, pol, texts, labels, prefix, em, .)

        },

        # ---------------------------------------------------------------------
        # Scenario mode (R/scenarios.R). The item texts are read as scenario blocks; the
        # tables of the items are hidden (jamovi/semsim.r.yaml) and four tables of their
        # own are filled: the scenarios, the response options, the order and balance of
        # the options, and the similarity between them.
        # ES: Modo escenario. Los textos se leen como bloques de escenario; las tablas de
        # los ítems se ocultan y se llenan cuatro tablas propias.
        # ---------------------------------------------------------------------

        # The scenarios of the editor, linked to the variables of the factor boxes when
        # there are any (with the rules of the items: by name, or by position for the
        # scenarios without an identifier). Returns list(scen, notes, linked, problem,
        # factor_of): `factor_of` is the factor box of each scenario (NULL without
        # variables).
        # ES: Los escenarios del editor, vinculados a las variables de las cajas cuando las
        # hay (con las reglas de los ítems).
        .scenRead = function(.) {
            p <- .is_parse_scenarios(self$options$itemsText, .("S%d"))
            scen <- p$scen
            vars <- .is_factor_variables(self$options$factors)
            out <- list(scen = scen, notes = p$notes, linked = NULL, problem = "", factor_of = NULL)
            if (length(scen) == 0)
                return(out)
            stems <- vapply(scen, function(s) s$stem, character(1))
            ids <- vapply(scen, function(s) s$id, character(1))
            if (length(vars) == 0) {
                out$linked <- list(items = data.frame(variable = ids, text = stems,
                                                      how = rep("id", length(ids)), stringsAsFactors = FALSE))
                return(out)
            }
            lk <- .is_link_items(.is_scen_link_text(scen), vars, "#%d")
            if (length(lk$problems) > 0) {
                out$problem <- .is_link_message(lk$problems, .)
                return(out)
            }
            k <- as.integer(sub("^#", "", lk$items$text))
            pos <- match(seq_along(scen), k)
            out$linked <- list(items = data.frame(variable = lk$items$variable[pos], text = stems,
                                                  how = lk$items$how[pos], stringsAsFactors = FALSE))
            out$factor_of <- .is_factor_of(out$linked$items$variable, self$options$factors, NA_character_)
            out
        },

        # The factors declared in Semantic factors as the boxes name them (before they are
        # checked against the definitions), and the link table filled with them. NULL
        # when the factor boxes have variables or nothing is declared.
        # ES: Los factores declarados tal como los nombran las cajas, y la tabla de vínculo
        # llenada con ellos.
        .scenLinkRaw = function(r, .) {
            decl <- NULL
            if (is.null(r$factor_of)) {
                labels <- vapply(self$options$scenFactors, function(b) {
                    if (is.null(b$label) || length(b$label) == 0) "" else trimws(as.character(b$label[1]))
                }, character(1))
                decl <- .is_scen_declared(self$options$scenFactors,
                                          vapply(r$scen, function(s) s$id, character(1)), labels)
            }
            ids_all <- vapply(r$scen, function(s) s$id, character(1))
            private$.fillLink(r$linked, r$problem, ., factor = if (!is.null(decl) && !is.null(r$linked$items))
                private$.scenLinkFactor(r$linked$items$variable, stats::setNames(decl$sets, ids_all), .))
            decl
        },

        .initScenarios = function(.) {
            o <- self$options
            if (isTRUE(o$showGuides)) {
                label <- .("Guide: %s")
                g <- .is_guide_text("intro", .)
                .is_set_guide(self$results$intro, g$title, g$items, label = label)
                g <- .is_guide_text("scenario", .)
                .is_set_guide(self$results$guideScenario, g$title, g$items, label = label)
            }
            r <- tryCatch(private$.scenRead(.), error = function(e) NULL)
            if (is.null(r) || length(r$scen) == 0)
                return()
            if (nzchar(r$problem)) {
                private$.fillLink(r$linked, r$problem, .)
                return()
            }
            tb <- self$results$scenStems
            # The factors declared in Semantic factors, as the boxes name them (the
            # run checks them against the definitions).
            # ES: Los factores declarados, tal como los nombran las cajas.
            decl <- private$.scenLinkRaw(r, .)
            for (j in seq_along(r$scen)) {
                s <- r$scen[[j]]
                if (isTRUE(s$stop))
                    next
                f <- if (!is.null(r$factor_of)) r$factor_of[j]
                     else if (!is.null(decl) && length(decl$sets[[j]]) > 0) paste(decl$sets[[j]], collapse = ", ")
                     else NA_character_
                tb$addRow(rowKey = s$id, values = list(id = s$id, factor = if (is.na(f)) "" else f,
                                                       words = .is_word_count(s$stem),
                                                       options = nrow(s$options)))
            }
        },

        .runScenarios = function(lang, .) {
            res <- self$results
            o <- self$options
            for (nm in c("status", "link", "scenStems", "scenOptions", "scenOrder", "scenPairs"))
                res[[nm]]$deleteRows()
            model <- .is_model(o$model)
            r <- private$.scenRead(.)
            scen <- r$scen
            if (nzchar(r$problem)) private$.fillLink(r$linked, r$problem, .) else private$.scenLinkRaw(r, .)

            notes <- .is_scen_notes_text(r$notes, .)
            if (length(o$negItems) > 0)
                notes <- c(notes, .("Negatively worded items do not apply to situational judgement items, so that list is ignored: the level of each option is declared in brackets."))
            if (isTRUE(o$nli))
                notes <- c(notes, .("The membership judgement (NLI) does not apply to situational judgement items and is not run."))
            if (any(c(isTRUE(o$showResiduals), isTRUE(o$showDif), isTRUE(o$showFittedDiagram),
                      isTRUE(o$showSimResidual), isTRUE(o$showSfa))))
                notes <- c(notes, .("The psychometric link and the semantic factor analysis do not apply to situational judgement items: without response data the results describe the content of the texts."))

            # The model is checked first, as in item mode.
            # ES: El modelo se comprueba primero, como en modo ítem.
            ensured <- .is_ensure_model(model, checkpoint = function() private$.checkpoint(),
                                        note = function(text) private$.note(text), . = .)
            private$.setStatus(model, .is_status_text(ensured$code, .), ensured$path, 1)
            if (!ensured$code %in% c("ready", "verified")) {
                .is_insert_notices(res, o, notes, tag = "islScen")
                return()
            }

            if (length(scen) == 0) {
                if (isTRUE(o$run))
                    jmvcore::reject(.("Write at least one scenario in the editor: an identifier on its first line, SCENARIO: with the scenario, and its response options as \"A [low]: text\"."),
                                    code = "no_scenarios")
                return()
            }
            if (nzchar(r$problem)) {
                .is_insert_notices(res, o, notes, tag = "islScen")
                if (isTRUE(o$run))
                    jmvcore::reject(r$problem, code = "link_problem")
                return()
            }
            keep <- !vapply(scen, function(s) isTRUE(s$stop), logical(1))
            active <- scen[keep]
            factor_of <- if (!is.null(r$factor_of)) r$factor_of[keep] else NULL
            if (length(active) == 0) {
                .is_insert_notices(res, o, notes, tag = "islScen")
                return()
            }
            long <- unlist(lapply(active, function(s) {
                w <- .is_word_count(c(s$stem, s$options$text))
                c(if (w[1] > .is_max_words) s$id,
                  if (length(w) > 1) paste(s$id, s$options$letter)[w[-1] > .is_max_words])
            }))
            if (length(long) > 0)
                notes <- c(notes, sprintf(.("These texts are longer than the model can read (more than %d words): %s. The model reads only about the first 512 tokens of a text and leaves out the rest."),
                                          .is_max_words, paste(utils::head(long, 20), collapse = ", ")))

            # Definitions: the domain anchor is taken out first; one factor box with
            # scenarios keeps its link (other names are reported as unknown).
            # ES: Definiciones: primero se saca el ancla de dominio; una sola caja con
            # escenarios conserva su vínculo.
            dom <- .is_split_domain(private$.defsText())
            if (isTRUE(dom$repeated))
                notes <- c(notes, .("There is more than one Domain line in the definitions: the first one is used."))
            if (isTRUE(dom$empty))
                notes <- c(notes, .("The Domain line of the definitions has no text, so there is no domain saturation."))
            stems <- vapply(active, function(s) s$stem, character(1))
            defs <- private$.definitions(stems, ., x = dom$text, single_free = FALSE)
            facets <- .is_definition_facets(defs)
            # General constructs (R/hierarchy.R): "general > construct, construct:
            # definition", over the principal constructs (the factor boxes or the
            # definitions). Each scenario and option is compared with the general of its
            # principal construct.
            # ES: Constructos generales: «general > constructo, constructo: definición»,
            # sobre los constructos principales. Cada escenario y opción se compara con el
            # general de su constructo principal.
            # Factors declared without data (Semantic factors): each scenario takes
            # the definitions of the boxes it is in. With variables in the factor boxes the
            # boxes of the variables say the factor and the declarations are ignored.
            # ES: Factores declarados sin datos: cada escenario toma las definiciones de las
            # cajas en que está. Con variables en las cajas de factores, mandan esas cajas.
            ids <- vapply(active, function(s) s$id, character(1))
            decl <- NULL
            if (!is.null(factor_of)) {
                if (!is.null(.is_scen_declared(o$scenFactors, ids, defs$factor)))
                    notes <- c(notes, .("The factors of the scenarios are taken from the variables in the factor boxes, so the boxes of Semantic factors are ignored."))
            } else {
                decl <- .is_scen_declared(o$scenFactors, ids, defs$factor)
                notes <- c(notes, .is_scen_declared_message(decl, .))
                if (!is.null(decl) && !is.null(r$linked$items)) {
                    lf <- private$.scenLinkFactor(r$linked$items$variable, stats::setNames(decl$sets, ids), .)
                    for (i in seq_along(lf))
                        res$link$setRow(rowNo = i, values = list(factor = if (nzchar(lf[i])) lf[i] else .("(none)")))
                }
            }
            sg <- NULL
            notes <- c(notes, .is_join_message(.is_join_generals(o$definitionsText, o$generalsText)$bad, .))
            hg <- .is_split_hierarchy(dom$text)$gens
            if (nrow(hg) > 0) {
                chk <- .is_check_hierarchy(hg, unique(c(defs$factor, .is_box_labels(o$factors))))
                if (length(chk$problems) > 0)
                    notes <- c(notes, .is_hierarchy_message(chk$problems, FALSE, .))
                else {
                    no_text <- chk$gens$general[is.na(chk$gens$text)]
                    if (length(no_text) > 0)
                        notes <- c(notes, sprintf(.("These general constructs have no definition, so the scenarios are not compared with them: %s."),
                                                  paste(no_text, collapse = ", ")))
                    sg <- chk$gens[!is.na(chk$gens$text), , drop = FALSE]
                    if (nrow(sg) == 0 || !isTRUE(o$showGenerals))
                        sg <- NULL
                }
            }
            .is_insert_notices(res, o, notes, tag = "islScen")

            tx <- .is_scen_texts(active, defs, facets, dom$domain)
            if (!is.null(sg)) {
                tx$at$gen <- length(tx$texts) + seq_len(nrow(sg))
                tx$texts <- c(tx$texts, sg$text)
            }
            prefix <- if (nzchar(o$prefix)) o$prefix else model$prefix
            key <- .is_sim_key(tx$texts, model, prefix)
            if (!isTRUE(o$run) && is.null(private$.savedMatrices()[[key]])) {
                .is_insert_notices(res, o,
                                   paste(.("The results are not calculated yet."),
                                         .("The scenario texts or the model are new: press \"Activate calculations\" to run the model.")),
                                   tag = "islPress", type = jmvcore::NoticeType$INFO)
                return()
            }
            C <- private$.similarity(model, ensured$path, tx$texts, prefix, .)
            res$status$setState(list(mats = stats::setNames(list(C), key),
                                     dims = private$.dims[intersect(key, names(private$.dims))]))

            box_labels <- .is_box_labels(o$factors)
            own <- if (!is.null(decl)) decl$sets
                   else .is_scen_principal(length(active), factor_of, defs, box_labels)
            fit <- .is_scen_fit(active, C, tx$at, defs, facets, own)
            own <- fit$principal
            if (!is.null(sg) && !is.null(fit$stems)) {
                gfit <- .is_scen_general(C, tx$at, sg, own, fit$stems, fit$options)
                fit$stems <- gfit$stems
                fit$options <- gfit$options
                fit$generals <- sg
            }
            private$.fillScenarios(fit, defs, own, !is.na(dom$domain), .)

            if (isTRUE(o$showKeySummary)) {
                f <- .is_scen_findings(fit, ., order = isTRUE(o$scenCheckOrder))
                res$keySummary$setContent(.is_md_section(.("Key findings"), f, .("Nothing to report.")))
            }
            if (isTRUE(o$showRepro) || isTRUE(o$showMethod)) {
                version <- function(pkg) tryCatch(as.character(utils::packageVersion(pkg)), error = function(e) "?")
                dim <- private$.dims[[key]]
                method <- .is_scen_method_text(., list(
                    n = length(active), n_options = sum(vapply(active, function(s) nrow(s$options), integer(1))),
                    model = model$name, dim = if (!is.na(model$dim)) model$dim else if (is.null(dim)) NA_integer_ else dim,
                    edgemodelr = version("edgemodelr"), prefix = prefix, n_defs = nrow(defs),
                    domain = !is.na(dom$domain), order = isTRUE(o$scenCheckOrder)))
                res$method$setContent(.is_md_escape(method))
                res$reproducibility$setContent(.is_repro_text(lang,
                    .is_timing_text(., private$.timing, proc.time()[["elapsed"]] - private$.t0)))
                res$reproducibilityCode$setContent(paste(.is_scen_repro_code(active, defs, dom$domain,
                    .is_code_path(ensured$path), prefix, model$sha256, order = isTRUE(o$scenCheckOrder),
                    gens = sg), collapse = "\n"))
            }
        },

        # The four tables of scenario mode, from .is_scen_fit().
        # ES: Las cuatro tablas del modo escenario.
        .fillScenarios = function(fit, defs, own, has_domain, .) {
            res <- self$results
            o <- self$options
            check <- isTRUE(o$scenCheckOrder)
            st <- fit$stems
            tb <- res$scenStems
            tb$getColumn("domain")$setVisible(has_domain)
            tb$getColumn("saturation")$setVisible(has_domain)
            for (i in seq_len(nrow(st)))
                tb$addRow(rowKey = st$id[i], values = list(
                    id = st$id[i], factor = st$factor[i], words = st$words[i], options = st$options[i],
                    own = st$own[i], nearest = if (is.na(st$nearest[i])) "" else st$nearest[i],
                    nearestSim = st$nearestSim[i], margin = st$margin[i],
                    domain = st$domain[i], saturation = st$saturation[i],
                    general = if (is.null(st$general) || is.na(st$general[i])) "" else st$general[i],
                    genSim = if (is.null(st$genSim)) NA_real_ else st$genSim[i],
                    genDiff = if (is.null(st$genDiff)) NA_real_ else st$genDiff[i]))
            has_gen <- !is.null(fit$generals)
            for (nm in c("general", "genSim", "genDiff"))
                tb$getColumn(nm)$setVisible(has_gen)
            res$scenOptions$getColumn("genSim")$setVisible(has_gen)
            if (has_gen) {
                cl <- st$id[st$closer %in% TRUE]
                tb$setNote("general", if (length(cl) > 0)
                    sprintf(.("Closer to the definition of their general construct than to the definition of their principal construct: %s. The scenario may be written in terms too broad for its construct. This is a reading of content: being closer to the general does not show a hierarchical structure in the answers."),
                            paste(cl, collapse = ", "))
                    else if (any(!is.na(st$genDiff)))
                        .("Every scenario is closer to the definition of its principal construct than to the definition of its general construct.")
                    else .("No scenario has a principal construct with a definition under a general construct, so none is compared with a general definition."),
                    init = FALSE)
            }
            if (nrow(defs) == 0)
                tb$setNote("defs", .("Without construct definitions the scenarios and options are compared only with each other."), init = FALSE)
            else if (all(is.na(own)))
                tb$setNote("own", .("No scenario has a principal construct with a definition: drag each scenario to its factor in Semantic factors (or, with data, name each factor box as a definition), so that the own definition and the contamination of the options can be computed."), init = FALSE)
            away <- st$id[.is_scen_away(st)]
            if (length(away) > 0)
                tb$setNote("away", sprintf(.("Closer to another definition than to their principal construct: %s."), paste(away, collapse = ", ")), init = FALSE)
            if (has_domain) {
                sat <- st$id[!is.na(st$saturation) & st$saturation > 0]
                tb$setNote("domain", if (length(sat) > 0)
                    sprintf(.("Closer to the domain than to the construct (domain saturation): %s. The scenario may speak more of the setting than of what it asks."), paste(sat, collapse = ", "))
                    else .("No scenario is closer to the domain than to its construct."), init = FALSE)
            }

            op <- fit$options
            tb <- res$scenOptions
            if (!is.null(op)) {
                for (i in seq_len(nrow(op)))
                    tb$addRow(rowKey = i, values = list(
                        id = op$id[i], letter = op$letter[i], level = op$level[i], words = op$words[i],
                        own = op$own[i], facet = if (is.na(op$facet[i])) "" else op$facet[i],
                        facetSim = op$facetSim[i], other = if (is.na(op$other[i])) "" else op$other[i],
                        otherSim = op$otherSim[i], contrast = op$contrast[i], text = op$text[i],
                        genSim = if (is.null(op$genSim)) NA_real_ else op$genSim[i]))
                gcl <- if (!is.null(op$closer)) op[op$closer %in% TRUE, , drop = FALSE] else op[0, ]
                if (nrow(gcl) > 0)
                    tb$setNote("general", sprintf(.("Options closer to the definition of their general construct than to the definition of their principal construct: %s."),
                                                  paste0(gcl$id, " ", gcl$letter, collapse = ", ")), init = FALSE)
                cont <- op[op$contaminated, , drop = FALSE]
                if (nrow(cont) > 0)
                    tb$setNote("cont", sprintf(.("Closer to another construct than to their own (possible contamination): %s."),
                                               paste0(cont$id, " ", cont$letter, " (", cont$other, ")", collapse = ", ")), init = FALSE)
                if (any(!is.na(op$facet)))
                    tb$setNote("facet", .("Closest facet: the number of the facet inside the definition of the principal construct (sentences, and parts separated by semicolons)."), init = FALSE)
                if (check)
                    private$.helpNote(tb, "contrast", .("Pole contrast: mean cosine with the other options of the highest declared level minus mean cosine with the other options of the lowest. An option alone at an extreme level defines that pole and has no contrast."))
            }

            or <- fit$order
            tb <- res$scenOrder
            if (!is.null(or)) {
                for (i in seq_len(nrow(or)))
                    tb$addRow(rowKey = or$id[i], values = list(
                        id = or$id[i], n = or$n[i], nLevel = or$nLevel[i], rho = or$rho[i],
                        order = .is_scen_order_text(or[i, ], .), wordsMin = or$wordsMin[i],
                        wordsMax = or$wordsMax[i], facetRange = or$facetRange[i],
                        balance = .is_scen_balance_text(or[i, ], .)))
                if (check) {
                    judged <- or[is.na(or$why), , drop = FALSE]
                    if (nrow(judged) > 0) {
                        ok <- sum(!nzchar(judged$wrong))
                        tb$setNote("agg", sprintf(.("Order coherent with the declared levels in %d of %d scenarios checked (%.0f %%). This is coherence of content, not evidence of validity or of the real level of an option."),
                                                  ok, nrow(judged), 100 * ok / nrow(judged)), init = FALSE)
                    }
                    few <- judged[judged$nRho < .is_scen_min_rho, , drop = FALSE]
                    if (nrow(few) > 0)
                        tb$setNote("few", sprintf(.("With fewer than %d options with a pole contrast Spearman is not computed and only the coherence of the order is said (%s: %s possible orders of the declared levels)."),
                                                  .is_scen_min_rho, paste(few$id, collapse = ", "),
                                                  paste(format(few$orders, big.mark = ","), collapse = ", ")), init = FALSE)
                    close <- or[!is.na(or$why) & or$why == "close", , drop = FALSE]
                    if (nrow(close) > 0)
                        tb$setNote("close", sprintf(.("In %s options of different level are almost the same text (cosine of %.2f or more): the module cannot tell their levels apart there."),
                                                    paste(close$id, collapse = ", "), .is_scen_same_cut), init = FALSE)
                } else {
                    tb$setNote("off", .("The order of the options against the declared levels is not checked (option off: in the validation of the module it did not recover the declared level better than chance)."), init = FALSE)
                }
                if (any(or$longer | or$facets))
                    tb$setNote("bal", sprintf(.("Unbalanced elaboration: the longest option has %s or more times the words of the shortest, or the closeness of the options to the facets differs by %.2f or more."),
                                              format(.is_scen_words_ratio), .is_scen_facet_gap), init = FALSE)
            }

            pr <- fit$pairs
            tb <- res$scenPairs
            if (!is.null(pr)) {
                for (i in seq_len(nrow(pr)))
                    tb$addRow(rowKey = i, values = list(id = pr$id[i], a = pr$a[i], b = pr$b[i],
                                                        similarity = pr$similarity[i],
                                                        note = if (isTRUE(pr$same[i])) .("Same text") else ""))
            }
        },

        # Check the included model (its SHA-256 before its first use); it has its row in
        # the status table. `ok` is FALSE when the model is not ready, and then the run stops
        # there.
        # ES: Comprobar el modelo incluido (su SHA-256 antes de su primer uso); tiene su
        # fila en la tabla de estado. `ok` es FALSE si el modelo no está listo, y entonces la
        # ejecución se detiene ahí.
        .checkModels = function(model, .) {
            ensured <- .is_ensure_model(
                model,
                checkpoint     = function() private$.checkpoint(),
                note           = function(text) private$.note(text),
                . = .)
            private$.setStatus(model, .is_status_text(ensured$code, .), ensured$path, 1)
            # The NLI model (membership judgement), only when its option is on and there
            # are definitions; a model that is not ready does not stop the other results.
            # ES: El modelo NLI, solo con su opción activada y con definiciones; si no está
            # listo, no detiene los demás resultados.
            nli_model <- NULL; ensured_nli <- NULL
            if (isTRUE(self$options$nli) && length(.is_lines(private$.defsText())) > 0 &&
                !isTRUE(.is_resolve_definitions(private$.defsText(), self$options$factors)$free)) {
                nli_model <- .is_nli_model(self$options$nliModel)
                ensured_nli <- .is_ensure_model(
                    nli_model,
                    checkpoint     = function() private$.checkpoint(),
                    note           = function(text) private$.note(text),
                    . = .)
                private$.setStatus(nli_model, .is_status_text(ensured_nli$code, .), ensured_nli$path, 2)
            }
            list(ok = ensured$code %in% c("ready", "verified"), ensured = ensured,
                 nli_model = nli_model, ensured_nli = ensured_nli)
        },

        # Without the button, the results are still shown when every embedding they need is
        # already in memory (the texts and the models did not change): then only options that
        # do not call a model changed (cutoff, psychometric link...) and recalculating
        # is instantaneous. Otherwise a notice asks for the button and the run stops.
        # ES: Sin el botón, los resultados se muestran igual si todas las incrustaciones
        # necesarias ya están en memoria (no cambiaron los textos ni los modelos): entonces
        # solo cambiaron opciones que no llaman a un modelo y recalcular es instantáneo. Si
        # no, un aviso pide el botón y la ejecución se detiene.
        .readyWithoutButton = function(model, linked, problem, .) {
            # Matrices saved with the file (state of the model status table): they let a reopened
            # file show its results without pressing the button. They hold numbers only,
            # never the texts.
            # ES: Matrices guardadas con el archivo (estado de la tabla de estado del modelo): permiten
            # que un archivo reabierto muestre sus resultados sin pulsar el botón. Solo
            # contienen números, nunca los textos.
            saved <- private$.savedMatrices()
            ready <- !nzchar(problem) && nrow(linked$items) >= 2
            if (ready) {
                t0_texts <- c(linked$items$text,
                              .is_resolve_definitions(private$.defsText(), self$options$factors,
                                                      .("Definition %d"))$defs$text)
                p0 <- if (nzchar(self$options$prefix)) self$options$prefix else model$prefix
                ready <- !is.null(saved[[.is_sim_key(t0_texts, model, p0)]])
            }
            if (!ready) {
                # The state of the results, as a jamovi notice (it follows the theme).
                # ES: El estado de los resultados, como aviso de jamovi (sigue el tema).
                if (!nzchar(problem) && nrow(linked$items) >= 2)
                    .is_insert_notices(self$results, self$options,
                                       paste(.("The results are not calculated yet."),
                                             .("The item texts or the model are new: press \"Activate calculations\" to run the model. Until then the tables below show the items without values.")),
                                       tag = "islPress", type = jmvcore::NoticeType$INFO)
            }
            ready
        },

        # The values of the similarity matrix table (its rows and columns come from
        # .prepareSim()).
        # ES: Los valores de la tabla de la matriz de similitud.
        .fillSim = function(S, labels, .) {
            private$.prepareSim(labels)
            sim <- self$results$sim
            shown <- seq_len(min(length(labels), max(2L, self$options$maxMatrix)))
            for (i in shown) {
                vals <- as.list(S[i, shown])
                names(vals) <- paste0("c", shown)
                sim$setRow(rowKey = i, values = vals)
            }
            if (length(shown) < length(labels))
                sim$setNote("cut", sprintf(.("The table shows the first %d of the %d items; the other results use all the items."), length(shown), length(labels)), init = FALSE)
        },

        # The states that the graphics draw from (small pieces only, so that exports work).
        # ES: Los estados de los que dibujan los gráficos (solo piezas pequeñas).
        .setPlotStates = function(S, labels, factor, cutoff, hc, texts, prefix, model, .,
                                  S_all = S, D = NULL, defs = character(), nearest = NULL,
                                  gens = NULL, G = NULL) {
            order <- if (isTRUE(self$options$orderByClusters) && !is.null(hc)) hc$order
                     else seq_along(labels)
            # The cache keeps the whole matrix of the texts that were embedded (items and
            # definitions), under the key of those texts.
            # ES: La caché guarda la matriz completa de los textos incrustados (ítems y
            # definiciones), con la clave de esos textos.
            mats <- stats::setNames(list(S_all), .is_sim_key(texts, model, prefix))
            self$results$status$setState(list(mats = mats,
                                              dims = private$.dims[intersect(names(mats), names(private$.dims))]))
            self$results$heatmap$setState(list(S = S, labels = labels, order = order))
            if (!is.null(hc))
                self$results$dendrogram$setState(.is_dendro_segments(hc, labels))
            anchors <- isTRUE(self$options$showAnchors) && !is.null(D) && length(defs) > 0
            # The general constructs with a definition are drawn above the anchors of their
            # constructs (R/hierarchy.R).
            # ES: Los constructos generales con definición se dibujan por encima de las
            # anclas de sus constructos.
            gen_on <- isTRUE(self$options$showAnchors) && isTRUE(self$options$showGenerals) &&
                !is.null(G) && !is.null(gens) && nrow(gens) > 0
            self$results$semNetwork$setState(list(
                S = S, labels = labels, factor = factor, cutoff = cutoff,
                D = if (anchors) D, defs = if (anchors) defs,
                nearest = if (anchors) nearest,
                G = if (gen_on) G, gens = if (gen_on) list(general = gens$general, members = gens$members)))

            # One network for each factor (needs two or more factors, and three items
            # in a factor for a network of its own).
            # ES: Una red por factor (necesita dos o más factores, y tres ítems en un
            # factor para tener red propia).
            arr <- self$results$semNetworkFactors
            arr$clear()
            levels_f <- unique(stats::na.omit(factor))
            if (length(levels_f) >= 2)
                for (f in levels_f) {
                    idx <- which(factor == f)
                    if (length(idx) < 3)
                        next
                    arr$addItem(key = f)
                    item <- arr$get(key = f)
                    item$setTitle(sprintf(.("Network of the factor %s"), f))
                    own <- if (anchors) match(f, defs) else NA
                    item$setState(list(S = S[idx, idx, drop = FALSE], labels = labels[idx],
                                       factor = factor[idx], cutoff = cutoff, only = f,
                                       D = if (!is.na(own)) D[idx, own, drop = FALSE],
                                       defs = if (!is.na(own)) f))
                }

        },

        # Cosine matrix of the texts with one model; kept in memory per texts, model
        # and prefix.
        # ES: Matriz coseno de los textos con un modelo; se guarda en memoria por
        # textos, modelo y prefijo.
        .similarity = function(model, path, texts, prefix, .) {
            key <- .is_sim_key(texts, model, prefix)
            cached <- private$.savedMatrices()[[key]]
            if (!is.null(cached)) {
                dim <- private$.savedDims()[[key]]
                if (!is.null(dim))
                    private$.dims[[key]] <- dim
                private$.timing[[model$name]] <- list(reused = TRUE, n = length(texts))
                return(cached)
            }
            emb <- .is_embed(path, texts, prefix, checkpoint = function() private$.checkpoint())
            private$.dims[[key]] <- ncol(emb$E)
            private$.timing[[model$name]] <- list(reused = FALSE, n = length(texts), dim = ncol(emb$E),
                                                  loaded = emb$loaded, load = emb$seconds_load,
                                                  embed = emb$seconds_embed)
            .is_cosine(emb$E)
        },

        # The similarity matrices kept in the state of the model status table (by texts,
        # model and prefix): jamovi keeps that state while none of the options of its
        # clearWith (model, prefix) change and saves it with the file, so it is the only
        # cache of the matrices. It is not kept in a plot: a plot is cleared by its display
        # options (the heat map by its order), and the button would be needed again.
        # ES: Las matrices de similitud guardadas en el estado de la tabla de estado del
        # modelo (por textos, modelo y prefijo): jamovi conserva ese estado mientras no
        # cambie ninguna opción de su clearWith (modelo, prefijo) y lo guarda con el archivo,
        # así que es la única caché de las matrices. No se guarda en un gráfico: un gráfico
        # se borra con sus opciones de presentación (el mapa de calor, con su orden), y
        # haría falta el botón otra vez.
        .savedMatrices = function() {
            saved <- tryCatch(self$results$status$state$mats, error = function(e) NULL)
            if (is.list(saved)) saved else list()
        },

        # The dimensions saved next to the matrices (by the same key).
        # ES: Las dimensiones guardadas junto a las matrices (con la misma clave).
        .savedDims = function() {
            saved <- tryCatch(self$results$status$state$dims, error = function(e) NULL)
            if (is.list(saved)) saved else list()
        },

        # Reproducibility record: versions, seeds and the equivalent R code of this run.
        # ES: Registro de reproducibilidad: versiones, semillas y código R equivalente.
        .fillRepro = function(lang, labels, texts, factor, prefix, model, ensured, cutoff, wb = NULL, psy = NULL, defs = NULL,
                              nli = NULL, nli_model = NULL, nli_path = NULL, declared = character(), gens = NULL,
                              cons = NULL) {
            . <- lang$tr
            opt <- self$options
            # The code names the files as path/to/<file>: the folder of this computer holds
            # the account name and only works here.
            # ES: El código nombra los archivos como path/to/<archivo>: la carpeta de este
            # equipo lleva el nombre de la cuenta y solo sirve aquí.
            models <- list(list(path = .is_code_path(ensured$path), prefix = prefix, sha256 = model$sha256))
            code <- .is_repro_code(labels, texts, factor, models, cutoff, as.integer(opt$seed), opt, defs,
                                   nli = if (!is.null(nli)) list(path = .is_code_path(nli_path), head = .is_code_path(nli_model$head),
                                                                 sha256 = nli_model$sha256, head_sha256 = nli_model$head_sha256,
                                                                 hyps = nli$hyps, units = nli$units),
                                   declared = declared, gens = gens, consistency = !is.null(cons))
            seeds <- c(sprintf(.("Items declared negatively worded (reversed): %s."), .is_reversed_list(declared, .)),
                       sprintf(.("Seed of the permutation tests: %d."), as.integer(opt$seed)),
                       .is_timing_text(., private$.timing, proc.time()[["elapsed"]] - private$.t0,
                                       nli = if (!is.null(nli) && isTRUE(is.finite(nli$seconds)))
                                           list(name = nli_model$name, n = nli$n_judged, seconds = nli$seconds, reused = nli$reused)))
            version <- function(pkg) tryCatch(as.character(utils::packageVersion(pkg)), error = function(e) "?")
            method <- .is_method_text(., list(
                n = length(labels), model = model$name, dim = if (!is.na(model$dim)) model$dim
                      else { d <- private$.dims[[.is_sim_key(c(texts, defs$text), model, prefix)]]; if (is.null(d)) NA_integer_ else as.integer(d) }, edgemodelr = version("edgemodelr"),
                prefix = prefix, cutoff = cutoff, cutoff_type = opt$cutoffType, cutoff_value = opt$cutoffValue,
                seed = opt$seed, wb = wb, reversed = declared,
                consistency = if (!is.null(cons)) list(factors = nrow(cons$factors), n = cons$n_center),
                cfa = if (!is.null(psy$link) && !is.null(psy$n_fit))
                    list(n = psy$n_fit, factors = psy$n_factors, scale = opt$itemScale, lavaan = version("lavaan"),
                         rho = psy$link$rho, p = psy$link$p),
                dif_group = if (!is.null(psy$dif) && !is.null(opt$groupVar) && nzchar(opt$groupVar)) opt$groupVar,
                nli = if (!is.null(nli)) list(model = nli_model$name, pairs = nli$n_judged, mode = opt$nliHypothesis, facets = as.integer(opt$nliFacets),
                                              others = as.integer(opt$nliOthers), cut = opt$nliContradiction)))
            self$results$reproducibility$setContent(.is_repro_text(lang, seeds))
            self$results$method$setContent(.is_md_escape(method))
            self$results$reproducibilityCode$setContent(paste(code, collapse = "\n"))
        },

        # The interpretation that depends on the data (R/interpretation.R): the key findings
        # and the applied interpretation, each with its own check box in Report content.
        # ES: La interpretación que depende de los datos (R/interpretation.R): los hallazgos
        # clave y la interpretación aplicada, cada uno con su casilla en Contenido del reporte.
        .interpret = function(lang, model, S, labels, factor, texts, cutoff, wb, psy, sfa, anchors = NULL, nli = NULL, rev = NULL,
                              generals = NULL, cons = NULL) {
            if (is.null(rev))
                rev <- rep(FALSE, length(labels))
            idx <- which(lower.tri(S), arr.ind = TRUE)
            sims <- S[idx]
            sm <- .is_item_summary(S, labels, factor, texts)
            r <- list(n = length(labels), model = model, sims = sims, copies = private$.copies,
                      pair = function(k) c(labels[idx[k, 2]], labels[idx[k, 1]]),
                      hi = which.max(sims), lo = which.min(sims),
                      atypical = sm$item[sm$atypical],
                      groups = if (!is.na(cutoff)) .is_redundant_groups(S, labels, cutoff, rev = rev) else list(),
                      reversed = labels[rev],
                      opposite = {
                          # The pairs of opposite direction that reach the cutoff (or the most
                          # similar pair, when it is one): similar in topic, not duplicates.
                          # ES: Los pares de sentido opuesto que alcanzan el umbral.
                          if (any(rev) && !is.na(cutoff)) {
                              k <- which(sims >= cutoff & rev[idx[, 1]] != rev[idx[, 2]])
                              vapply(k, function(x) paste(labels[idx[x, 2]], labels[idx[x, 1]], sep = " \u2013 "), "")
                          } else character()
                      },
                      top_opposite = any(rev) && rev[idx[which.max(sims), 1]] != rev[idx[which.max(sims), 2]],
                      cutoff = cutoff, cutoff_type = self$options$cutoffType,
                      cutoff_value = self$options$cutoffValue,
                      wb = wb, sfa = sfa, psy = psy,
                      anchors = if (!is.null(anchors)) list(
                          agree = anchors$agree,
                          candidates = vapply(anchors$candidates, function(i)
                              sprintf("%s (%s)", labels[i], anchors$table$other[i]), character(1)),
                          coverage = anchors$coverage, pairs = anchors$pairs,
                          cut = self$options$defPairCut, checks = anchors$checks,
                          by_direction = anchors$by_direction,
                          rev_candidates = labels[intersect(anchors$candidates, which(rev))],
                          free = isTRUE(anchors$free), counts = anchors$counts,
                          unclear = labels[anchors$unclear]),
                      nli = if (!is.null(nli)) list(
                          agree = nli$agree, n_agree = nli$n_agree, agree_emb = nli$agree_emb,
                          contradict = labels[nli$contradict], other_first = vapply(nli$other_first, function(i)
                              sprintf("%s (%s)", labels[i], nli$table$other[i]), character(1)),
                          overlap = labels[nli$overlap], cut = self$options$nliContradiction,
                          n_rev = nli$n_rev, rev_expected = labels[nli$rev_expected],
                          rev_implies = labels[nli$rev_implies], rev_both = labels[nli$rev_both]),
                      sfa_wording = if (!is.null(sfa)) sfa$wording,
                      consistency = cons,
                      generals = if (!is.null(generals)) c(generals, list(labels = labels)))
            if (isTRUE(self$options$showKeySummary))
                self$results$keySummary$setContent(.is_key_findings(lang, r))
            if (isTRUE(self$options$showInterpretation))
                self$results$interpretation$setContent(.is_applied_interpretation(lang, r))
        },

        # The columns of the items of the factor boxes, as numbers, from the data set.
        # ES: Las columnas de los ítems de las cajas de factores, como números.
        .itemData = function(vars) {
            d <- tryCatch(self$data, error = function(e) NULL)
            if (is.null(d) || !all(vars %in% names(d)))
                return(NULL)
            out <- lapply(vars, function(v) if (is.factor(d[[v]])) as.integer(d[[v]]) else as.numeric(d[[v]]))
            out <- as.data.frame(out, stringsAsFactors = FALSE)
            names(out) <- vars
            out
        },

        # The psychometric link: residual correlations of a factor model against the
        # similarity, and differential item functioning by group. Everything here
        # needs the data of the respondents; failures stay in the tables (Category B).
        # ES: El vínculo psicométrico: correlaciones residuales de un modelo factorial
        # frente a la similitud, y funcionamiento diferencial por grupo. Todo esto
        # necesita los datos de los participantes; los fallos quedan en las tablas.
        .fillPsychometrics = function(S, labels, items, factor, cutoff, .) {
            opt <- self$options
            out <- list()
            want_cfa <- isTRUE(opt$showResiduals) || isTRUE(opt$showFittedDiagram) || isTRUE(opt$showSimResidual)
            if (!want_cfa && !isTRUE(opt$showDif))
                return(out)
            # A table that cannot be computed keeps one row and says why in a footnote
            # (Category B).
            # ES: Una tabla que no se puede calcular conserva una fila y dice por qué en una
            # nota al pie (Categoría B).
            say <- function(tbl, text, key = NULL) {
                tbl$addRow(rowKey = 1, values = if (!is.null(key)) stats::setNames(list("-"), key) else list())
                tbl$setNote("explain", text, init = FALSE)
            }
            has_vars <- all(!is.na(factor))
            # Without the variables of the data set there is nothing to compute: the tables
            # stay hidden (no empty tables) and a note of the model status says why.
            # ES: Sin las variables del conjunto de datos no hay nada que calcular: las
            # tablas quedan ocultas (sin tablas vacías) y una nota del estado del modelo
            # dice por qué.
            if (!has_vars) {
                private$.note(.("The psychometric link (residual correlations, differential item functioning) needs the variables of the data set in the factor boxes, linked to the item texts, so its tables are not shown."))
                return(out)
            }
            data <- private$.itemData(items$variable)
            no_data <- if (is.null(data)) .("The data of the items could not be read.")
            if (want_cfa)
                out <- private$.fillCfa(out, S, labels, factor, cutoff, data, no_data, say, .)
            if (isTRUE(opt$showDif))
                out <- private$.fillDif(out, S, labels, data, no_data, say, .)
            out
        },

        # The factor model of the answers: fit, link of its residual correlations with the
        # similarity, the largest residuals, and the states of the two graphics that use it.
        # ES: El modelo factorial de las respuestas: ajuste, vínculo de sus correlaciones
        # residuales con la similitud, los mayores residuales y los estados de sus gráficos.
        .fillCfa = function(out, S, labels, factor, cutoff, data, no_data, say, .) {
            opt <- self$options
            sims <- S[lower.tri(S)]
            idx <- which(lower.tri(S), arr.ind = TRUE)
            tbl <- self$results$residualFit
            ltbl <- self$results$residualLink
            if (!is.null(no_data)) {
                say(tbl, no_data); say(ltbl, no_data); out$failed <- TRUE
            } else {
                ck <- function() private$.checkpoint()
                ord <- identical(opt$itemScale, "ordinal")
                fit <- tryCatch(.is_memo(self$results$residualFit, .is_memo_key("cfa", data, labels, factor, ord, FALSE), {
                                    t0 <- proc.time()[["elapsed"]]
                                    r <- .is_cfa_residuals(data, labels, factor, ordinal = ord, checkpoint = ck)
                                    r$seconds <- proc.time()[["elapsed"]] - t0
                                    r
                                }),
                                error = function(e) { .is_keep_restart(e); e })
                fit_diag <- fit
                # The diagram uses a second-order model only when it is asked for. The
                # general constructs declared in the definitions (R/hierarchy.R) decide which
                # factors each general factor groups; without them one general factor groups
                # them all.
                # ES: El diagrama usa un modelo de segundo orden solo si se pide. Los
                # constructos generales declarados en las definiciones deciden qué factores
                # agrupa cada factor general; sin ellos, uno solo los agrupa a todos.
                hier <- if (isTRUE(opt$showFittedDiagram) && isTRUE(opt$secondOrder)) private$.hierarchy(.)
                hier_key <- if (!is.null(hier)) paste(hier$general, vapply(hier$members, paste, "", collapse = "+"), collapse = ";")
                            else TRUE
                usable <- if (!is.null(hier)) !is.null(.is_general_model(hier, unique(stats::na.omit(factor))))
                          else !inherits(fit, "error") && fit$factors >= 3
                if (isTRUE(opt$showFittedDiagram) && isTRUE(opt$secondOrder) && !is.null(hier) && !usable)
                    private$.note(.("The general constructs declared in the definitions do not give an identified second-order model (each needs two factors, and a single general construct needs three), so the diagram shows the model without it."))
                if (isTRUE(opt$showFittedDiagram) && isTRUE(opt$secondOrder) && !inherits(fit, "error") && usable)
                    fit_diag <- tryCatch(.is_memo(self$results$residualFit, .is_memo_key("cfa", data, labels, factor, ord, hier_key),
                                                  .is_cfa_residuals(data, labels, factor, ordinal = ord,
                                                                    second = TRUE, checkpoint = ck, hier = hier)),
                                         error = function(e) { .is_keep_restart(e); fit })
                if (inherits(fit, "error")) {
                    msg <- paste0(.("The factor model could not be fitted"), ": ", conditionMessage(fit))
                    say(tbl, msg); say(ltbl, msg)
                    out$failed <- TRUE
                } else {
                    mt <- .is_mantel(S, fit$R, seed = as.integer(opt$seed), checkpoint = ck)
                    res <- fit$R[lower.tri(fit$R)]
                    cut <- opt$residualCut
                    sim_thr <- if (!is.na(cutoff)) cutoff else unname(stats::quantile(sims, 0.75))
                    cand <- which(sims >= sim_thr & !is.na(res) & res >= cut)
                    pair_label <- function(k) paste(labels[idx[k, 2]], labels[idx[k, 1]], sep = " \u2013 ")
                    tbl$addRow(rowKey = 1, values = list(
                        n = fit$n, factors = fit$factors, cfi = fit$fit[["cfi"]], tli = fit$fit[["tli"]],
                        rmsea = fit$fit[["rmsea"]], srmr = fit$fit[["srmr"]]))
                    # A long fit (many items) is said and explained: it is kept, so changing
                    # the options of the graphics does not repeat it.
                    # ES: Un ajuste largo (muchos ítems) se dice y se explica: se conserva, así
                    # que cambiar las opciones de los gráficos no lo repite.
                    if (!is.null(fit$seconds) && fit$seconds > 60)
                        tbl$setNote("slow", sprintf(.("Fitting this factor model took %.0f minutes; the fit is kept while the data, the factors and the scale of the items do not change."), fit$seconds / 60), init = FALSE)
                    ltbl$addRow(rowKey = 1, values = list(
                        rho = if (!is.null(mt)) mt$rho else NA_real_, p = if (!is.null(mt)) mt$p else NA_real_,
                        pairs = sum(!is.na(res)), flagged = sum(.is_residual_rule(res, cut)),
                        candidates = length(cand)))
                    ltbl$setNote("cand", sprintf(.("Candidates: similarity at or above %.3f (%s) and residual correlation at or above %s."),
                                                sim_thr, if (!is.na(cutoff)) .("your cutoff") else .("the top quarter of the pairs"),
                                                format(cut)), init = FALSE)
                    if (!is.null(mt) && !is.na(mt$p) && mt$p < 0.05 && mt$rho > 0)
                        ltbl$setNote("read", .("Pairs worded more alike have higher residual correlations: part of the local dependence may come from the wording."), init = FALSE)
                    ord <- order(abs(res), decreasing = TRUE, na.last = NA)
                    ptbl <- self$results$residualPairs
                    yes_no <- c(`TRUE` = .("Yes"), `FALSE` = .("No"))
                    for (j in seq_len(min(length(ord), max(1, opt$topN))))
                        ptbl$addRow(rowKey = j, values = list(
                            pair = pair_label(ord[j]), similarity = sims[ord[j]], residual = res[ord[j]],
                            candidate = unname(yes_no[as.character(ord[j] %in% cand)])))
                    # At most five pairs are named, the most similar first.
                    # ES: Se nombran como máximo cinco pares, primero los más parecidos.
                    if (length(cand) > 0) {
                        named <- cand[order(sims[cand], decreasing = TRUE)]
                        listed <- paste(vapply(utils::head(named, 5), pair_label, ""), collapse = ", ")
                        ptbl$setNote("cand", if (length(named) > 5)
                            sprintf(.("%d pairs meet both conditions; the five most alike: %s."), length(named), listed)
                            else sprintf(.("Pairs that meet both conditions: %s."), listed), init = FALSE)
                    }
                    out$link <- mt
                    out$cut <- cut
                    # The diagram needs room for one box for each item: its width grows with them.
                    # ES: El diagrama necesita sitio para una caja por ítem: su ancho crece con ellos.
                    self$results$cfaDiagram$setSize(max(760, 36 * sum(!is.na(factor)) + 120), 540)
                    self$results$cfaDiagram$setState(list(
                        S = S, labels = labels, factor = factor, R = fit_diag$R, cut = cut,
                        loadings = fit_diag$loadings, fcor = fit_diag$fcor, second = fit_diag$second))
                    same <- factor[idx[, 2]] == factor[idx[, 1]]
                    self$results$simResidualPlot$setState(list(
                        sim = sims, res = res, pair = vapply(seq_along(sims), pair_label, ""),
                        same = !is.na(same) & same, rho = if (!is.null(mt)) mt$rho, p = if (!is.null(mt)) mt$p,
                        cand = cand, cut = cut))
                    out$fit <- fit$fit
                    out$n_fit <- fit$n
                    out$n_factors <- fit$factors
                    out$warnings <- fit$warnings
                    out$candidates <- vapply(cand, pair_label, "")
                }
            }
            out
        },

        # Differential item functioning by the grouping variable.
        # ES: Funcionamiento diferencial de los ítems según la variable de agrupación.
        .fillDif = function(out, S, labels, data, no_data, say, .) {
            opt <- self$options
            tbl <- self$results$dif
            gv <- opt$groupVar
            if (!is.null(no_data))
                say(tbl, no_data)
            else if (is.null(gv) || !nzchar(gv))
                private$.note(.("Differential item functioning needs a grouping variable in its box, so its table is not shown."))
            else {
                full <- tryCatch(self$data, error = function(e) NULL)
                grp <- if (!is.null(full) && gv %in% names(full)) full[[gv]] else NULL
                sizes <- if (!is.null(grp)) table(grp)
                if (is.null(grp) || sum(sizes >= 10) < 2) {
                    say(tbl, .("The grouping variable needs at least two groups with 10 respondents each."))
                } else {
                    d <- .is_memo(self$results$dif, .is_memo_key("dif", data, grp, labels),
                                  .is_dif(data, grp, labels, checkpoint = function() private$.checkpoint()))
                    msim <- vapply(seq_along(labels), function(i) mean(S[i, -i]), numeric(1))
                    for (i in seq_len(nrow(d)))
                        tbl$addRow(rowKey = i, values = list(
                            item = d$item[i], similarity = msim[i], chi2 = d$chi2[i], df = d$df[i],
                            p = d$p[i], p_holm = d$p_holm[i], delta_r2 = d$delta_r2[i],
                            size = if (is.na(d$size[i])) .("not computable") else d$size[i]))
                    tbl$setNote("size", .("Size of the effect (change in Nagelkerke R-squared): A negligible, B moderate, C large."), init = FALSE)
                    out$dif <- d$item[which(d$size %in% c("B", "C") & d$p_holm < 0.05)]
                    if (length(out$dif) > 0)
                        tbl$setNote("read", sprintf(.("Items with moderate or large DIF by %s: %s. Compare how their wording may read in each group."),
                                                    gv, paste(out$dif, collapse = ", ")), init = FALSE)
                    out$warnings <- c(out$warnings, attr(d, "warnings"))
                }
            }
            out
        },

        # Items compared with the rest of the scale.
        # ES: Ítems comparados con el resto de la escala.
        .fillSummary = function(S, labels, factor, texts, ., rev = NULL, declared = character()) {
            tbl <- self$results$summary
            sm <- .is_item_summary(S, labels, factor, texts)
            yes_no <- c(`TRUE` = .("Yes"), `FALSE` = .("No"))
            # Always one line that says which items were declared reversed, or none.
            # ES: Siempre una línea que dice qué ítems se declararon inversos, o ninguno.
            tbl$setNote("rev", sprintf(.("Items declared negatively worded (reversed): %s. The polarity only changes how the results are read; no score is recoded."),
                                       .is_reversed_list(declared, .)), init = FALSE)
            for (i in seq_len(nrow(sm)))
                tbl$addRow(rowKey = i, values = list(
                    item = sm$item[i], factor = if (is.na(sm$factor[i])) "" else sm$factor[i],
                    rev = if (isTRUE(rev[i])) .("Yes") else "",
                    mean = sm$mean[i], max = sm$max[i], partner = sm$partner[i],
                    z = sm$z[i], words = sm$words[i],
                    atypical = if (nrow(sm) >= 10) unname(yes_no[as.character(sm$atypical[i])]) else "-"))
            if (nrow(sm) < 10)
                tbl$setNote("atypical", .("With fewer than 10 items the atypical flag is not applied: the z of the mean is unstable. It is a description, not a test."))
            else {
                # Result: the least typical item, only when one is flagged.
                # ES: Resultado: el ítem menos típico, solo si alguno está marcado.
                if (any(sm$atypical, na.rm = TRUE)) {
                    k <- which.min(sm$z)
                    tbl$setNote("least", sprintf(.("%s is the item least like the rest (z = %.2f): check whether it measures the same as the others."),
                                                 sm$item[k], sm$z[k]), init = FALSE)
                }
            }
        },

        # The most similar pairs, or the pairs at or above the user's cutoff.
        # ES: Los pares más similares, o los iguales o por encima del umbral.
        .fillPairs = function(S, labels, factor, texts, cutoff, ., rev = NULL) {
            tbl <- self$results$pairs
            pairs <- .is_pair_table(S, labels, factor, texts, self$options$topN, cutoff, rev = rev)
            relation <- c(within = .("Within"), between = .("Between"))
            direction <- c(same = .("Same"), opposite = .("Opposite"))
            for (i in seq_len(nrow(pairs)))
                tbl$addRow(rowKey = i, values = list(
                    rank = i, item1 = pairs$item1[i], item2 = pairs$item2[i],
                    similarity = pairs$similarity[i],
                    relation = if (is.na(pairs$relation[i])) "" else unname(relation[pairs$relation[i]]),
                    direction = if (is.na(pairs$direction[i])) "" else unname(direction[pairs$direction[i]]),
                    overlap = pairs$overlap[i], shared = pairs$shared[i]))
            # A pair of copies (the same text pasted twice) is marked in its row.
            # ES: Un par de copias (el mismo texto pegado dos veces) se marca en su fila.
            copy_of <- .is_copy_pairs(private$.copies)
            for (i in seq_len(nrow(pairs)))
                if (paste(pairs$item1[i], pairs$item2[i], sep = "\r") %in% copy_of)
                    tbl$addFootnote(col = "similarity", rowKey = i,
                                    note = .("Same text: the cosine of 1 is the copy, not a finding."))
            # Pairs of an item and a reversed item: similar in topic, opposite in direction.
            # ES: Pares de un ítem y un ítem inverso: similares en tema, opuestos en sentido.
            opp <- which(pairs$direction %in% "opposite")
            tbl$setNote("direction", if (length(opp) > 0)
                sprintf(.("Pairs of opposite direction (one item declared reversed and the other not): %s. They are similar in topic and opposite in direction, so they are not candidates for redundancy."),
                        paste(sprintf("%s \u2013 %s", pairs$item1[opp], pairs$item2[opp]), collapse = "; ")),
                init = FALSE)
            if (is.na(cutoff)) {
                tbl$setNote("cutoff", .("No cutoff is set: the most similar pairs are listed. Set a cutoff in the options to flag pairs."))
            } else {
                above <- sum(S[lower.tri(S)] >= cutoff)
                tbl$setNote("cutoff", sprintf(.("%d pairs are at or above the cutoff (cosine %.3f); at most %d are listed."),
                                              above, cutoff, self$options$topN))
            }
            # Result: the most similar pair, when its items come from different factors.
            # ES: Resultado: el par más parecido, cuando sus ítems son de factores distintos.
            if (nrow(pairs) > 0 && identical(pairs$relation[1], "between") && !identical(pairs$direction[1], "opposite"))
                tbl$setNote("top", sprintf(.("The most similar pair, %s (%.3f), joins items of different factors: it can weaken discriminant validity."),
                                           paste(pairs$item1[1], pairs$item2[1], sep = " \u2013 "), pairs$similarity[1]), init = FALSE)
        },

        # Mean similarity within and between factors, with a permutation test.
        # ES: Similitud media dentro y entre factores, con una prueba de permutación.
        .fillWithinBetween = function(S, factor, ., declared = any(!is.na(factor))) {
            tbl <- self$results$withinBetween
            wb <- .is_within_between(S, factor, seed = self$options$seed, checkpoint = function() private$.checkpoint())
            if (is.null(wb)) {
                # No rows, so the table is hidden (no empty tables); when factors were
                # declared, a note of the model status says why the comparison is missing.
                # ES: Sin filas, así que la tabla se oculta (sin tablas vacías); si se
                # declararon factores, una nota del estado del modelo dice por qué falta.
                if (isTRUE(declared))
                    private$.note(.("The comparison within and between factors needs at least two factors, each with items, so its table is not shown."))
                return(invisible(NULL))
            }
            tbl$addRow(rowKey = 1, values = list(
                within = wb$within, between = wb$between, difference = wb$difference,
                p = wb$p, nWithin = wb$n_within, nBetween = wb$n_between))
            # Result in one sentence.
            # ES: El resultado en una frase.
            if (!is.na(wb$p))
                tbl$setNote("read", if (wb$p < 0.05 && wb$difference > 0)
                    .("The wording is more alike within the factors than between them, as expected when the factors are well defined.")
                    else .("The wording is not clearly more alike within the factors than between them: the texts alone do not reflect the factor structure."),
                    init = FALSE)
            invisible(wb)
        },

        # Semantic factor analysis: exploratory factor analysis of the cosine matrix.
        # ES: Análisis factorial semántico: análisis factorial exploratorio de la matriz de cosenos.
        .fillSfa = function(S, labels, factor, ., rev = NULL) {
            fit <- self$results$sfaFit
            n_user <- length(unique(stats::na.omit(factor)))
            k <- if (self$options$sfaFactors > 0) self$options$sfaFactors else n_user
            reason <- NULL
            if (k < 1) {
                # Nothing to compute: the tables stay hidden and the status says why.
                # ES: Nada que calcular: las tablas quedan ocultas y el estado dice por qué.
                private$.note(.("The semantic factor analysis needs factors in the Factors box, or a number of semantic factors, so its tables are not shown."))
                return(invisible(NULL))
            } else {
                Sn <- S; dimnames(Sn) <- list(labels, labels)
                sfa <- .is_sfa(Sn, factor, k, center = isTRUE(self$options$sfaCenter))
                if (is.null(sfa$loadings))
                    reason <- switch(attr(sfa, "reason"),
                        few_items = .("At least four items are needed for a factor analysis."),
                        nfactors = .("The number of semantic factors must be at least 1 and no more than half the number of items."),
                        sprintf(.("The factor analysis could not be computed: %s"), attr(sfa, "detail")))
            }
            if (!is.null(reason)) {
                fit$addRow(rowKey = 1, values = list(nfactors = NA_integer_, ufactors = n_user))
                fit$setNote("na", reason, init = FALSE)
                return(invisible(NULL))
            }
            fit$addRow(rowKey = 1, values = list(
                nfactors = sfa$nfactors, ufactors = n_user, kmo = sfa$kmo, rmsr = sfa$rmsr,
                varexp = sfa$varexp, agree = sfa$agree))
            if (is.na(sfa$agree) && n_user >= 2)
                fit$setNote("match", .("There are fewer semantic factors than factors you defined, so the factors cannot be matched one to one."), init = FALSE)
            if (isTRUE(sfa$centered))
                fit$setNote("center", .("The cosine matrix was centered on the mean item before the analysis, which removes what all the texts share; the eigenvalues and the loadings are those of the centered matrix."), init = FALSE)
            if (length(sfa$warnings) > 0) {
                # psych's message about the rotation is technical: it is said in plain words.
                # ES: El mensaje de psych sobre la rotación es técnico: se dice en palabras sencillas.
                plain <- vapply(sfa$warnings, function(w)
                    if (grepl("convergence not obtained", w, ignore.case = TRUE))
                        .("The rotation (oblimin) did not converge, so the factors may change slightly with the starting point; read the loadings with caution.")
                    else w, "")
                fit$setNote("warn", paste(c(.("Warnings of the factor analysis:"), plain), collapse = " "), init = FALSE)
            }

            ev <- self$results$sfaEigen
            show <- seq_len(min(10, length(sfa$eigen)))
            for (i in show)
                ev$addRow(rowKey = i, values = list(k = i, eigen = sfa$eigen[i], share = sfa$eigen[i] / sum(sfa$eigen)))
            # Result: a first component that holds most of the total is what all the texts share.
            # ES: Resultado: un primer componente con la mayor parte del total es lo que comparten todos los textos.
            first <- sfa$eigen[1] / sum(sfa$eigen)
            if (!isTRUE(sfa$centered) && is.finite(first) && first > 0.5)
                ev$setNote("first", sprintf(.("The first component holds %.0f%% of the total: it is what all the texts share, and it does not separate your factors. The option to remove what all the texts share takes it out."), 100 * first), init = FALSE)

            lo <- self$results$sfaLoadings
            have <- vapply(lo$columns, function(col) col$name, character(1))
            for (j in seq_len(sfa$nfactors)) {
                nm <- paste0("s", j)
                if (!nm %in% have)
                    lo$addColumn(name = nm, title = colnames(sfa$loadings)[j], type = "number")
            }
            expected <- if (!is.null(sfa$match)) colnames(sfa$loadings)[sfa$match[factor]] else rep(NA_character_, length(labels))
            for (i in seq_along(labels)) {
                vals <- as.list(sfa$loadings[i, ]); names(vals) <- paste0("s", seq_len(sfa$nfactors))
                lo$addRow(rowKey = i, values = c(list(
                    item = labels[i], factor = if (is.na(factor[i])) "-" else factor[i],
                    rev = if (isTRUE(rev[i])) .("Yes") else "",
                    assigned = sfa$assigned[i], top = sfa$top[i],
                    matches = if (is.na(expected[i])) "-" else if (identical(sfa$assigned[i], expected[i])) .("Yes") else .("No")), vals))
            }

            # A semantic factor made mostly of reversed items of different factors may come
            # from the negative wording, as a method factor does with the answers.
            # ES: Un factor semántico formado sobre todo por ítems inversos de factores
            # distintos puede venir de la redacción negativa, como un factor de método.
            sfa$wording <- .is_sfa_wording(sfa$assigned, factor, rev, labels)
            if (length(sfa$wording) > 0)
                lo$setNote("wording", sprintf(.("Semantic factors made mostly of items declared reversed from different factors: %s. They may gather the negative wording rather than a shared content."),
                                              paste(sfa$wording, collapse = "; ")), init = FALSE)

            cg <- self$results$sfaCongruence
            if (!is.null(sfa$congruence)) {
                have <- vapply(cg$columns, function(col) col$name, character(1))
                for (j in seq_len(sfa$nfactors)) {
                    nm <- paste0("s", j)
                    if (!nm %in% have)
                        cg$addColumn(name = nm, title = colnames(sfa$loadings)[j], type = "number")
                }
                for (i in seq_len(nrow(sfa$congruence))) {
                    vals <- as.list(sfa$congruence[i, ]); names(vals) <- paste0("s", seq_len(sfa$nfactors))
                    cg$addRow(rowKey = i, values = c(list(
                        factor = rownames(sfa$congruence)[i],
                        matched = if (is.na(sfa$match[i])) "-" else colnames(sfa$loadings)[sfa$match[i]]), vals))
                }
            } else {
                cg$addRow(rowKey = 1, values = list(factor = "-"))
                cg$setNote("na", .("The congruence needs two or more factors defined in the Factors box."), init = FALSE)
            }
            private$.fillSfaOmega(sfa, .)
            sfa
        },

        # The descriptive omega of each semantic factor (R/sfa.R, .is_sfa_omega()), as
        # semanticfa reports it, with the factor of the user matched to it.
        # ES: El omega descriptivo de cada factor semántico, como lo informa semanticfa, con
        # el factor del usuario emparejado con él.
        .fillSfaOmega = function(sfa, .) {
            om <- sfa$omega
            if (is.null(om) || nrow(om) == 0)
                return(invisible(NULL))
            ot <- self$results$sfaOmega
            matched <- vapply(seq_len(nrow(om)), function(j) {
                u <- if (!is.null(sfa$match)) names(sfa$match)[which(sfa$match == j)] else character()
                if (length(u) == 0) "-" else paste(u, collapse = ", ")
            }, "")
            for (j in seq_len(nrow(om)))
                ot$addRow(rowKey = j, values = list(factor = om$factor[j], k = as.integer(om$k[j]),
                                                    members = om$members[j], omega = om$omega[j], matched = matched[j]))
            private$.helpNote(ot, "basis", .("Descriptive, as in semanticfa: a one-factor omega from the loadings (absolute values) of the items whose highest loading is on each semantic factor. It rises with the number of items, describes the wording and does not estimate the reliability of the answers; it is not the hierarchical omega."))
            if (!isTRUE(sfa$centered))
                ot$setNote("center", .("The matrix was not centered on the mean item, so the loadings, and the omega, also hold what all the texts share; with the option to remove it the omega describes what sets each group of items apart."),
                           init = FALSE)
            few <- om$factor[om$k < .is_consistency_min & !om$heywood]
            if (length(few) > 0)
                ot$setNote("few", sprintf(.("Semantic factors with fewer than three items have no omega: %s."),
                                          paste(few, collapse = ", ")), init = FALSE)
            hw <- om$factor[om$heywood]
            if (length(hw) > 0)
                ot$setNote("heywood", sprintf(.("A loading of 1 or more leaves no unique part, so these semantic factors have no omega: %s."),
                                              paste(hw, collapse = ", ")), init = FALSE)
            invisible(NULL)
        },

        # Groups of near-redundant items at the user's cutoff.
        # ES: Grupos de ítems casi redundantes con el umbral del usuario.
        .fillGroups = function(S, labels, cutoff, ., rev = NULL) {
            tbl <- self$results$groups
            if (is.na(cutoff)) {
                tbl$addRow(rowKey = 1, values = list(
                    members = .("Set a cutoff in the options to find groups of connected items.")))
                return(invisible(NULL))
            }
            groups <- .is_redundant_groups(S, labels, cutoff, rev = rev)
            all_pass <- mean(S[lower.tri(S)] >= cutoff) >= 0.9
            if (all_pass)
                tbl$setNote("cut", .("The cutoff keeps almost every pair, so these groups cannot be read as redundancy: raise the cutoff."), init = FALSE)
            for (g in seq_along(groups))
                tbl$addRow(rowKey = g, values = list(
                    group = g, size = groups[[g]]$size,
                    members = paste(groups[[g]]$items, collapse = ", "),
                    mean = groups[[g]]$mean, minSim = groups[[g]]$min, density = groups[[g]]$density,
                    candidate = if (all_pass) "-" else if (isTRUE(groups[[g]]$mixed)) .("No: opposite directions")
                                else if (groups[[g]]$complete) .("Yes") else .("No")))
            mixed <- which(vapply(groups, function(x) isTRUE(x$mixed), logical(1)))
            if (length(mixed) > 0 && !all_pass)
                tbl$setNote("mixed", sprintf(.("Groups that join items of opposite direction (%s): they share a topic, but an item and a reversed item are not duplicates, so these groups are not candidates for redundancy."),
                                             paste(vapply(groups[mixed], function(x) paste(x$items, collapse = " + "), ""), collapse = "; ")), init = FALSE)
            if (length(groups) == 0)
                tbl$addRow(rowKey = 1, values = list(
                    members = .("No items are linked at this cutoff.")))
        },

        # Heat map of the similarity matrix; reads only the saved state.
        # ES: Mapa de calor de la matriz de similitud; lee solo el estado.
        .heatmap = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            . <- .is_lang(self$options)$tr
            ord <- if (is.null(state$order)) seq_along(state$labels) else state$order
            state$S <- state$S[ord, ord, drop = FALSE]
            state$labels <- state$labels[ord]
            n <- length(state$labels)
            df <- expand.grid(row = seq_len(n), col = seq_len(n))
            df$sim <- as.vector(state$S[cbind(df$row, df$col)])
            pal <- .is_global_palette(1, theme)
            # The continuous fill scale goes after `+ ggtheme`: ggtheme carries its
            # own discrete fill scale and the one added last wins (CODE_STYLE.md
            # section 18).
            # ES: La escala de relleno continua va después de `+ ggtheme`: ggtheme
            # trae su propia escala discreta y gana la agregada al final.
            plot <- ggplot2::ggplot(df, ggplot2::aes(x = col, y = row, fill = sim)) +
                ggplot2::geom_tile(colour = "white") +
                ggplot2::scale_x_continuous(breaks = seq_len(n), labels = state$labels,
                                            expand = c(0, 0)) +
                ggplot2::scale_y_reverse(breaks = seq_len(n), labels = state$labels,
                                         expand = c(0, 0)) +
                ggplot2::labs(x = NULL, y = NULL) +
                ggtheme +
                ggplot2::scale_fill_gradient(low = "white", high = pal[1], name = NULL) +
                ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
            print(plot)
            TRUE
        },

        # Diagram of the fitted factor model, with the residual correlations coloured by the
        # similarity of the wording; reads only the saved state.
        # ES: Diagrama del modelo factorial ajustado, con las correlaciones residuales
        # coloreadas por la similitud de la redacción; lee solo el estado.
        .cfadiagram = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            lay <- .is_fit_layout(state$S, state$labels, state$factor, state$R,
                                  state$loadings, state$fcor, state$second, state$cut)
            if (is.null(lay))
                return(FALSE)
            po_cap <- .is_plot_opts(self$options)
            n_res <- nrow(lay$arcs)
            lay$arcs <- .is_strongest(lay$arcs, "res", po_cap$maxlines)
            pal <- .is_global_palette(1, theme, type = "color")
            po <- .is_plot_opts(self$options)
            hi <- if (is.null(po$hl)) pal[1] else po$hl
            lab <- function(v) formatC(v, format = "f", digits = po$digits)
            w <- function(v) 0.4 + (po$esize - 0.4) * pmin(abs(v), 1)
            arrow_end <- grid::arrow(length = grid::unit(0.09, "inches"))
            g <- ggplot2::ggplot() + ggplot2::coord_cartesian(clip = "off")

            if (nrow(lay$arcs) > 0) {
                arcs <- do.call(rbind, lapply(seq_len(nrow(lay$arcs)), function(k) {
                    xi <- lay$items$x[lay$arcs$i[k]]; xj <- lay$items$x[lay$arcs$j[k]]
                    d <- .is_bezier(c(xi, -0.35), c((xi + xj) / 2, -0.35 - 0.32 * abs(xj - xi)), c(xj, -0.35))
                    d$id <- k; d$sim <- lay$arcs$sim[k]; d$lw <- min(po$esize, 0.5 + 8 * abs(lay$arcs$res[k])); d
                }))
                g <- g + ggplot2::geom_path(data = arcs, ggplot2::aes(x = x, y = y, group = id, colour = sim, linewidth = lw),
                                            linetype = "dashed", lineend = "round")
                if (nrow(lay$arcs) <= 10)
                    g <- g + .is_vtext(po$elabels,
                        data = data.frame(
                            x = (lay$items$x[lay$arcs$i] + lay$items$x[lay$arcs$j]) / 2,
                            y = -0.35 - 0.16 * abs(lay$items$x[lay$arcs$j] - lay$items$x[lay$arcs$i]) - 0.12,
                            label = lab(lay$arcs$res)),
                        ggplot2::aes(x = x, y = y, label = label), size = po$elsize)
            }
            g <- g + ggplot2::geom_rect(data = lay$items, ggplot2::aes(xmin = x - 0.4, xmax = x + 0.4, ymin = -0.35, ymax = 0.35),
                                        fill = "white", colour = "grey20") +
                ggplot2::geom_text(data = lay$items, ggplot2::aes(x = x, y = 0, label = item), size = po$lsize)
            for (k in seq_len(nrow(lay$factors))) {
                e <- .is_ellipse(lay$factors$x[k], lay$factors$y[k], lay$factors$rx[k], lay$factors$ry[k])
                g <- g + ggplot2::geom_polygon(data = e, ggplot2::aes(x = x, y = y), fill = "white", colour = "grey20")
            }
            g <- g + ggplot2::geom_text(data = lay$factors, ggplot2::aes(x = x, y = y, label = group), size = po$lsize * 1.06)
            if (nrow(lay$loadings) > 0) {
                l <- lay$loadings
                l$lw <- w(l$label)
                # With many items the values of neighbouring arrows would overlap: they are placed
                # alternately nearer the factor and nearer the items.
                # ES: Con muchos ítems los valores de flechas vecinas se solaparían: se colocan
                # alternando más cerca del factor y más cerca de los ítems.
                frac <- if (nrow(l) > 12) ifelse(seq_len(nrow(l)) %% 2 == 1, 0.42, 0.8) else rep(0.55, nrow(l))
                g <- g + ggplot2::geom_segment(data = l, ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = lw),
                                               arrow = arrow_end, colour = "grey30") +
                    .is_vlabel(po$elabels, 
                        data = data.frame(x = l$x + frac * (l$xend - l$x), y = l$y + frac * (l$yend - l$y), label = lab(l$label)),
                        ggplot2::aes(x = x, y = y, label = label), size = po$elsize, label.size = 0,
                        label.padding = grid::unit(0.08, "lines"))
            }
            if (!is.null(lay$links) && nrow(lay$links) > 0) {
                fa <- lay$factors_all
                for (k in seq_len(nrow(lay$links))) {
                    xa <- fa$x[lay$links$a[k]]; xb <- fa$x[lay$links$b[k]]
                    d <- .is_bezier(c(xa, 2.8), c((xa + xb) / 2, 2.8 + 0.30 * abs(xb - xa) + 0.2), c(xb, 2.8))
                    d$lw <- w(lay$links$est[k])
                    g <- g + ggplot2::geom_path(data = d, ggplot2::aes(x = x, y = y, linewidth = lw), colour = "grey30",
                                                arrow = grid::arrow(length = grid::unit(0.09, "inches"), ends = "both")) +
                        .is_vlabel(po$elabels, 
                            data = data.frame(x = (xa + xb) / 2, y = 2.8 + 0.15 * abs(xb - xa) + 0.2, label = lab(lay$links$est[k])),
                            ggplot2::aes(x = x, y = y, label = label), size = po$elsize, label.size = 0,
                            label.padding = grid::unit(0.08, "lines"))
                }
            }
            if (!is.null(lay$top)) {
                # One ellipse per general factor: named after its general construct, or
                # "Second order" when a single general factor groups every factor.
                # ES: Una elipse por factor general: con el nombre de su constructo general,
                # o «Segundo orden» cuando un solo factor general agrupa todos los factores.
                tn <- lay$top$node
                te <- lay$top$edges
                te$lw <- w(te$label)
                for (k in seq_len(nrow(tn)))
                    g <- g + ggplot2::geom_polygon(data = .is_ellipse(tn$x[k], tn$y[k], tn$rx[k], tn$ry[k]),
                                                   ggplot2::aes(x = x, y = y), fill = "white", colour = "grey20")
                g <- g +
                    ggplot2::geom_text(data = data.frame(x = tn$x, y = tn$y,
                                                         label = ifelse(nzchar(tn$group), tn$group, .("Second order"))),
                                       ggplot2::aes(x = x, y = y, label = label), size = po$lsize * 1.06) +
                    ggplot2::geom_segment(data = te, ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = lw),
                                          arrow = arrow_end, colour = "grey30") +
                    .is_vlabel(po$elabels, 
                        data = data.frame(x = te$x + 0.5 * (te$xend - te$x), y = te$y + 0.5 * (te$yend - te$y), label = lab(te$label)),
                        ggplot2::aes(x = x, y = y, label = label), size = po$elsize, label.size = 0,
                        label.padding = grid::unit(0.08, "lines"))
            }
            model_note <- if (!is.null(state$second) && !is.null(state$second$general) && any(nzchar(state$second$general)))
                .("This diagram uses the model with the general constructs declared in the definitions as second-order factors (their correlations with each other and with the factors outside them are estimated but not drawn), so its residuals can differ from those of the tables, which come from the model without them.")
                else if (!is.null(state$second)) .("This diagram uses the model with a second-order factor, so its residuals can differ from those of the tables, which come from the model without it.") else ""
            note <- if (nrow(lay$arcs) == 0)
                sprintf(.("No residual correlation reaches %s."), format(state$cut))
                    else if (nrow(lay$arcs) < n_res)
                sprintf(.("Only the %d largest of the %d residual correlations that reach %s are drawn."), nrow(lay$arcs), n_res, format(state$cut))
                    else ""
            note <- paste(note, model_note)
            caption <- paste(strwrap(paste(
                .("Arrows: standardized loadings; double arrows: correlations between factors (or loadings of the second-order factor). Dashed arcs: residual correlations at or above the value chosen; color = similarity of the wording of the pair, thickness = size of the residual."),
                note), width = 120), collapse = "\n")
            g <- g + ggtheme +
                ggplot2::scale_linewidth_identity() +
                ggplot2::scale_colour_gradient(low = "grey75", high = hi,
                                               name = if (nzchar(po$ltitle)) po$ltitle else .("Similarity")) +
                .is_legend_theme(po) +
                ggplot2::labs(x = NULL, y = NULL, caption = caption, title = if (nzchar(po$title)) po$title) +
                .is_no_axes() +
                ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0, size = 8))
            print(g)
            TRUE
        },

        # Plot of the similarity against the residual correlation of every pair.
        # ES: Gráfico de la similitud frente a la correlación residual de cada par.
        .simresidual = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            df <- data.frame(sim = state$sim, res = state$res, pair = state$pair, same = state$same,
                             stringsAsFactors = FALSE)
            keep <- !is.na(df$res)
            df <- df[keep, , drop = FALSE]
            if (nrow(df) < 3)
                return(FALSE)
            named <- which(keep)[seq_len(nrow(df))] %in% state$cand
            if (!any(named))
                named <- seq_len(nrow(df)) %in% order(df$res, decreasing = TRUE)[seq_len(min(3, nrow(df)))]
            use_types <- any(df$same) && !all(df$same)
            df$type <- if (use_types) ifelse(df$same, .("Same factor"), .("Different factors")) else .("Pairs")
            cols <- .is_global_palette(2, theme, type = "color")
            po <- .is_plot_opts(self$options)
            sub <- if (!is.null(state$rho))
                sprintf(.("Spearman %.2f, permutation p %s"), state$rho, sub("^= ", "", .is_fmt_p(state$p))) else NULL
            g <- ggplot2::ggplot(df, ggplot2::aes(x = sim, y = res)) +
                ggplot2::geom_hline(yintercept = 0, colour = "grey75") +
                ggplot2::geom_hline(yintercept = state$cut, linetype = "dotted", colour = "grey50") +
                .is_trend(po$trend) +
                ggplot2::geom_point(ggplot2::aes(colour = type), size = po$psize, alpha = 0.85) +
                ggplot2::geom_text(data = df[named, , drop = FALSE], ggplot2::aes(label = pair),
                                   size = po$lsize * 0.9, nudge_y = diff(range(df$res)) * 0.04, check_overlap = TRUE) +
                ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.18))) +
                ggplot2::labs(x = .("Similarity of the wording (cosine)"), y = .("Residual correlation"),
                              subtitle = sub, title = if (nzchar(po$title)) po$title,
                              colour = if (nzchar(po$ltitle)) po$ltitle) +
                ggtheme +
                ggplot2::scale_colour_manual(values = if (use_types) cols else cols[1]) +
                .is_legend_theme(po)
            if (!use_types)
                g <- g + ggplot2::guides(colour = "none")
            # Highlight: the candidate pairs (also named on the plot) take the colour, drawn
            # larger and over the rest.
            # ES: Resalte: los pares candidatos (también nombrados en el gráfico) toman el
            # color, más grandes y encima del resto.
            cand <- which(keep) %in% state$cand
            hl_cand <- !is.null(po$hl) && any(cand)
            if (hl_cand)
                g <- g + ggplot2::geom_point(data = df[cand, , drop = FALSE], shape = 21, fill = po$hl,
                                             colour = "grey15", size = po$psize * 1.5, stroke = 0.5)
            g <- g + .is_caption(.("The dotted line is the residual correlation to flag."),
                                 if (hl_cand) .("Highlighted: the candidate pairs (high similarity and high residual correlation), named on the plot."))
            print(g)
            TRUE
        },

        # Network of the items (style of the network plots); reads only the saved state.
        # ES: Red de los ítems (estilo de los gráficos de red); lee solo el estado.
        .semnetwork = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            po <- .is_plot_opts(self$options)
            lay <- .is_network_layout(state$S, state$labels, state$factor, state$cutoff, po$layout)
            if (is.null(lay))
                return(FALSE)
            lay$edges <- lay$edges[lay$edges$sim >= po$emin, , drop = FALSE]
            n_pass <- nrow(lay$edges)
            lay$edges <- .is_strongest(lay$edges, "sim", po$maxlines)
            groups <- unique(lay$nodes$group)
            cols <- stats::setNames(ggplot2::alpha(.is_global_palette(length(groups), theme), po$alpha), groups)
            pal <- .is_global_palette(1, theme, type = "color")
            # Lines follow the theme. With the highlight on, the lines between items of
            # different factors take the colour and are dashed (never colour alone).
            # ES: Las líneas siguen el tema. Con el resalte, las líneas entre ítems de
            # factores distintos toman el color y van discontinuas.
            fac <- lay$nodes$group
            fi <- fac[lay$edges$i]; fj <- fac[lay$edges$j]
            lay$edges$across <- !is.na(fi) & !is.na(fj) & fi != "" & fj != "" & fi != fj
            mark <- !is.null(po$hl) && any(lay$edges$across)
            lims <- if (nrow(lay$edges) > 0) range(lay$edges$sim) else c(0, 1)
            if (diff(lims) < 1e-9) lims <- lims + c(-0.01, 0.01)
            shape <- c(circle = 21, square = 22, diamond = 23, triangle = 24)[[po$shape]]
            g <- ggplot2::ggplot()
            if (nrow(lay$edges) > 0) {
                g <- g + ggplot2::geom_segment(
                    data = lay$edges[!(mark & lay$edges$across), , drop = FALSE],
                    ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = sim, alpha = sim),
                    colour = pal[1], lineend = "round")
                if (mark)
                    g <- g + ggplot2::geom_segment(
                        data = lay$edges[lay$edges$across, , drop = FALSE],
                        ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = sim, alpha = sim),
                        colour = po$hl, linetype = "22", lineend = "round", show.legend = FALSE)
                g <- g + .is_vtext(po$nlabels,
                    data = data.frame(x = (lay$edges$x + lay$edges$xend) / 2, y = (lay$edges$y + lay$edges$yend) / 2,
                                      label = formatC(lay$edges$sim, format = "f", digits = po$digits)),
                    ggplot2::aes(x = x, y = y, label = label), size = po$elsize)
            }
            # Construct anchors: each definition is a labelled box placed where it lands
            # among the items (R/anchors.R), with dotted lines to the items of its factor.
            # They are drawn under the items and never move them.
            # ES: Anclas de constructo: cada definición es un recuadro con su nombre, ubicado
            # donde cae entre los ítems, con líneas punteadas a los ítems de su factor. Se
            # dibujan debajo de los ítems y nunca los mueven.
            # The general constructs (R/hierarchy.R) are placed among the anchors of their
            # constructs and spread with them, so no box hides another.
            # ES: Los constructos generales se ubican entre las anclas de sus constructos y
            # se separan junto con ellas, para que ningún recuadro tape a otro.
            anchors <- .is_anchor_positions(lay$nodes, state$D, state$defs)
            gpos <- .is_general_positions(lay$nodes, anchors, state$G, state$gens)
            n_def <- if (is.null(anchors)) 0L else nrow(anchors)
            both <- .is_anchor_spread(rbind(anchors, gpos), lay$nodes)
            anchors <- if (n_def > 0) both[seq_len(n_def), , drop = FALSE]
            gpos <- if (!is.null(gpos)) both[n_def + seq_len(nrow(gpos)), , drop = FALSE]
            if (!is.null(gpos)) {
                gties <- do.call(rbind, lapply(seq_len(nrow(gpos)), function(g) {
                    mem <- if (!is.null(anchors)) which(anchors$factor %in% state$gens$members[[g]]) else integer(0)
                    if (length(mem) == 0) return(NULL)
                    data.frame(x = gpos$x[g], y = gpos$y[g], xend = anchors$x[mem], yend = anchors$y[mem])
                }))
                if (!is.null(gties))
                    g <- g + ggplot2::geom_segment(
                        data = gties, ggplot2::aes(x = x, y = y, xend = xend, yend = yend),
                        colour = "grey40", linewidth = 0.7, alpha = 0.8)
            }
            if (!is.null(anchors)) {
                ties <- do.call(rbind, lapply(seq_len(nrow(anchors)), function(j) {
                    # Free anchors: the items whose closest definition is clearly this one.
                    # ES: Anclas libres: los ítems cuya definición más cercana es esta con claridad.
                    own <- if (!is.null(state$nearest)) which(state$nearest %in% anchors$factor[j])
                           else which(lay$nodes$group == anchors$factor[j])
                    if (length(own) == 0) return(NULL)
                    data.frame(x = anchors$x[j], y = anchors$y[j],
                               xend = lay$nodes$x[own], yend = lay$nodes$y[own])
                }))
                if (!is.null(ties))
                    g <- g + ggplot2::geom_segment(
                        data = ties, ggplot2::aes(x = x, y = y, xend = xend, yend = yend),
                        colour = pal[1], linetype = "13", linewidth = 0.35, alpha = 0.55)
            }
            # The caption: what nodes, lines, boxes and the cut of the lines mean.
            # ES: El pie: qué significan nodos, líneas, cajas y el corte de las líneas.
            caption_parts <- c(
                .("Nodes: items, placed by closeness in meaning; size = mean cosine with all the other items. Lines: pairs at or above the cutoff, thicker = closer in meaning."),
                if (mark) .("Highlighted and dashed: pairs of items from different factors.") else "",
                if (!is.null(anchors) && !is.null(state$nearest)) .("Boxes: the construct definitions (anchors), placed among the three items closest to them, with dotted lines to the items that land clearly on them; they are not items.") else if (!is.null(anchors)) .("Boxes: the construct definitions (anchors), placed among the three items closest to them, with dotted lines to the items of their factor; they are not items.") else "",
                if (!is.null(gpos)) .("White boxes in italics: the general constructs (second-order definitions), joined by solid lines to the anchors of their constructs.") else "",
                if (nrow(lay$edges) < n_pass) sprintf(.("Only the %d strongest of the %d pairs that pass the cutoff are drawn (see the option for the maximum number of lines)."), nrow(lay$edges), n_pass) else if (n_pass > 25) .("Many pairs pass the cutoff: raise it, or use the option to hide the weaker lines, to see only the strongest.") else "")
            caption <- paste(strwrap(paste(caption_parts, collapse = " "), width = 100), collapse = "\n")
            g <- g + ggplot2::geom_point(
                    data = lay$nodes, ggplot2::aes(x = x, y = y, size = strength, fill = group),
                    shape = shape, colour = "grey20", stroke = 0.6) +
                ggplot2::geom_text(data = lay$nodes, ggplot2::aes(x = x, y = y, label = item),
                                   size = po$lsize * 0.94) +
                (if (!is.null(anchors))
                    ggplot2::geom_label(data = anchors, ggplot2::aes(x = x, y = y, label = factor),
                                        fill = ifelse(anchors$factor %in% names(cols), cols[anchors$factor], "white"),
                                        fontface = "bold", size = po$lsize * 1.05,
                                        label.padding = ggplot2::unit(0.3, "lines"))) +
                (if (!is.null(gpos))
                    ggplot2::geom_label(data = gpos, ggplot2::aes(x = x, y = y, label = factor),
                                        fill = "white", fontface = "bold.italic", size = po$lsize * 1.1,
                                        label.size = 0.9, label.padding = ggplot2::unit(0.35, "lines"))) +
                ggplot2::scale_linewidth(range = c(0.3, po$esize), limits = lims,
                                         name = if (nzchar(po$ltitle)) po$ltitle else .("Cosine")) +
                ggplot2::scale_alpha(range = c(0.35, 0.95), limits = lims, guide = "none") +
                ggplot2::scale_size(range = c(po$node * 0.75, po$node * 1.33), guide = "none") +
                ggplot2::coord_equal(clip = "off") +
                ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.12)) +
                ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = 0.12)) +
                ggplot2::labs(x = NULL, y = NULL, fill = .("Factor"),
                              title = if (nzchar(po$title)) po$title else state$only,
                              caption = caption) +
                ggtheme +
                ggplot2::scale_fill_manual(values = cols, labels = function(v) ifelse(v == "", .("No factor"), v)) +
                # The keys of the factors: large circles with the outline of the items, so
                # the colour of each factor can be told apart (the size of the nodes is a
                # mapped aesthetic, so without this the keys take the small default size).
                # ES: Las claves de los factores: círculos grandes con el borde de los ítems,
                # para distinguir el color de cada factor.
                ggplot2::guides(fill = ggplot2::guide_legend(
                    override.aes = list(size = 7, shape = shape, colour = "grey20", stroke = 0.8))) +
                .is_no_axes() +
                ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0, size = 8),
                               legend.key.size = ggplot2::unit(1.6, "lines"),
                               legend.text = ggplot2::element_text(size = 11)) +
                .is_legend_theme(po)
            if (length(groups) == 1 && groups == "")
                g <- g + ggplot2::guides(fill = "none")
            print(g)
            TRUE
        },

        # Dendrogram of the hierarchical clustering; reads only the saved state.
        # ES: Dendrograma del agrupamiento jerárquico; lee solo el estado.
        .dendrogram = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            plot <- ggplot2::ggplot() +
                ggplot2::geom_segment(
                    data = state$segments,
                    ggplot2::aes(x = x, y = y, xend = xend, yend = yend)) +
                ggplot2::scale_x_continuous(breaks = state$labels$x, labels = state$labels$label,
                                            expand = c(0.04, 0.04)) +
                ggplot2::labs(x = NULL, y = .("Distance (1 - cosine)")) +
                ggtheme +
                ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
            print(plot)
            TRUE
        })
)
