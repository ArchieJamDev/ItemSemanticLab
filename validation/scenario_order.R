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
# Validation of the order check of scenario mode, as fixed in advance in
# docs/VALIDATION_PLAN.md (criterion: median Spearman >= 0.50, permutation p < 0.05
# and at least 70 % of the scenarios with a positive correlation; only scenarios
# with 4 or more options with a contrast; 10,000 permutations of the levels within
# each scenario; seed 1234). Public material only: the IPIP Big-Five factor markers
# (primary) and the abbreviated Modified Mercalli Intensity scale of the USGS
# (secondary, sanity check). Run from the root of the repository with the package
# installed: Rscript validation/scenario_order.R
#
# ES: Validación de la comprobación de orden del modo escenario, como se fijó de
# antemano en docs/VALIDATION_PLAN.md. Solo material público.
# -----------------------------------------------------------------------------

library(ItemSemanticLab)
order_fun <- ItemSemanticLab:::.is_scen_order

# IPIP Big-Five factor markers (Goldberg, 1992; public domain), keyed: +1 high, -1 low.
ipip <- list(
    Extraversion = c("Am the life of the party." = 1, "Don't talk a lot." = -1,
                     "Feel comfortable around people." = 1, "Keep in the background." = -1,
                     "Start conversations." = 1, "Have little to say." = -1,
                     "Talk to a lot of different people at parties." = 1,
                     "Don't like to draw attention to myself." = -1,
                     "Don't mind being the center of attention." = 1, "Am quiet around strangers." = -1),
    Agreeableness = c("Feel little concern for others." = -1, "Am interested in people." = 1,
                      "Insult people." = -1, "Sympathize with others' feelings." = 1,
                      "Am not interested in other people's problems." = -1, "Have a soft heart." = 1,
                      "Am not really interested in others." = -1, "Take time out for others." = 1,
                      "Feel others' emotions." = 1, "Make people feel at ease." = 1),
    Conscientiousness = c("Am always prepared." = 1, "Leave my belongings around." = -1,
                          "Pay attention to details." = 1, "Make a mess of things." = -1,
                          "Get chores done right away." = 1,
                          "Often forget to put things back in their proper place." = -1,
                          "Like order." = 1, "Shirk my duties." = -1, "Follow a schedule." = 1,
                          "Am exacting in my work." = 1),
    EmotionalStability = c("Get stressed out easily." = -1, "Am relaxed most of the time." = 1,
                           "Worry about things." = -1, "Seldom feel blue." = 1,
                           "Am easily disturbed." = -1, "Get upset easily." = -1,
                           "Change my mood a lot." = -1, "Have frequent mood swings." = -1,
                           "Get irritated easily." = -1, "Often feel blue." = -1),
    Intellect = c("Have a rich vocabulary." = 1, "Have difficulty understanding abstract ideas." = -1,
                  "Have a vivid imagination." = 1, "Am not interested in abstract ideas." = -1,
                  "Have excellent ideas." = 1, "Do not have a good imagination." = -1,
                  "Am quick to understand things." = 1, "Use difficult words." = 1,
                  "Spend time reflecting on things." = 1, "Am full of ideas." = 1))

# Modified Mercalli Intensity scale, abbreviated descriptions (USGS; public domain).
mercalli <- c(
    "Not felt except by a very few under especially favorable conditions.",
    "Felt only by a few persons at rest, especially on upper floors of buildings.",
    "Felt quite noticeably by persons indoors, especially on upper floors of buildings. Many people do not recognize it as an earthquake. Standing motor cars may rock slightly. Vibrations similar to the passing of a truck.",
    "Felt indoors by many, outdoors by few during the day. At night, some awakened. Dishes, windows, doors disturbed; walls make cracking sound. Sensation like heavy truck striking building. Standing motor cars rocked noticeably.",
    "Felt by nearly everyone; many awakened. Some dishes, windows broken. Unstable objects overturned. Pendulum clocks may stop.",
    "Felt by all, many frightened. Some heavy furniture moved; a few instances of fallen plaster. Damage slight.",
    "Damage negligible in buildings of good design and construction; slight to moderate in well-built ordinary structures; considerable damage in poorly built or badly designed structures; some chimneys broken.",
    "Damage slight in specially designed structures; considerable damage in ordinary substantial buildings with partial collapse. Damage great in poorly built structures. Fall of chimneys, factory stacks, columns, monuments, walls. Heavy furniture overturned.",
    "Damage considerable in specially designed structures; well-designed frame structures thrown out of plumb. Damage great in substantial buildings, with partial collapse. Buildings shifted off foundations.",
    "Some well-built wooden structures destroyed; most masonry and frame structures destroyed with foundations. Rails bent.",
    "Few, if any (masonry) structures remain standing. Bridges destroyed. Rails bent greatly.",
    "Damage total. Lines of sight and level are distorted. Objects thrown into the air.")

