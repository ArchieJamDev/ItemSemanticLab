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
# The reproducibility record shown at the end of the analysis: software versions,
# date, seeds and the equivalent R code, so that a result can be reproduced outside
# jamovi with direct edgemodelr and lavaan calls and a student can see what the menu
# does (CODE_STYLE.md, reproducibility).
#
# ES: El registro de reproducibilidad al final del análisis: versiones del software,
# fecha, semillas y el código R equivalente, para reproducir un resultado fuera de
# jamovi con llamadas directas a edgemodelr y lavaan y para que un estudiante vea qué
# hace el menú.
# -----------------------------------------------------------------------------

# One R character vector, written as code.
# ES: Un vector de texto de R, escrito como código.
.is_r_chr <- function(x, names = NULL) {
    q <- encodeString(as.character(x), quote = "\"")
    if (!is.null(names))
        q <- paste0(ifelse(make.names(names) == names, names, encodeString(names, quote = "\"")), " = ", q)
    paste0("c(", paste(q, collapse = ", "), ")")
}

# The path of a model file in the code: path/to/<file>, never the folder of this
# computer (it would show the account name and work nowhere else).
# ES: La ruta de un archivo de modelo en el código: path/to/<archivo>, nunca la carpeta
# de este equipo (mostraría el nombre de la cuenta y no serviría en otro equipo).
.is_code_path <- function(path) {
    if (is.null(path) || !nzchar(path))
        return(path)
    paste0("path/to/", basename(path))
}

# A comment that says where the file of a model comes from and how to check it.
# ES: Un comentario que dice de dónde sale el archivo de un modelo y cómo comprobarlo.
.is_repro_file_note <- function(m) {
    if (is.null(m$sha256) || !nzchar(m$sha256))
        return(NULL)
    c(paste0("# ", basename(m$path), " comes with ItemSemanticLab (folder inst/models of its"),
      "# source, https://github.com/ArchieJamDev/ItemSemanticLab). Check your copy: this gives TRUE",
      paste0("# digest::digest(file = ", encodeString(m$path, quote = "\""), ", algo = \"sha256\") == ",
             encodeString(m$sha256, quote = "\"")))
}

