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
# Shared, purely structural helpers used across module .b.R files.
# ES: Helpers compartidos y puramente estructurales, usados por los archivos
# .b.R del módulo.
#
# Same contract as MokkenLab's shared-helpers.R: this file holds plumbing
# (translation, HTML assembly, the model catalog, the model cache and its
# download, embeddings, similarity, palettes). Narrative text lives in
# texts.R; statistical decisions live in each analysis' .b.R. Every helper
# uses the `.is_` prefix so that this module can be loaded next to the other
# Lab modules in the same R session without name clashes.
#
# ES: Mismo contrato que el shared-helpers.R de MokkenLab: este archivo
# contiene plomería (traducción, HTML, catálogo de modelos, caché de modelos
# y su descarga, incrustaciones, similitud, paletas). El texto narrativo vive
# en texts.R; las decisiones estadísticas viven en el .b.R de cada análisis.
# Cada helper usa el prefijo `.is_` para que este módulo pueda cargarse junto
# a los demás módulos Lab en la misma sesión de R sin choques de nombres.
# -----------------------------------------------------------------------------

# Package-level state that lives while jamovi's R engine lives: only what cannot
# be a result state. The loaded model context (a native handle that cannot be
# serialised), the forced re-download marks and the SHA-256 of the user's model
# files. The results (similarity matrices, factor model, DIF) are kept in the
# $state of the results elements instead.
# ES: Estado a nivel de paquete que vive mientras viva el motor R de jamovi: solo lo
# que no puede ser un estado de resultados. El contexto del modelo cargado (un
# recurso nativo que no se puede serializar), las marcas de descarga forzada y el
# SHA-256 de los archivos de modelo del usuario. Los resultados se guardan en el
# $state de los elementos de resultados.
.is_state <- new.env(parent = emptyenv())
.is_state$forced <- list()
.is_state$sha <- list()

# -----------------------------------------------------------------------------
# .is_lang()
#
# Input: options - self$options of the running analysis.
# Output: an environment with `tr`, the translator of this run (jamovi's
#   Options$translate(), which uses the language jamovi sends with every run).
#
# ES: Entrada: options de la ejecución. Salida: un entorno con `tr`, el
# traductor de esta ejecución (Options$translate() de jamovi).
# -----------------------------------------------------------------------------
.is_lang <- function(options) {
    lang <- new.env(parent = emptyenv())
    lang$tr <- function(text) {
        if (is.null(text) || length(text) != 1 || is.na(text) || !nzchar(text))
            return(text)
        tryCatch(options$translate(text), error = function(e) text)
    }
    lang
}

# -----------------------------------------------------------------------------
# .is_html_escape()
# Escape text that goes into an HTML result.
# ES: Escapar texto que va a un resultado HTML.
# -----------------------------------------------------------------------------
.is_html_escape <- function(x) {
    x <- as.character(x)
    x <- gsub("&", "&amp;", x, fixed = TRUE)
    x <- gsub("<", "&lt;", x, fixed = TRUE)
    x <- gsub(">", "&gt;", x, fixed = TRUE)
    x <- gsub("\"", "&quot;", x, fixed = TRUE)
    x
}

# Key of the in-memory (and saved) similarity matrix: the texts, the model and the
# prefix that produced it.
# ES: Clave de la matriz de similitud en memoria (y guardada): los textos, el modelo
# y el prefijo que la produjeron.
.is_sim_key <- function(texts, model, prefix)
    digest::digest(list(texts, model$sha256, prefix))

# -----------------------------------------------------------------------------
# .is_plot_opts() and friends
#
# The customisation options of the graphics, read once and with a value for every
# case where the option is empty.
# ES: Las opciones de personalización de los gráficos, leídas una vez y con un valor
# para el caso de que la opción esté vacía.
# -----------------------------------------------------------------------------
.is_plot_opts <- function(o) {
    num <- function(x, d) if (is.null(x) || length(x) != 1 || is.na(x)) d else as.numeric(x)
    chr <- function(x, d) if (is.null(x) || length(x) != 1 || is.na(x) || !nzchar(x)) d else as.character(x)
    list(title = chr(o$plotTitle, ""), layout = chr(o$networkLayout, "mds"),
         node = num(o$nodeSize, 12), shape = chr(o$nodeShape, "circle"), alpha = num(o$nodeAlpha, 0.85),
         psize = num(o$pointSize, 2.4), trend = !identical(o$showTrend, FALSE),
         lsize = num(o$labelSize, 3.4), lcol = chr(o$labelColor, "black"),
         esize = num(o$edgeSize, 2.8), ecol = chr(o$edgeColor, "theme"), emin = num(o$edgeMin, 0),
         maxlines = as.integer(num(o$maxLines, 30)),
         elabels = !identical(o$showEdgeLabels, FALSE), nlabels = isTRUE(o$showNetworkLabels),
         elsize = num(o$edgeLabelSize, 2.8), digits = as.integer(num(o$edgeLabelDigits, 2)),
         legend = !identical(o$showLegend, FALSE), lpos = chr(o$legendPosition, "right"),
         ltitle = chr(o$legendTitle, ""))
}

# Colour of the strongest lines.
# ES: Color de las líneas más fuertes.
.is_edge_colour <- function(name, pal)
    switch(name, theme = pal[1], dark = "grey20", blue = "#2166AC", green = "darkgreen",
           red = "firebrick", pal[1])