set.seed(1234)
scen <- list()
for (f in names(ipip)) {
    k <- ipip[[f]]
    hi <- names(k)[k > 0]; lo <- names(k)[k < 0]
    hi_c <- utils::combn(hi, 2, simplify = FALSE); lo_c <- utils::combn(lo, 2, simplify = FALSE)
    grid <- expand.grid(h = seq_along(hi_c), l = seq_along(lo_c))
    pick <- grid[sample(nrow(grid), min(10, nrow(grid))), ]
    for (r in seq_len(nrow(pick)))
        scen[[length(scen) + 1]] <- list(set = "IPIP", factor = f,
                                         text = c(hi_c[[pick$h[r]]], lo_c[[pick$l[r]]]),
                                         level = c(3, 3, 1, 1))
}
mm <- list()
seen <- character()
while (length(mm) < 30) {
    lv <- sort(sample(12, 6))
    key <- paste(lv, collapse = "-")
    if (key %in% seen) next
    seen <- c(seen, key)
    mm[[length(mm) + 1]] <- list(set = "Mercalli", text = mercalli[lv], level = lv)
}
scen <- c(scen, mm)

model <- ItemSemanticLab:::.is_model("e5small")
ensured <- ItemSemanticLab:::.is_ensure_model(model)
stopifnot(ensured$code %in% c("verified", "ready"))
texts <- unique(unlist(lapply(scen, `[[`, "text")))
emb <- ItemSemanticLab:::.is_embed(ensured$path, texts, model$prefix)
C <- ItemSemanticLab:::.is_cosine(emb$E)
dimnames(C) <- list(texts, texts)

rho_of <- function(s, level = s$level) {
    O <- C[s$text, s$text, drop = FALSE]
    o <- order_fun(O, level, rep("number", length(level)))
    list(rho = o$rho, n = o$n_rho, coherent = length(o$wrong) == 0)
}

report <- function(set) {
    ss <- Filter(function(s) s$set == set, scen)
    obs <- lapply(ss, rho_of)
    use <- vapply(obs, function(o) o$n >= 4 && !is.na(o$rho), logical(1))
    rho <- vapply(obs[use], `[[`, numeric(1), "rho")
    med <- stats::median(rho)
    set.seed(1234)
    perm <- replicate(10000, stats::median(vapply(ss[use], function(s)
        rho_of(s, sample(s$level))$rho, numeric(1)), na.rm = TRUE))
    p <- (sum(perm >= med) + 1) / (length(perm) + 1)
    pos <- mean(rho > 0)
    ok <- med >= 0.50 && p < 0.05 && pos >= 0.70
    cat(sprintf("%s: %d scenarios used (of %d); median Spearman = %.3f; permutation p = %.4f; positive = %.0f %%; coherent order (module rule) = %.0f %%; criterion %s.\n",
                set, sum(use), length(ss), med, p, 100 * pos,
                100 * mean(vapply(obs, `[[`, logical(1), "coherent")),
                if (ok) "HOLDS" else "FAILS"))
    if (set == "IPIP") {
        by_f <- tapply(rho, vapply(ss[use], `[[`, character(1), "factor"), stats::median)
        cat("  median by factor:", paste(sprintf("%s %.2f", names(by_f), by_f), collapse = "; "), "\n")
    }
    invisible(ok)
}

primary <- report("IPIP")
report("Mercalli")
cat(sprintf("Decision (primary data set): the order check is %s by default.\n",
            if (isTRUE(primary)) "ON" else "OFF"))
