# -----------------------------------------------------------------------------
# ItemSemanticLab - tests of the geometry of the diagrams.
# ES: Pruebas de la geometría del diagrama semántico.
# -----------------------------------------------------------------------------

diagram_matrix <- function() {
    set.seed(4)
    E <- matrix(rnorm(8 * 6), 8, 6)
    ItemSemanticLab:::.is_cosine(E)
}

test_that("the layout places the items under their factor and counts the arcs", {
    S <- diagram_matrix()
    labels <- paste0("i", 1:8)
    factor <- rep(c("A", "B"), each = 4)
    lay <- ItemSemanticLab:::.is_diagram_layout(S, labels, factor, cutoff = 0.2)
    expect_equal(nrow(lay$items), 8)
    expect_equal(nrow(lay$factors), 2)
    expect_equal(nrow(lay$loadings), 8)
    # each factor is centred on its items
    expect_equal(lay$factors$x[1], mean(lay$items$x[1:4]))
    pairs <- which(lower.tri(S), arr.ind = TRUE)
    expect_equal(nrow(lay$arcs), sum(S[pairs] >= 0.2))
    # one double arrow between the two factors, none with a second-order factor
    expect_equal(nrow(lay$links), 1)
    expect_equal(lay$links$sim, mean(S[1:4, 5:8]))
    second <- ItemSemanticLab:::.is_diagram_layout(S, labels, factor, cutoff = 0.2, second = TRUE)
    expect_null(second$links)
    expect_equal(nrow(second$top$edges), 2)
    expect_equal(second$top$edges$label[1], mean(S[1:4, 5:8]))
})

test_that("without a cutoff the 10 percent most similar pairs are drawn", {
    S <- diagram_matrix()
    lay <- ItemSemanticLab:::.is_diagram_layout(S, paste0("i", 1:8), rep("A", 8), cutoff = NA_real_)
    expect_equal(nrow(lay$arcs), ceiling(0.10 * 28))
    expect_equal(max(lay$arcs$sim), max(S[lower.tri(S)]))
    expect_null(lay$links)
})

test_that("items without a factor get no arrows and a single item has no label", {
    S <- diagram_matrix()
    lay <- ItemSemanticLab:::.is_diagram_layout(S, paste0("i", 1:8), c(rep("A", 7), "B"), cutoff = 0.3)
    expect_true(is.na(lay$loadings$label[8]))
    none <- ItemSemanticLab:::.is_diagram_layout(S, paste0("i", 1:8), rep(NA_character_, 8), cutoff = 0.3)
    expect_equal(nrow(none$loadings), 0)
    expect_equal(nrow(none$factors), 0)
    expect_null(ItemSemanticLab:::.is_diagram_layout(S[1, 1, drop = FALSE], "i1", "A"))
})

test_that("the arrows can refer to the own factor or to the whole scale", {
    S <- diagram_matrix()
    labels <- paste0("i", 1:8)
    factor <- rep(c("A", "B"), each = 4)
    own <- ItemSemanticLab:::.is_diagram_layout(S, labels, factor, cutoff = 0.2, reference = "factor")
    all <- ItemSemanticLab:::.is_diagram_layout(S, labels, factor, cutoff = 0.2, reference = "scale")
    expect_equal(own$loadings$label[1], mean(S[1, 2:4]))
    expect_equal(all$loadings$label[1], mean(S[1, -1]))
})

test_that("the network places every item and keeps the pairs above the cutoff", {
    S <- diagram_matrix()
    labels <- paste0("i", 1:8)
    net <- ItemSemanticLab:::.is_network_layout(S, labels, rep(c("A", "B"), each = 4), cutoff = 0.2)
    expect_equal(nrow(net$nodes), 8)
    expect_true(all(is.finite(c(net$nodes$x, net$nodes$y))))
    expect_equal(net$nodes$strength[1], mean(S[1, -1]))
    pairs <- which(lower.tri(S), arr.ind = TRUE)
    expect_equal(nrow(net$edges), sum(S[pairs] >= 0.2))
    expect_true(all(net$edges$sim >= 0.2))
    expect_null(ItemSemanticLab:::.is_network_layout(S[1:2, 1:2], labels[1:2], c("A", "A")))
})

test_that("the layout of the fitted diagram keeps the residual arcs above the cut", {
    S <- diagram_matrix()
    labels <- paste0("i", 1:8)
    factor <- rep(c("A", "B"), each = 4)
    set.seed(2)
    R <- matrix(rnorm(64, sd = 0.08), 8, 8); R <- (R + t(R)) / 2; diag(R) <- 0
    loadings <- data.frame(item = 1:8, factor = factor, est = seq(0.5, 0.8, length.out = 8))
    fcor <- data.frame(fa = "A", fb = "B", est = 0.4)
    lay <- ItemSemanticLab:::.is_fit_layout(S, labels, factor, R, loadings, fcor, NULL, cut = 0.1)
    expect_equal(nrow(lay$loadings), 8)
    expect_equal(lay$loadings$label, loadings$est)
    pairs <- which(lower.tri(R), arr.ind = TRUE)
    expect_equal(nrow(lay$arcs), sum(abs(R[pairs]) >= 0.1))
    expect_equal(nrow(lay$links), 1)
    second <- data.frame(factor = c("A", "B"), est = c(0.7, 0.8))
    lay2 <- ItemSemanticLab:::.is_fit_layout(S, labels, factor, R, loadings, NULL, second, cut = 0.1)
    expect_null(lay2$links)
    expect_equal(lay2$top$edges$label, c(0.7, 0.8))
    expect_null(ItemSemanticLab:::.is_fit_layout(S, labels, factor, R, NULL, fcor, NULL, cut = 0.1))
})

