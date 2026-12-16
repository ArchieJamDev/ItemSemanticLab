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
# Membership judgement by natural language inference (NLI), optional.
#
# A second, optional reading of the construct definitions. The embeddings say how
# close in meaning an item and a definition are; an NLI model reads the item (the
# premise) together with a hypothesis built from the definition and says whether
# the item implies it (entailment), contradicts it or neither (neutral). It is a
# judgement of the text, pair by pair: it gives no matrix, network or factors, and
# it is evidence about content, never a certificate of validity.
#
# How the model runs: the NLI model is a cross-encoder (multilingual MiniLMv2, 12
# layers, fine-tuned on MultiNLI and XNLI). llama.cpp runs its encoder as a GGUF
# file with CLS pooling, through edgemodelr::edge_embeddings(), on the text
# "premise</s></s>hypothesis" (the pair format of XLM-RoBERTa); its classification
# head (a 384 x 384 dense layer with tanh and a 3 x 384 output layer) is applied
# here in R and a softmax gives the three probabilities. Both files are part of
# the module (inst/models): nothing is downloaded and no text leaves the computer.
# docs/MODEL.md says how the files were made and how they were checked against
# the original model.
#
# ES: Juicio de pertenencia por inferencia en lenguaje natural (NLI), opcional.
# Una segunda lectura, opcional, de las definiciones de constructo. Las
# incrustaciones dicen cuán cerca en significado están un ítem y una definición; un
# modelo NLI lee el ítem (la premisa) junto con una hipótesis construida con la
# definición y dice si el ítem la implica, la contradice o ninguna de las dos
# (neutral). Es un juicio del texto, par a par: no da matriz, red ni factores, y es
# evidencia de contenido, nunca una certificación de validez. El codificador corre
# como GGUF con agrupación CLS mediante edge_embeddings(); la cabeza de
# clasificación se aplica aquí en R. Ambos archivos forman parte del módulo.
# -----------------------------------------------------------------------------

# Pairs that go through the model in one call: between calls jamovi's checkpoint runs and
# the progress is updated. edgemodelr decodes up to 16 texts per pass. In the timing of
# docs/MODEL.md (160 pairs, 4 threads) the size of the call changed the speed little (4.4 to
# 6.8 pairs per second, within the noise of repeated runs); 16 pairs sorted by length was the
# fastest of the sizes that still update the progress often.
# ES: Pares que pasan por el modelo en una llamada: entre llamadas corre el checkpoint de
# jamovi y se actualiza el progreso. En la medición de docs/MODEL.md el tamaño de la llamada
# cambió poco la velocidad; 16 pares ordenados por longitud fue el más rápido de los tamaños
# que actualizan el progreso a menudo.
.is_nli_batch <- 16L

# -----------------------------------------------------------------------------
# .is_nli_models_table() / .is_nli_model()
#
# The catalog of NLI models (inst/nli-models.csv): id, name, hf_id, hf_commit, file
# (the GGUF of the encoder, one file in inst/models), size_mb, sha256, head (the
# classification head, an .rds file), head_sha256, license, layers. Kept apart
# from inst/models.csv so that an NLI model never shows up as an embedding model.
# ES: El catálogo de modelos NLI, aparte de inst/models.csv para que un modelo NLI
# nunca aparezca como modelo de incrustaciones.
# -----------------------------------------------------------------------------
.is_nli_models_table <- function() {
    path <- system.file("nli-models.csv", package = "ItemSemanticLab")
    if (!nzchar(path))
        path <- file.path("inst", "nli-models.csv")
    utils::read.csv(path, stringsAsFactors = FALSE, na.strings = c("", "NA"))
}

.is_nli_model <- function(id) {
    models <- .is_nli_models_table()
    row <- models[models$id == id, , drop = FALSE]
    if (nrow(row) != 1)
        stop(sprintf("Unknown NLI model '%s'.", id), call. = FALSE)
    as.list(row)
}