# -----------------------------------------------------------------------------
# .is_repro_code()
#
# Input: labels, texts, factor (factor of each item, NA = none), prefix, models
#   (a list with one list(path, prefix, sha256): the included model, its path
#   written as path/to/<file>),
#   cutoff (NA = none), seed, opt (the options of the run: itemScale, residualCut,
#   showResiduals, showDif, groupVar); defs (optional) the construct definitions,
#   a data frame (factor, text).
# Output: the lines of R code that repeat the calculations of the run.
#
# ES: Salida: las líneas de código R que repiten los cálculos de la ejecución.
# -----------------------------------------------------------------------------
.is_repro_code <- function(labels, texts, factor, models, cutoff, seed, opt, defs = NULL, nli = NULL,
                           declared = character(), gens = NULL, consistency = FALSE) {
    code <- c(
        "library(edgemodelr)",
        "",
        "# One text for each item, in the order of the factor boxes.",
        paste0("texts <- ", .is_r_chr(texts, labels)),
        "",
        "# Cosine similarity of the texts with a model (the rows are unit vectors).",
        "similarity <- function(model_file, prefix, x = texts) {",
        "    ctx <- edge_load_model(model_file, embeddings = TRUE)",
        "    E <- do.call(rbind, lapply(x, function(x)",
        "        as.numeric(edge_embeddings(ctx, paste0(prefix, x), normalize = TRUE))))",
        "    edge_free_model(ctx)",
        "    E <- E / sqrt(rowSums(E^2))",
        "    E %*% t(E)",
        "}",
        .is_repro_file_note(models[[1]]),
        paste0("S <- similarity(", encodeString(models[[1]]$path, quote = "\""), ", ",
               encodeString(models[[1]]$prefix, quote = "\""), ")"),
        "dimnames(S) <- list(names(texts), names(texts))")
    # The items declared worded in the negative: they change how the results are read,
    # never the cosines (no score is recoded).
    # ES: Los ítems declarados redactados en negativo: cambian la lectura, nunca los
    # cosenos (no se recodifica ningún puntaje).
    code <- c(code, "",
              "# Items declared negatively worded (reversed): they change how the results are read;",
              "# no score is recoded and the cosines do not change.",
              paste0("reversed <- ", if (length(declared) > 0) .is_r_chr(declared) else "character(0)"))
    if (length(declared) > 0)
        code <- c(code,
                  "# Pairs of opposite direction (one item reversed, the other not): similar in topic,",
                  "# opposite in direction, never candidates for redundancy",
                  "opposite <- outer(names(texts) %in% reversed, names(texts) %in% reversed, \"!=\")")
    if (!is.null(defs) && nrow(defs) > 0) {
        group <- ifelse(is.na(factor), "", factor)
        code <- c(code, "",
                  "# Construct definitions (anchors): compared with the items, never items themselves.",
                  paste0("definitions <- ", .is_r_chr(defs$text, defs$factor)),
                  paste0("all <- similarity(", encodeString(models[[1]]$path, quote = "\""), ", ",
                         encodeString(models[[1]]$prefix, quote = "\""), ", c(texts, definitions))"),
                  "n <- length(texts)",
                  "D <- all[seq_len(n), n + seq_along(definitions), drop = FALSE]",
                  "dimnames(D) <- list(names(texts), names(definitions))",
                  if (!.is_defs_free(defs)) c(
                      paste0("own_factor <- ", .is_r_chr(group, labels)),
                      "own <- D[cbind(seq_len(n), match(own_factor, colnames(D)))]"),
                  "nearest <- colnames(D)[max.col(D, ties.method = \"first\")]")
        # Free anchors (no item assigned to a factor): the closest definition of every
        # item and its difference with the second one.
        # ES: Anclas libres: la definición más cercana de cada ítem y su diferencia con
        # la segunda.
        if (.is_defs_free(defs) && nrow(defs) >= 2)
            code <- c(code,
                      "# Free anchors: closest definition and difference with the second one",
                      "gap <- apply(D, 1, function(v) -diff(sort(v, decreasing = TRUE)[1:2]))",
                      sprintf("table(factor(nearest[gap >= %.2f], colnames(D)))", .is_coverage_narrow),
                      sprintf("# Without a clear closest definition (difference under %.2f)", .is_coverage_narrow),
                      sprintf("names(texts)[gap < %.2f]", .is_coverage_narrow))
        if (nrow(defs) >= 2 && !.is_defs_free(defs))
            code <- c(code,
                      "# Closest other definition, margin and semantic confusion matrix",
                      "other <- sapply(seq_len(n), function(i) max(D[i, colnames(D) != own_factor[i]]))",
                      "margin <- own - other",
                      "has <- !is.na(own)",
                      "table(assigned = factor(own_factor[has], colnames(D)), nearest = factor(nearest[has], colnames(D)))",
                      "# Candidates for misassignment: closer to another definition than to their own",
                      "sort(margin[has & margin < 0])")
        facets <- .is_definition_facets(defs)
        if (nrow(facets) > 0 && length(intersect(stats::na.omit(factor), defs$factor)) >= 2)
            code <- c(code,
                      "# Coverage: each facet of a definition (its sentences, or its parts separated by",
                      "# semicolons) against the closest item of its factor and of the other factors",
                      paste0("facets <- ", .is_r_chr(facets$text, facets$factor)),
                      paste0("fs <- similarity(", encodeString(models[[1]]$path, quote = "\""), ", ",
                             encodeString(models[[1]]$prefix, quote = "\""), ", c(texts, facets))"),
                      "Fc <- fs[n + seq_along(facets), seq_len(n), drop = FALSE]",
                      "coverage <- sapply(seq_along(facets), function(j) {",
                      "    f <- names(facets)[j]",
                      "    max(Fc[j, own_factor == f]) - max(Fc[j, own_factor %in% names(facets) & own_factor != f])",
                      "})",
                      "names(coverage) <- facets",
                      "# Below zero: no item of the factor is closer to the facet than the rest of the scale",
                      "sort(coverage[coverage < 0])",
                      sprintf("# Covered narrowly: margin from 0 to under %.2f", .is_coverage_narrow),
                      sprintf("sort(coverage[coverage >= 0 & coverage < %.2f])", .is_coverage_narrow))
        if (nrow(defs) >= 2) {
            cut <- if (is.null(opt$defPairCut)) 0.9 else opt$defPairCut
            code <- c(code,
                      "# Discrimination: cosine between the definitions, and the pairs that are very close",
                      "DD <- all[n + seq_along(definitions), n + seq_along(definitions)]",
                      "dimnames(DD) <- list(names(definitions), names(definitions))",
                      "round(DD, 3)",
                      paste0("which(upper.tri(DD) & DD >= ", format(cut), ", arr.ind = TRUE)"))
        }
        # Second-order definitions (R/hierarchy.R): each general definition against the
        # definitions, and the items closer to their general than to their own definition.
        # ES: Definiciones de segundo orden: cada definición general frente a las
        # definiciones, y los ítems más cercanos a su general que a su definición propia.
        if (!is.null(gens) && nrow(gens) > 0) {
            free <- .is_defs_free(defs)
            code <- c(code, "",
                      "# Second-order definitions: general constructs and the constructs under each one",
                      paste0("generals <- ", .is_r_chr(gens$text, gens$general)),
                      paste0("under <- list(", paste(sprintf("%s = %s", ifelse(make.names(gens$general) == gens$general, gens$general, encodeString(gens$general, quote = "\"")),
                                                             vapply(gens$members, .is_r_chr, "")), collapse = ", "), ")"),
                      paste0("ga <- similarity(", encodeString(models[[1]]$path, quote = "\""), ", ",
                             encodeString(models[[1]]$prefix, quote = "\""), ", c(texts, definitions, generals))"),
                      "k <- n + length(definitions)",
                      "G <- ga[seq_len(n), k + seq_along(generals), drop = FALSE]",
                      "GD <- ga[k + seq_along(generals), n + seq_along(definitions), drop = FALSE]",
                      "dimnames(G) <- list(names(texts), names(generals))",
                      "dimnames(GD) <- list(names(generals), names(definitions))",
                      "round(GD, 3)",
                      "# Mean cosine of each general definition with its definitions and with the others",
                      "sapply(names(generals), function(g) c(own = mean(GD[g, colnames(GD) %in% under[[g]]]),",
                      "                                      others = mean(GD[g, !colnames(GD) %in% under[[g]]])))",
                      if (free) c(
                          "# Without factors, the construct of an item is the definition it lands on clearly",
                          sprintf("construct <- ifelse(apply(D, 1, function(v) -diff(sort(v, decreasing = TRUE)[1:2])) >= %.2f, nearest, NA)", .is_coverage_narrow),
                          "own <- D[cbind(seq_len(n), match(construct, colnames(D)))]")
                      else "construct <- own_factor",
                      "general_of <- sapply(construct, function(f) { g <- names(under)[sapply(under, function(m) f %in% m)]; if (length(g) == 1) g else NA })",
                      "gen <- G[cbind(seq_len(n), match(general_of, colnames(G)))]",
                      "# Items closer to the definition of their general construct than to their own",
                      "names(texts)[!is.na(own) & !is.na(gen) & own < gen]")
        }
        if (!is.null(nli) && nrow(defs) >= 1) {
            others <- as.integer(opt$nliOthers)
            code <- c(code, "",
                      "# Membership judgement by NLI: the encoder of the NLI model runs in",
                      "# edgemodelr (CLS vector of \"premise</s></s>hypothesis\") and its classification",
                      "# head, saved as an .rds file, is applied in R.",
                      paste0("hypotheses <- ", .is_r_chr(nli$hyps, defs$factor)),
                      .is_repro_file_note(list(path = nli$path, sha256 = nli$sha256)),
                      .is_repro_file_note(list(path = nli$head, sha256 = nli$head_sha256)),
                      paste0("head <- readRDS(", encodeString(nli$head, quote = "\""), ")"),
                      paste0("nli_ctx <- edge_load_model(", encodeString(nli$path, quote = "\""),
                             ", n_ctx = 2048L, embeddings = TRUE)"),
                      "nli <- function(premise, hypothesis) {",
                      "    H <- edge_embeddings(nli_ctx, paste0(premise, \"</s></s>\", hypothesis), normalize = FALSE)",
                      "    Z <- tanh(H %*% t(head$dense_W) + rep(head$dense_b, each = nrow(H)))",
                      "    L <- Z %*% t(head$out_W) + rep(head$out_b, each = nrow(H))",
                      "    P <- exp(L - apply(L, 1, max)); P <- P / rowSums(P)",
                      "    colnames(P) <- head$labels",
                      "    P",
                      "}",
                      "# Each item with its own definition and the closest other ones in the embeddings",
                      paste0("others <- ", if (others <= 0) "ncol(D)" else others),
                      "pairs <- do.call(rbind, lapply(seq_len(n), function(i) {",
                      "    j_own <- match(own_factor[i], colnames(D))",
                      "    rest <- setdiff(seq_len(ncol(D)), j_own)",
                      "    near <- rest[order(D[i, rest], decreasing = TRUE)][seq_len(min(length(rest), if (is.na(j_own)) others + 1 else others))]",
                      "    data.frame(item = i, def = sort(c(if (!is.na(j_own)) j_own, near)))",
                      "}))")
            if (identical(opt$nliHypothesis, "facet") && !is.null(nli$units)) {
                # Each definition read facet by facet: the facets closest to the item in
                # the embeddings, and the facet with the highest entailment stands for it.
                # ES: Cada definición leída por facetas: las más cercanas al ítem en las
                # incrustaciones, y la faceta con mayor implicación la representa.
                per_def <- as.integer(opt$nliFacets)
                u <- nli$units
                code <- c(code,
                          "# Each definition read facet by facet; the facet that the item implies most counts",
                          paste0("facets <- ", .is_r_chr(u$text, defs$factor[u$def])),
                          paste0("facet_no <- c(", paste(u$facet, collapse = ", "), ")"),
                          paste0("fs <- similarity(", encodeString(models[[1]]$path, quote = "\""), ", ",
                                 encodeString(models[[1]]$prefix, quote = "\""), ", c(texts, facets))"),
                          "Fc <- fs[n + seq_along(facets), seq_len(n), drop = FALSE]",
                          paste0("per_def <- ", if (is.na(per_def) || per_def <= 0) "Inf" else per_def),
                          "units <- do.call(rbind, lapply(seq_len(nrow(pairs)), function(r) {",
                          "    u <- which(names(facets) == colnames(D)[pairs$def[r]])",
                          "    u <- u[order(Fc[u, pairs$item[r]], decreasing = TRUE)][seq_len(min(length(u), per_def))]",
                          "    data.frame(pair = r, unit = u)",
                          "}))",
                          "Pu <- nli(texts[pairs$item[units$pair]], facets[units$unit])",
                          "edge_free_model(nli_ctx)",
                          "best <- sapply(split(seq_len(nrow(units)), units$pair), function(k) k[which.max(Pu[k, \"entailment\"])])",
                          "judged <- data.frame(item = names(texts)[pairs$item], definition = colnames(D)[pairs$def],",
                          "                     facet = facet_no[units$unit[best]], round(Pu[best, , drop = FALSE], 3),",
                          "                     max_contradiction = round(tapply(Pu[, \"contradiction\"], units$pair, max), 3))",
                          "judged")
            } else
                code <- c(code,
                          "P <- nli(texts[pairs$item], hypotheses[pairs$def])",
                          "edge_free_model(nli_ctx)",
                          "judged <- data.frame(item = names(texts)[pairs$item], definition = colnames(D)[pairs$def], round(P, 3))",
                          "judged")
        }
    }
    code <- c(code, "",
              if (!is.na(cutoff)) c(paste0("# Pairs at or above the cutoff (", format(cutoff), ")"),
                                    paste0("which(lower.tri(S) & S >= ", format(cutoff), ", arr.ind = TRUE)")))
    has_factors <- any(!is.na(factor)) && length(unique(stats::na.omit(factor))) >= 2
    if (has_factors)
        code <- c(code, "",
                  "# Pairs inside the same factor against pairs from different factors (permutation test)",
                  paste0("group <- ", .is_r_chr(factor, labels)),
                  "same <- outer(group, group, \"==\")[lower.tri(S)]",
                  "sims <- S[lower.tri(S)]",
                  "observed <- mean(sims[same]) - mean(sims[!same])",
                  paste0("set.seed(", as.integer(seed), ")"),
                  "perm <- replicate(2000, {",
                  "    g <- sample(group)",
                  "    s <- outer(g, g, \"==\")[lower.tri(S)]",
                  "    mean(sims[s]) - mean(sims[!s])",
                  "})",
                  "p <- (1 + sum(abs(perm) >= abs(observed))) / (length(perm) + 1)")
    # Semantic consistency (R/consistency.R): psych::alpha() on the cosines centered on the
    # mean item, for each factor with three items or more; no sign is changed.
    # ES: Consistencia semántica: psych::alpha() sobre los cosenos centrados en el ítem
    # medio, por factor con tres ítems o más; no se cambia ningún signo.
    if (isTRUE(consistency) && any(!is.na(factor)))
        code <- c(code, "",
                  "# Semantic consistency: the logic of psych::alpha() on the cosines centered on the mean",
                  "# item (a description of the wording, not a reliability; no sign is changed)",
                  paste0("item_factor <- ", .is_r_chr(ifelse(is.na(factor), "", factor), labels)),
                  "H <- diag(nrow(S)) - 1 / nrow(S)",
                  "Sc <- H %*% S %*% H",
                  "Sc <- Sc / sqrt(outer(diag(Sc), diag(Sc)))",
                  "dimnames(Sc) <- dimnames(S)",
                  sprintf("for (f in setdiff(names(which(table(item_factor) >= %d)), \"\")) {", .is_consistency_min),
                  "    a <- psych::alpha(Sc[item_factor == f, item_factor == f], keys = FALSE, warnings = FALSE)",
                  "    cat(f, \": consistency\", round(a$total$std.alpha, 3), \"\\n\")",
                  "    print(round(data.frame(rest = a$item.stats$r.drop, without = a$alpha.drop$std.alpha,",
                  "                           row.names = rownames(a$item.stats)), 3))",
                  "}")
    fitted <- any(!is.na(factor)) && (isTRUE(opt$showResiduals) || isTRUE(opt$showFittedDiagram) ||
                                       isTRUE(opt$showSimResidual))
    if (fitted) {
        fac <- unique(stats::na.omit(factor))
        model <- vapply(seq_along(fac), function(j)
            paste0("F", j, " =~ ", paste(labels[which(factor == fac[j])], collapse = " + ")), "")
        ordinal <- identical(opt$itemScale, "ordinal")
        code <- c(code, "",
                  "# Factor model with lavaan (one factor for each box) and its residual correlations",
                  "library(lavaan)",
                  paste0("# data: the data set, with the columns ", paste(labels, collapse = ", ")),
                  paste0("items <- ", .is_r_chr(labels)),
                  "d <- na.omit(data[, items])",
                  paste0("model <- ", encodeString(paste(model, collapse = "\n"), quote = "\"")),
                  if (ordinal)
                      "fit <- cfa(model, data = d, ordered = items, estimator = \"WLSMV\", std.lv = TRUE)"
                  else "fit <- cfa(model, data = d, estimator = \"MLR\", std.lv = TRUE)",
                  "R <- lavResiduals(fit, type = \"cor.bentler\", summary = FALSE)$cov",
                  "# Association between the similarity and the residual correlations (Mantel test)",
                  "rho <- cor(S[lower.tri(S)], R[lower.tri(R)], method = \"spearman\")",
                  paste0("set.seed(", as.integer(seed), ")"),
                  "perm <- replicate(2000, {",
                  "    k <- sample(nrow(S))",
                  "    cor(S[lower.tri(S)], R[k, k][lower.tri(R)], method = \"spearman\")",
                  "})",
                  "p <- (1 + sum(perm >= rho)) / (length(perm) + 1)",
                  paste0("# Residual correlations at or above ", format(opt$residualCut), ":"),
                  paste0("which(lower.tri(R) & R >= ", format(opt$residualCut), ", arr.ind = TRUE)"))
    }
    if (isTRUE(opt$showDif) && !is.null(opt$groupVar) && nzchar(opt$groupVar) && any(!is.na(factor)))
        code <- c(code, "",
                  "# Differential item functioning by ordinal logistic regression (matching on the rest score)",
                  paste0("g <- factor(data[[", encodeString(opt$groupVar, quote = "\""), "]])"),
                  "dif <- t(sapply(items, function(i) {",
                  "    m <- data.frame(y = ordered(data[[i]]), t = as.numeric(scale(rowSums(data[, setdiff(items, i)]))), g = g)",
                  "    f1 <- MASS::polr(y ~ t, data = m)",
                  "    f3 <- MASS::polr(y ~ t * g, data = m)",
                  "    chi2 <- f1$deviance - f3$deviance",
                  "    df <- length(coef(f3)) - length(coef(f1))",
                  "    c(chi2 = chi2, df = df, p = pchisq(chi2, df, lower.tail = FALSE))",
                  "}))",
                  "p.adjust(dif[, \"p\"], method = \"holm\")")
    code
}