test_that("the network layouts place every item and keep them reproducible", {
    S <- diagram_matrix()
    labels <- paste0("i", 1:8)
    factor <- rep(c("A", "B"), each = 4)
    for (layout in c("mds", "spring", "circle", "factorCircle")) {
        net <- ItemSemanticLab:::.is_network_layout(S, labels, factor, cutoff = 0.2, layout = layout)
        expect_equal(nrow(net$nodes), 8, info = layout)
        expect_true(all(is.finite(c(net$nodes$x, net$nodes$y))), info = layout)
    }
    a <- ItemSemanticLab:::.is_network_layout(S, labels, factor, 0.2, "spring")
    b <- ItemSemanticLab:::.is_network_layout(S, labels, factor, 0.2, "spring")
    expect_identical(a$nodes$x, b$nodes$x)
    # on the circle grouped by factor the items of a factor are neighbours
    fc <- ItemSemanticLab:::.is_network_layout(S, labels, c("A", "B", "A", "B", "A", "B", "A", "B"), 0.2, "factorCircle")
    ang <- atan2(fc$nodes$y, fc$nodes$x) %% (2 * pi)
    expect_equal(sort(rank(ang)[fc$nodes$group == "A"]), 1:4 + (min(rank(ang)[fc$nodes$group == "A"]) - 1) * 0 )
})

test_that("the plot options are read with a value for every empty option", {
    po <- ItemSemanticLab:::.is_plot_opts(list())
    expect_equal(po$layout, "mds")
    expect_equal(po$esize, 2.8)
    expect_true(po$elabels)
    expect_false(po$nlabels)
    expect_true(po$legend)
    expect_equal(po$title, "")
    po2 <- ItemSemanticLab:::.is_plot_opts(list(edgeSize = 5, showEdgeLabels = FALSE, plotTitle = "T", showTrend = FALSE))
    expect_equal(po2$esize, 5)
    expect_false(po2$elabels)
    expect_equal(po2$title, "T")
    expect_false(po2$trend)
    expect_null(ItemSemanticLab:::.is_vlabel(FALSE, label = "x"))
    # The highlight colour: NULL when off; the chosen colour when on; the default blue
    # when the value is not a colour.
    expect_null(po$hl)
    expect_null(ItemSemanticLab:::.is_highlight(list(highlight = FALSE, highlightColor = "#ff0000")))
    expect_equal(ItemSemanticLab:::.is_highlight(list(highlight = TRUE, highlightColor = "#ff0000")), "#ff0000")
    expect_equal(ItemSemanticLab:::.is_highlight(list(highlight = TRUE, highlightColor = "not a colour")), "#3e6da9")
    expect_equal(ItemSemanticLab:::.is_highlight(list(highlight = TRUE)), "#3e6da9")
})

test_that("nodes that overlap are pushed apart and the rest stay where they are", {
    xy <- rbind(c(0, 0), c(0.01, 0), c(1, 1), c(0, 0))
    out <- ItemSemanticLab:::.is_separate(xy, min_dist = 0.13)
    d <- as.matrix(stats::dist(out))
    expect_true(all(d[lower.tri(d)] >= 0.13 - 1e-6))
    expect_equal(out[3, ], c(1, 1))
    # already separated nodes are not touched
    far <- rbind(c(0, 0), c(1, 0), c(0, 1))
    expect_identical(ItemSemanticLab:::.is_separate(far), far)
    # and the result is always the same
    expect_identical(ItemSemanticLab:::.is_separate(xy), ItemSemanticLab:::.is_separate(xy))
})

test_that("only the strongest lines are kept when there is a cap", {
    df <- data.frame(sim = c(0.9, 0.5, 0.7, 0.95, 0.6))
    expect_equal(ItemSemanticLab:::.is_strongest(df, "sim", 2)$sim, c(0.95, 0.9))
    expect_equal(nrow(ItemSemanticLab:::.is_strongest(df, "sim", 0)), 5)
    expect_equal(nrow(ItemSemanticLab:::.is_strongest(df, "sim", 10)), 5)
    neg <- data.frame(res = c(-0.3, 0.1, 0.2))
    expect_equal(ItemSemanticLab:::.is_strongest(neg, "res", 1)$res, -0.3)
    po <- ItemSemanticLab:::.is_plot_opts(list())
    expect_equal(po$maxlines, 30L)
    expect_equal(ItemSemanticLab:::.is_plot_opts(list(maxLines = 0))$maxlines, 0L)
})

test_that("a theme that sets the axis elements one by one cannot bring the axes back", {
    skip_if_not_installed("ggplot2")
    jam <- ggplot2::theme_classic() +
        ggplot2::theme(axis.text.x = ggplot2::element_text(size = 12), axis.text.y = ggplot2::element_text(size = 12),
                       axis.ticks.x = ggplot2::element_line(), axis.ticks.y = ggplot2::element_line(),
                       axis.line.x = ggplot2::element_line(), axis.title.y = ggplot2::element_text())
    th <- jam + ItemSemanticLab:::.is_no_axes()
    for (el in c("axis.text.x.bottom", "axis.text.y.left", "axis.ticks.x.bottom", "axis.ticks.y.left",
                 "axis.line.x.bottom", "axis.title.y.left"))
        expect_true(inherits(ggplot2::calc_element(el, th), "element_blank"), info = el)
})

test_that("a plot caption joins its sentence and the highlight sentence, and skips what is empty", {
    cap <- ItemSemanticLab:::.is_caption("One sentence.", NULL, "", "Another one.")
    expect_equal(cap[[1]]$caption, "One sentence. Another one.")
    cap1 <- ItemSemanticLab:::.is_caption("Only this.", if (FALSE) "never")
    expect_equal(cap1[[1]]$caption, "Only this.")
})