# The classification head of an NLI model, read once per engine and checked against
# its SHA-256. NULL when the file is missing or does not match.
# ES: La cabeza de clasificación de un modelo NLI, leída una vez por motor y
# comprobada con su SHA-256. NULL si falta el archivo o no coincide.
.is_nli_head <- function(model) {
    key <- paste0("head:", model$head_sha256)
    if (!is.null(.is_state[[key]]))
        return(.is_state[[key]])
    path <- file.path(.is_bundled_dir(), model$head)
    if (!file.exists(path) || !identical(tolower(.is_sha256(path)), tolower(model$head_sha256)))
        return(NULL)
    head <- readRDS(path)
    .is_state[[key]] <- head
    head
}

# -----------------------------------------------------------------------------
# .is_nli_hypotheses()
#
# Input: defs - the linked definitions (factor, text); mode - "definition" (the
#   definition itself is the hypothesis), "label" (the sentence "This item measures
#   {factor}." in the language of the items); lang - the code
#   of the language of the items (.is_guess_lang(), NA when unknown).
# Output: one hypothesis per definition, in the order of defs.
#
# Why the definition (whole, or each facet, see .is_nli_units()) and not the label:
# on the public BFI-25 with short definitions written for the test, the definition
# as hypothesis put the own factor first for 11 of 25 items, "This item measures
# {factor}." for 4 (chance is 5); see docs/MODEL.md. The label sentence is offered
# because it is the usual template of zero-shot classification (Yin et al., 2019),
# not because it works better here.
#
# ES: Una hipótesis por definición. Por qué la definición y no la etiqueta: en el
# BFI-25 público, con definiciones breves escritas para la prueba, la definición
# como hipótesis puso primero el factor propio en 11 de 25 ítems, y «Este ítem mide
# {factor}.» en 4 (el azar es 5); ver docs/MODEL.md.
# -----------------------------------------------------------------------------
.is_nli_label_template <- function(lang) {
    if (identical(lang, "es")) "Este ítem mide {factor}." else "This item measures {factor}."
}

.is_nli_hypotheses <- function(defs, mode = "definition", lang = NA_character_) {
    tpl <- if (identical(mode, "label")) .is_nli_label_template(lang) else "{definition}"
    out <- character(nrow(defs))
    for (j in seq_len(nrow(defs))) {
        h <- gsub("{factor}", defs$factor[j], tpl, fixed = TRUE)
        out[j] <- trimws(gsub("{definition}", defs$text[j], h, fixed = TRUE))
    }
    out
}

# -----------------------------------------------------------------------------
# .is_nli_pairs()
#
# The prefilter: each item is judged against the definition of its own factor and
# the `others` other definitions closest to it in the embeddings (D, items by
# definitions), not against all of them, so that a scale with many factors stays
# fast. An item without its own definition is judged against the `others` + 1
# closest. `others` = 0, or at least the number of other definitions, keeps all.
# Output: data frame (item, def, own), sorted by item and then by definition.
#
# ES: El filtro previo: cada ítem se juzga frente a la definición de su factor y las
# `others` definiciones ajenas más cercanas en las incrustaciones, no frente a todas,
# para que una escala con muchos factores siga siendo rápida.
# -----------------------------------------------------------------------------
.is_nli_pairs <- function(D, factor, defs, others = 2L) {
    k <- length(defs)
    others <- as.integer(others)
    if (is.na(others) || others <= 0 || others >= k)
        others <- k
    rows <- lapply(seq_len(nrow(D)), function(i) {
        j_own <- match(factor[i], defs)
        rest <- if (is.na(j_own)) seq_len(k) else setdiff(seq_len(k), j_own)
        n_take <- min(length(rest), if (is.na(j_own)) others + 1L else others)
        near <- rest[order(D[i, rest], decreasing = TRUE)][seq_len(n_take)]
        js <- sort(c(if (!is.na(j_own)) j_own, near))
        data.frame(item = rep(i, length(js)), def = js, own = js %in% j_own)
    })
    do.call(rbind, rows)
}