# The record (versions, date, seeds) that goes above the code, as markdown for
# jamovi's Text result: one paragraph per line.
# ES: El registro (versiones, fecha, semillas) que va sobre el código, como markdown
# para el resultado Text de jamovi: un párrafo por línea.
.is_repro_text <- function(lang, seeds = character(0)) {
    . <- lang$tr
    version <- function(pkg) tryCatch(as.character(utils::packageVersion(pkg)), error = function(e) "?")
    info <- c(sprintf(.("ItemSemanticLab %s, edgemodelr %s, lavaan %s, %s; run on %s."),
                      version("ItemSemanticLab"), version("edgemodelr"), version("lavaan"),
                      R.version.string, format(Sys.Date())),
              seeds)
    paste(.is_md_escape(info), collapse = "\n\n")
}
# -----------------------------------------------------------------------------
# .is_timing_text()
#
# The times of this run, written from what it did: for each model, how many texts it
# embedded, with how many dimensions and in how long (and whether the model was loaded
# now or was already loaded in this session), or that the saved similarities were reused;
# then the time of the calculations up to the record.
# Input: . - translator; timing - list by model name (reused, n, dim, loaded, load,
#   embed); total - seconds since the run started; nli - list(name, n, seconds, reused)
#   of the membership judgement, or NULL.
# Output: character vector, one sentence per line of the record.
# ES: Los tiempos de esta ejecución, escritos con lo que hizo: para cada modelo, cuántos
# textos procesó, con cuántas dimensiones y en cuánto tiempo (y si el modelo se cargó
# ahora o ya estaba cargado en esta sesión), o que reutilizó las similitudes guardadas;
# después, el tiempo de los cálculos hasta el registro.
# -----------------------------------------------------------------------------
.is_timing_text <- function(., timing, total, nli = NULL) {
    out <- character(0)
    for (name in names(timing)) {
        t <- timing[[name]]
        out <- c(out, if (isTRUE(t$reused))
            sprintf(.("%s: the similarities of the %d texts were reused from the saved results; the model did not run again."), name, as.integer(t$n))
        else if (isTRUE(t$loaded))
            sprintf(.("%s: %d texts x %d dimensions in %.1f s; loading the model took %.1f s."),
                    name, as.integer(t$n), as.integer(t$dim), t$embed, t$load)
        else
            sprintf(.("%s: %d texts x %d dimensions in %.1f s; the model was already loaded in this session."),
                    name, as.integer(t$n), as.integer(t$dim), t$embed))
    }
    if (!is.null(nli))
        out <- c(out, if (isTRUE(nli$reused))
            sprintf(.("%s: the %d judgements of the membership judgement were reused from the saved results; the model did not run again."), nli$name, as.integer(nli$n))
        else
            sprintf(.("%s: %d judgements of item and hypothesis in %.1f s, with the model loaded for them."), nli$name, as.integer(nli$n), nli$seconds))
    if (is.finite(total))
        out <- c(out, sprintf(.("Time of the calculations: %.1f s."), total))
    out
}

