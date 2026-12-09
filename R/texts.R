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
        custom         = .("Your file"),
        custom_empty   = .("Choose the .gguf file of your model, or write its full path."),
        custom_missing = .("The file does not exist at that path."),
        custom_ext     = .("The file is not a .gguf file."),
        code)
}

# Facts of each model, taken from its model card (languages, maximum length of a text in
# tokens).
# ES: Datos de cada modelo, tomados de su ficha (idiomas, longitud máxima de un texto en
# tokens).
.is_model_facts <- function(id, .) {
    switch(id,
        e5small = list(languages = .("100 languages"), tokens = 512L),
        minilm = list(languages = .("About 50 languages"), tokens = 128L),
        labse = list(languages = .("109 languages"), tokens = 256L),
        bgem3 = list(languages = .("More than 100 languages"), tokens = 8192L),
        list(languages = "", tokens = NA_integer_))
}

# The warnings (jamovi notices, at the top of the results) of a model file of the user.
# ES: Las advertencias (avisos de jamovi, arriba de los resultados) de un archivo de modelo del usuario.
.is_custom_notices <- function(model, ., model2 = NULL) {
    own <- Filter(function(m) !is.null(m) && isTRUE(m$custom), list(model, model2))
    if (length(own) == 0)
        return(character(0))
    size <- own[[1]]$size_mb
    c(.("Your own model: the module has not tested it and cannot verify its origin, its license or its quality."),
      .("Use a GGUF model made to produce text embeddings, with the text prefix that its card asks for; a model with an architecture newer than the library that runs the models may not load."),
      if (isTRUE(size > 1500))
          sprintf(.("Large file (%.1f GB): loading it can take minutes and needs about that much free memory; if jamovi closes or becomes very slow, the computer ran out of memory."), size / 1024),
      .("The results are not comparable with those of another model: compare them with a model of the list before drawing conclusions."))
}

# Where the user's model file lives, and what that means for the saved .omv file.
# ES: Dónde está el archivo del modelo propio y qué significa para el archivo .omv guardado.
.is_custom_source_notice <- function(source, model, ., model2 = NULL) {
    own <- Filter(function(m) !is.null(m) && isTRUE(m$custom), list(model, model2))
    if (length(own) == 0 || !nzchar(source))
        return(character(0))
    size <- own[[1]]$size_mb
    if (identical(source, "file"))
        sprintf(.("The model file is copied into the analysis and saved inside the .omv file, which grows by its size (%.0f MB). For a large model, give its full path instead: the file is then read in place."),
                if (is.na(size)) 0 else size)
    else
        .("The model file is read in place from its full path, so the .omv file does not carry it: on another computer, or if the file is moved, the path has to be given again.")
}
