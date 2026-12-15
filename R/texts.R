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
        cached         = .("Ready"),
        assembled      = .("Ready (unpacked now)"),
        not_included   = .("The model file is not part of this installation of the module."),
        bad_hash       = .("The unpacked model does not match its SHA-256; it was deleted."),
        write_error    = .("The model could not be unpacked into the folder shown (is the disk full?)."),
        code)
}

# Facts of each model, taken from its model card (languages, maximum length of a text in
# tokens).
# ES: Datos de cada modelo, tomados de su ficha (idiomas, longitud máxima de un texto en
# tokens).
.is_model_facts <- function(id, .) {
    switch(id,
        e5small = list(languages = .("100 languages"), tokens = 512L),
        list(languages = "", tokens = NA_integer_))
}

# The notice of an analysis saved with a model that the module no longer offers
# (.is_migrate_options()): the included model is used instead.
# ES: El aviso de un análisis guardado con un modelo que el módulo ya no ofrece: se usa
# el modelo incluido.
.is_migrated_text <- function(migrated, .) {
    values <- unique(unlist(migrated))
    if (identical(values, "custom"))
        return(.("This analysis was saved with a model file of your own, which the module no longer accepts: it now uses the included model, multilingual-e5-small."))
    sprintf(.("This analysis was saved with a model that is no longer included in the module (%s): it now uses the included model, multilingual-e5-small."),
            paste(values, collapse = ", "))
}
