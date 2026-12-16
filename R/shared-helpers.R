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
# (translation, HTML assembly, the model catalog, the included model and its
# verification, embeddings, similarity, palettes). Narrative text lives in
# texts.R; statistical decisions live in each analysis' .b.R. Every helper
# uses the `.is_` prefix so that this module can be loaded next to the other
# Lab modules in the same R session without name clashes.
#
# ES: Mismo contrato que el shared-helpers.R de MokkenLab: este archivo
# contiene plomería (traducción, HTML, catálogo de modelos, caché de modelos
# y su verificación, incrustaciones, similitud, paletas). El texto narrativo vive
# en texts.R; las decisiones estadísticas viven en el .b.R de cada análisis.
# Cada helper usa el prefijo `.is_` para que este módulo pueda cargarse junto
# a los demás módulos Lab en la misma sesión de R sin choques de nombres.
# -----------------------------------------------------------------------------

# Package-level state that lives while jamovi's R engine lives: only what cannot
# be a result state. The loaded model context (a native handle that cannot be
# serialised) and the model files already verified. The results (similarity matrices, factor model, DIF) are kept in the
# $state of the results elements instead.
# ES: Estado a nivel de paquete que vive mientras viva el motor R de jamovi: solo lo
# que no puede ser un estado de resultados. El contexto del modelo cargado (un
# recurso nativo que no se puede serializar) y los archivos de modelo ya
# verificados. Los resultados se guardan en el
# $state de los elementos de resultados.
.is_state <- new.env(parent = emptyenv())
.is_state$verified <- list()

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
         lsize = num(o$labelSize, 3.4),
         esize = num(o$edgeSize, 2.8), emin = num(o$edgeMin, 0),
         hl = .is_highlight(o),
         maxlines = as.integer(num(o$maxLines, 30)),
         elabels = !identical(o$showEdgeLabels, FALSE), nlabels = isTRUE(o$showNetworkLabels),
         elsize = num(o$edgeLabelSize, 2.8), digits = as.integer(num(o$edgeLabelDigits, 2)),
         legend = !identical(o$showLegend, FALSE), lpos = chr(o$legendPosition, "right"),
         ltitle = chr(o$legendTitle, ""))
}

# The optional highlight colour: NULL when the option is off, so that every graphic
# follows jamovi's theme. jamovi 28.14 hands the Color option over as "#rrggbb"; a value
# in another form, or an older jmvcore that has no Color option, falls back to the
# default blue instead of switching the highlight off without a word.
# ES: El color de resalte opcional: NULL con la opción apagada, para que todo siga el
# tema de jamovi. jamovi 28.14 entrega la opción Color como "#rrggbb"; un valor en otra
# forma, o un jmvcore anterior sin opción Color, vuelve al azul por defecto en lugar de
# apagar el resalte sin avisar.
.is_highlight <- function(o) {
    if (!isTRUE(o$highlight))
        return(NULL)
    colour <- tryCatch(as.character(unlist(o$highlightColor))[1], error = function(e) NA_character_)
    ok <- length(colour) == 1 && !is.na(colour) && nzchar(colour) &&
          !is.null(tryCatch(grDevices::col2rgb(colour), error = function(e) NULL))
    if (ok) colour else "#3e6da9"
}