# Value labels and trend lines that the user can switch off: a NULL layer adds nothing.
# ES: Etiquetas de valores y líneas de tendencia que el usuario puede apagar: una capa
# NULL no añade nada.
.is_vlabel <- function(show, ...) if (isTRUE(show)) ggplot2::geom_label(...) else NULL
.is_vtext <- function(show, ...) if (isTRUE(show)) ggplot2::geom_text(...) else NULL
.is_trend <- function(show) {
    if (isTRUE(show))
        ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "grey30",
                             linetype = "dashed", linewidth = 0.6)
    else NULL
}
# .is_code_html(): R code as html that keeps its lines and its indentation also in the PDF export of the
# results, which ignores <br> and the line breaks of a preformatted block but keeps the items of a list on
# separate lines (the technical information uses the same device): every line is an item of a list
# without bullets and the leading spaces are non-breaking spaces. Copying it from jamovi gives the code
# back, line by line.
# ES: .is_code_html(): código R como html que conserva sus líneas y su sangría también en la exportación
# a PDF de los resultados, que ignora <br> y los saltos de línea de un bloque preformateado pero mantiene
# en líneas separadas los elementos de una lista (la información técnica usa el mismo recurso): cada línea
# es un elemento de una lista sin viñetas y los espacios iniciales son espacios duros. Al copiarlo desde
# jamovi se recupera el código, línea por línea.
.is_code_html <- function(code) {
    lines <- unlist(strsplit(paste(code, collapse = "\n"), "\n", fixed = TRUE))
    lines <- vapply(lines, function(l) {
        lead <- nchar(sub("^( *).*$", "\\1", l))
        paste0(strrep("\u00a0", lead), .is_html_escape(substring(l, lead + 1)))
    }, "")
    paste0("<ul style=\"list-style: none; font-family: Consolas, 'Courier New', monospace; font-size: 85%; margin: 0; padding-left: 0;\">",
           paste0("<li>", lines, "</li>", collapse = "\n"), "</ul>")
}

# .is_permute(): the draws of a permutation test, in the same order as replicate() would
# give them (so the results do not change), calling `checkpoint` every `chunk` draws so that
# jamovi can stop an out-of-date run. .is_keep_restart(): jamovi's checkpoint stops a run with
# an error whose code is "restart"; a handler that catches errors must pass it on.
# ES: .is_permute(): los sorteos de una prueba de permutación, en el mismo orden que daría
# replicate() (los resultados no cambian), llamando a `checkpoint` cada `chunk` sorteos para
# que jamovi pueda detener una ejecución desactualizada. .is_keep_restart(): el checkpoint
# de jamovi detiene la ejecución con un error de código "restart"; un manejador que captura
# errores debe dejarlo pasar.
.is_permute <- function(nperm, draw, checkpoint = function() NULL, chunk = 200L) {
    out <- numeric(nperm)
    for (i in seq_len(nperm)) {
        if ((i - 1L) %% chunk == 0L)
            checkpoint()
        out[i] <- draw()
    }
    out
}

# .is_memo(): keeps the result of a slow calculation (the factor model, the DIF regressions) while
# the data and the options that feed it do not change, so that changing a color or a label does
# not fit the model again. The result is kept in the $state of the results element that shows it
# (jamovi's own mechanism: the state is dropped when an option of its clearWith changes, and it is
# saved with the file), never in the R process. Only a result that was computed without error is
# kept, and only the last two (the first- and the second-order factor model). `key` identifies the
# inputs (see .is_memo_key()), so a state left from other inputs is never used.
# ES: .is_memo(): conserva el resultado de un cálculo lento (el modelo factorial, las regresiones
# del DIF) mientras no cambien los datos ni las opciones que lo alimentan, para que cambiar un
# color o una etiqueta no vuelva a ajustar el modelo. Se guarda en el $state del elemento de
# resultados que lo muestra (el mecanismo de jamovi: el estado se descarta cuando cambia una
# opción de su clearWith y se guarda con el archivo), nunca en el proceso de R. Solo se conserva
# un resultado calculado sin error, y solo los dos últimos. `key` identifica las entradas.
.is_memo <- function(element, key, expr) {
    kept <- tryCatch(element$state, error = function(e) NULL)
    if (!is.list(kept))
        kept <- list()
    hit <- kept[[key]]
    if (!is.null(hit))
        return(hit)
    value <- expr
    kept[[key]] <- value
    element$setState(utils::tail(kept, 2))
    value
}

.is_memo_key <- function(...) digest::digest(list(...))

.is_keep_restart <- function(e) {
    if (identical(e$code, "restart"))
        stop(e)
    invisible(e)
}

# A theme that removes every axis element of a drawing (network and diagrams, where the
# coordinates mean nothing). Each variant is blanked on its own: a theme of jamovi that sets
# `axis.text.x` or `axis.ticks.y` explicitly would otherwise override a blank `axis.text`.
# ES: Un tema que quita todos los elementos de los ejes de un dibujo (red y diagramas, donde
# las coordenadas no significan nada). Cada variante se vacía por separado: un tema de jamovi
# que define `axis.text.x` o `axis.ticks.y` explícitamente anularía un `axis.text` vacío.
.is_no_axes <- function() {
    b <- ggplot2::element_blank()
    ggplot2::theme(
        axis.text = b, axis.text.x = b, axis.text.y = b, axis.text.x.top = b,
        axis.text.x.bottom = b, axis.text.y.left = b, axis.text.y.right = b,
        axis.ticks = b, axis.ticks.x = b, axis.ticks.y = b, axis.ticks.x.top = b,
        axis.ticks.x.bottom = b, axis.ticks.y.left = b, axis.ticks.y.right = b,
        axis.ticks.length = ggplot2::unit(0, "pt"),
        axis.line = b, axis.line.x = b, axis.line.y = b, axis.line.x.top = b,
        axis.line.x.bottom = b, axis.line.y.left = b, axis.line.y.right = b,
        axis.title = b, axis.title.x = b, axis.title.y = b,
        panel.grid = b, panel.grid.major = b, panel.grid.minor = b, panel.border = b)
}

