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
# Semantic factor analysis (psych::fa on the cosine matrix).
# ES: Análisis factorial semántico (psych::fa sobre la matriz de cosenos).

# Two blocks of items with a clear structure, built from vectors.
# ES: Dos bloques de ítems con una estructura clara, hechos con vectores.
make_cosine <- function(seed = 1) {
    set.seed(seed)
    base <- matrix(rnorm(2 * 40), 2, 40)
    E <- rbind(t(replicate(6, base[1, ] + rnorm(40, sd = 0.7))),
               t(replicate(6, base[2, ] + rnorm(40, sd = 0.7))))
    E <- E / sqrt(rowSums(E^2))
    S <- E %*% t(E)
    dimnames(S) <- list(paste0("i", 1:12), paste0("i", 1:12))
    S
}

test_that("the semantic factors recover a clear structure and match the factors of the user", {
    skip_if_not_installed("psych")
    S <- make_cosine()
    fac <- rep(c("A", "B"), each = 6)
    r <- ItemSemanticLab:::.is_sfa(S, fac, 2)
    expect_equal(r$nfactors, 2)
    expect_equal(dim(r$loadings), c(12, 2))
    expect_false(anyNA(r$match))
    expect_gt(r$agree, 0.9)
    expect_equal(dim(r$congruence), c(2, 2))
    expect_true(all(r$congruence[cbind(1:2, r$match)] > 0.8))
})

test_that("the analysis says why it cannot be computed and does not match fewer factors than yours", {
    skip_if_not_installed("psych")
    S <- make_cosine()
    fac <- rep(c("A", "B"), each = 6)
    expect_equal(attr(ItemSemanticLab:::.is_sfa(S[1:3, 1:3], NULL, 1), "reason"), "few_items")
    expect_equal(attr(ItemSemanticLab:::.is_sfa(S, fac, 9), "reason"), "nfactors")
    one <- ItemSemanticLab:::.is_sfa(S, fac, 1)
    expect_true(is.na(one$agree))
})
