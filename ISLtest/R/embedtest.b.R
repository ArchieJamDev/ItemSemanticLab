
# Modelo de la prueba de empaquetado (release models-test del repo).
.ISL_MODELS <- list(
    e5small = list(
        file   = "multilingual-e5-small-Q8_0.gguf",
        name   = "multilingual-e5-small Q8_0",
        url    = "https://github.com/ArchieJamDev/ItemSemanticLab/releases/download/models-test/multilingual-e5-small-Q8_0.gguf",
        sha256 = "c7ee8051558801010dbd24cac87008283e859c208741929651fff3ebe3b29425",
        prefix = "query: "
    ),
    minilm = list(
        file   = "paraphrase-multilingual-MiniLM-L12-v2-Q8_0.gguf",
        name   = "paraphrase-multilingual-MiniLM-L12-v2 Q8_0",
        url    = NA_character_,   # aún no alojado en la release de prueba
        sha256 = "21b4f925a0feddfab2245df81b801df6082efde572c084c30f6d5d8cdccda61f",
        prefix = ""
    )
)

# Estado que sobrevive entre ejecuciones mientras el proceso R de jamovi siga vivo.
.isl_env <- new.env(parent = emptyenv())

.isl_fmt_size <- function(bytes) {
    if (is.na(bytes)) return("")
    sprintf("%.1f MB", bytes / 1024^2)
}

# El motor de jamovi en Windows no recibe LOCALAPPDATA, y entonces
# tools::R_user_dir() devuelve "/R/cache/..." (raíz de la unidad).
# Se reconstruye desde USERPROFILE para obtener la misma carpeta que en R normal.
.isl_cache_dir <- function() {
    if (.Platform$OS.type == "windows" && !nzchar(Sys.getenv("LOCALAPPDATA")) &&
        !nzchar(Sys.getenv("R_USER_CACHE_DIR"))) {
        home <- Sys.getenv("USERPROFILE")
        if (!nzchar(home))
            home <- paste0(Sys.getenv("HOMEDRIVE"), Sys.getenv("HOMEPATH"))
        if (nzchar(home))
            Sys.setenv(LOCALAPPDATA = file.path(home, "AppData", "Local"))
    }
    normalizePath(tools::R_user_dir("ItemSemanticLab", "cache"), winslash = "/", mustWork = FALSE)
}

.isl_sha256 <- function(path) {
    digest::digest(file = path, algo = "sha256")
}