.is_legend_theme <- function(po)
    ggplot2::theme(legend.position = if (isTRUE(po$legend)) po$lpos else "none")

# A p value as written in a sentence: "< .001" or "= .007" (no leading zero).
# ES: Un valor p como se escribe en una frase: «< .001» o «= .007» (sin cero inicial).
.is_fmt_p <- function(p) {
    if (is.na(p)) return("= NA")
    if (p < 0.001) return("< .001")
    paste0("= ", sub("^0", "", sprintf("%.3f", p)))
}

# -----------------------------------------------------------------------------
# .is_html_block() / .is_html_list()
#
# HTML assembly for the teaching blocks: a heading inside the block (jamovi does
# not print the title of an Html result, and without a heading the reader cannot
# tell a guide from a result), justified paragraphs with a maximum width, and
# real <ul> lists instead of hyphen-prefixed prose. Text that goes into a native
# Table cell is never escaped: Table cells are plain text.
#
# ES: Ensamblado HTML de los bloques didácticos: un encabezado dentro del bloque
# (jamovi no muestra el título de un resultado Html y, sin encabezado, el lector
# no distingue una guía de un resultado), párrafos justificados con ancho
# máximo y listas <ul> reales. El texto de una celda de Table nativa nunca se
# escapa: las celdas de Table son texto plano.
# -----------------------------------------------------------------------------
.is_html_block <- function(title = NULL, text, raw = FALSE) {
    p_style <- "margin: 0.15em 0 0.65em 0; line-height: 1.40;"
    body <- if (isTRUE(raw)) paste(text, collapse = "\n")
            else paste0("<p style=\"", p_style, "\">", .is_html_escape(text), "</p>", collapse = "\n")
    if (!nzchar(body))
        return("")
    h_style <- "margin: 0.55em 0 0.50em 0; line-height: 1.25;"
    div_style <- "max-width: 7.25in; width: 100%; box-sizing: border-box; text-align: justify;"
    if (!is.null(title) && nzchar(title))
        body <- paste0("<h3 style=\"", h_style, "\">", .is_html_escape(title), "</h3>\n", body)
    paste0("<div style=\"", div_style, "\">\n", body, "\n</div>")
}

.is_html_list <- function(items) {
    items <- items[nzchar(items)]
    if (length(items) == 0)
        return("")
    li_style <- "margin: 0 0 0.30em 0; line-height: 1.40; text-align: justify;"
    list_style <- "margin: 0.15em 0 0.65em 0; padding-left: 1.35em;"
    paste0("<ul style=\"", list_style, "\">\n",
           paste0("<li style=\"", li_style, "\">", .is_html_escape(items), "</li>", collapse = "\n"),
           "\n</ul>")
}

# The block of one teaching guide (a section of texts.R "guide").
# ES: El bloque de una guía didáctica (una sección de «guide» en texts.R).
.is_guide_block <- function(lang, key)
    .is_html_block(.is_text(lang, "guide_titles", key),
                   .is_html_list(.is_text(lang, "guide", key)), raw = TRUE)

# The applied interpretation: paragraphs under their heading.
# ES: La interpretación aplicada: párrafos bajo su encabezado.
.is_interpretation_block <- function(lang, parts)
    .is_html_block(.is_text(lang, "common", "interp_title"), parts)

# "About your choices": an introduction and one paragraph per decision, headed
# by the decision and its selected value.
# ES: «Acerca de tus elecciones»: una introducción y un párrafo por decisión,
# encabezado por la decisión y su valor.
.is_choices_block <- function(lang, paragraphs) {
    p_style <- "margin: 0.15em 0 0.65em 0; line-height: 1.40;"
    parts <- paste0("<p style=\"", p_style, "\">",
                    .is_html_escape(.is_text(lang, "choices", "intro")), "</p>")
    for (p in paragraphs)
        parts <- c(parts, paste0("<p style=\"", p_style, "\"><strong>", .is_html_escape(p[1]),
                                 "</strong> ", .is_html_escape(p[2]), "</p>"))
    .is_html_block(.is_text(lang, "choices", "title"), parts, raw = TRUE)
}

# The key findings: findings, points of uncertainty and warnings; an empty list
# says so, so the reader knows that it was checked.
# ES: Los hallazgos clave: hallazgos, puntos de incertidumbre y advertencias; una
# lista vacía lo dice, para que el lector sepa que se revisó.
.is_key_block <- function(lang, key) {
    txt <- function(k) .is_text(lang, "key", k)
    p_style <- "margin: 0.15em 0 0.65em 0;"
    h_style <- "margin: 0.65em 0 0.20em 0; font-weight: bold;"
    section <- function(heading, lines, empty) {
        lines <- unique(lines)
        body <- if (length(lines) > 0) .is_html_list(lines)
                else paste0("<p style=\"", p_style, "\">", .is_html_escape(empty), "</p>")
        paste0("<p style=\"", h_style, "\">", .is_html_escape(heading), "</p>\n", body)
    }
    parts <- c(paste0("<p style=\"", p_style, "\">", .is_html_escape(txt("intro")), "</p>"),
               section(txt("h_findings"), key$findings, txt("none_findings")),
               section(txt("h_uncertain"), key$uncertain, txt("none_uncertain")),
               section(txt("h_warnings"), key$warnings, txt("none_warnings")))
    .is_html_block(.is_text(lang, "common", "key_title"), parts, raw = TRUE)
}

