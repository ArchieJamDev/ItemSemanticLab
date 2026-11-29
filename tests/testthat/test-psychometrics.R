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
# ItemSemanticLab - tests of the psychometric link (factor model residuals,
# Mantel test and differential item functioning).
# ES: Pruebas del vínculo psicométrico.
#
# Nothing here needs an embedding model: the data are simulated.
# ES: Nada aquí necesita un modelo de incrustación: los datos son simulados.
# -----------------------------------------------------------------------------

simulate_items <- function(n = 400, seed = 11) {
    set.seed(seed)
    f1 <- rnorm(n); f2 <- rnorm(n)
    make <- function(f, lambda) {
        z <- lambda * f + rnorm(n, sd = sqrt(1 - lambda^2))
        as.integer(cut(z, c(-Inf, -1, 0, 1, Inf)))
    }
    d <- data.frame(a1 = make(f1, .7), a2 = make(f1, .7), a3 = make(f1, .7),
                    b1 = make(f2, .7), b2 = make(f2, .7), b3 = make(f2, .7))
    d
}

test_that("the factor model returns residual correlations in the order of the labels", {
    skip_if_not_installed("lavaan")
    d <- simulate_items()
    labels <- names(d)
    res <- ItemSemanticLab:::.is_cfa_residuals(d, labels, c("A", "A", "A", "B", "B", "B"))
    expect_equal(dim(res$R), c(6, 6))
    expect_equal(rownames(res$R), labels)
    expect_equal(res$n, 400)
    expect_equal(res$factors, 2)
    expect_true(res$fit[["cfi"]] > 0.95)
    expect_true(all(abs(res$R[lower.tri(res$R)]) < 0.15))
})

test_that("a locally dependent pair shows up in the residuals", {
    skip_if_not_installed("lavaan")
    set.seed(5)
    n <- 500
    f1 <- rnorm(n); f2 <- rnorm(n); shared <- rnorm(n)
    cut4 <- function(z) as.integer(cut(z, c(-Inf, -1, 0, 1, Inf)))
    load <- function(f, l = 0.7) cut4(l * f + sqrt(1 - l^2) * rnorm(n))
    d <- data.frame(a1 = cut4(0.6 * f1 + 0.6 * shared + 0.52 * rnorm(n)),
                    a2 = cut4(0.6 * f1 + 0.6 * shared + 0.52 * rnorm(n)),
                    a3 = load(f1), a4 = load(f1), a5 = load(f1), a6 = load(f1),
                    b1 = load(f2), b2 = load(f2), b3 = load(f2))
    res <- ItemSemanticLab:::.is_cfa_residuals(d, names(d), c(rep("A", 6), "B", "B", "B"))
    expect_true(res$R["a2", "a1"] > 0.1)
    expect_gte(res$R["a2", "a1"], sort(res$R[lower.tri(res$R)], decreasing = TRUE)[2])
})

test_that("the factor model fails with a clear message when a factor has one item", {
    skip_if_not_installed("lavaan")
    d <- simulate_items()
    expect_error(ItemSemanticLab:::.is_cfa_residuals(d, names(d), c("A", "A", "A", "A", "A", "B")),
                 "at least two items")
})

test_that("the Mantel test is reproducible and restores the random state", {
    set.seed(1)
    S <- cor(matrix(rnorm(8 * 30), 8)); R <- cor(matrix(rnorm(8 * 30), 8))
    before <- .Random.seed
    a <- ItemSemanticLab:::.is_mantel(S, R, seed = 7, nperm = 300)
    b <- ItemSemanticLab:::.is_mantel(S, R, seed = 7, nperm = 300)
    expect_identical(a, b)
    expect_identical(.Random.seed, before)
    # identical matrices: the association is perfect and the p value is small
    same <- ItemSemanticLab:::.is_mantel(S, S, seed = 7, nperm = 300)
    expect_equal(same$rho, 1)
    expect_lt(same$p, 0.05)
})

test_that("DIF flags the item that was built to function differently", {
    skip_if_not_installed("MASS")
    d <- simulate_items(600)
    g <- rep(c("F", "M"), length.out = nrow(d))
    d$a3 <- pmin(4L, d$a3 + ifelse(g == "M", 1L, 0L))
    out <- ItemSemanticLab:::.is_dif(d, g, names(d))
    expect_equal(out$item, names(d))
    expect_equal(out$item[which.min(out$p)], "a3")
    expect_true(out$p_holm[out$item == "a3"] < 0.05)
    expect_true(all(out$p_holm >= out$p, na.rm = TRUE))
    expect_true(out$size[out$item == "a3"] %in% c("B", "C"))
})

test_that("the factor model returns the standardized solution for the diagram", {
    skip_if_not_installed("lavaan")
    d <- simulate_items()
    res <- ItemSemanticLab:::.is_cfa_residuals(d, names(d), c("A", "A", "A", "B", "B", "B"))
    expect_equal(nrow(res$loadings), 6)
    expect_equal(sort(res$loadings$item), 1:6)
    expect_true(all(res$loadings$est > 0.4 & res$loadings$est < 1))
    expect_equal(nrow(res$fcor), 1)
    expect_equal(sort(c(res$fcor$fa, res$fcor$fb)), c("A", "B"))
    expect_null(res$second)
})

test_that("a second-order factor needs three factors and returns its loadings", {
    skip_if_not_installed("lavaan")
    set.seed(8)
    n <- 500
    g <- rnorm(n)
    f <- lapply(1:3, function(k) 0.7 * g + sqrt(1 - 0.49) * rnorm(n))
    cut4 <- function(z) as.integer(cut(z, c(-Inf, -1, 0, 1, Inf)))
    d <- do.call(cbind, lapply(1:3, function(k)
        sapply(1:3, function(j) cut4(0.7 * f[[k]] + sqrt(1 - 0.49) * rnorm(n)))))
    d <- as.data.frame(d); names(d) <- paste0("v", 1:9)
    fac <- rep(c("A", "B", "C"), each = 3)
    res <- ItemSemanticLab:::.is_cfa_residuals(d, names(d), fac, second = TRUE)
    expect_equal(nrow(res$second), 3)
    expect_null(res$fcor)
    two <- ItemSemanticLab:::.is_cfa_residuals(d[, 1:6], names(d)[1:6], fac[1:6], second = TRUE)
    expect_null(two$second)
    expect_equal(nrow(two$fcor), 1)
})
