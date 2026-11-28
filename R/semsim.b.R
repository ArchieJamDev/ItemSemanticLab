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
    private = list(
        .log = character(),

        # Record a line of technical information.
        # ES: Registrar una línea de información técnica.
        .note = function(...) {
            private$.log <- c(private$.log, paste0(...))
            self$results$info$setContent(paste(private$.log, collapse = "\n"))
        },

        .setStatus = function(model, text, path, folder) {
            size <- if (file.exists(path)) file.size(path) else NA
            self$results$status$setRow(rowNo = 1, values = list(
                model  = model$name,
                size   = .is_fmt_size(size),
                state  = text,
                folder = folder))
        },

        # Fill the link table, or explain what is wrong with the link.
        # ES: Llenar la tabla de vínculo, o explicar qué falla en el vínculo.
        .fillLink = function(linked, problem, .) {
            tbl <- self$results$link
            if (nzchar(problem)) {
                tbl$setNote("problem", problem)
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

        # Build the matrix table: columns and rows must be built in .run()
        # because .init() receives header-only data (zero rows).
        # ES: Construir la tabla de la matriz en .run(): .init() recibe datos
        # sin filas.
        .prepareSim = function(labels) {
            sim <- self$results$sim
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

            model <- .is_model(self$options$model)
            self$results$modelInfo$setContent(.is_model_info_html(model, .))

            folder <- .is_cache_dir()
            private$.note(.("R:"), " ", R.version.string)
            private$.note("edgemodelr: ", as.character(utils::packageVersion("edgemodelr")))
            private$.note(.("Cache folder:"), " ", folder)

            # 0. Link between the variables of the "Items" box and the texts of the
            #    editor. It is shown even before the model is ready.
            # ES: Vínculo entre las variables de la caja «Items» y los textos del
            # editor. Se muestra incluso antes de que el modelo esté listo.
            linked  <- .is_link_items(self$options$itemsText, self$options$vars, .("Item %d"))
            problem <- if (length(linked$problems) > 0) .is_link_message(linked$problems, .) else ""
            private$.fillLink(linked, problem, .)

            # 1. Check the model (and download it if allowed).
            ensured <- .is_ensure_model(
                model, folder,
                allow_download = self$options$allowDownload,
                redownload     = self$options$redownload,
                checkpoint     = function() private$.checkpoint(),
                note           = function(text) private$.note(text),
                . = .)
            private$.setStatus(model, .is_status_text(ensured$code, .), ensured$path, folder)
            if (!ensured$code %in% c("cached", "downloaded"))
                return()

            # 2. Calculations only run when the button is pressed.
            if (!isTRUE(self$options$run)) {
                private$.note(.("The model is ready. Press \"Activate calculations\" to calculate."))
                return()
            }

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
            key <- digest::digest(list(texts, model$sha256, prefix))
            cached <- .is_state$cache[[key]]
            if (is.null(cached)) {
                emb <- .is_embed(ensured$path, texts, prefix,
                                 checkpoint = function() private$.checkpoint())
                private$.note(sprintf(.("Model loading: %.2f s (%s)"), emb$seconds_load,
                                      if (emb$loaded) .("new load") else .("context reused")))
                private$.note(sprintf(.("Embeddings: %d items x %d dimensions in %.2f s"),
                                      nrow(emb$E), ncol(emb$E), emb$seconds_embed))
                S <- .is_cosine(emb$E)
                fresh <- list()
                fresh[[key]] <- S
                .is_state$cache <- c(fresh, utils::head(.is_state$cache, 3))
            } else {
                S <- cached
                private$.note(.("Embeddings reused from this session."))
            }

            # 5. Tables and plot.
            private$.prepareSim(labels)
            sim <- self$results$sim
            for (i in seq_along(labels)) {
                vals <- as.list(S[i, ])
                names(vals) <- paste0("c", seq_along(labels))
                sim$setRow(rowKey = i, values = vals)
            }

            pairs <- .is_top_pairs(S, labels, self$options$topN)
            tbl <- self$results$pairs
            for (i in seq_len(nrow(pairs)))
                tbl$addRow(rowKey = i, values = list(
                    rank = i, item1 = pairs$item1[i], item2 = pairs$item2[i],
                    similarity = pairs$similarity[i]))

            self$results$heatmap$setState(list(S = S, labels = labels))

            private$.note(sprintf(.("Total time: %.2f s"), proc.time()[["elapsed"]] - t0))
        },

        # Heat map of the similarity matrix; reads only the saved state.
        # ES: Mapa de calor de la matriz de similitud; lee solo el estado.
        .heatmap = function(image, ggtheme, theme, ...) {
            state <- image$state
            if (is.null(state))
                return(FALSE)
            n <- length(state$labels)
            df <- expand.grid(row = seq_len(n), col = seq_len(n))
            df$sim <- as.vector(state$S[cbind(df$row, df$col)])
            pal <- .is_global_palette(1)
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
        })
)
