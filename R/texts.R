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
# Report text of the Semantic Similarity analysis.
# ES: Texto del informe del análisis de Similitud semántica.
#
# Every string is an English `.()` literal so that jamovi's compiler extracts
# it into jamovi/i18n/es.po (CODE_STYLE.md section 20). The argument of `.()`
# is never built with paste() or sprintf(): the template is translated and
# then filled.
#
# ES: Cada texto es un literal `.()` en inglés para que el compilador de
# jamovi lo extraiga a jamovi/i18n/es.po. El argumento de `.()` nunca se arma
# con paste() ni sprintf(): se traduce la plantilla y luego se llena.
# -----------------------------------------------------------------------------

# Status of the model, as the text of the "Status" column.
# ES: Estado del modelo, como texto de la columna «Status».
.is_status_text <- function(code, .) {
    switch(code,
        cached         = .("In cache"),
        downloaded     = .("In cache (downloaded now)"),
        missing        = .("Not downloaded. Tick \"Allow downloading the model\"."),
        not_hosted     = .("This model is not hosted yet."),
        bad_hash       = .("The SHA-256 does not match; the downloaded file was deleted."),
        download_error = .("Download failed (see Technical information)."),
        delete_error   = .("The cached model could not be deleted (is it in use?)."),
        rename_error   = .("The downloaded file could not be renamed."),
        needs_allow    = .("To download again, also tick \"Allow downloading the model\"."),
        code)
}

# Description of the chosen model, from the facts of the catalog only.
# ES: Descripción del modelo elegido, solo con los datos del catálogo.
.is_model_info_html <- function(model, .) {
    esc <- .is_html_escape
    prefix <- if (nzchar(model$prefix)) esc(model$prefix) else .("none")
    rows <- c(
        sprintf("<li><b>%s</b> %s</li>", .("Model:"), esc(model$name)),
        sprintf("<li><b>%s</b> %s (%s)</li>", .("Origin:"), esc(model$hf_id),
                esc(substr(model$hf_commit, 1, 7))),
        sprintf("<li><b>%s</b> %s</li>", .("Download size:"),
                sprintf("%.1f MB", model$size_mb)),
        sprintf("<li><b>%s</b> %d</li>", .("Vector dimension:"), as.integer(model$dim)),
        sprintf("<li><b>%s</b> %s</li>", .("Licence:"), esc(model$license)),
        sprintf("<li><b>%s</b> %s</li>", .("Text prefix:"), prefix))
    paste0("<ul>", paste(rows, collapse = ""), "</ul>")
}
