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
# sentence-embedding model. The model is checked (and downloaded if allowed)
# on every run, but the embeddings are only computed when the user presses
# "Activate calculations" (an `Action` option, which fires one calculation).
#
# ES: Calcula la similitud coseno entre los ítems de una escala con un modelo
# local de incrustación de oraciones. El modelo se revisa (y se descarga si se
# permite) en cada ejecución, pero las incrustaciones solo se calculan cuando
# el usuario pulsa «Activar cálculos» (una opción `Action`, que dispara un solo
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
        .log = character(),

        # Record a line of technical information.
        # ES: Registrar una línea de información técnica.
        .note = function(...) {
            private$.log <- c(private$.log, paste0(...))
            # One line per entry with explicit <br>: the PDF export of the results
            # ignores the CSS that keeps line breaks.
            # ES: Una línea por entrada con <br> explícito: la exportación a PDF de los
            # resultados ignora el CSS que conserva los saltos de línea.
            # A real list: the PDF export ignores both <br> and CSS line breaks, but it
            # keeps the items of a list on separate lines.
            # ES: Una lista real: la exportación a PDF ignora <br> y los saltos por CSS,
            # pero mantiene en líneas separadas los elementos de una lista.
            self$results$info$setContent(paste0(
                "<ul style=\"font-family: monospace; font-size: 85%; margin: 0; padding-left: 1.2em;\">",
                paste0("<li>", .is_html_escape(private$.log), "</li>", collapse = ""), "</ul>"))
        },

        # The table with the four models and what each is useful for; it marks the main
        # model and the second one.
        # ES: La tabla con los cuatro modelos y para qué sirve cada uno; marca el modelo
        # principal y el segundo.
        .fillModelsInfo = function(model, .) {
            tbl <- self$results$modelsInfo
            models <- .is_models_table()
            cm <- self$options$compareModel
            for (i in seq_len(nrow(models))) {
                id <- models$id[i]
                facts <- .is_model_facts(id, .)
                tbl$addRow(rowKey = i, values = list(
                    model = models$name[i],
                    inuse = if (identical(id, model$id)) .("Main model")
                            else if (!identical(cm, "none") && identical(id, cm)) .("Second model") else "",
                    languages = facts$languages, tokens = facts$tokens,
                    dim = as.integer(models$dim[i]), size = sprintf("%.1f MB", models$size_mb[i]),
                    license = models$license[i]))
            }
            tbl$setNote("multi", .("All the models of the list are multilingual: they place texts written in different languages in one space, so items in two languages can be compared with each other. Choose by the languages of your items, by how long they are and by the time you can wait; a larger model usually separates meanings better but is slower. Texts longer than the length recommended by the model card may be represented less well."), init = FALSE)
        },

        .setStatus = function(model, text, path, folder, key = 1) {
            size <- if (file.exists(path)) file.size(path) else NA
            self$results$status$addRow(rowKey = key, values = list(
                model  = model$name,
                size   = .is_fmt_size(size),
                state  = text,
                folder = folder))
        },

        # The teaching blocks that do not depend on the results: the guides before each
        # table and "About your choices". They are shown only if the user ticks them.
        # ES: Los bloques didácticos que no dependen de los resultados: las guías
        # antes de cada tabla y «Acerca de tus elecciones». Se muestran solo si el
        # usuario los marca.
        .setGuides = function(lang) {
            res <- self$results
            for (pair in list(c("guideIntro", "intro"), c("guideLink", "link"),
                              c("guideMatrix", "matrix"), c("guideSummary", "summary"),
                              c("guidePairs", "pairs"), c("guideWithin", "within"),
                              c("guideGroups", "groups"), c("guideHeat", "heat"),
                              c("guideDendro", "dendro"), c("guideCompare", "compare"), c("guideSfa", "sfa"),
                              c("guideResiduals", "residuals"), c("guideDif", "dif"),
                              c("guideNetwork", "network"),
                              c("guideFitted", "fitted"), c("guideScatter", "scatter"),
                              c("guideModelScatter", "modelscatter")))
                res[[pair[1]]]$setContent(.is_guide_block(lang, pair[2]))
            res$choicesGuide$setContent(.is_choices_block(lang, private$.choices(lang)))
        },

        # The key findings and the applied interpretation (four questions: what
        # happened, why, what it means, what to do now), written from the results.
        # ES: Los hallazgos clave y la interpretación aplicada (cuatro preguntas: qué
        # ocurrió, por qué, qué significa, qué hacer ahora), escritos desde los
        # resultados.
        .teach = function(lang, model, S, labels, factor, texts, cutoff, wb, cmp = NULL, model2 = NULL, psy = NULL, sfa = NULL) {
            txt <- function(section, k) .is_text(lang, section, k)
            . <- lang$tr
            opt <- self$options
            n <- length(labels)
            idx <- which(lower.tri(S), arr.ind = TRUE)
            sims <- S[idx]
            hi <- which.max(sims); lo <- which.min(sims)
            pair_of <- function(k) c(labels[idx[k, 2]], labels[idx[k, 1]])
            sm <- .is_item_summary(S, labels, factor, texts)
            atypical <- sm$item[sm$atypical]
            groups <- .is_redundant_groups(S, labels, cutoff)
            group_text <- function(g) vapply(g, function(x) paste(x$items, collapse = " + "), "")
            within_yes <- !is.null(wb) && wb$difference > 0 && wb$p < 0.05

            findings <- c(
                sprintf(txt("key", "f_overview"), n, model$name, mean(sims), min(sims), max(sims)),
                sprintf(txt("key", "f_top"), pair_of(hi)[1], pair_of(hi)[2], sims[hi]))
            if (!is.null(wb))
                findings <- c(findings, sprintf(txt("key", if (within_yes) "f_within_yes" else "f_within_no"),
                                                wb$within, wb$between, .is_fmt_p(wb$p)))
            if (length(atypical) > 0)
                findings <- c(findings, sprintf(txt("key", "f_atypical"), paste(atypical, collapse = ", ")))
            # The cutoff, always stated with how many pairs it keeps: a cutoff that keeps
            # (almost) every pair or none does not tell the pairs apart.
            # ES: El umbral, siempre dicho con cuántos pares conserva: un umbral que conserva
            # (casi) todos los pares o ninguno no distingue los pares.
            n_pairs <- length(sims)
            n_pass <- if (!is.na(cutoff)) sum(sims >= cutoff) else NA_integer_
            findings <- c(findings, if (is.na(cutoff)) txt("key", "f_cutoff_none")
                          else if (identical(opt$cutoffType, "top"))
                              sprintf(txt("key", "f_cutoff_top"), format(opt$cutoffValue), sprintf("%.3f", cutoff), n_pass, n_pairs)
                          else sprintf(txt("key", "f_cutoff_cos"), sprintf("%.2f", cutoff), n_pass, n_pairs,
                                       sprintf("%.0f %%", 100 * n_pass / n_pairs)))
            if (!is.na(cutoff)) {
                findings <- c(findings, if (length(groups) > 0)
                    sprintf(txt("key", "f_groups"), length(groups), paste(group_text(groups), collapse = "; "))
                    else txt("key", "f_nogroups"))
                complete <- Filter(function(g) isTRUE(g$complete), groups)
                # With a cutoff that keeps almost every pair the groups say nothing about redundancy.
                # ES: Con un umbral que conserva casi todos los pares los grupos no dicen nada de redundancia.
                if (length(complete) > 0 && n_pass < 0.9 * n_pairs)
                    findings <- c(findings, sprintf(txt("key", "f_groups_complete"), paste(group_text(complete), collapse = "; ")))
            }
            if (!is.null(cmp) && !is.na(cmp$rho))
                findings <- c(findings, sprintf(
                    txt("key", if (cmp$rho >= 0.8) "f_compare_high" else "f_compare_low"),
                    model$name, model2$name, cmp$rho, cmp$top_shared, cmp$top_k))
            if (!is.null(sfa) && !is.null(sfa$loadings) && is.finite(sfa$agree))
                findings <- c(findings, sprintf(txt("key", "f_sfa"), sfa$nfactors, sprintf("%.0f %%", 100 * sfa$agree)))
            if (!is.null(psy$link)) {
                findings <- c(findings, sprintf(
                    txt("key", if (psy$link$rho > 0 && psy$link$p < 0.05) "f_resid_pos" else "f_resid_no"),
                    psy$link$rho, .is_fmt_p(psy$link$p)))
                findings <- c(findings, if (length(psy$candidates) > 0)
                    sprintf(txt("key", "f_candidates"), psy$cut, length(psy$candidates),
                            paste(psy$candidates, collapse = "; "))
                    else sprintf(txt("key", "f_nocandidates"), psy$cut))
            }
            if (!is.null(psy$dif))
                findings <- c(findings, if (length(psy$dif) > 0)
                    sprintf(txt("key", "f_dif"), paste(psy$dif, collapse = ", "))
                    else txt("key", "f_nodif"))
            fit_weak <- !is.null(psy$fit) && (isTRUE(psy$fit[["cfi"]] < 0.90) || isTRUE(psy$fit[["rmsea"]] > 0.08))
            cutoff_all <- !is.na(cutoff) && n_pass >= 0.9 * n_pairs
            cutoff_none <- !is.na(cutoff) && n_pass == 0
            models_disagree <- !is.null(cmp) && !is.na(cmp$rho) && cmp$rho < 0.8
            uncertain <- c(if (is.null(cmp)) txt("key", "u_model"),
                           if (cutoff_all) sprintf(txt("key", "u_cutoff_all"), n_pass, n_pairs),
                           if (cutoff_none) txt("key", "u_cutoff_none"),
                           if (models_disagree) sprintf(txt("key", "u_models"), cmp$rho),
                           if (identical(model$id, "custom") || identical(model2$id, "custom")) txt("key", "u_custom"),
                           if (length(psy$warnings) > 0) txt("key", "u_warnings"),
                           if (fit_weak) sprintf(txt("key", "u_fit"), psy$fit[["cfi"]], psy$fit[["rmsea"]]),
                           if (isTRUE(psy$failed)) txt("key", "u_resid_failed"),
                           if (n < 10) txt("key", "u_small"),
                           if (is.null(wb)) txt("key", "u_notest"))
            self$results$keySummary$setContent(.is_key_block(
                lang, list(findings = findings, uncertain = uncertain,
                           warnings = c(txt("key", "w_reversed"), .is_check_texts(texts, labels, .)))))

            parts <- c(
                sprintf(txt("interp", "what"), n, model$name, mean(sims),
                        pair_of(hi)[1], pair_of(hi)[2], sims[hi],
                        pair_of(lo)[1], pair_of(lo)[2], sims[lo]),
                txt("interp", "why"))
            if (!is.null(wb))
                parts <- c(parts, sprintf(txt("interp", if (within_yes) "why_within_yes" else "why_within_no"),
                                          wb$within, wb$between, .is_fmt_p(wb$p)))
            parts <- c(parts, txt("interp", "means"))
            if (length(atypical) > 0)
                parts <- c(parts, sprintf(txt("interp", "means_atypical"), paste(atypical, collapse = ", ")))
            if (length(groups) > 0)
                parts <- c(parts, sprintf(txt("interp", "means_groups"), paste(group_text(groups), collapse = "; ")))
            if (!is.null(psy$link) || !is.null(psy$dif))
                parts <- c(parts, txt("interp", "psy"))
            parts <- c(parts, txt("interp", "next_"))
            self$results$interpretation$setContent(.is_interpretation_block(lang, parts))
        },

        # One paragraph (c(heading, body)) for each decision currently selected.
        # ES: Un párrafo (c(encabezado, cuerpo)) por cada decisión seleccionada.
        .choices = function(lang) {
            txt <- function(k) .is_text(lang, "choices", k)
            . <- lang$tr
            opt <- self$options
            model <- .is_model(opt$model, .is_custom_path(opt), opt$customPrefix)
            out <- list(
                c(sprintf(txt("h_model"), model$name), txt("model_body")),
                c(sprintf(txt("h_prefix"),
                          if (nzchar(opt$prefix)) paste0("'", opt$prefix, "'")
                          else if (nzchar(model$prefix)) paste0("'", model$prefix, "'") else .("none")),
                  txt(if (nzchar(opt$prefix)) "prefix_custom" else "prefix_model")))
            cut_name <- c(none = .("none set"), cosine = .("cosine value"), top = .("top percent of the pairs"))
            kind <- if (is.na(.is_cutoff_value(matrix(c(1, 0, 0, 1), 2), opt$cutoffType, opt$cutoffValue))) "none"
                    else if (identical(opt$cutoffType, "top")) "top" else "cosine"
            out[[length(out) + 1]] <- c(sprintf(txt("h_cutoff"), cut_name[[kind]]),
                                        txt(paste0("cutoff_", kind)))
            vars <- .is_factor_variables(opt$factors)
            lines <- .is_lines(opt$itemsText)
            named <- if (length(vars) > 0 && length(lines) > 0)
                sum(vapply(lines, function(l) any(startsWith(l, vars)), logical(1))) else 0
            mode <- if (length(vars) == 0) "texts"
                    else if (named == length(lines)) "name"
                    else if (named == 0) "position" else "mixed"
            mode_name <- c(name = .("by name"), position = .("by position"),
                           mixed = .("by name and by position"), texts = .("no variables (texts only)"))
            out[[length(out) + 1]] <- c(sprintf(txt("h_link"), mode_name[[mode]]),
                                        txt(paste0("link_", mode)))
            n_factors <- sum(vapply(opt$factors, function(f) length(f$vars) > 0, logical(1)))
            if (n_factors >= 2)
                out[[length(out) + 1]] <- c(sprintf(txt("h_factors"), sprintf("%d", n_factors)),
                                            sprintf(txt("factors_many"), n_factors))
            else if (length(vars) > 0)
                out[[length(out) + 1]] <- c(sprintf(txt("h_factors"), .("one")), txt("factors_one"))
            if (n_factors >= 2)
                out[[length(out) + 1]] <- c(sprintf(txt("h_seed"), sprintf("%d", as.integer(opt$seed))),
                                            txt("seed_body"))
            out
        },

        # Fill the link table, or explain what is wrong with the link.
        # ES: Llenar la tabla de vínculo, o explicar qué falla en el vínculo.
        .fillLink = function(linked, problem, .) {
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
            factor <- .is_factor_of(items$variable, self$options$factors, .("(none)"))
            how <- c(name = .("By name"), position = .("By position"), id = .("By its own name"))
            for (i in seq_len(nrow(items)))
                tbl$addRow(rowKey = i, values = list(
                    variable = items$variable[i], factor = factor[i],
                    how = unname(how[items$how[i]]), text = items$text[i]))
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
            vars <- .is_factor_variables(self$options$factors)
            linked <- tryCatch(.is_link_items(self$options$itemsText, vars, .("Item %d")),
                               error = function(e) NULL)
            if (is.null(linked))
                return()
            problem <- if (length(linked$problems) > 0) .is_link_message(linked$problems, .) else ""
            private$.fillLink(linked, problem, .)
            items <- linked$items
            if (nzchar(problem) || is.null(items) || nrow(items) < 2)
                return()
            labels <- make.unique(items$variable, sep = "_")
            factor <- if (length(vars) > 0) .is_factor_of(items$variable, self$options$factors, NA_character_)
                      else rep(NA_character_, length(labels))

            private$.prepareSim(labels)
            summary <- self$results$summary
            for (i in seq_along(labels))
                summary$addRow(rowKey = i, values = list(
                    item = labels[i], factor = if (is.na(factor[i])) "" else factor[i]))
            cm <- self$options$compareModel
            if (!identical(cm, "none") && !identical(cm, self$options$model)) {
                compare <- self$results$compareItems
                for (i in seq_along(labels))
                    compare$addRow(rowKey = i, values = list(item = labels[i]))
            }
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

        .run = function() {

            lang <- .is_lang(self$options)
            . <- lang$tr
            private$.log <- character()
            t0 <- proc.time()[["elapsed"]]

            # Every run rebuilds its tables from scratch: rows that jamovi restored from
            # an earlier run (options that do not clear a table) must not be added twice.
            # ES: Cada ejecución reconstruye sus tablas desde cero: las filas que jamovi
            # restauró de una ejecución anterior no deben añadirse dos veces.
            # The rows that .init() built from the options (summary and agreement by item)
            # stay until the calculation goes ahead, so that the items are shown before it.
            # ES: Las filas que .init() construyó con las opciones (resumen y acuerdo por
            # ítem) se quedan hasta que el cálculo sigue, para que los ítems se vean antes.
            for (nm in c("modelsInfo", "status", "link", "pairs", "withinBetween", "groups", "modelCompare",
                         "residualFit", "residualLink", "residualPairs", "dif",
                         "sfaFit", "sfaEigen", "sfaLoadings", "sfaCongruence"))
                self$results[[nm]]$deleteRows()

            model <- .is_model(self$options$model, .is_custom_path(self$options), self$options$customPrefix)
            private$.describeModels(model, lang)

            folder <- .is_cache_dir()
            private$.note(.("R:"), " ", R.version.string)
            private$.note("edgemodelr: ", as.character(utils::packageVersion("edgemodelr")))
            private$.note(.("Cache folder:"), " ", folder)

            # 0. Link between the variables of the "Items" box and the texts of the
            #    editor. It is shown even before the model is ready.
            # ES: Vínculo entre las variables de la caja «Items» y los textos del
            # editor. Se muestra incluso antes de que el modelo esté listo.
            vars    <- .is_factor_variables(self$options$factors)
            linked  <- .is_link_items(self$options$itemsText, vars, .("Item %d"))
            problem <- if (length(linked$problems) > 0) .is_link_message(linked$problems, .) else ""
            private$.fillLink(linked, problem, .)

            # 1. Check the models (and download them if allowed).
            # ES: Comprobar los modelos (y descargarlos si se permite).
            checked <- private$.checkModels(model, folder, .)
            if (!checked$ok)
                return()
            ensured <- checked$ensured; model2 <- checked$model2; ensured2 <- checked$ensured2

            # 2. The button starts the calculation (see .readyWithoutButton()).
            # ES: El botón inicia el cálculo (ver .readyWithoutButton()).
            if (!isTRUE(self$options$run) && !private$.readyWithoutButton(model, linked, problem, .))
                return()

            self$results$instructions$setVisible(FALSE)
            for (nm in c("summary", "compareItems"))
                self$results[[nm]]$deleteRows()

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

            # 4. Embeddings (kept in memory per texts, model and prefix).
            S <- private$.similarity(model, ensured$path, texts, prefix, .)

            # 4b. Optional second model: the same texts, compared with the first.
            # ES: Segundo modelo opcional: los mismos textos, comparados con el primero.
            S2 <- if (!is.null(model2))
                private$.similarity(model2, ensured2$path, texts, model2$prefix, .)

            # 5. Tables and plot.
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

            private$.fillSummary(S, labels, factor, texts, .)
            private$.fillPairs(S, labels, factor_cmp, texts, cutoff, .)
            wb <- private$.fillWithinBetween(S, factor_cmp, .)
            private$.fillGroups(S, labels, cutoff, .)
            sfa <- if (isTRUE(self$options$showSfa)) private$.fillSfa(S, labels, factor, .)
            psy <- private$.fillPsychometrics(S, labels, items, factor, cutoff, .)
            .is_insert_notices(self$results, self$options, psy$warnings)

            cmp <- if (!is.null(S2)) private$.fillCompare(S, S2, labels, model, model2, .)
            private$.setPlotStates(S, S2, labels, factor, cutoff, hc, texts, prefix, model, model2, cmp, .)
            private$.teach(lang, model, S, labels, factor, texts, cutoff, wb, cmp, model2, psy, sfa)

            if (isTRUE(self$options$showRepro))
                private$.fillRepro(lang, labels, texts, factor, prefix, model, ensured, model2, ensured2, cutoff, wb, cmp, psy)

            private$.note(sprintf(.("Total time: %.2f s"), proc.time()[["elapsed"]] - t0))
        },

        # The instructions, the card of each model, the table of the models of the list and
        # the guides: everything that only depends on the options.
        # ES: Las instrucciones, la ficha de cada modelo, la tabla de los modelos de la lista
        # y las guías: todo lo que solo depende de las opciones.
        .describeModels = function(model, lang) {
            . <- lang$tr
            # The instructions are shown while the analysis has no results yet; they are
            # hidden once the calculation goes ahead (in .run(), after the button).
            # ES: Las instrucciones se muestran mientras el análisis no tiene resultados;
            # se ocultan cuando el cálculo sigue adelante (en .run(), tras el botón).
            self$results$instructions$setContent(.is_instructions_html(.))
            self$results$instructions$setVisible(TRUE)
            # One card for the main model and, when two models are compared, one for the second.
            # ES: Una ficha para el modelo principal y, si se comparan dos modelos, otra para el segundo.
            cm_info <- self$options$compareModel
            two <- !identical(cm_info, "none") && !identical(cm_info, model$id)
            self$results$modelInfo$setContent(paste0(
                .is_model_info_html(model, ., if (two) .("Main model")),
                if (two) .is_model_info_html(.is_model(cm_info, .is_custom_path(self$options), self$options$customPrefix), ., .("Second model"))))
            private$.fillModelsInfo(model, .)
            private$.setGuides(lang)
        },

        # Check the main model and the second one, when there is one (and download them if
        # allowed); each has its row in the status table. `ok` is FALSE when a model is not
        # ready, and then the run stops there.
        # ES: Comprobar el modelo principal y el segundo, si lo hay (y descargarlos si se
        # permite); cada uno tiene su fila en la tabla de estado. `ok` es FALSE si un modelo
        # no está listo, y entonces la ejecución se detiene ahí.
        .checkModels = function(model, folder, .) {
            ensured <- .is_ensure_model(
                model, folder,
                allow_download = self$options$allowDownload,
                redownload     = self$options$redownload,
                checkpoint     = function() private$.checkpoint(),
                note           = function(text) private$.note(text),
                . = .)
            private$.setStatus(model, .is_status_text(ensured$code, .), ensured$path, folder, 1)

            model2 <- NULL; ensured2 <- NULL
            cm <- self$options$compareModel
            if (!identical(cm, "none")) {
                if (identical(cm, model$id)) {
                    private$.note(.("The comparison model is the same as the main model, so there is nothing to compare."))
                } else {
                    model2 <- .is_model(cm, .is_custom_path(self$options), self$options$customPrefix)
                    ensured2 <- .is_ensure_model(
                        model2, folder,
                        allow_download = self$options$allowDownload,
                        redownload     = FALSE,
                        checkpoint     = function() private$.checkpoint(),
                        note           = function(text) private$.note(text),
                        . = .)
                    private$.setStatus(model2, .is_status_text(ensured2$code, .), ensured2$path, folder, 2)
                }
            }
            # The warnings of a model file of the user, as jamovi notices.
            # ES: Las advertencias de un archivo de modelo del usuario, como avisos de jamovi.
            if (identical(ensured$code, "custom") || identical(ensured2$code, "custom"))
                .is_insert_notices(self$results, self$options,
                                   c(.is_custom_notices(model, ., model2),
                                     .is_custom_source_notice(.is_custom_source(self$options), model, ., model2)),
                                   tag = "islModel")
            ready <- c("cached", "downloaded", "custom")
            ok <- ensured$code %in% ready && (is.null(ensured2) || ensured2$code %in% ready)
            list(ok = ok, ensured = ensured, model2 = model2, ensured2 = ensured2)
        },

        # Without the button, the results are still shown when every embedding they need is
        # already in memory (the texts and the models did not change): then only options that
        # do not call a model changed (cutoff, guides, psychometric link...) and recalculating
        # is instantaneous. Otherwise a notice asks for the button and the run stops.
        # ES: Sin el botón, los resultados se muestran igual si todas las incrustaciones
        # necesarias ya están en memoria (no cambiaron los textos ni los modelos): entonces
        # solo cambiaron opciones que no llaman a un modelo y recalcular es instantáneo. Si
        # no, un aviso pide el botón y la ejecución se detiene.
        .readyWithoutButton = function(model, linked, problem, .) {
            # Matrices saved with the file (state of the heat map): they let a reopened
            # file show its results without pressing the button. They hold numbers only,
            # never the texts.
            # ES: Matrices guardadas con el archivo (estado del mapa de calor): permiten
            # que un archivo reabierto muestre sus resultados sin pulsar el botón. Solo
            # contienen números, nunca los textos.
            saved <- private$.savedMatrices()
            ready <- !nzchar(problem) && nrow(linked$items) >= 2
            if (ready) {
                t0_texts <- linked$items$text
                p0 <- if (nzchar(self$options$prefix)) self$options$prefix else model$prefix
                keys <- list(.is_sim_key(t0_texts, model, p0))
                cm <- self$options$compareModel
                if (!identical(cm, "none") && !identical(cm, model$id)) {
                    m2 <- .is_model(cm, .is_custom_path(self$options), self$options$customPrefix)
                    keys <- c(keys, list(.is_sim_key(t0_texts, m2, m2$prefix)))
                }
                ready <- all(vapply(keys, function(k) !is.null(saved[[k]]), logical(1)))
            }
            if (!ready) {
                private$.note(.("The model is ready. Press \"Activate calculations\" to calculate."))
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
                sim$setNote("cut", sprintf(.("The table shows the first %d of the %d items so that it fits on a page. The heat map, the pairs, the network and the other results use all the items; to see more of this table, raise \"Items shown in the matrix table\"."), length(shown), length(labels)), init = FALSE)
        },

        # The states that the graphics draw from (small pieces only, so that exports work).
        # ES: Los estados de los que dibujan los gráficos (solo piezas pequeñas).
        .setPlotStates = function(S, S2, labels, factor, cutoff, hc, texts, prefix, model, model2, cmp, .) {
            order <- if (isTRUE(self$options$orderByClusters) && !is.null(hc)) hc$order
                     else seq_along(labels)
            mats <- stats::setNames(list(S), .is_sim_key(texts, model, prefix))
            if (!is.null(S2))
                mats[[.is_sim_key(texts, model2, model2$prefix)]] <- S2
            self$results$heatmap$setState(list(S = S, labels = labels, order = order, mats = mats))
            if (!is.null(hc))
                self$results$dendrogram$setState(.is_dendro_segments(hc, labels))
            self$results$semNetwork$setState(list(
                S = S, labels = labels, factor = factor, cutoff = cutoff))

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
                    item$setState(list(S = S[idx, idx, drop = FALSE], labels = labels[idx],
                                       factor = factor[idx], cutoff = cutoff, only = f))
                }

            if (!is.null(cmp)) {
                lo <- lower.tri(S)
                idx2 <- which(lo, arr.ind = TRUE)
                v1 <- S[lo]; v2 <- S2[lo]
                rank_diff <- abs(rank(v1) - rank(v2))
                worst <- order(rank_diff, decreasing = TRUE)[seq_len(min(5, length(v1)))]
                self$results$modelScatter$setState(list(
                    v1 = v1, v2 = v2, rho = cmp$rho, name1 = model$name, name2 = model2$name,
                    worst = worst, pair = paste(labels[idx2[, 2]], labels[idx2[, 1]], sep = " \u2013 ")))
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
                private$.note(sprintf(.("Embeddings reused from this session (%s)."), model$name))
                return(cached)
            }
            emb <- if (isTRUE(model$custom)) {
                private$.note(.("Own model: the file was not verified by the module."))
                e <- tryCatch(.is_embed(path, texts, prefix, checkpoint = function() private$.checkpoint()),
                              error = function(e) {
                                  .is_keep_restart(e)
                                  jmvcore::reject(sprintf(.("The file could not be used as an embedding model: %s"), conditionMessage(e)), code = "custom_model")
                              })
                if (!all(is.finite(e$E)) || ncol(e$E) < 2 || all(apply(e$E, 2, stats::sd) < 1e-12))
                    jmvcore::reject(.("The file loaded but its vectors are not valid embeddings: use a GGUF model made to produce text embeddings."), code = "custom_model")
                .is_state$custom_dim <- ncol(e$E)
                e
            } else .is_embed(path, texts, prefix, checkpoint = function() private$.checkpoint())
            private$.note(sprintf(.("Model loading: %.2f s (%s)"), emb$seconds_load,
                                  if (emb$loaded) .("new load") else .("context reused")))
            private$.note(sprintf(.("Embeddings: %d items x %d dimensions in %.2f s"),
                                  nrow(emb$E), ncol(emb$E), emb$seconds_embed))
            .is_cosine(emb$E)
        },

        # The similarity matrices kept in the state of the heat map (by texts, model and
        # prefix): jamovi keeps that state while none of the options of its clearWith change
        # and saves it with the file, so it is the only cache of the matrices.
        # ES: Las matrices de similitud guardadas en el estado del mapa de calor (por textos,
        # modelo y prefijo): jamovi conserva ese estado mientras no cambie ninguna opción de su
        # clearWith y lo guarda con el archivo, así que es la única caché de las matrices.
        .savedMatrices = function() {
            saved <- tryCatch(self$results$heatmap$state$mats, error = function(e) NULL)
            if (is.list(saved)) saved else list()
        },

        # Reproducibility record: versions, seeds and the equivalent R code of this run.
        # ES: Registro de reproducibilidad: versiones, semillas y código R equivalente.
        .fillRepro = function(lang, labels, texts, factor, prefix, model, ensured, model2, ensured2, cutoff, wb = NULL, cmp = NULL, psy = NULL) {
            . <- lang$tr
            opt <- self$options
            # A model file of the user: its SHA-256 goes in the record (computed once per file).
            # ES: Un archivo de modelo del usuario: su SHA-256 va en el registro (se calcula una vez).
            for (m in list(model, model2))
                if (!is.null(m) && isTRUE(m$custom) && file.exists(m$path)) {
                    if (is.null(.is_state$sha[[m$sha256]]))
                        .is_state$sha[[m$sha256]] <- .is_sha256(m$path)
                    private$.note(sprintf(.("Own model file: %s (%s); SHA-256: %s"), m$path,
                                          .is_fmt_size(file.size(m$path)), .is_state$sha[[m$sha256]]))
                }
            models <- list(list(path = ensured$path, prefix = prefix))
            if (!is.null(model2) && !is.null(ensured2))
                models[[2]] <- list(path = ensured2$path, prefix = model2$prefix)
            code <- .is_repro_code(labels, texts, factor, models, cutoff, as.integer(opt$seed), opt)
            seeds <- sprintf(.("Seed of the permutation tests: %d."), as.integer(opt$seed))
            version <- function(pkg) tryCatch(as.character(utils::packageVersion(pkg)), error = function(e) "?")
            method <- .is_method_text(., list(
                n = length(labels), model = model$name, dim = if (is.na(model$dim)) (if (is.null(.is_state$custom_dim)) NA_integer_ else .is_state$custom_dim) else model$dim, edgemodelr = version("edgemodelr"),
                prefix = prefix, cutoff = cutoff, cutoff_type = opt$cutoffType, cutoff_value = opt$cutoffValue,
                seed = opt$seed, wb = wb, model2 = if (!is.null(cmp)) model2$name, rho_models = if (!is.null(cmp)) cmp$rho,
                cfa = if (!is.null(psy$link) && !is.null(psy$n_fit))
                    list(n = psy$n_fit, factors = psy$n_factors, scale = opt$itemScale, lavaan = version("lavaan"),
                         rho = psy$link$rho, p = psy$link$p),
                dif_group = if (!is.null(psy$dif) && !is.null(opt$groupVar) && nzchar(opt$groupVar)) opt$groupVar))
            self$results$reproducibility$setContent(paste0(.is_repro_block(lang, seeds), .is_method_block(lang, method)))
            self$results$reproducibilityCode$setContent(.is_code_html(code))
        },

        # Agreement between the two models: a short table and one row per item.
        # ES: Acuerdo entre los dos modelos: una tabla corta y una fila por ítem.
        .fillCompare = function(S1, S2, labels, model1, model2, .) {
            cmp <- .is_compare_models(S1, S2, labels)
            tbl <- self$results$modelCompare
            tbl$addRow(rowKey = 1, values = list(
                rho = cmp$rho, pairs = cmp$n_pairs, topK = cmp$top_k, shared = cmp$top_shared))
            tbl$setNote("models", sprintf(.("Models compared: %s and %s."), model1$name, model2$name), init = FALSE)
            if (is.na(cmp$rho))
                tbl$setNote("na", .("The correlation is not computable: it needs at least three pairs with different similarities."), init = FALSE)
            if (any(is.na(cmp$items$rho)))
                tbl$setNote("na_items", .("Agreement by item needs at least four items."), init = FALSE)
            it <- self$results$compareItems
            for (i in seq_len(nrow(cmp$items)))
                it$addRow(rowKey = i, values = list(
                    item = cmp$items$item[i], rho = cmp$items$rho[i],
                    partner1 = cmp$items$partner1[i], partner2 = cmp$items$partner2[i]))
            cmp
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
            data <- if (has_vars) private$.itemData(items$variable) else NULL
            no_data <- if (!has_vars) .("These tables need the variables of the data set in the factor boxes, linked to the item texts.")
                       else if (is.null(data)) .("The data of the items could not be read.")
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
                # The diagram uses a second-order model only when it is asked for.
                if (isTRUE(opt$showFittedDiagram) && isTRUE(opt$secondOrder) && !inherits(fit, "error") &&
                    fit$factors >= 3)
                    fit_diag <- tryCatch(.is_memo(self$results$residualFit, .is_memo_key("cfa", data, labels, factor, ord, TRUE),
                                                  .is_cfa_residuals(data, labels, factor, ordinal = ord,
                                                                    second = TRUE, checkpoint = ck)),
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
                        tbl$setNote("slow", sprintf(.("Fitting this factor model took %.0f minutes. With many items lavaan can take that long; the fit is kept while the data, the factors and the scale of the items do not change, so changing the options of the graphics does not fit it again."), fit$seconds / 60), init = FALSE)
                    ltbl$addRow(rowKey = 1, values = list(
                        rho = if (!is.null(mt)) mt$rho else NA_real_, p = if (!is.null(mt)) mt$p else NA_real_,
                        pairs = sum(!is.na(res)), flagged = sum(.is_residual_rule(res, cut)),
                        candidates = length(cand)))
                    ltbl$setNote("cand", sprintf(.("Candidates: similarity at or above %.3f (%s) and residual correlation at or above %s."),
                                                sim_thr, if (!is.na(cutoff)) .("your cutoff") else .("the top quarter of the pairs"),
                                                format(cut)), init = FALSE)
                    ord <- order(abs(res), decreasing = TRUE, na.last = NA)
                    ptbl <- self$results$residualPairs
                    yes_no <- c(`TRUE` = .("Yes"), `FALSE` = .("No"))
                    for (j in seq_len(min(length(ord), max(1, opt$topN))))
                        ptbl$addRow(rowKey = j, values = list(
                            pair = pair_label(ord[j]), similarity = sims[ord[j]], residual = res[ord[j]],
                            candidate = unname(yes_no[as.character(ord[j] %in% cand)])))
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
                say(tbl, .("Place a grouping variable in its box to compute this table."))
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
                    out$warnings <- c(out$warnings, attr(d, "warnings"))
                }
            }
            out
        },

        # Items compared with the rest of the scale.
        # ES: Ítems comparados con el resto de la escala.
        .fillSummary = function(S, labels, factor, texts, .) {
            tbl <- self$results$summary
            sm <- .is_item_summary(S, labels, factor, texts)
            yes_no <- c(`TRUE` = .("Yes"), `FALSE` = .("No"))
            for (i in seq_len(nrow(sm)))
                tbl$addRow(rowKey = i, values = list(
                    item = sm$item[i], factor = if (is.na(sm$factor[i])) "" else sm$factor[i],
                    mean = sm$mean[i], max = sm$max[i], partner = sm$partner[i],
                    z = sm$z[i], words = sm$words[i],
                    atypical = if (nrow(sm) >= 10) unname(yes_no[as.character(sm$atypical[i])]) else "-"))
            if (nrow(sm) < 10)
                tbl$setNote("atypical", .("With fewer than 10 items the atypical flag is not applied: the z of the mean is unstable. It is a description, not a test."))
            else
                tbl$setNote("atypical", .("Atypical: the mean similarity with the rest of the scale is more than two standard deviations below the average of the items. It is a description, not a test."))
        },

        # The most similar pairs, or the pairs at or above the user's cutoff.
        # ES: Los pares más similares, o los iguales o por encima del umbral.
        .fillPairs = function(S, labels, factor, texts, cutoff, .) {
            tbl <- self$results$pairs
            pairs <- .is_pair_table(S, labels, factor, texts, self$options$topN, cutoff)
            relation <- c(within = .("Within"), between = .("Between"))
            for (i in seq_len(nrow(pairs)))
                tbl$addRow(rowKey = i, values = list(
                    rank = i, item1 = pairs$item1[i], item2 = pairs$item2[i],
                    similarity = pairs$similarity[i],
                    relation = if (is.na(pairs$relation[i])) "" else unname(relation[pairs$relation[i]]),
                    overlap = pairs$overlap[i], shared = pairs$shared[i]))
            if (is.na(cutoff)) {
                tbl$setNote("cutoff", .("No cutoff is set: the most similar pairs are listed. Set a cutoff in the options to flag pairs."))
            } else {
                above <- sum(S[lower.tri(S)] >= cutoff)
                tbl$setNote("cutoff", sprintf(.("%d pairs are at or above the cutoff (cosine %.3f); at most %d are listed."),
                                              above, cutoff, self$options$topN))
            }
            tbl$setNote("shared", .("Shared words are a clue about the wording, not an explanation of what the model did: similar meaning with few shared words suggests a paraphrase."))
        },

        # Mean similarity within and between factors, with a permutation test.
        # ES: Similitud media dentro y entre factores, con una prueba de permutación.
        .fillWithinBetween = function(S, factor, .) {
            tbl <- self$results$withinBetween
            wb <- .is_within_between(S, factor, seed = self$options$seed, checkpoint = function() private$.checkpoint())
            if (is.null(wb)) {
                # The table has no text column, so the explanation goes in a note.
                # ES: La tabla no tiene columna de texto, así que la explicación va en una nota.
                tbl$addRow(rowKey = 1, values = list())
                tbl$setNote("na", .("This comparison needs at least two factors, each with items."), init = FALSE)
                return(invisible(NULL))
            }
            tbl$addRow(rowKey = 1, values = list(
                within = wb$within, between = wb$between, difference = wb$difference,
                p = wb$p, nWithin = wb$n_within, nBetween = wb$n_between))
            tbl$setNote("test", .("The p value comes from shuffling the factor labels among the items (2000 permutations); the pairs share items, so an ordinary test would not be valid."))
            invisible(wb)
        },

        # Semantic factor analysis: exploratory factor analysis of the cosine matrix.
        # ES: Análisis factorial semántico: análisis factorial exploratorio de la matriz de cosenos.
        .fillSfa = function(S, labels, factor, .) {
            fit <- self$results$sfaFit
            n_user <- length(unique(stats::na.omit(factor)))
            k <- if (self$options$sfaFactors > 0) self$options$sfaFactors else n_user
            reason <- NULL
            if (k < 1) {
                reason <- .("Define the factors in the Factors box, or set the number of semantic factors, to run the analysis.")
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
            fit$setNote("how", .("Exploratory factor analysis of the cosine matrix (minimum residual, oblimin). RMSR is the root mean square of the residuals between the matrix and the model. The result depends on the embedding model and does not replace an analysis with responses."), init = FALSE)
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
            ev$setNote("how", .("Only for orientation: no rule for the number of factors is applied automatically, because the rules designed for responses are not reliable with matrices of embeddings. A first eigenvalue much larger than the rest is typical of embeddings, since all the texts share much of their meaning."), init = FALSE)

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
                    assigned = sfa$assigned[i], top = sfa$top[i],
                    matches = if (is.na(expected[i])) "-" else if (identical(sfa$assigned[i], expected[i])) .("Yes") else .("No")), vals))
            }
            lo$setNote("how", .("Loadings of the items on the semantic factors (the factors are numbered in the order of the analysis, not by size). The highest loading is the one that decides the semantic factor of each item."), init = FALSE)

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
                cg$setNote("how", .("Tucker's congruence between the loadings of each semantic factor and the items of each of your factors: near 1 means the same pattern. Each of your factors is matched with the semantic factor it resembles most, without using one semantic factor twice."), init = FALSE)
            } else {
                cg$addRow(rowKey = 1, values = list(factor = "-"))
                cg$setNote("na", .("The congruence needs two or more factors defined in the Factors box."), init = FALSE)
            }
            sfa
        },

        # Groups of near-redundant items at the user's cutoff.
        # ES: Grupos de ítems casi redundantes con el umbral del usuario.
        .fillGroups = function(S, labels, cutoff, .) {
            tbl <- self$results$groups
            if (is.na(cutoff)) {
                tbl$addRow(rowKey = 1, values = list(
                    members = .("Set a cutoff in the options to find groups of connected items.")))
                return(invisible(NULL))
            }
            groups <- .is_redundant_groups(S, labels, cutoff)
            all_pass <- mean(S[lower.tri(S)] >= cutoff) >= 0.9
            if (all_pass)
                tbl$setNote("cut", .("The cutoff keeps almost every pair, so these groups cannot be read as redundancy: raise the cutoff."), init = FALSE)
            for (g in seq_along(groups))
                tbl$addRow(rowKey = g, values = list(
                    group = g, size = groups[[g]]$size,
                    members = paste(groups[[g]]$items, collapse = ", "),
                    mean = groups[[g]]$mean, minSim = groups[[g]]$min, density = groups[[g]]$density,
                    candidate = if (all_pass) "-" else if (groups[[g]]$complete) .("Yes") else .("No")))
            if (length(groups) == 0)
                tbl$addRow(rowKey = 1, values = list(
                    members = .("No items are linked at this cutoff.")))
            else
                tbl$setNote("how", .("Items that resemble the same other items end up in one group: each group is a set of items linked by pairs at or above the cutoff, not necessarily interchangeable ones. Only a group whose pairs all reach the cutoff (share 1) is a candidate for redundancy."))
        },

        # Heat map of the similarity matrix; reads only the saved state.
        # ES: Mapa de calor de la matriz de similitud; lee solo el estado.
        .heatmap = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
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
            hi <- .is_edge_colour(po$ecol, pal)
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
                ggplot2::geom_text(data = lay$items, ggplot2::aes(x = x, y = 0, label = item), size = po$lsize, colour = po$lcol)
            for (k in seq_len(nrow(lay$factors))) {
                e <- .is_ellipse(lay$factors$x[k], lay$factors$y[k], lay$factors$rx[k], lay$factors$ry[k])
                g <- g + ggplot2::geom_polygon(data = e, ggplot2::aes(x = x, y = y), fill = "white", colour = "grey20")
            }
            g <- g + ggplot2::geom_text(data = lay$factors, ggplot2::aes(x = x, y = y, label = group), size = po$lsize * 1.06, colour = po$lcol)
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
                e <- .is_ellipse(lay$top$node$x, lay$top$node$y, lay$top$node$rx, lay$top$node$ry)
                te <- lay$top$edges
                te$lw <- w(te$label)
                g <- g + ggplot2::geom_polygon(data = e, ggplot2::aes(x = x, y = y), fill = "white", colour = "grey20") +
                    ggplot2::geom_text(data = data.frame(x = lay$top$node$x, y = lay$top$node$y, label = .("Second order")),
                                       ggplot2::aes(x = x, y = y, label = label), size = po$lsize * 1.06, colour = po$lcol) +
                    ggplot2::geom_segment(data = te, ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = lw),
                                          arrow = arrow_end, colour = "grey30") +
                    .is_vlabel(po$elabels, 
                        data = data.frame(x = te$x + 0.5 * (te$xend - te$x), y = te$y + 0.5 * (te$yend - te$y), label = lab(te$label)),
                        ggplot2::aes(x = x, y = y, label = label), size = po$elsize, label.size = 0,
                        label.padding = grid::unit(0.08, "lines"))
            }
            model_note <- if (!is.null(state$second)) .("This diagram uses the model with a second-order factor, so its residuals can differ from those of the tables, which come from the model without it.") else ""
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
                                   size = po$lsize * 0.9, colour = po$lcol, nudge_y = diff(range(df$res)) * 0.04, check_overlap = TRUE) +
                ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.18))) +
                ggplot2::labs(x = .("Similarity of the wording (cosine)"), y = .("Residual correlation"),
                              subtitle = sub, title = if (nzchar(po$title)) po$title,
                              colour = if (nzchar(po$ltitle)) po$ltitle) +
                ggtheme +
                ggplot2::scale_colour_manual(values = if (use_types) cols else cols[1]) +
                .is_legend_theme(po)
            if (!use_types)
                g <- g + ggplot2::guides(colour = "none")
            print(g)
            TRUE
        },

        # Plot of the similarities of the pairs with one model against the other.
        # ES: Gráfico de las similitudes de los pares con un modelo frente al otro.
        .modelscatter = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            lang <- .is_lang(self$options)
            . <- lang$tr
            df <- data.frame(v1 = state$v1, v2 = state$v2, pair = state$pair, stringsAsFactors = FALSE)
            if (nrow(df) < 3)
                return(FALSE)
            sub <- if (!is.na(state$rho)) sprintf(.("Spearman %.2f"), state$rho) else NULL
            pal <- .is_global_palette(1, theme, type = "color")
            po <- .is_plot_opts(self$options)
            g <- ggplot2::ggplot(df, ggplot2::aes(x = v1, y = v2)) +
                .is_trend(po$trend) +
                ggplot2::geom_point(colour = pal[1], size = po$psize, alpha = 0.85) +
                ggplot2::geom_text(data = df[state$worst, , drop = FALSE], ggplot2::aes(label = pair),
                                   size = po$lsize * 0.9, colour = po$lcol, nudge_y = diff(range(df$v2)) * 0.04, check_overlap = TRUE) +
                ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.05, 0.18))) +
                ggplot2::labs(x = sprintf(.("Cosine with %s"), state$name1), y = sprintf(.("Cosine with %s"), state$name2),
                              subtitle = sub, title = if (nzchar(po$title)) po$title) +
                ggtheme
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
            hi <- .is_edge_colour(po$ecol, pal)
            lims <- if (nrow(lay$edges) > 0) range(lay$edges$sim) else c(0, 1)
            if (diff(lims) < 1e-9) lims <- lims + c(-0.01, 0.01)
            shape <- c(circle = 21, square = 22, diamond = 23, triangle = 24)[[po$shape]]
            g <- ggplot2::ggplot()
            if (nrow(lay$edges) > 0) {
                g <- g + ggplot2::geom_segment(
                    data = lay$edges,
                    ggplot2::aes(x = x, y = y, xend = xend, yend = yend, linewidth = sim, alpha = sim),
                    colour = hi, lineend = "round")
                g <- g + .is_vtext(po$nlabels,
                    data = data.frame(x = (lay$edges$x + lay$edges$xend) / 2, y = (lay$edges$y + lay$edges$yend) / 2,
                                      label = formatC(lay$edges$sim, format = "f", digits = po$digits)),
                    ggplot2::aes(x = x, y = y, label = label), size = po$elsize)
            }
            g <- g + ggplot2::geom_point(
                    data = lay$nodes, ggplot2::aes(x = x, y = y, size = strength, fill = group),
                    shape = shape, colour = "grey20", stroke = 0.6) +
                ggplot2::geom_text(data = lay$nodes, ggplot2::aes(x = x, y = y, label = item),
                                   size = po$lsize * 0.94, colour = po$lcol) +
                ggplot2::scale_linewidth(range = c(0.3, po$esize), limits = lims,
                                         name = if (nzchar(po$ltitle)) po$ltitle else .("Cosine")) +
                ggplot2::scale_alpha(range = c(0.35, 0.95), limits = lims, guide = "none") +
                ggplot2::scale_size(range = c(po$node * 0.75, po$node * 1.33), guide = "none") +
                ggplot2::coord_equal(clip = "off") +
                ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.12)) +
                ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = 0.12)) +
                ggplot2::labs(x = NULL, y = NULL, fill = .("Factor"),
                              title = if (nzchar(po$title)) po$title else state$only,
                              caption = paste(strwrap(paste(.("Nodes: items, placed by closeness in meaning; size = mean cosine with all the other items. Lines: pairs at or above the cutoff, thicker = closer in meaning. Similarity of the wording, not of the answers."), if (nrow(lay$edges) < n_pass) sprintf(.("Only the %d strongest of the %d pairs that pass the cutoff are drawn (see the option for the maximum number of lines)."), nrow(lay$edges), n_pass) else if (n_pass > 25) .("Many pairs pass the cutoff: raise it, or use the option to hide the weaker lines, to see only the strongest.") else ""), width = 100), collapse = "\n")) +
                ggtheme +
                ggplot2::scale_fill_manual(values = cols, labels = function(v) ifelse(v == "", .("No factor"), v)) +
                .is_no_axes() +
                ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0, size = 8)) +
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
