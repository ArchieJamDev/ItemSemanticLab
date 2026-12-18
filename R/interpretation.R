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
# Interpretation that depends on the data: the key findings and the applied
# interpretation. Every sentence is written from the results of this run (it
# names items, values or tests); the text that does not change with the data
# ("How to read", the foundations) is in jamovi's help panel, jamovi/docs/semsim.md.
# The report keeps it short and the user can turn each block off (Report content),
# as MokkenLab and PLSsemLab do.
#
# Every string is an English `.()` literal so that jamovi's compiler extracts it
# into jamovi/i18n/es.po; the template is translated and then filled.
#
# ES: Interpretación que depende de los datos: los hallazgos clave y la
# interpretación aplicada. Cada oración se escribe con los resultados de esta
# ejecución (nombra ítems, valores o pruebas); el texto que no cambia con los
# datos («Cómo leer», los fundamentos) está en el panel de ayuda de jamovi,
# jamovi/docs/semsim.md. El informe lo mantiene breve y el usuario puede apagar
# cada bloque (Contenido del informe), como en MokkenLab y PLSsemLab.
# -----------------------------------------------------------------------------

# A markdown list for jamovi's Text result; an empty list says so, so that the
# reader knows that it was checked.
# ES: Una lista markdown para el resultado Text de jamovi; una lista vacía lo dice.
.is_md_section <- function(heading, lines, empty) {
    lines <- unique(lines[nzchar(lines)])
    body <- if (length(lines) > 0) paste0("- ", .is_md_escape(lines), collapse = "\n")
            else .is_md_escape(empty)
    paste0(.is_md_strong(heading), "\n\n", body)
}

# The sentence that comes first in the findings and in the interpretation when some
# items have the same text: their cosine of 1 is a copy, so the most similar pair says
# nothing until the copy is corrected. Empty when there is no copy.
# ES: La oración que va primero en los hallazgos y en la interpretación cuando algunos
# ítems tienen el mismo texto: su coseno de 1 es una copia, así que el par más parecido
# no dice nada hasta corregirla. Vacía si no hay copias.
.is_copies_sentence <- function(copies, .) {
    if (length(copies) == 0)
        return(character())
    sprintf(.("Some items have the same text (%s): their cosine of 1 comes from the copy and is not a finding. Correct the copy before reading the most similar pairs."),
            paste(vapply(copies, paste, character(1), collapse = " = "), collapse = "; "))
}