# -----------------------------------------------------------------------------
# .is_nli_units() / .is_nli_expand() / .is_nli_collapse()
#
# The hypotheses that the model reads. With the definition or the label sentence
# there is one hypothesis per definition. With "facet" there is one per
# facet of each definition (.is_definition_facets(), the same cut as the coverage):
# a long definition that joins several ideas lowers every entailment, while an item
# usually speaks of one facet, so the facet it implies most stands for the
# definition. The units are the rows of a data frame (def, facet, text).
#
# .is_nli_expand() turns the pairs of item and definition into the judgements that
# go through the model, one per pair and unit. With facets, `per_def` keeps only the
# facets of each definition that are closest to the item in the embeddings (Fc,
# facets by items, in the order of .is_definition_facets()), so that the number of
# judgements stays at most items x definitions judged x `per_def`; every definition
# is judged with the same number of facets (or all its facets when it has fewer), so
# the own definition gets no more chances than the others. 0 keeps all.
#
# .is_nli_collapse() goes back to one row per pair: the probabilities of the unit
# with the highest entailment, its facet and its text (the hypothesis whose words are
# compared with the item), and the highest contradiction among the units judged with
# its facet, so that an item that contradicts one facet is flagged even when it
# implies another.
#
# ES: Las hipótesis que lee el modelo: una por definición (definición, oración con la
# etiqueta) o, con "facet", una por faceta de cada definición (el mismo
# corte que la cobertura). Una definición larga que une varias ideas baja todas las
# implicaciones, mientras que un ítem suele hablar de una faceta, así que la faceta
# que más implica representa a la definición. .is_nli_expand() forma los juicios
# (par x unidad); con facetas, `per_def` conserva solo las facetas de cada definición
# más cercanas al ítem en las incrustaciones, igual número para todas las
# definiciones, de modo que la propia no tiene más oportunidades. .is_nli_collapse()
# vuelve a una fila por par: las probabilidades de la unidad con mayor implicación, su
# faceta y su texto, y la mayor contradicción entre las unidades con su faceta.
# -----------------------------------------------------------------------------
.is_nli_units <- function(defs, mode = "definition", lang = NA_character_) {
    if (identical(mode, "facet")) {
        f <- .is_definition_facets(defs)
        def <- match(f$factor, defs$factor)
        # A definition of one facet is read as written (with its final full stop), so
        # that it gives the same judgement as the whole definition.
        # ES: Una definición de una faceta se lee tal como está escrita (con su punto
        # final), para que dé el mismo juicio que la definición completa.
        single <- !(def %in% def[duplicated(def)])
        text <- ifelse(single, trimws(defs$text[def]), f$text)
        return(data.frame(def = def, facet = f$facet, text = text, stringsAsFactors = FALSE))
    }
    data.frame(def = seq_len(nrow(defs)), facet = rep(NA_integer_, nrow(defs)),
               text = .is_nli_hypotheses(defs, mode, lang), stringsAsFactors = FALSE)
}

.is_nli_expand <- function(pairs, units, Fc = NULL, per_def = 0L) {
    per_def <- as.integer(per_def)
    rows <- lapply(seq_len(nrow(pairs)), function(r) {
        u <- which(units$def == pairs$def[r])
        if (!is.na(per_def) && per_def > 0 && length(u) > per_def && !is.null(Fc))
            u <- u[order(Fc[u, pairs$item[r]], decreasing = TRUE)][seq_len(per_def)]
        data.frame(pair = rep(r, length(u)), unit = u)
    })
    out <- do.call(rbind, rows)
    if (is.null(out))
        out <- data.frame(pair = integer(), unit = integer())
    out
}