embedtestClass <- if (requireNamespace('jmvcore', quietly = TRUE)) R6::R6Class(
    "embedtestClass",
    inherit = embedtestBase,
    private = list(
        .log = character(),

        .note = function(...) {
            private$.log <- c(private$.log, paste0(...))
            self$results$info$setContent(paste(private$.log, collapse = "\n"))
        },

        .mod = function() {
            .ISL_MODELS[[self$options$model]]
        },

        .setStatus = function(state, path, folder) {
            size <- if (file.exists(path)) file.size(path) else NA
            self$results$status$setRow(rowNo = 1, values = list(
                model  = private$.mod()$name,
                size   = .isl_fmt_size(size),
                state  = state,
                folder = folder))
        },

        .init = function() {
            private$.log <- character()
            items <- self$options$items
            if (is.null(items)) return()

            # En .init jamovi puede entregar menos filas que el conjunto completo;
            # la tabla se completa en .run con private$.prepareSim().
            private$.prepareSim(private$.labels())
        },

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

        .labels = function() {
            ids <- self$options$ids
            n <- nrow(self$data)
            if (!is.null(ids)) {
                lab <- as.character(self$data[[ids]])
            } else {
                lab <- paste0("Ítem ", seq_len(n))
            }
            make.unique(lab, sep = "_")
        },

        .run = function() {
            t0 <- proc.time()[["elapsed"]]
            private$.note("LOCALAPPDATA al iniciar: '", Sys.getenv("LOCALAPPDATA"), "'")
            folder <- .isl_cache_dir()
            dir.create(folder, recursive = TRUE, showWarnings = FALSE)
            mod <- private$.mod()
            path <- file.path(folder, mod$file)
            part <- paste0(path, ".part")

            .isl_env$nRuns <- (if (is.null(.isl_env$nRuns)) 0 else .isl_env$nRuns) + 1
            private$.note("Ejecución n.º ", .isl_env$nRuns, " en este proceso | modelo: ", self$options$model,
                          " | botón «Activar cálculos» = ", self$options$run)
            private$.note("R: ", R.version.string)
            private$.note("edgemodelr: ", as.character(utils::packageVersion("edgemodelr")))
            private$.note("Caché (R_user_dir): ", folder)
            private$.note("Modelo: ", path)
            if (file.exists(part))
                private$.note("Se encontró un .part de una descarga anterior incompleta (",
                              .isl_fmt_size(file.size(part)), ").")

            # 1. Asegurar el modelo en la caché
            lock <- paste0(path, ".lock")

            # Descarga forzada (casilla "Volver a descargar"): se hace UNA sola vez por
            # marcado, aunque la casilla siga marcada en ejecuciones posteriores.
            # Al desmarcarla se reinicia el aviso.
            if (!isTRUE(self$options$redownload)) {
                .isl_env$forced <- FALSE
            } else if (!isTRUE(.isl_env$forced) && file.exists(path)) {
                if (!isTRUE(self$options$allowDownload)) {
                    private$.setStatus(
                        "Para volver a descargar marque también «Permitir descargar el modelo».",
                        path, folder)
                    return()
                }
                private$.note("Descarga forzada: se reemplazará el modelo en caché.")
                if (!is.null(.isl_env$ctx)) {
                    try(edgemodelr::edge_free_model(.isl_env$ctx), silent = TRUE)
                    .isl_env$ctx <- NULL
                    gc()
                }
                unlink(path)
                if (file.exists(path)) {
                    private$.setStatus("No se pudo borrar el modelo en caché (¿en uso?).", path, folder)
                    return()
                }
                .isl_env$forced <- TRUE
            }

            # Si otra ejecución está descargando (p. ej. el usuario cambió una opción),
            # esperar a que termine en lugar de borrar su .part o descargar en paralelo.
            if (!file.exists(path) && file.exists(lock)) {
                private$.note("Hay una descarga en curso de otra ejecución; se espera a que termine.")
                while (file.exists(lock) &&
                       as.numeric(difftime(Sys.time(), file.mtime(lock), units = "secs")) < 7200) {
                    private$.setStatus("Esperando a que termine la descarga en curso…", part, folder)
                    private$.checkpoint()
                    Sys.sleep(1)
                }
            }

            if (!file.exists(path)) {
                if (!isTRUE(self$options$allowDownload)) {
                    private$.setStatus(
                        "No descargado. Marque «Permitir descargar el modelo si no está en esta PC».",
                        path, folder)
                    return()
                }
                if (is.na(mod$url)) {
                    private$.setStatus(
                        "Este modelo aún no está alojado en la release de prueba (copie el .gguf a la carpeta).",
                        path, folder)
                    return()
                }

                private$.setStatus("Descargando modelo (1.ª vez)…", part, folder)
                private$.checkpoint()

                if (file.exists(part)) unlink(part)
                # Candado: una sola descarga a la vez; se libera al terminar o fallar.
                writeLines(c(as.character(Sys.getpid()), format(Sys.time())), lock)
                on.exit(unlink(lock), add = TRUE)
                old <- options(timeout = 3600)
                on.exit(options(old), add = TRUE)
                td <- proc.time()[["elapsed"]]
                ok <- tryCatch({
                    utils::download.file(mod$url, part, mode = "wb", quiet = TRUE)
                    TRUE
                }, error = function(e) {
                    private$.note("Error de descarga: ", conditionMessage(e))
                    FALSE
                })
                if (!ok) {
                    private$.setStatus("Error al descargar (ver Información técnica).", part, folder)
                    return()
                }
                private$.note(sprintf("Descarga: %.1f s", proc.time()[["elapsed"]] - td))

                private$.setStatus("Verificando SHA-256…", part, folder)
                private$.checkpoint()
                hash <- .isl_sha256(part)
                private$.note("SHA-256 obtenido: ", hash)
                if (!identical(tolower(hash), tolower(mod$sha256))) {
                    unlink(part)
                    private$.setStatus("El SHA-256 no coincide; se borró el archivo.", path, folder)
                    return()
                }
                if (!file.rename(part, path)) {
                    private$.setStatus("No se pudo renombrar el .part.", part, folder)
                    return()
                }
                private$.note("SHA-256 verificado y archivo renombrado.")
            }

            private$.setStatus("En caché", path, folder)

            # Los cálculos solo se hacen al pulsar «Activar cálculos».
            if (!isTRUE(self$options$run)) {
                private$.note("Modelo listo. Pulse «Activar cálculos» (sección Datos) para calcular.")
                return()
            }
            .isl_env$nCalc <- (if (is.null(.isl_env$nCalc)) 0 else .isl_env$nCalc) + 1
            private$.note("Cálculo n.º ", .isl_env$nCalc, " en este proceso")

            items <- self$options$items
            if (is.null(items)) {
                private$.note("Seleccione la variable de ítems.")
                return()
            }
            prefix <- if (nzchar(self$options$prefix)) self$options$prefix else mod$prefix
            texts <- as.character(self$data[[items]])
            texts[is.na(texts)] <- ""

            # 2. Cargar (o reutilizar) el contexto del modelo
            tl <- proc.time()[["elapsed"]]
            ctx <- .isl_env$ctx
            reused <- !is.null(ctx) && identical(.isl_env$path, path)
            if (reused) {
                reused <- isTRUE(tryCatch(edgemodelr::is_valid_model(ctx), error = function(e) FALSE))
            }
            if (!reused) {
                private$.setStatus("Cargando modelo…", path, folder)
                private$.checkpoint()
                if (!is.null(ctx)) {   # otro modelo en memoria: liberarlo antes de cargar este
                    try(edgemodelr::edge_free_model(ctx), silent = TRUE)
                    .isl_env$ctx <- NULL
                    gc()
                }
                ctx <- edgemodelr::edge_load_model(path, embeddings = TRUE)
                .isl_env$ctx <- ctx
                .isl_env$path <- path
                .isl_env$nLoads <- (if (is.null(.isl_env$nLoads)) 0 else .isl_env$nLoads) + 1
            }
            private$.note(sprintf("Carga del modelo: %.2f s (%s; cargas en este proceso: %d)",
                                  proc.time()[["elapsed"]] - tl,
                                  if (reused) "contexto reutilizado" else "carga nueva",
                                  .isl_env$nLoads))
            private$.setStatus("En caché", path, folder)

            # 3. Embeddings, un ítem por llamada
            te <- proc.time()[["elapsed"]]
            E <- do.call(rbind, lapply(texts, function(x) {
                as.numeric(edgemodelr::edge_embeddings(ctx, paste0(prefix, x),
                                                       normalize = TRUE))
            }))
            private$.note(sprintf("Embeddings: %d ítems × %d dimensiones en %.2f s",
                                  nrow(E), ncol(E), proc.time()[["elapsed"]] - te))

            S <- E %*% t(E)
            labels <- private$.labels()
            private$.prepareSim(labels)
            sim <- self$results$sim
            for (i in seq_along(labels)) {
                vals <- as.list(S[i, ])
                names(vals) <- paste0("c", seq_along(labels))
                sim$setRow(rowKey = i, values = vals)
            }
            private$.note(sprintf("Tiempo total: %.2f s", proc.time()[["elapsed"]] - t0))
        })
)