# -----------------------------------------------------------------------------
# .is_models_table() / .is_model()
#
# The model catalog: inst/models.csv (id, name, origin, commit, file, size,
# SHA-256, licence, prefix, dimension, download URL). A model without a URL
# is not hosted yet.
#
# ES: El catálogo de modelos: inst/models.csv. Un modelo sin URL aún no está
# alojado.
# -----------------------------------------------------------------------------
.is_models_table <- function() {
    path <- system.file("models.csv", package = "ItemSemanticLab")
    if (!nzchar(path))
        path <- file.path("inst", "models.csv")
    utils::read.csv(path, stringsAsFactors = FALSE, na.strings = c("", "NA"),
                    colClasses = c(prefix = "character"))
}

# A model file that the user provides. Its identity for the cache is the path, the size and
# the modification time (the SHA-256 of a large file is computed only for the record).
# ES: Un archivo de modelo que aporta el usuario. Su identidad para la caché es la ruta, el
# tamaño y la fecha de modificación (el SHA-256 de un archivo grande se calcula solo para el
# registro).
.is_custom_model <- function(path = "", prefix = "") {
    path <- trimws(gsub("^[\"']|[\"']$", "", trimws(path)))
    have <- nzchar(path) && file.exists(path) && !dir.exists(path)
    info <- if (have) file.info(path) else NULL
    list(id = "custom", name = if (nzchar(path)) basename(path) else "Your own model",
         hf_id = path, hf_commit = "", file = basename(path),
         size_mb = if (have) info$size / 1024^2 else NA_real_,
         sha256 = digest::digest(list(normalizePath(path, winslash = "/", mustWork = FALSE),
                                      if (have) info$size, if (have) as.numeric(info$mtime))),
         license = NA_character_, prefix = if (is.null(prefix) || is.na(prefix)) "" else prefix,
         dim = NA_integer_, url = NA_character_, custom = TRUE, path = path)
}

# .is_custom_path(): the file of the user's own model. The file chosen with jamovi's dialog
# (option customFile, copied into the session) comes first; otherwise the full path typed in
# customPath (a file read in place). "" when there is neither.
# ES: El archivo del modelo propio. Primero el archivo elegido con el diálogo de jamovi
# (opción customFile, copiado a la sesión); si no, la ruta completa escrita en customPath
# (un archivo que se lee en su sitio). "" si no hay ninguno.
.is_custom_path <- function(options) {
    f <- tryCatch(options$customFile, error = function(e) NULL)
    if (is.list(f) && length(f) > 0 && !is.null(f$path) && nzchar(f$path))
        return(as.character(f$path))
    p <- tryCatch(options$customPath, error = function(e) "")
    if (is.null(p)) "" else trimws(as.character(p))
}

# .is_custom_source(): "file" when the model comes from customFile, "path" when it comes
# from customPath, "" otherwise.
# ES: "file" si el modelo viene de customFile, "path" si viene de customPath, "" si no.
.is_custom_source <- function(options) {
    f <- tryCatch(options$customFile, error = function(e) NULL)
    if (is.list(f) && length(f) > 0 && !is.null(f$path) && nzchar(f$path))
        return("file")
    if (nzchar(.is_custom_path(options))) "path" else ""
}

.is_model <- function(id, path = "", prefix = "") {
    if (identical(id, "custom"))
        return(.is_custom_model(path, prefix))
    models <- .is_models_table()
    row <- models[models$id == id, , drop = FALSE]
    if (nrow(row) != 1)
        stop(sprintf("Unknown model '%s'.", id), call. = FALSE)
    model <- as.list(row)
    if (is.na(model$prefix))
        model$prefix <- ""
    model
}

# -----------------------------------------------------------------------------
# .is_fmt_size() / .is_sha256()
# ES: Formato de tamaños y hash SHA-256 de un archivo.
# -----------------------------------------------------------------------------
.is_fmt_size <- function(bytes) {
    if (is.null(bytes) || is.na(bytes))
        return("")
    sprintf("%.1f MB", bytes / 1024^2)
}

.is_sha256 <- function(path) {
    digest::digest(file = path, algo = "sha256")
}

# -----------------------------------------------------------------------------
# .is_cache_dir()
#
# The folder where models are kept: tools::R_user_dir("ItemSemanticLab",
# "cache"). In jamovi's engine on Windows LOCALAPPDATA is not passed and
# R_user_dir() would return "/R/cache/..." (the root of the drive), so the
# same folder is built from USERPROFILE, without changing the environment
# (found in the packaging test, DEVELOPER_GUIDE.md section 19).
#
# ES: La carpeta donde se guardan los modelos. En el motor de jamovi en
# Windows no se pasa LOCALAPPDATA y R_user_dir() devolvería "/R/cache/..."
# (la raíz de la unidad), así que la misma carpeta se construye desde
# USERPROFILE, sin cambiar el entorno.
# -----------------------------------------------------------------------------
.is_cache_dir <- function() {
    if (.Platform$OS.type == "windows" && !nzchar(Sys.getenv("LOCALAPPDATA")) &&
        !nzchar(Sys.getenv("R_USER_CACHE_DIR"))) {
        home <- Sys.getenv("USERPROFILE")
        if (!nzchar(home))
            home <- paste0(Sys.getenv("HOMEDRIVE"), Sys.getenv("HOMEPATH"))
        # The folder that R_user_dir() would give, built here so that the
        # environment of the engine (shared with other modules) is not changed.
        # ES: La carpeta que daría R_user_dir(), construida aquí para no cambiar
        # el entorno del motor (compartido con otros módulos).
        if (nzchar(home))
            return(normalizePath(file.path(home, "AppData", "Local", "R", "cache", "R", "ItemSemanticLab"),
                                 winslash = "/", mustWork = FALSE))
    }
    normalizePath(tools::R_user_dir("ItemSemanticLab", "cache"),
                  winslash = "/", mustWork = FALSE)
}