# -----------------------------------------------------------------------------
# .is_key_findings()
#
# Input: lang; r - list(n, model (list with name, id), sims, pair (function k ->
#   two labels), hi, atypical, groups, cutoff, cutoff_type, cutoff_value, wb, sfa,
#   psy).
# Output: markdown with the findings and the points of uncertainty.
# ES: Salida: markdown con los hallazgos y los puntos de incertidumbre.
# -----------------------------------------------------------------------------
.is_key_findings <- function(lang, r) {
    . <- lang$tr
    sims <- r$sims; cutoff <- r$cutoff; wb <- r$wb; psy <- r$psy; sfa <- r$sfa
    group_text <- function(g) vapply(g, function(x) paste(x$items, collapse = " + "), "")
    top <- r$pair(r$hi)
    within_yes <- !is.null(wb) && isTRUE(wb$difference > 0) && isTRUE(wb$p < 0.05)

    findings <- c(
        .is_copies_sentence(r$copies, .),
        sprintf(.("%d items were compared with the model %s: the mean similarity between items is %.2f, from %.2f to %.2f."),
                r$n, r$model$name, mean(sims), min(sims), max(sims)),
        sprintf(.("The most similar pair is %s and %s (cosine %.2f)."), top[1], top[2], sims[r$hi]),
        if (isTRUE(r$top_opposite))
            .("That pair joins an item and an item declared reversed: similar in topic, opposite in direction."))
    if (length(r$reversed) > 0)
        findings <- c(findings, sprintf(.("Items declared negatively worded (reversed), which change how the results are read but not the similarities: %s."),
                                        paste(r$reversed, collapse = ", ")))
    if (!is.null(wb))
        findings <- c(findings, sprintf(
            if (within_yes) .("Items of the same factor are somewhat closer in meaning than items of different factors (%.2f against %.2f, permutation p %s).")
            else .("No evidence that items of the same factor are closer in meaning than items of different factors (%.2f against %.2f, permutation p %s)."),
            wb$within, wb$between, .is_fmt_p(wb$p)))
    if (length(r$atypical) > 0)
        findings <- c(findings, sprintf(.("Atypical items (low similarity with the rest of the scale): %s."),
                                        paste(r$atypical, collapse = ", ")))
    # The cutoff, always stated with how many pairs it keeps.
    # ES: El umbral, siempre dicho con cuántos pares conserva.
    n_pairs <- length(sims)
    n_pass <- if (!is.na(cutoff)) sum(sims >= cutoff) else NA_integer_
    findings <- c(findings,
        if (is.na(cutoff)) .("No cutoff is set, so the pairs are only ranked by similarity: a ranking always has candidates, even in a good scale, and it is not evidence of redundancy.")
        else if (identical(r$cutoff_type, "top"))
            sprintf(.("The cutoff is the top %s %% of the pairs, which is a cosine of %s: %d of the %d pairs reach it."),
                    format(r$cutoff_value), sprintf("%.3f", cutoff), n_pass, n_pairs)
        else sprintf(.("The cutoff is a cosine of %s: %d of the %d pairs reach it (%s)."),
                     sprintf("%.2f", cutoff), n_pass, n_pairs, sprintf("%.0f %%", 100 * n_pass / n_pairs)))
    if (!is.na(cutoff)) {
        groups <- r$groups
        findings <- c(findings, if (length(groups) > 0)
            sprintf(.("Groups of items connected at the cutoff you set (%d): %s."),
                    length(groups), paste(group_text(groups), collapse = "; "))
            else .("No items are linked at the cutoff you set."))
        complete <- Filter(function(g) isTRUE(g$complete) && !isTRUE(g$mixed), groups)
        if (length(r$opposite) > 0)
            findings <- c(findings, sprintf(.("Pairs of opposite direction that reach the cutoff, similar in topic but not candidates for redundancy (%d): %s."),
                                            length(r$opposite), paste(r$opposite, collapse = "; ")))
        # With a cutoff that keeps almost every pair the groups say nothing about redundancy.
        # ES: Con un umbral que conserva casi todos los pares los grupos no dicen nada de redundancia.
        if (length(complete) > 0 && n_pass < 0.9 * n_pairs)
            findings <- c(findings, sprintf(.("Candidates for redundancy (every pair of the group reaches the cutoff): %s."),
                                            paste(group_text(complete), collapse = "; ")))
    }
    # Semantic consistency (R/consistency.R): a description of the wording, with the items
    # whose removal would raise it at the cost of the coverage.
    # ES: Consistencia semántica: una descripción de la redacción, con los ítems cuya
    # eliminación la subiría a costa de la cobertura.
    co <- r$consistency
    if (!is.null(co) && !is.null(co$factors)) {
        findings <- c(findings, sprintf(.("Semantic consistency of the factors (similarities centered on the mean item; a description of the wording, not a reliability): %s."),
                                        .is_consistency_list(co$factors)))
        if (!is.null(co$items$tradeoff) && any(co$items$tradeoff))
            findings <- c(findings, sprintf(.("Items whose removal would raise the consistency of their factor at the cost of the coverage of its definition: %s."),
                                            paste(co$items$label[co$items$tradeoff], collapse = ", ")))
    }
    an <- r$anchors
    if (!is.null(an) && is.finite(an$agree))
        findings <- c(findings,
            sprintf(.("%s of the items are closest to the definition of their own factor."), sprintf("%.0f %%", 100 * an$agree)),
            if (length(an$candidates) > 0)
                sprintf(.("Items closer to the definition of another factor than to their own, candidates for misassignment (%d): %s."),
                        length(an$candidates), paste(an$candidates, collapse = ", "))
            else .("No item is closer to the definition of another factor than to the definition of its own."),
            if (!is.null(an$by_direction))
                sprintf(.("Closest to their own definition: %d of %d positively worded items and %d of %d items declared reversed."),
                        an$by_direction$pos, an$by_direction$n_pos, an$by_direction$rev, an$by_direction$n_rev),
            if (length(an$rev_candidates) > 0)
                sprintf(.("Of those candidates, %s are declared reversed: the negative wording can explain their distance from the own definition."),
                        paste(an$rev_candidates, collapse = ", ")))
    # Free anchors (no item assigned to a factor): how many items land clearly on each
    # definition, and how many on none.
    # ES: Anclas libres: cuántos ítems caen con claridad en cada definición, y cuántos
    # en ninguna.
    if (isTRUE(an$free) && length(an$counts) >= 2)
        findings <- c(findings,
            sprintf(.("Items by closest definition, without factors: %s."),
                    paste(sprintf("%s %d", names(an$counts), as.integer(an$counts)), collapse = "; ")),
            if (length(an$unclear) > 0)
                sprintf(.("Items without a clear closest definition (difference under %.2f) (%d): %s."),
                        .is_coverage_narrow, length(an$unclear), paste(an$unclear, collapse = ", ")))
    if (!is.null(an$coverage) && nrow(an$coverage) > 0) {
        unc <- an$coverage[an$coverage$uncovered %in% TRUE, , drop = FALSE]
        findings <- c(findings, if (nrow(unc) > 0)
            sprintf(.("Facets of the definitions without a close item of their factor (%d of %d): %s."),
                    nrow(unc), nrow(an$coverage),
                    paste(sprintf("%s: \"%s\"", unc$factor, .is_shorten(unc$text, 60)), collapse = "; "))
            else .("Every facet of the definitions has an item of its factor closer to it than any item of the other factors."))
        onl <- if (!is.null(an$coverage$only_rev)) an$coverage[an$coverage$only_rev %in% TRUE, , drop = FALSE]
        if (!is.null(onl) && nrow(onl) > 0)
            findings <- c(findings, sprintf(.("Facets covered only by items declared reversed, represented by items that deny them (%d): %s."),
                                            nrow(onl), paste(sprintf("%s: \"%s\"", onl$factor, .is_shorten(onl$text, 60)), collapse = "; ")))
        nar <- an$coverage[an$coverage$narrow %in% TRUE, , drop = FALSE]
        if (nrow(nar) > 0)
            findings <- c(findings, sprintf(.("Facets covered narrowly (margin under %.2f), which a change in one item or another model can uncover (%d of %d): %s."),
                                            .is_coverage_narrow, nrow(nar), nrow(an$coverage), .is_narrow_list(nar, .)))
    }
    if (!is.null(an$pairs) && nrow(an$pairs) > 0 && isTRUE(an$cut > 0)) {
        close <- an$pairs[an$pairs$close, , drop = FALSE]
        findings <- c(findings, if (nrow(close) > 0)
            sprintf(if (isTRUE(an$free)) .("Definitions very close to each other (cosine %.2f or more), which overlap before any data: %s.")
                    else .("Definitions very close to each other (cosine %.2f or more), factors that overlap before any data: %s."),
                    an$cut, paste(sprintf("%s - %s (%.2f)", close$a, close$b, close$cosine), collapse = "; "))
            else sprintf(.("No pair of definitions reaches a cosine of %.2f."), an$cut))
    }
    # Second-order definitions (R/hierarchy.R), only when a general construct with a
    # definition was declared.
    # ES: Definiciones de segundo orden, solo si se declaró un constructo general con
    # definición.
    gn <- r$generals
    if (!is.null(gn$defs)) {
        nc <- gn$defs$summary$general[gn$defs$summary$not_closer]
        if (length(nc) > 0)
            findings <- c(findings, sprintf(.("General definitions that are not closer, on average, to the definitions under them than to the others: %s."),
                                            paste(nc, collapse = ", ")))
        el <- gn$defs$table[gn$defs$table$elsewhere, , drop = FALSE]
        if (nrow(el) > 0)
            findings <- c(findings, sprintf(.("Definitions closer to another general definition than to the one they are under: %s."),
                                            paste(sprintf("%s (%s)", el$definition, el$nearest), collapse = ", ")))
    }
    if (!is.null(gn$items) && any(!is.na(gn$items$own))) {
        cl <- gn$labels[gn$items$item[gn$items$closer]]
        findings <- c(findings, if (length(cl) > 0)
            sprintf(.("Items closer to the definition of their general construct than to the definition of their own construct (%d): %s."),
                    length(cl), paste(cl, collapse = ", "))
            else .("Every item is closer to the definition of its own construct than to the definition of its general construct."))
    }
    # The membership judgement by NLI, only when it was computed.
    # ES: El juicio de pertenencia por NLI, solo si se calculó.
    nli <- r$nli
    if (!is.null(nli)) {
        has_rev <- isTRUE(nli$n_rev > 0)
        if (is.finite(nli$agree))
            findings <- c(findings, if (has_rev)
                sprintf(.("Membership judgement (NLI): for %s of %d positively worded items the most probable definition is their own (the %d items declared reversed are left out)."),
                        sprintf("%.0f %%", 100 * nli$agree), as.integer(nli$n_agree), as.integer(nli$n_rev))
            else sprintf(.("Membership judgement (NLI): for %s of %d items the most probable definition is their own."),
                         sprintf("%.0f %%", 100 * nli$agree), as.integer(nli$n_agree)))
        if (has_rev)
            findings <- c(findings,
                sprintf(.("Items declared reversed that contradict their own definition, as expected: %d of %d."),
                        length(nli$rev_expected), as.integer(nli$n_rev)),
                if (length(nli$rev_implies) > 0)
                    sprintf(.("Items declared reversed that imply their own definition, a sign of wording that is not negative or of a mistaken declaration (%d): %s."),
                            length(nli$rev_implies), paste(nli$rev_implies, collapse = ", ")),
                if (length(nli$rev_both) > 0)
                    sprintf(.("Items declared reversed that imply one part of their definition and contradict another (%d): %s."),
                            length(nli$rev_both), paste(nli$rev_both, collapse = ", ")))
        findings <- c(findings,
            if (length(nli$contradict) > 0)
                (if (has_rev)
                    sprintf(.("Items not declared reversed that contradict their own definition (contradiction of %.2f or more), candidates for reversed wording or misassignment (%d): %s."),
                            nli$cut, length(nli$contradict), paste(nli$contradict, collapse = ", "))
                else sprintf(.("Items that contradict their own definition (contradiction of %.2f or more), candidates for reversed wording or misassignment (%d): %s."),
                             nli$cut, length(nli$contradict), paste(nli$contradict, collapse = ", ")))
            else if (has_rev) sprintf(.("No item that is not declared reversed contradicts its own definition with a probability of %.2f or more."), nli$cut)
            else sprintf(.("No item contradicts its own definition with a probability of %.2f or more."), nli$cut),
            if (length(nli$other_first) > 0)
                sprintf(.("Items for which NLI finds another definition more probable than their own (%d): %s."),
                        length(nli$other_first), paste(nli$other_first, collapse = ", ")),
            if (is.finite(nli$agree_emb))
                sprintf(if (has_rev) .("NLI and the embeddings choose the same closest definition for %s of the positively worded items.")
                        else .("NLI and the embeddings choose the same closest definition for %s of the items."),
                        sprintf("%.0f %%", 100 * nli$agree_emb)))
    }
    if (!is.null(sfa) && !is.null(sfa$loadings) && is.finite(sfa$agree))
        findings <- c(findings, sprintf(.("A semantic factor analysis with %d factors puts %s of the items on the semantic factor that matches their own factor. It describes what the wording alone reproduces and depends on the model."),
                                        as.integer(sfa$nfactors), sprintf("%.0f %%", 100 * sfa$agree)))
    if (length(r$sfa_wording) > 0)
        findings <- c(findings, sprintf(.("Semantic factors made mostly of items declared reversed from different factors, which may gather the negative wording rather than a shared content: %s."),
                                        paste(r$sfa_wording, collapse = "; ")))
    if (!is.null(psy$link)) {
        findings <- c(findings, sprintf(
            if (isTRUE(psy$link$rho > 0) && isTRUE(psy$link$p < 0.05))
                .("In your data, pairs of items with more similar wording tend to have higher residual correlations (Spearman %.2f, permutation p %s).")
            else .("There is no evidence in your data that pairs with more similar wording have higher residual correlations (Spearman %.2f, permutation p %s)."),
            psy$link$rho, .is_fmt_p(psy$link$p)))
        findings <- c(findings, if (length(psy$candidates) > 0)
            sprintf(.("Pairs that are both similar in wording and have a residual correlation of at least %.2f (%d): %s."),
                    psy$cut, length(psy$candidates), paste(psy$candidates, collapse = "; "))
            else sprintf(.("No pair is both similar in wording and has a residual correlation of at least %.2f."), psy$cut))
    }
    if (!is.null(psy$dif))
        findings <- c(findings, if (length(psy$dif) > 0)
            sprintf(.("Items with a moderate or large DIF effect and a significant adjusted p: %s."), paste(psy$dif, collapse = ", "))
            else .("No item shows a moderate or large DIF effect with a significant adjusted p."))

    # Points of uncertainty: only those that this run triggers.
    # ES: Puntos de incertidumbre: solo los que activa esta ejecución.
    fit_weak <- !is.null(psy$fit) && (isTRUE(psy$fit[["cfi"]] < 0.90) || isTRUE(psy$fit[["rmsea"]] > 0.08))
    uncertain <- c(
        if (!is.na(cutoff) && n_pass >= 0.9 * n_pairs)
            sprintf(.("The cutoff keeps almost every pair (%d of %d), so it does not tell pairs apart: raise it."), n_pass, n_pairs),
        if (!is.na(cutoff) && n_pass == 0) .("No pair reaches the cutoff: lower it to see the most similar pairs."),
        if (length(psy$warnings) > 0)
            .("The factor model produced warnings (see the notices at the top of the results): read the residual correlations with care."),
        if (fit_weak)
            sprintf(.("The fit of the factor model is limited (CFI %.2f, RMSEA %.2f), so the residual correlations can also reflect a misspecified model."),
                    psy$fit[["cfi"]], psy$fit[["rmsea"]]),
        if (isTRUE(psy$failed)) .("The residual correlations could not be computed (see their table)."),
        if (!is.null(r$nli) && length(r$nli$overlap) > 0)
            sprintf(.("Items with a high entailment that share several words with their hypothesis (%s): the NLI model can take shared words for implication, so read these items before trusting their judgement."),
                    paste(r$nli$overlap, collapse = ", ")),
        if (r$n < 10) .("With fewer than 10 items the atypical flag is not applied, and the z of the means is unstable."),
        if (!is.null(an$checks) && any(an$checks$short | an$checks$long))
            sprintf(.("Some definitions are very short or very long (%s): their cosines with the items and with each other are distorted by the length, not only by the meaning."),
                    paste(sprintf("%s, %d", an$checks$factor[an$checks$short | an$checks$long],
                                  an$checks$words[an$checks$short | an$checks$long]), collapse = "; ")),
        if (!is.null(an$checks) && isTRUE(attr(an$checks, "unequal")))
            sprintf(.("The definitions differ much in length (from %d to %d words), so they are not compared with the items on equal terms."),
                    min(an$checks$words), max(an$checks$words)),
        if (!is.null(an$checks) && any(!is.na(an$checks$lang)))
            sprintf(.("Some definitions seem to be written in another language than the items (%s): the model places texts closer when they share a language, so write them in the language of the items."),
                    paste(an$checks$factor[!is.na(an$checks$lang)], collapse = ", ")))

    paste(.is_md_section(.("Findings"), findings, .("No findings to report.")),
          .is_md_section(.("Points of uncertainty"), uncertain, .("No points of uncertainty were detected.")),
          sep = "\n\n")
}