.is_nli_collapse <- function(pairs, units, ex, Pu) {
    P <- matrix(NA_real_, nrow(pairs), ncol(Pu), dimnames = list(NULL, colnames(Pu)))
    pairs$hyp <- NA_character_
    pairs$facet <- NA_integer_
    pairs$con_max <- NA_real_
    pairs$con_facet <- NA_integer_
    for (r in seq_len(nrow(pairs))) {
        k <- which(ex$pair == r)
        if (length(k) == 0)
            next
        b <- k[which.max(Pu[k, "entailment"])]
        P[r, ] <- Pu[b, ]
        pairs$hyp[r] <- units$text[ex$unit[b]]
        pairs$facet[r] <- units$facet[ex$unit[b]]
        c <- k[which.max(Pu[k, "contradiction"])]
        pairs$con_max[r] <- Pu[c, "contradiction"]
        pairs$con_facet[r] <- units$facet[ex$unit[c]]
    }
    list(pairs = pairs, P = P)
}

# The classification head on the CLS vectors H (one row per pair): tanh dense layer,
# output layer and softmax. Columns entailment, neutral, contradiction.
# ES: La cabeza de clasificación sobre los vectores CLS: capa densa con tanh, capa de
# salida y softmax.
.is_nli_probs <- function(H, head) {
    Z <- tanh(H %*% t(head$dense_W) + rep(head$dense_b, each = nrow(H)))
    L <- Z %*% t(head$out_W) + rep(head$out_b, each = nrow(H))
    P <- exp(L - apply(L, 1, max))
    P <- P / rowSums(P)
    colnames(P) <- head$labels
    P[, c("entailment", "neutral", "contradiction"), drop = FALSE]
}

# The text that the encoder reads for a pair (XLM-RoBERTa: <s> A </s></s> B </s>;
# the tokenizer adds the first and the last token).
# ES: El texto que lee el codificador para un par.
.is_nli_text <- function(premise, hypothesis) paste0(premise, "</s></s>", hypothesis)

# -----------------------------------------------------------------------------
# .is_nli_run()
#
# Input: path - the verified GGUF of the encoder; head; premises, hypotheses (one
#   per pair); checkpoint; progress - function(done, total) called after each call
#   of the model; batch - pairs per call.
# Output: list(P, seconds, loaded): P has one row per pair, in the order given.
#
# The pairs go through the model sorted by length, so that each call holds texts
# of similar length, in calls of `batch` pairs; jamovi's checkpoint runs between
# calls, so a run that is out of date stops there. The context of the NLI model is
# its own (the embedding model stays loaded) and is freed at the end: the results
# are kept in the state of the table, not the model.
#
# ES: Los pares pasan por el modelo ordenados por longitud, en llamadas de `batch`
# pares; el checkpoint de jamovi corre entre llamadas. El contexto del modelo NLI es
# propio y se libera al final: los resultados se guardan en el estado de la tabla.
# -----------------------------------------------------------------------------
.is_nli_run <- function(path, head, premises, hypotheses,
                        checkpoint = function() NULL,
                        progress = function(done, total) NULL,
                        batch = .is_nli_batch) {
    t0 <- proc.time()[["elapsed"]]
    n <- length(premises)
    texts <- .is_nli_text(premises, hypotheses)
    by_length <- order(nchar(texts))
    checkpoint()
    ctx <- edgemodelr::edge_load_model(path, n_ctx = 2048L, embeddings = TRUE)
    on.exit(try(edgemodelr::edge_free_model(ctx), silent = TRUE), add = TRUE)
    H <- matrix(NA_real_, n, 0)
    chunks <- split(by_length, ceiling(seq_along(by_length) / batch))
    done <- 0L
    progress(0L, n)
    for (s in chunks) {
        checkpoint()
        h <- edgemodelr::edge_embeddings(ctx, texts[s], normalize = FALSE)
        if (ncol(H) == 0)
            H <- matrix(NA_real_, n, ncol(h))
        H[s, ] <- h
        done <- done + length(s)
        progress(done, n)
    }
    list(P = .is_nli_probs(H, head), seconds = proc.time()[["elapsed"]] - t0)
}