# -----------------------------------------------------------------------------
# .is_free_context()
# Release the loaded model (a memory-mapped file cannot be deleted on Windows
# and a second model should not stay in memory).
# ES: Liberar el modelo cargado (un archivo mapeado en memoria no se puede
# borrar en Windows y un segundo modelo no debe quedar en memoria).
# -----------------------------------------------------------------------------
.is_free_context <- function() {
    if (!is.null(.is_state$ctx)) {
        try(edgemodelr::edge_free_model(.is_state$ctx), silent = TRUE)
        .is_state$ctx <- NULL
        .is_state$path <- NULL
        gc()
    }
    invisible(NULL)
}

# -----------------------------------------------------------------------------
# .is_lock_stale()
#
# Input: lock (path of the .lock file), part (path of the .part file),
#   last_change (time at which the waiting run last saw the .part change),
#   quiet (seconds without any sign of progress).
# Output: TRUE when the lock was left by a download that is no longer running.
#
# The lock is removed by on.exit(), which does not run when jamovi is closed or
# the engine is stopped during a download, so a lock can be left behind. It is
# stale when the process whose PID it holds is no longer alive (checked only
# outside Windows: there tools::pskill() terminates the process instead of
# testing it), when that PID is this very process (runs of one engine do not
# overlap), or when neither the lock nor the .part file has changed for `quiet`
# seconds (a live download keeps writing to the .part file).
#
# ES: El bloqueo lo elimina on.exit(), que no se ejecuta si se cierra jamovi o
# se detiene el motor durante una descarga, así que puede quedar un bloqueo. Es
# obsoleto si el proceso cuyo PID contiene ya no está vivo (solo se comprueba
# fuera de Windows: allí tools::pskill() termina el proceso en lugar de
# comprobarlo), si ese PID es este mismo proceso (las ejecuciones de un motor no
# se solapan) o si ni el bloqueo ni el .part han cambiado en `quiet` segundos
# (una descarga viva sigue escribiendo en el .part).
# -----------------------------------------------------------------------------
.is_lock_stale <- function(lock, part, last_change = Sys.time(), quiet = 180) {
    if (!file.exists(lock))
        return(FALSE)
    info <- tryCatch(readLines(lock, warn = FALSE), error = function(e) character())
    pid <- suppressWarnings(as.integer(info[1]))
    if (!is.na(pid)) {
        if (pid == Sys.getpid())
            return(TRUE)
        if (.Platform$OS.type != "windows") {
            alive <- tryCatch(isTRUE(tools::pskill(pid, 0L)), error = function(e) TRUE)
            if (!alive)
                return(TRUE)
        }
    }
    times <- c(last_change, file.mtime(lock))
    if (file.exists(part))
        times <- c(times, file.mtime(part))
    last <- max(times, na.rm = TRUE)
    as.numeric(difftime(Sys.time(), last, units = "secs")) > quiet
}

# -----------------------------------------------------------------------------
# .is_ensure_model()
#
# Input: model (an entry of the catalog), folder (cache folder),
#   allow_download, redownload, checkpoint (a function called between slow
#   steps), note (a function that records a line of technical information),
#   tr (translator).
# Output: list(code, path). `code` is one of "cached", "missing",
#   "not_hosted", "downloaded", "bad_hash", "download_error", "delete_error",
#   "rename_error", "needs_allow".
#
# The model file name only ever holds a verified model: the file is downloaded
# to <name>.part, its SHA-256 is compared with the catalog and only then it is
# renamed. A <name>.lock file allows one download at a time: a run started
# while another downloads waits instead of deleting the other's .part. A
# forced re-download happens once per ticking of its box (the mark is reset
# when the box is cleared).
#
# ES: El archivo con el nombre final solo contiene un modelo verificado: se
# descarga a <nombre>.part, se compara su SHA-256 con el catálogo y solo
# entonces se renombra. Un archivo .lock permite una sola descarga a la vez:
# una ejecución nueva espera en lugar de borrar el .part ajeno. La descarga
# forzada ocurre una vez por marcado de su casilla.
# -----------------------------------------------------------------------------
.is_ensure_model <- function(model, folder, allow_download, redownload,
                             checkpoint = function() NULL,
                             note = function(...) NULL,
                             . = identity) {

    # A model file of the user: nothing is downloaded and nothing is deleted.
    # ES: Un archivo de modelo del usuario: no se descarga ni se borra nada.
    if (isTRUE(model$custom)) {
        code <- if (!nzchar(model$path)) "custom_empty"
                else if (dir.exists(model$path) || !file.exists(model$path)) "custom_missing"
                else if (!grepl("\\.gguf$", model$path, ignore.case = TRUE)) "custom_ext"
                else "custom"
        return(list(code = code, path = model$path))
    }

    dir.create(folder, recursive = TRUE, showWarnings = FALSE)
    path <- file.path(folder, model$file)
    part <- paste0(path, ".part")
    lock <- paste0(path, ".lock")

    if (file.exists(part))
        note(sprintf(.("A .part file from an earlier incomplete download was found (%s)."),
                     .is_fmt_size(file.size(part))))

    # Forced re-download: once per ticking of the box.
    if (!isTRUE(redownload)) {
        .is_state$forced[[model$id]] <- FALSE
    } else if (!isTRUE(.is_state$forced[[model$id]]) && file.exists(path)) {
        if (!isTRUE(allow_download))
            return(list(code = "needs_allow", path = path))
        note(.("Forced download: the cached model will be replaced."))
        .is_free_context()
        unlink(path)
        if (file.exists(path))
            return(list(code = "delete_error", path = path))
        .is_state$forced[[model$id]] <- TRUE
    }

    # Another run is downloading this model: wait for it.
    if (!file.exists(path) && file.exists(lock)) {
        note(.("Another run is downloading this model; waiting for it to finish."))
        last_size <- NA_real_
        last_change <- Sys.time()
        while (file.exists(lock)) {
            size <- if (file.exists(part)) file.size(part) else NA_real_
            if (!identical(size, last_size)) {
                last_size <- size
                last_change <- Sys.time()
            }
            if (.is_lock_stale(lock, part, last_change))
                break
            checkpoint()
            Sys.sleep(1)
        }
        # A lock left by a run that ended abnormally (jamovi closed or the engine
        # stopped during the download) is removed so that this run can go on.
        # ES: Un bloqueo dejado por una ejecución que terminó de forma anormal
        # (jamovi cerrado o el motor detenido durante la descarga) se elimina para
        # que esta ejecución pueda seguir.
        if (file.exists(lock)) {
            note(.("A download of this model that did not finish left a lock; it was removed."))
            unlink(lock)
        }
    }

    if (file.exists(path))
        return(list(code = "cached", path = path))

    if (!isTRUE(allow_download))
        return(list(code = "missing", path = path))
    if (is.na(model$url))
        return(list(code = "not_hosted", path = path))

    checkpoint()
    if (file.exists(part))
        unlink(part)
    writeLines(c(as.character(Sys.getpid()), format(Sys.time())), lock)
    on.exit(unlink(lock), add = TRUE)
    old <- options(timeout = 3600)
    on.exit(options(old), add = TRUE)

    started <- proc.time()[["elapsed"]]
    ok <- tryCatch({
        utils::download.file(model$url, part, mode = "wb", quiet = TRUE)
        TRUE
    }, error = function(e) {
        note(paste(.("Download error:"), conditionMessage(e)))
        FALSE
    })
    if (!ok)
        return(list(code = "download_error", path = path))
    note(sprintf(.("Download: %.1f s"), proc.time()[["elapsed"]] - started))

    checkpoint()
    hash <- .is_sha256(part)
    note(paste(.("SHA-256 obtained:"), hash))
    if (!identical(tolower(hash), tolower(model$sha256))) {
        unlink(part)
        return(list(code = "bad_hash", path = path))
    }
    if (!file.rename(part, path))
        return(list(code = "rename_error", path = path))
    note(.("SHA-256 verified and file renamed."))
    list(code = "downloaded", path = path)
}