# -----------------------------------------------------------------------------
# .is_applied_interpretation()
#
# The reading of this analysis, short: what happened and what it means for these
# items. Only the sentences that name results; the general explanation of each
# table is in the help panel.
# Input: the same list as .is_key_findings().
# Output: markdown, one paragraph per sentence.
# ES: La lectura de este análisis, breve: qué ocurrió y qué significa para estos
# ítems. Solo las oraciones que nombran resultados; la explicación general de cada
# tabla está en el panel de ayuda.
# -----------------------------------------------------------------------------
.is_applied_interpretation <- function(lang, r) {
    . <- lang$tr
    sims <- r$sims; wb <- r$wb
    group_text <- function(g) vapply(g, function(x) paste(x$items, collapse = " + "), "")
    hi <- r$pair(r$hi); lo <- r$pair(r$lo)
    parts <- c(.is_copies_sentence(r$copies, .), sprintf(.("What happened. %d items were compared with the model %s. The mean similarity between items is %.2f. The pair with the most similar wording is %s and %s (%.2f), and the pair with the least similar wording is %s and %s (%.2f)."),
                     r$n, r$model$name, mean(sims), hi[1], hi[2], sims[r$hi], lo[1], lo[2], sims[r$lo]))
    if (!is.null(wb))
        parts <- c(parts, sprintf(
            if (isTRUE(wb$difference > 0) && isTRUE(wb$p < 0.05))
                .("Items of the same factor are somewhat closer in meaning than items of different factors (%.2f against %.2f; permutation p %s), so the wording of the items reflects, to some extent, the proposed factors.")
            else .("Items of the same factor are not clearly closer in meaning than items of different factors (%.2f against %.2f; permutation p %s), so the wording alone does not separate the proposed factors with this model."),
            wb$within, wb$between, .is_fmt_p(wb$p)))
    if (length(r$atypical) > 0)
        parts <- c(parts, sprintf(.("The items flagged as atypical (%s) are less similar to the rest of the scale than the others; this can mean a different aspect of the construct, a different wording style or an item that is off topic, and it is a reason to read them, not to remove them."),
                                  paste(r$atypical, collapse = ", ")))
    if (!is.na(r$cutoff) && length(r$groups) > 0)
        parts <- c(parts, sprintf(.("The groups of items connected at the cutoff (%s) are sets of items linked through pairs that reach it, not necessarily interchangeable items; a group in which every pair reaches the cutoff is a candidate for redundancy, which can inflate the internal consistency without adding information about the trait (Clark & Watson, 1995; see references). Decide with the content of the items."),
                                  paste(group_text(r$groups), collapse = "; ")))
    if (!is.null(r$nli) && length(r$nli$contradict) > 0)
        parts <- c(parts, if (isTRUE(r$nli$n_rev > 0))
            sprintf(.("The NLI model reads %s, which are not declared reversed, as contradicting their own definition. If they are worded in the negative, declare them; if not, it points to wording that says the opposite of the construct or to an item assigned to the wrong factor. It is a judgement of the text by a model, so read the items before deciding."),
                    paste(r$nli$contradict, collapse = ", "))
        else sprintf(.("The NLI model reads %s as contradicting their own definition. A reversed item is expected to do so; for an item that was not written reversed, it points to wording that says the opposite of the construct or to an item assigned to the wrong factor. It is a judgement of the text by a model, so read the items before deciding."),
                     paste(r$nli$contradict, collapse = ", ")))
    if (!is.null(r$nli) && length(r$nli$rev_implies) > 0)
        parts <- c(parts, sprintf(.("%s were declared reversed, but the NLI model reads them as implying their own definition. A reversed item should deny its construct: check whether its wording is really negative and whether it was declared by mistake, since a wrong declaration also changes how the answers are scored."),
                                  paste(r$nli$rev_implies, collapse = ", ")))
    if (length(r$opposite) > 0)
        parts <- c(parts, sprintf(.("Some pairs that reach the cutoff join an item and an item declared reversed (%s): they speak of the same topic in opposite directions, which is how reversed items are built, so they are not redundant."),
                                  paste(r$opposite, collapse = "; ")))
    paste(.is_md_escape(parts), collapse = "\n\n")
}