# -----------------------------------------------------------------------------
# .is_method_text()
#
# A paragraph for the Method section of a report, written from what the run did.
# Input: i - list(n, model, dim, edgemodelr, prefix, cutoff (NA = none), cutoff_type,
#   cutoff_value, seed, wb (within / between result or NULL),
#   cfa (list(n, factors, scale, lavaan, rho, p) or NULL), dif_group (name or NULL)).
# Output: one character string.
# ES: Un párrafo para la sección de Método de un informe, escrito con lo que hizo la
# ejecución.
# -----------------------------------------------------------------------------
.is_method_text <- function(., i) {
    fmt_p <- function(p) .is_fmt_p(p)
    # Two whole sentences, so that a translator never sees a clause on its own.
    # ES: Dos oraciones completas, para que quien traduce nunca vea una cláusula suelta.
    parts <- if (nzchar(i$prefix))
        sprintf(.("The semantic similarity of the %d items was computed as the cosine between the embeddings of their texts, obtained on a local computer with the model %s (%d dimensions; edgemodelr %s) and the text prefix \"%s\"."),
                i$n, i$model, as.integer(i$dim), i$edgemodelr, i$prefix)
    else
        sprintf(.("The semantic similarity of the %d items was computed as the cosine between the embeddings of their texts, obtained on a local computer with the model %s (%d dimensions; edgemodelr %s)."),
                i$n, i$model, as.integer(i$dim), i$edgemodelr)
    parts <- c(parts, if (is.na(i$cutoff)) .("The pairs of items were ranked by similarity, without a cutoff.")
                      else if (identical(i$cutoff_type, "top"))
                          sprintf(.("The pairs of items were examined at the top %s %% of the pairs (cosine of %s or higher)."),
                                  format(i$cutoff_value), sprintf("%.3f", i$cutoff))
                      else sprintf(.("The pairs of items were examined at a cosine cutoff of %s."), sprintf("%.2f", i$cutoff)))
    if (!is.null(i$wb))
        parts <- c(parts, sprintf(.("The mean similarity of the pairs of items within the same factor (%.2f) and between factors (%.2f) was compared with a permutation test (2000 permutations of the factor labels, seed %d; p %s)."),
                                  i$wb$within, i$wb$between, as.integer(i$seed), fmt_p(i$wb$p)))
    if (!is.null(i$consistency))
        parts <- c(parts, sprintf(.("The semantic consistency of %d factors was described with the formula of the standardized alpha applied to the cosines centered on the mean of the %d items, with the similarity of each item with the rest of its factor and the consistency without it (psych); no sign was changed, and it describes the wording, not the reliability of the answers."),
                                  as.integer(i$consistency$factors), as.integer(i$consistency$n)))
    if (!is.null(i$cfa))
        parts <- c(parts, sprintf(.("A confirmatory factor model with %d factors was fitted with lavaan %s (%s, %d respondents) and the residual correlations were compared with the similarity with a permutation test of the items (2000 permutations, seed %d; Spearman rho = %.2f, p %s)."),
                                  as.integer(i$cfa$factors), i$cfa$lavaan,
                                  if (identical(i$cfa$scale, "ordinal")) .("WLSMV, ordered categories") else .("MLR, continuous items"),
                                  as.integer(i$cfa$n), as.integer(i$seed), i$cfa$rho, fmt_p(i$cfa$p)))
    if (!is.null(i$dif_group))
        parts <- c(parts, sprintf(.("Differential item functioning by %s was assessed with ordinal logistic regression on the rest score, with Holm-adjusted p values and the change in Nagelkerke R-squared as the effect size."),
                                  i$dif_group))
    if (length(i$reversed) > 0)
        parts <- c(parts, sprintf(.("The items %s were declared negatively worded (reversed); this declaration changed how the results were read (pairs and groups of opposite direction, comparison with the definitions, coverage and the membership judgement), not the similarities, and no score was recoded."),
                                  paste(i$reversed, collapse = ", ")))
    if (!is.null(i$nli)) {
        hyp <- switch(i$nli$mode,
                      label = .("the sentence \"This item measures [factor].\""),
                      facet = if (is.null(i$nli$facets) || is.na(i$nli$facets) || i$nli$facets <= 0)
                          .("each facet of the definition (the facet with the highest entailment stands for the definition, and a contradiction with any facet is flagged)")
                      else sprintf(.("each facet of the definition, the %d closest to the item in the embeddings (the facet with the highest entailment stands for the definition, and a contradiction with any facet is flagged)"),
                                   as.integer(i$nli$facets)),
                      .("the definition of the factor"))
        parts <- c(parts, sprintf(.("As a membership judgement, each item was read as the premise of a natural language inference model (%s, run locally) with %s as the hypothesis, which gives the probabilities of entailment, neutral and contradiction; %d pairs were judged, each item with its own definition and %s, and a contradiction of %.2f or more was flagged. This judgement describes the text and is not evidence of validity on its own."),
                                  i$nli$model, hyp, as.integer(i$nli$pairs),
                                  if (i$nli$others <= 0) .("every other definition")
                                  else sprintf(.("the %d closest other definitions in the embeddings"), i$nli$others),
                                  i$nli$cut))
    }
    paste(parts, collapse = " ")
}