# -----------------------------------------------------------------------------
# .is_embed()
#
# Input: path - the verified model file; texts - character vector; prefix.
# Output: list(E, loaded, seconds_load, seconds_embed): E is the matrix of
#   normalized embeddings (one row per text, one call per item). The model
#   context is reused while jamovi's R engine lives, and freed before another
#   model loads.
#
# ES: Entrada: ruta del modelo verificado, textos y prefijo. Salida: la matriz
# E de incrustaciones normalizadas (una fila por texto, una llamada por
# ítem). El contexto del modelo se reutiliza mientras viva el motor R de
# jamovi y se libera antes de cargar otro modelo.
# -----------------------------------------------------------------------------
.is_embed <- function(path, texts, prefix = "", checkpoint = function() NULL) {

    t0 <- proc.time()[["elapsed"]]
    ctx <- .is_state$ctx
    loaded <- FALSE
    reusable <- !is.null(ctx) && identical(.is_state$path, path) &&
        isTRUE(tryCatch(edgemodelr::is_valid_model(ctx), error = function(e) FALSE))
    if (!reusable) {
        .is_free_context()
        checkpoint()
        ctx <- edgemodelr::edge_load_model(path, embeddings = TRUE)
        .is_state$ctx <- ctx
        .is_state$path <- path
        loaded <- TRUE
    }
    seconds_load <- proc.time()[["elapsed"]] - t0

    t1 <- proc.time()[["elapsed"]]
    E <- do.call(rbind, lapply(texts, function(x) {
        checkpoint()
        as.numeric(edgemodelr::edge_embeddings(ctx, paste0(prefix, x), normalize = TRUE))
    }))
    list(E = E, loaded = loaded, seconds_load = seconds_load,
         seconds_embed = proc.time()[["elapsed"]] - t1)
}

# -----------------------------------------------------------------------------
# .is_parse_items()
#
# Input: x - the text of the item editor; template - the translated template
#   of the automatic identifier (for example "Item %d").
# Output: a data frame (id, text), one row per non-empty line. A line is
#   "id: text" when what comes before the first colon is a single word (no
#   spaces); otherwise the whole line is the text and the identifier is
#   generated ("Item 1", "Item 2"... by position). Blank lines are ignored.
#
# ES: Entrada: el texto del editor de ítems y la plantilla traducida del
# identificador automático. Salida: un data frame (id, text), una fila por
# línea no vacía. Una línea es «id: texto» cuando lo anterior al primer dos
# puntos es una sola palabra (sin espacios); si no, toda la línea es el texto
# y el identificador se genera por posición. Las líneas en blanco se ignoran.
# -----------------------------------------------------------------------------
.is_parse_items <- function(x, template = "Item %d") {
    empty <- data.frame(id = character(), text = character(), named = logical(),
                        stringsAsFactors = FALSE)
    lines <- .is_lines(x)
    if (length(lines) == 0)
        return(empty)
    split <- .is_split_line(lines)
    has_id <- !is.na(split$name)
    id   <- sprintf(template, seq_along(lines))
    text <- lines
    id[has_id]   <- split$name[has_id]
    text[has_id] <- split$text[has_id]
    data.frame(id = id, text = text, named = has_id, stringsAsFactors = FALSE)
}