# -----------------------------------------------------------------------------
# .is_nli_fit()
#
# Input: pairs (.is_nli_pairs()), P (probabilities, one row per pair), factor (the
#   factor of each item), defs (the factors of the definitions), texts (the items),
#   hyps (one hypothesis per definition), contradiction (the cut for a high
#   contradiction).
# Output: list(table, agree, contradict, other_first, overlap, n_pairs):
#   table        one row per item: probabilities with its own definition (NA when
#                its factor has no definition), the most probable other definition
#                (highest entailment among the others judged) and its entailment,
#                margin (own entailment minus that one), `top` (the definition with
#                the highest entailment), `contradicts` (own contradiction at or
#                above the cut; with facets, the highest contradiction among the own
#                facets judged), `facet` and `con_facet` (with facets, the own facet
#                with the highest entailment and the one with the highest
#                contradiction) and `shared` (content words the item shares with its
#                own hypothesis, with facets the facet of the entailment).
#   agree        share of the items with their own definition whose own definition
#                has the highest entailment.
#   contradict   items whose own contradiction reaches the cut (reversed wording or
#                misassignment), except the items declared reversed (`rev`), for which
#                it is expected; those are in rev_expected, rev_implies (they imply
#                their definition: the alarm), rev_both and rev_neutral
#                (.is_nli_reading()).
#   other_first  items whose most probable definition is another one.
#   overlap      items with a high own entailment (from `entailment`, 0.5 by default,
#                the option "High entailment from") that share two or more content
#                words with the hypothesis: the model can mistake shared words for
#                implication.
#
# ES: Una fila por ítem con las probabilidades frente a su definición, la definición
# ajena más probable, el margen, la definición más probable, si contradice la propia
# y las palabras que comparte con su hipótesis; más los resúmenes para los hallazgos.
# -----------------------------------------------------------------------------
.is_nli_fit <- function(pairs, P, factor, defs, texts, hyps, contradiction = 0.5, rev = NULL,
                        entailment = 0.5) {
    n <- length(texts)
    na <- rep(NA_real_, n)
    tb <- data.frame(ent = na, neu = na, con = na, other = rep(NA_character_, n),
                     other_ent = na, margin = na, top = rep(NA_character_, n),
                     contradicts = rep(FALSE, n), facet = rep(NA_integer_, n),
                     con_facet = rep(NA_integer_, n), shared = rep("", n), n_shared = rep(0L, n),
                     other_con_def = rep(NA_character_, n), other_con = na,
                     stringsAsFactors = FALSE)
    for (i in seq_len(n)) {
        k <- which(pairs$item == i)
        if (length(k) == 0)
            next
        e <- P[k, "entailment"]
        tb$top[i] <- defs[pairs$def[k][which.max(e)]]
        own <- k[pairs$own[k]]
        rest <- k[!pairs$own[k]]
        if (length(own) == 1) {
            tb$ent[i] <- P[own, "entailment"]; tb$neu[i] <- P[own, "neutral"]
            tb$con[i] <- P[own, "contradiction"]
            # With facets: the highest contradiction among the facets judged, and the
            # facets that gave the entailment and that contradiction.
            # ES: Con facetas: la mayor contradicción entre las facetas juzgadas, y las
            # facetas que dieron la implicación y esa contradicción.
            con_max <- if (!is.null(pairs$con_max)) pairs$con_max[own] else tb$con[i]
            tb$contradicts[i] <- isTRUE(con_max >= contradiction)
            if (!is.null(pairs$facet)) {
                tb$facet[i] <- pairs$facet[own]
                tb$con_facet[i] <- pairs$con_facet[own]
            }
            hyp <- if (!is.null(pairs$hyp)) pairs$hyp[own] else hyps[pairs$def[own]]
            sw <- .is_shared_words(texts[i], hyp)$words
            tb$shared[i] <- paste(sw, collapse = ", ")
            tb$n_shared[i] <- length(sw)
        }
        if (length(rest) > 0) {
            b <- rest[which.max(P[rest, "entailment"])]
            tb$other[i] <- defs[pairs$def[b]]
            tb$other_ent[i] <- P[b, "entailment"]
            # The other definition that the item contradicts most: for a negatively worded
            # item it shows whether its contradiction is specific to its own definition.
            # ES: La otra definición que el ítem más contradice: en un ítem redactado en
            # negativo muestra si su contradicción es propia de su definición.
            bc <- rest[which.max(P[rest, "contradiction"])]
            tb$other_con_def[i] <- defs[pairs$def[bc]]
            tb$other_con[i] <- P[bc, "contradiction"]
        }
    }
    tb$margin <- tb$ent - tb$other_ent
    # The items declared reversed (R/polarity.R): their contradiction with the own
    # definition is expected, so it is not flagged, and the entailment does not choose
    # a definition for them (a negative item implies none) while the contradiction does
    # not either (a negative statement contradicts several definitions at once): they
    # are left out of the agreement and of "another definition is more probable".
    # ES: Los ítems declarados inversos: su contradicción con la definición propia es lo
    # esperado, así que no se marca, y la implicación no elige una definición para ellos
    # (un ítem negativo no implica ninguna) ni tampoco la contradicción (una afirmación
    # negativa contradice varias definiciones a la vez): quedan fuera del acuerdo y de
    # «otra definición es más probable».
    if (is.null(rev))
        rev <- rep(FALSE, n)
    tb$reading <- .is_nli_reading(tb, rev, entailment)
    has <- !is.na(tb$ent)
    with_other <- has & !is.na(tb$other_ent) & !rev
    list(table = tb,
         agree = if (any(with_other)) mean(tb$top[with_other] == factor[with_other]) else NA_real_,
         n_agree = sum(with_other),
         contradict = which(has & tb$contradicts & !rev),
         other_first = which(with_other & tb$margin < 0),
         overlap = which(has & tb$ent >= entailment & tb$n_shared >= 2),
         rev_expected = which(tb$reading %in% "expected"),
         rev_implies = which(tb$reading %in% "implies"),
         rev_both = which(tb$reading %in% "both"),
         rev_neutral = which(tb$reading %in% "neutral"),
         n_rev = sum(has & rev),
         n_pairs = nrow(pairs))
}