# A one-sentence caption under a plot, plus the sentence that says what the highlight colour
# marks when it is on; in the style of the other captions.
# ES: Un pie de una frase bajo un gráfico, más la frase que dice qué marca el color de resalte
# cuando está activado; con el estilo de los demás pies.
.is_caption <- function(...) {
    text <- paste(Filter(function(x) !is.null(x) && nzchar(x), c(...)), collapse = " ")
    list(ggplot2::labs(caption = paste(strwrap(text, width = 110), collapse = "\n")),
         ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0, size = 8)))
}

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
# .is_md_escape() / .is_md_strong()
#
# Text for jamovi's Text results (markdown, jamovi 28.12): the characters that
# markdown would read as formatting are escaped, and a paragraph that starts like
# a list, heading or quote stays plain text. Text that goes into a native Table
# cell is never escaped: Table cells are plain text.
# ES: Texto para los resultados Text de jamovi (markdown, jamovi 28.12): se escapan
# los caracteres que markdown leería como formato, y un párrafo que empieza como
# lista, encabezado o cita sigue siendo texto. El texto de una celda de Table
# nunca se escapa.
# -----------------------------------------------------------------------------
.is_md_escape <- function(x) {
    x <- gsub("\\", "\\\\", as.character(x), fixed = TRUE)
    x <- gsub("([*_~`\\[\\]|])", "\\\\\\1", x, perl = TRUE)
    x <- gsub("<", "&lt;", x, fixed = TRUE)
    x <- gsub("\r?\n", " ", x, perl = TRUE)
    x <- sub("^(\\s*)([0-9]+)([.)])", "\\1\\2\\\\\\3", x, perl = TRUE)
    sub("^(\\s*)([-+#>])", "\\1\\\\\\2", x, perl = TRUE)
}

.is_md_strong <- function(x) paste0("**", .is_md_escape(x), "**")

# -----------------------------------------------------------------------------
# .is_models_table() / .is_model()
#
# The model catalog: inst/models.csv (id, name, origin, commit, file, size,
# SHA-256, licence, prefix, dimension). Every model of the catalog is part of
# the module (inst/models).
#
# ES: El catálogo de modelos: inst/models.csv. Cada modelo del catálogo forma
# parte del módulo (inst/models).
# -----------------------------------------------------------------------------
.is_models_table <- function() {
    path <- system.file("models.csv", package = "ItemSemanticLab")
    if (!nzchar(path))
        path <- file.path("inst", "models.csv")
    utils::read.csv(path, stringsAsFactors = FALSE, na.strings = c("", "NA"),
                    colClasses = c(prefix = "character"))
}

.is_model <- function(id) {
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
    sprintf("%.3f MB", bytes / 1e6)
}

.is_sha256 <- function(path) {
    digest::digest(file = path, algo = "sha256")
}

# -----------------------------------------------------------------------------
# .is_cache_dir() / .is_remove_old_copies()
#
# Until version 1.2 the included model was stored in pieces and joined into
# one file in tools::R_user_dir("ItemSemanticLab", "cache") before its first
# use. Since 1.3 the module holds the model as one file and loads it from where
# it is installed, so that folder is no longer used: the copy that an earlier
# version left there (126 MB) is deleted once per engine. Only model files
# (.gguf) and the temporary files of the joining are deleted, and only in the
# module's own folder. In jamovi's engine on Windows LOCALAPPDATA is not passed
# and R_user_dir() would return "/R/cache/..." (the root of the drive), so the
# same folder is built from USERPROFILE, without changing the environment
# (found in the packaging test, DEVELOPER_GUIDE.md section 19).
#
# ES: Hasta la versión 1.2 el modelo incluido se guardaba en piezas que se unían
# en un archivo en la carpeta de caché del módulo antes de su primer uso. Desde
# la 1.3 el módulo contiene el modelo como un solo archivo y lo carga desde donde
# está instalado, así que esa carpeta ya no se usa: la copia que dejó una versión
# anterior (126 MB) se borra una vez por motor. Solo se borran archivos de modelo
# (.gguf) y los temporales de la unión, y solo en la carpeta propia del módulo. En
# el motor de jamovi en Windows no se pasa LOCALAPPDATA y R_user_dir() devolvería
# "/R/cache/..." (la raíz de la unidad), así que la misma carpeta se construye
# desde USERPROFILE, sin cambiar el entorno.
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