# The non-empty, trimmed lines of the editor.
# ES: Las líneas no vacías del editor, sin espacios en los extremos.
# The names at the start of the lines of the editor. A line is named when it starts with
#   name: text        (a colon, also after spaces: the form of the module)
#   name. text        (a period, a semicolon or a closing parenthesis right after the name)
#   name<TAB>text     (a tab after the name)
# The last two forms, which come from a codebook or a spreadsheet, are accepted only when the name has
# a digit (R06, q_90), so that a text that starts with a word and a period is not taken for a name.
# Returns a data frame (name, text): `name` is NA for a line without a name.
# ES: Los nombres al inicio de las líneas del editor. Una línea tiene nombre cuando empieza con
#   nombre: texto, nombre. texto (punto, punto y coma o paréntesis de cierre pegado al nombre) o
#   nombre<TAB>texto. Las dos últimas formas, que vienen de un libro de códigos o de una hoja de
#   cálculo, se aceptan solo si el nombre lleva un dígito (R06, q_90), para que un texto que empieza
#   con una palabra y un punto no se tome por un nombre.
.is_split_line <- function(lines) {
    name <- rep(NA_character_, length(lines))
    text <- lines
    colon <- grepl("^[^[:space:]:]+[[:space:]]*:[[:space:]]*\\S", lines)
    name[colon] <- sub("^([^[:space:]:]+)[[:space:]]*:.*$", "\\1", lines[colon])
    text[colon] <- sub("^[^[:space:]:]+[[:space:]]*:[[:space:]]*", "", lines[colon])
    punct <- !colon & grepl("^[^[:space:]:.;)]*[0-9][^[:space:]:.;)]*([.;)]|\t)[[:space:]]*\\S", lines)
    name[punct] <- sub("^([^[:space:]:.;)]+)([.;)]|\t).*$", "\\1", lines[punct])
    text[punct] <- sub("^[^[:space:]:.;)]+([.;)]|\t)[[:space:]]*", "", lines[punct])
    data.frame(name = name, text = text, stringsAsFactors = FALSE)
}

# The length of the separator (with the spaces after it) that follows the name of a variable at the
# start of a line, or 0 when there is none or no text follows it. The separators are the ones of
# .is_split_line() plus a hyphen between spaces.
# ES: La longitud del separador (con los espacios que le siguen) que sigue al nombre de una variable
# al inicio de una línea, o 0 si no hay o no queda texto después. Los separadores son los de
# .is_split_line() más un guion entre espacios.
.is_sep_length <- function(rest) {
    m <- regexpr("^([[:space:]]*:|[.;)]|\t|[[:space:]]+-)[[:space:]]*", rest)
    if (m > 0 && nzchar(trimws(substring(rest, attr(m, "match.length") + 1))))
        as.integer(attr(m, "match.length"))
    else 0L
}

.is_lines <- function(x) {
    if (is.null(x) || length(x) != 1 || is.na(x) || !nzchar(trimws(x)))
        return(character())
    lines <- trimws(strsplit(gsub("\r", "", x, fixed = TRUE), "\n", fixed = TRUE)[[1]])
    lines[nzchar(lines)]
}

# -----------------------------------------------------------------------------
# .is_link_items()
#
# Input: x - the text of the item editor; vars - the items of the factor boxes,
#   in order; template - the translated template of the automatic
#   identifier.
# Output: list(items, problems). `items` has one row per item (variable, text,
#   how), in the order of the box (or of the lines when there are no
#   variables); `how` is "name", "position" or "id". `problems` is a list that
#   is empty when the link is complete.
#
# Rules (docs/DESIGN.md): a line "name: text" whose name is one of the
# variables is linked by name, whatever its position (names with spaces are
# accepted); a line without a name is linked by position, the n-th such line
# to the n-th variable that has no text yet. Nothing is guessed: unknown
# names, repeated names, missing texts and surplus texts are reported.
# Without variables the lines are the items and their ids are labels.
#
# ES: Una línea «nombre: texto» cuyo nombre es una de las variables se vincula
# por nombre, sin importar su posición (se aceptan nombres con espacios); una
# línea sin nombre se vincula por posición, la n-ésima a la n-ésima variable
# que aún no tiene texto. No se adivina nada: se informan nombres
# desconocidos, nombres repetidos, textos que faltan y textos que sobran.
# Sin variables, las líneas son los ítems y sus ids son etiquetas.
# -----------------------------------------------------------------------------
.is_link_items <- function(x, vars, template = "Item %d") {

    vars <- as.character(vars)
    if (length(vars) == 0) {
        parsed <- .is_parse_items(x, template)
        return(list(items = data.frame(variable = parsed$id, text = parsed$text,
                                       how = rep("id", nrow(parsed)),
                                       stringsAsFactors = FALSE),
                    problems = list()))
    }

    lines <- .is_lines(x)
    matched <- rep(NA_character_, length(lines))
    body <- lines
    longest_first <- vars[order(nchar(vars), decreasing = TRUE)]
    for (i in seq_along(lines)) {
        for (v in longest_first) {
            if (startsWith(lines[i], v)) {
                rest <- substring(lines[i], nchar(v) + 1)
                k <- .is_sep_length(rest)
                if (k > 0) {
                    matched[i] <- v
                    body[i] <- substring(rest, k + 1)
                    break
                }
            }
        }
    }

    problems <- list()
    other <- which(is.na(matched))
    split <- .is_split_line(lines[other])
    looks_named <- !is.na(split$name)
    unknown <- split$name[looks_named]
    if (length(unknown) > 0)
        problems$unknown <- unique(unknown)
    named_ok <- matched[!is.na(matched)]
    if (anyDuplicated(named_ok) > 0)
        problems$repeated <- unique(named_ok[duplicated(named_ok)])

    positional <- other[!looks_named]
    free <- vars[!vars %in% named_ok]
    if (length(positional) > length(free))
        problems$extra <- length(positional) - length(free)
    if (length(positional) < length(free))
        problems$missing <- free[(length(positional) + 1):length(free)]

    if (length(problems) > 0)
        return(list(items = NULL, problems = problems))

    text <- character(length(vars)); how <- character(length(vars))
    for (i in which(!is.na(matched))) {
        k <- match(matched[i], vars)
        text[k] <- body[i]; how[k] <- "name"
    }
    k_free <- match(free, vars)
    text[k_free] <- lines[positional]; how[k_free] <- "position"
    list(items = data.frame(variable = vars, text = text, how = how,
                            stringsAsFactors = FALSE),
         problems = list())
}