# The share of the items (with their own definition and with another to compare) for
# which NLI and the embeddings choose the same closest definition among those judged.
# The items declared reversed are left out (`rev`): the entailment does not choose a
# definition for them.
# ES: La proporción de ítems en que NLI y las incrustaciones eligen la misma
# definición más cercana entre las juzgadas. Los ítems declarados inversos quedan
# fuera: la implicación no elige una definición para ellos.
.is_nli_agree_embeddings <- function(pairs, P, D, factor, defs, rev = NULL) {
    same <- c()
    for (i in unique(pairs$item)) {
        k <- which(pairs$item == i)
        if (length(k) < 2 || !any(pairs$own[k]) || isTRUE(rev[i]))
            next
        js <- pairs$def[k]
        same <- c(same, js[which.max(P[k, "entailment"])] == js[which.max(D[i, js])])
    }
    if (length(same) == 0) NA_real_ else mean(same)
}

# The key of the cached judgement: the texts of the pairs and the model files.
# ES: La clave del juicio guardado: los textos de los pares y los archivos del modelo.
.is_nli_key <- function(premises, hypotheses, model)
    digest::digest(list(premises, hypotheses, model$sha256, model$head_sha256))

# The progress shown while the pairs are judged, as HTML for jamovi's Html result.
# ES: El progreso que se muestra mientras se juzgan los pares, como HTML.
.is_nli_progress_html <- function(done, total, .) {
    pc <- if (total > 0) round(100 * done / total) else 0
    paste0("<div style=\"margin: 6px 0\">",
           sprintf(.("Membership judgement (NLI): %d of %d pairs (%d %%)."), as.integer(done),
                   as.integer(total), as.integer(pc)),
           "<br><progress max=\"", total, "\" value=\"", done,
           "\" style=\"width: 300px\"></progress></div>")
}