.is_remove_old_copies <- function(folder = .is_cache_dir()) {
    if (isTRUE(.is_state$old_copies_checked))
        return(invisible(character()))
    .is_state$old_copies_checked <- TRUE
    if (!dir.exists(folder))
        return(invisible(character()))
    old <- list.files(folder, pattern = "\\.gguf$|\\.gguf\\.[0-9]+\\.tmp$", full.names = TRUE)
    if (length(old) > 0)
        try(unlink(old), silent = TRUE)
    invisible(old)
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
# .is_bundled_dir()
#
# The included model is part of the module: its GGUF file is stored in
# inst/models as one file of 92 MiB (96.4 MB), under the limit of 100 MB of
# GitHub and of the jamovi library, and the library that runs the model reads
# it from there. Nothing is downloaded and nothing is copied.
#
# ES: El modelo incluido forma parte del módulo: su archivo GGUF se guarda en
# inst/models como un solo archivo de 92 MiB (96,4 MB), por debajo del límite de
# 100 MB de GitHub y de la biblioteca de jamovi, y la biblioteca que ejecuta el
# modelo lo lee desde ahí. No se descarga ni se copia nada.
# -----------------------------------------------------------------------------
.is_bundled_dir <- function() {
    path <- system.file("models", package = "ItemSemanticLab")
    if (!nzchar(path))
        path <- file.path("inst", "models")
    path
}

# -----------------------------------------------------------------------------
# .is_ensure_model()
#
# Input: model (an entry of the catalog), checkpoint (a function called before
#   the slow step), note (a function that records a line of technical
#   information), tr (translator).
# Output: list(code, path). `code` is one of "ready" (already verified by this
#   engine), "verified" (verified now), "not_included", "bad_hash".
#
# Before its first use in an engine, the SHA-256 of the model file is compared
# with the catalog; a file that does not match is never loaded (it is not
# deleted: it belongs to the installation of the module).
#
# ES: Antes de su primer uso en un motor, el SHA-256 del archivo del modelo se
# compara con el catálogo; un archivo que no coincide nunca se carga (no se
# borra: pertenece a la instalación del módulo).
# -----------------------------------------------------------------------------
.is_ensure_model <- function(model,
                             checkpoint = function() NULL,
                             note = function(...) NULL,
                             . = identity) {
    .is_remove_old_copies()
    path <- file.path(.is_bundled_dir(), model$file)
    if (!file.exists(path) || dir.exists(path))
        return(list(code = "not_included", path = path))
    if (isTRUE(.is_state$verified[[path]]))
        return(list(code = "ready", path = path))
    checkpoint()
    started <- proc.time()[["elapsed"]]
    if (!identical(tolower(.is_sha256(path)), tolower(model$sha256)))
        return(list(code = "bad_hash", path = path))
    .is_state$verified[[path]] <- TRUE
    note(sprintf(.("Model file verified (SHA-256) in %.1f s."), proc.time()[["elapsed"]] - started))
    list(code = "verified", path = path)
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
    x <- .is_clean_text(x)
    if (!nzchar(trimws(x)))
        return(character())
    lines <- trimws(strsplit(x, "\n", fixed = TRUE)[[1]])
    lines[nzchar(lines)]
}

# -----------------------------------------------------------------------------
# .is_clean_text()
#
# Input: x - the text of an editor (items or definitions), as jamovi gives it.
# Output: one string, valid UTF-8, where every line break is "\n" and the invisible
#   characters that copying from a word processor, a PDF, a spreadsheet or a web page
#   leaves behind are gone, so that a name at the start of a line is found and two
#   copies of one text are equal.
#
# What it does, in order:
#   - an editor that is empty, NULL or NA gives "";
#   - text that is not valid UTF-8 (pasted in Windows-1252 or Latin-1) is read as
#     Windows-1252 instead of failing in the regular expressions;
#   - every kind of line break is one "\n": Windows (CR LF), old Mac (CR alone),
#     and the Unicode line and paragraph separators and NEL (U+2028, U+2029, U+0085);
#   - the byte-order mark and the zero-width characters (U+FEFF, U+200B to U+200D,
#     U+2060, and the soft hyphen U+00AD) are removed: they are invisible, but "a1"
#     with one of them glued to it is not the name "a1";
#   - the no-break and other Unicode spaces (U+00A0, U+2000 to U+200A, U+202F,
#     U+205F, U+3000) become plain spaces, so that trimws() and the separators see
#     them; a tab stays, because it separates a name from its text;
#   - any other control character becomes a space.
#
# ES: Salida: una cadena UTF-8 válida en la que todo salto de línea es "\n" y sin los
# caracteres invisibles que deja copiar desde un procesador de texto, un PDF, una hoja
# de cálculo o una página web, para que el nombre al inicio de una línea se encuentre
# y dos copias de un texto sean iguales. Un texto que no es UTF-8 válido se lee como
# Windows-1252; todo salto (CR LF, CR solo, U+2028, U+2029, U+0085) pasa a "\n"; la
# marca de orden de bytes y los caracteres de ancho cero se quitan; los espacios de no
# separación y demás espacios Unicode pasan a espacio normal (el tabulador se
# conserva, porque separa un nombre de su texto); otro carácter de control pasa a
# espacio.
# -----------------------------------------------------------------------------
.is_clean_text <- function(x) {
    if (is.null(x) || length(x) == 0)
        return("")
    x <- as.character(x)[1]
    if (is.na(x))
        return("")
    if (!validUTF8(x)) {
        y <- iconv(x, from = "windows-1252", to = "UTF-8", sub = "?")
        x <- if (is.na(y)) iconv(x, from = "UTF-8", to = "UTF-8", sub = "?") else y
        if (is.na(x))
            return("")
    }
    # Valid UTF-8 is marked as such, so that the patterns below work in any locale.
    # ES: Un UTF-8 válido se marca como tal, para que los patrones funcionen en
    # cualquier configuración regional.
    Encoding(x) <- "UTF-8"
    x <- gsub("\r\n?", "\n", x)
    x <- gsub("[\u2028\u2029\u0085]", "\n", x)
    x <- gsub("[\ufeff\u200b\u200c\u200d\u2060\u00ad]", "", x)
    x <- gsub("[\u00a0\u2000-\u200a\u202f\u205f\u3000]", " ", x)
    gsub("[\001-\010\013\014\016-\037\177]", " ", x)
}

# The number of words of each text, and the longest text, in words, that the model
# reads whole: multilingual-e5-small reads 512 tokens, and a word of a European
# language takes about one and a half tokens, so 300 words is the safe limit.
# ES: El número de palabras de cada texto, y el texto más largo, en palabras, que el
# modelo lee entero: multilingual-e5-small lee 512 tokens y una palabra de una lengua
# europea ocupa cerca de un token y medio, así que 300 palabras es el límite seguro.
.is_word_count <- function(texts)
    vapply(strsplit(trimws(as.character(texts)), "[[:space:]]+"), function(w) sum(nzchar(w)), integer(1))
.is_max_words <- 300L

# -----------------------------------------------------------------------------
# .is_norm_text()
# The form of a text used to find copies: lower case, the punctuation removed and
# the spaces collapsed, so that two texts that differ only in capitals, spaces,
# line breaks or punctuation count as the same text (the usual trace of cutting
# and pasting).
# ES: La forma de un texto con que se buscan copias: minúsculas, sin puntuación y
# con los espacios colapsados, para que dos textos que solo difieren en
# mayúsculas, espacios, saltos de línea o puntuación cuenten como el mismo texto
# (la huella habitual de cortar y pegar).
# -----------------------------------------------------------------------------
.is_norm_text <- function(x) {
    x <- vapply(as.character(x), .is_clean_text, character(1), USE.NAMES = FALSE)
    trimws(gsub("[[:space:]]+", " ", tolower(gsub("[[:punct:]]", " ", x))))
}

# -----------------------------------------------------------------------------
# .is_copies()
# The groups of entries whose texts are copies of each other (.is_norm_text()).
# Input: texts and the labels that name them. Output: a list with one character
# vector of labels per group of two or more; an empty text is never a copy.
# ES: Los grupos de entradas cuyos textos son copias entre sí. Salida: una lista
# con un vector de etiquetas por grupo de dos o más; un texto vacío nunca es copia.
# -----------------------------------------------------------------------------
.is_copies <- function(texts, labels) {
    norm <- .is_norm_text(texts)
    keys <- unique(norm[nzchar(norm) & duplicated(norm)])
    lapply(keys, function(k) as.character(labels[norm == k]))
}

# The pairs inside the groups of copies, as "item1\ritem2" in both orders, to mark
# them in a table of pairs.
# ES: Los pares dentro de los grupos de copias, como "ítem1\rítem2" en ambos órdenes,
# para marcarlos en una tabla de pares.
.is_copy_pairs <- function(copies) {
    unlist(lapply(copies, function(g) {
        pr <- expand.grid(a = g, b = g, stringsAsFactors = FALSE)
        pr <- pr[pr$a != pr$b, , drop = FALSE]
        paste(pr$a, pr$b, sep = "\r")
    }), use.names = FALSE)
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
    matched <- rep(NA_character_, length(lines))   # the variable linked by name
    bare <- rep(NA_character_, length(lines))      # a variable named with no text
    body <- lines
    longest_first <- vars[order(nchar(vars), decreasing = TRUE)]
    # A name is also found when only its capitals differ (a1 for A1), as long as no
    # other variable has the same name apart from capitals.
    # ES: Un nombre también se encuentra si solo difieren las mayúsculas (a1 por A1),
    # siempre que ninguna otra variable tenga el mismo nombre salvo mayúsculas.
    low <- tolower(vars)
    loose_ok <- !low %in% low[duplicated(low)]
    names(loose_ok) <- vars
    low_first <- tolower(longest_first)
    loose_first <- loose_ok[longest_first]
    for (i in seq_along(lines)) {
        # The candidates are found for all the variables at once (fast with thousands
        # of items); only those are checked one by one, longest name first.
        # ES: Los candidatos se buscan para todas las variables a la vez (rápido con
        # miles de ítems); solo esos se revisan uno por uno, el nombre más largo primero.
        hit <- startsWith(lines[i], longest_first) |
            (loose_first & startsWith(tolower(lines[i]), low_first))
        for (v in longest_first[hit]) {
            rest <- substring(lines[i], nchar(v) + 1)
            k <- .is_sep_length(rest)
            if (k > 0) {
                matched[i] <- v
                body[i] <- substring(rest, k + 1)
                break
            }
            if (grepl("^[[:space:]]*[:.;)-]?[[:space:]]*$", rest)) {
                bare[i] <- v
                break
            }
        }
    }

    problems <- list()
    if (any(!is.na(bare)))
        problems$empty <- unique(bare[!is.na(bare)])
    other <- which(is.na(matched) & is.na(bare))
    split <- .is_split_line(lines[other])
    looks_named <- !is.na(split$name)
    # One word and a colon with nothing after it is a name without a text too.
    # ES: Una palabra y dos puntos sin nada después también es un nombre sin texto.
    alone <- !looks_named & grepl("^[^[:space:]:]+[[:space:]]*:$", lines[other])
    split$name[alone] <- sub("[[:space:]]*:$", "", lines[other][alone])
    looks_named <- looks_named | alone
    unknown <- split$name[looks_named]
    if (length(unknown) > 0) {
        problems$unknown <- unique(unknown)
        # A numbered list (1. text, 2. text) looks like names that are numbers.
        # ES: Una lista numerada (1. texto, 2. texto) parece nombres que son números.
        if (all(grepl("^[0-9]+$", unknown)))
            problems$numbered <- TRUE
    }
    named_ok <- matched[!is.na(matched)]
    for (v in unique(named_ok[duplicated(named_ok)])) {
        # The same name twice with the same text is a line pasted twice; with two
        # different texts the user has to choose.
        # ES: El mismo nombre dos veces con el mismo texto es una línea pegada dos veces;
        # con dos textos distintos, el usuario debe elegir.
        same <- length(unique(.is_norm_text(body[which(matched == v)]))) == 1
        if (same) problems$copies <- c(problems$copies, v)
        else problems$repeated <- c(problems$repeated, v)
    }

    positional <- other[!looks_named]
    free <- vars[!vars %in% c(named_ok, bare)]
    if (length(positional) > length(free)) {
        problems$extra <- length(positional) - length(free)
        n_copies <- sum(duplicated(.is_norm_text(lines[positional])))
        if (n_copies > 0)
            problems$extra_copies <- n_copies
    }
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
# The translated message that describes the problems of .is_link_items(). Every
# sentence names the items or lines concerned and says what to do, so that a
# mistake in the editor never reaches the model and never ends in an error of R.
# ES: El mensaje traducido que describe los problemas de .is_link_items(). Cada
# oración nombra los ítems o líneas afectados y dice qué hacer, para que un error en
# el editor nunca llegue al modelo ni termine en un error de R.
# -----------------------------------------------------------------------------
.is_link_message <- function(problems, .) {
    msg <- character()
    if (!is.null(problems$unknown)) {
        msg <- c(msg, sprintf(.("These names in the editor are not among the items of the factors: %s."),
                              paste(problems$unknown, collapse = ", ")))
        if (isTRUE(problems$numbered))
            msg <- c(msg, .("Lines that start with a number and a period (1. text) are read as names. Write the name of the variable instead of the number (A06: text), or delete the numbers so that the texts are linked by position."))
    }
    if (!is.null(problems$empty))
        msg <- c(msg, sprintf(.("These items have a name in the editor but no text after it: %s. Write the text after the name (A06: text)."),
                              paste(problems$empty, collapse = ", ")))
    if (!is.null(problems$copies))
        msg <- c(msg, sprintf(.("These items are written twice with the same text, probably pasted twice: %s. Delete one of the copies."),
                              paste(problems$copies, collapse = ", ")))
    if (!is.null(problems$repeated))
        msg <- c(msg, sprintf(.("These items have more than one text: %s."),
                              paste(problems$repeated, collapse = ", ")))
    if (!is.null(problems$extra)) {
        msg <- c(msg, if (problems$extra == 1)
                .("There is 1 text without a name and no item left for it. Add the item to the factors or give the text a name.")
            else sprintf(.("There are %d texts without a name and no item left for them. Add the items to the factors or give each text a name."),
                         problems$extra))
        if (!is.null(problems$extra_copies))
            msg <- c(msg, sprintf(.("%d of the lines without a name repeat a text written above: check that no block of text was pasted twice."),
                                  problems$extra_copies))
    }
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
    labels <- .is_box_labels(factors)
    for (j in seq_along(factors))
        for (v in as.character(factors[[j]]$vars))
            if (v %in% vars && identical(out[[v]], none))
                out[[v]] <- labels[j]
    unname(out)
}

# -----------------------------------------------------------------------------
# .is_box_labels()
# The name of every factor box, trimmed; a box whose name was deleted takes the
# name jamovi gives a new box ("Factor 1", "Factor 2"... by its position), so that
# its items still form a factor of their own and a definition can name it.
# ES: El nombre de cada caja de factor, sin espacios en los extremos; una caja cuyo
# nombre se borró toma el nombre que jamovi da a una caja nueva («Factor 1»,
# «Factor 2»... por su posición), para que sus ítems sigan formando un factor
# propio y una definición pueda nombrarla.
# -----------------------------------------------------------------------------
.is_box_labels <- function(factors) {
    vapply(seq_along(factors), function(j) {
        lab <- .is_lines(paste(as.character(factors[[j]]$label), collapse = " "))
        if (length(lab) == 0) sprintf("Factor %d", j) else paste(lab, collapse = " ")
    }, character(1))
}

# -----------------------------------------------------------------------------
# .is_factor_label_problems()
# The names of the factor boxes that hold items and are shared by more than one box
# (their items are then taken as one factor) and the boxes whose name was empty.
# ES: Los nombres de las cajas de factor con ítems que comparten más de una caja (sus
# ítems se toman entonces como un solo factor) y las cajas cuyo nombre estaba vacío.
# -----------------------------------------------------------------------------
.is_factor_label_problems <- function(factors) {
    labels <- .is_box_labels(factors)
    used <- vapply(factors, function(f) any(nzchar(as.character(f$vars))), logical(1))
    raw_empty <- vapply(factors, function(f)
        length(.is_lines(paste(as.character(f$label), collapse = " "))) == 0, logical(1))
    l <- tolower(labels[used])
    list(repeated = unique(labels[used][l %in% l[duplicated(l)]]),
         empty = labels[used & raw_empty])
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

# -----------------------------------------------------------------------------
# .is_html_escape() / .is_guide_html()
#
# Input: title - the heading of the block; items - the points of the guide (plain
#   text); paragraphs - plain text shown as paragraphs before the points;
#   pairs - list of c(heading, body) shown as paragraphs with a bold heading;
#   label - the translated template of the heading ("Guide: %s").
# Output: the HTML of a teaching block ("What this analysis does", "About your
#   choices", "How to read ..."). Its heading, "Guide: <title>", goes inside the
#   block, because jamovi does not print the title of an Html result, and it is
#   what sets the guide apart from the tables and plots (jamovi, 2026-12-16:
#   guidance may stay in the results if it is clearly separated); a grey bar on
#   its left marks where it ends. Whether the guides go into a report is the
#   user's choice (two options of "Report Content"). Every text is escaped.
#
# ES: Salida: el HTML de un bloque didáctico («Qué hace este análisis», «Acerca de
# sus elecciones», «Cómo leer ...»). Su encabezado, «Guía: <título>», va dentro del
# bloque, porque jamovi no muestra el título de un resultado Html, y es lo que
# separa la guía de las tablas y gráficos; una barra gris a la izquierda marca dónde
# termina. Si las guías van al informe lo decide el usuario (dos opciones de
# «Contenido del informe»). Todo texto se escapa.
# -----------------------------------------------------------------------------
.is_html_escape <- function(x) {
    x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
    x <- gsub("<", "&lt;", x, fixed = TRUE)
    x <- gsub(">", "&gt;", x, fixed = TRUE)
    gsub("\"", "&quot;", x, fixed = TRUE)
}

.IS_GUIDE_STYLE <- paste0(
    "border-left: 3px solid #b4b4b4; padding: 0.1em 0 0.1em 0.9em; ",
    "margin: 0.2em 0 0.8em 0; color: #555555; font-size: 0.93em; ",
    "line-height: 1.40; max-width: 7.25in; box-sizing: border-box;")

.is_guide_html <- function(title, items = character(), paragraphs = character(), pairs = list(),
                           label = "Guide: %s") {
    p_style <- "margin: 0.15em 0 0.55em 0;"
    body <- c(
        if (length(paragraphs) > 0)
            paste0("<p style=\"", p_style, "\">", .is_html_escape(paragraphs), "</p>"),
        vapply(pairs, function(p) paste0("<p style=\"", p_style, "\"><strong>",
                                         .is_html_escape(p[1]), "</strong> ",
                                         .is_html_escape(p[2]), "</p>"), character(1)),
        if (length(items) > 0)
            paste0("<ul style=\"margin: 0.2em 0 0.4em 0; padding-left: 1.3em;\">",
                   paste0("<li style=\"margin: 0.15em 0;\">", .is_html_escape(items), "</li>",
                          collapse = ""), "</ul>"))
    paste0("<div style=\"", .IS_GUIDE_STYLE, "\">",
           "<p style=\"margin: 0.2em 0 0.35em 0; font-weight: bold; font-size: 1.05em;\">",
           .is_html_escape(sprintf(label, title)), "</p>", paste(body, collapse = ""), "</div>")
}