# -----------------------------------------------------------------------------
# .is_link_message()
# The translated message that describes the problems of .is_link_items().
# ES: El mensaje traducido que describe los problemas de .is_link_items().
# -----------------------------------------------------------------------------
.is_link_message <- function(problems, .) {
    msg <- character()
    if (!is.null(problems$unknown))
        msg <- c(msg, sprintf(.("These names in the editor are not among the items of the factors: %s."),
                              paste(problems$unknown, collapse = ", ")))
    if (!is.null(problems$repeated))
        msg <- c(msg, sprintf(.("These items have more than one text: %s."),
                              paste(problems$repeated, collapse = ", ")))
    if (!is.null(problems$extra))
        msg <- c(msg, sprintf(.("There are %d texts without a name and no item left for them. Add the items to the factors or give each text a name."),
                              problems$extra))
    if (!is.null(problems$missing))
        msg <- c(msg, sprintf(.("These items have no text: %s."),
                              paste(problems$missing, collapse = ", ")))
    paste(msg, collapse = " ")
}

# -----------------------------------------------------------------------------
# .is_factor_variables()
# The items of the analysis: the variables of the factor boxes, factor by factor
# and in the order of each box, each one once (a variable that is in two boxes
# stays with the first). This is the order in which texts without a name are
# linked.
# ES: Los ítems del análisis: las variables de las cajas de factores, factor
# por factor y en el orden de cada caja, cada una una vez (una variable que
# está en dos cajas se queda en la primera). Es el orden en que se vinculan los
# textos sin nombre.
# -----------------------------------------------------------------------------
.is_factor_variables <- function(factors) {
    vars <- as.character(unlist(lapply(factors, function(f) as.character(f$vars))))
    unique(vars[nzchar(vars)])
}

# -----------------------------------------------------------------------------
# .is_factor_of()
# The factor of every variable: the first factor box that holds it, or `none`.
# ES: El factor de cada variable: la primera caja de factor que la contiene, o
# `none`.
# -----------------------------------------------------------------------------
.is_factor_of <- function(vars, factors, none) {
    out <- rep(none, length(vars))
    names(out) <- vars
    for (f in factors)
        for (v in f$vars)
            if (v %in% vars && identical(out[[v]], none))
                out[[v]] <- as.character(f$label)
    unname(out)
}

# -----------------------------------------------------------------------------
# .is_cosine()
#
# Cosine similarity of row-normalized embeddings (E %*% t(E)). The pairs and the
# other summaries of the matrix are in R/similarity.R.
#
# ES: Similitud coseno de incrustaciones normalizadas por fila. Los pares y los
# demás resúmenes de la matriz están en R/similarity.R.
# -----------------------------------------------------------------------------
.is_cosine <- function(E) {
    E <- E / sqrt(rowSums(E^2))
    S <- E %*% t(E)
    S[S > 1] <- 1
    S
}


# -----------------------------------------------------------------------------
# .is_global_palette()
# Colours from the palette the user chose in jamovi's settings (the `theme` that every
# render function receives carries it), so plots match every other module.
# ES: Colores de la paleta propia de jamovi, para que los gráficos coincidan
# con los de los demás módulos.
# -----------------------------------------------------------------------------
.is_global_palette <- function(n = 1, theme = NULL, options = NULL, type = "fill") {
    pal <- if (is.list(theme) && !is.null(theme$palette)) theme$palette
           else tryCatch(options$palette, error = function(e) NULL)
    if (is.null(pal) || length(pal) != 1 || is.na(pal) || !nzchar(pal))
        pal <- "jmv"
    tryCatch(jmvcore::colorPalette(n, pal, type), error = function(e) grDevices::hcl.colors(n))
}

# -----------------------------------------------------------------------------
# .is_insert_notices()
#
# Input: results - the results group; options - self$options; messages - the
#   warnings of the packages in this run.
# Output: one jmvcore Notice of type WARNING for each message, at the top of the
#   results, where jamovi shows warnings in every analysis.
#
# ES: Salida: un Notice de jmvcore de tipo WARNING por mensaje, arriba de los
# resultados, donde jamovi muestra las advertencias en todos los análisis.
# -----------------------------------------------------------------------------
.is_insert_notices <- function(results, options, messages, tag = "islNote",
                                 type = jmvcore::NoticeType$WARNING) {
    messages <- unique(trimws(gsub("[\r\n]+", " ", as.character(messages))))
    messages <- utils::head(messages[nzchar(messages)], 10)
    for (k in rev(seq_along(messages)))
        results$insert(1, jmvcore::Notice$new(options, name = paste0(".", tag, k),
                                              type = type, content = messages[k]))
    invisible(NULL)
}
# Keeps the `max` strongest rows of a data frame of lines (by the column `by`, in absolute
# value); 0 keeps all of them. Returns the rows kept; the number dropped is the difference.
# ES: Conserva las `max` filas más fuertes de un data frame de líneas (por la columna `by`,
# en valor absoluto); 0 las conserva todas.
.is_strongest <- function(df, by, max) {
    if (is.null(max) || is.na(max) || max <= 0 || nrow(df) <= max)
        return(df)
    df[order(abs(df[[by]]), decreasing = TRUE)[seq_len(max)], , drop = FALSE]
}
