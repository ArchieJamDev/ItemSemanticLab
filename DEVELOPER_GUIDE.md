# ItemSemanticLab Developer Guide

**Version:** 1.0 (2026-11-28: adopted from MokkenLab's DEVELOPER_GUIDE.md,
itself adopted from EGAnetLab's and AssumptionsLab's; sections 8, 14, 17 and
18 adapted to semantic embeddings, plus section 19 on local models and jamovi
packaging)  
**Project:** ItemSemanticLab  
**License:** GNU General Public License v3.0  
**Author:** Arquímedes De León Chacón Chacón

---

# Table of Contents

1. Introduction
2. Project Philosophy
3. Project Structure
4. Understanding a Jamovi Module
5. Development Workflow
6. Creating a New Analysis
7. User Interface Standards
8. Statistical Workflow
9. Report Generation
10. Graphical Standards
11. Methodological Interpretations
12. Documentation Standards
13. Coding Standards
14. Testing
15. Version Control
16. Scientific Integrity
17. Release Checklist
18. Future Development
19. Local Models and jamovi Packaging

---

# 1. Introduction

Welcome to the ItemSemanticLab development team.

This guide explains how every new analysis should be designed, implemented,
documented and maintained.

The objective is to ensure that every module developed for ItemSemanticLab
maintains the same scientific quality, user experience and editorial style.

This document complements **CODE_STYLE.md**.

---

# Introducción

Bienvenido al equipo de desarrollo de ItemSemanticLab.

Esta guía explica cómo debe diseñarse, implementarse, documentarse y mantenerse
cada nuevo análisis.

Su objetivo es garantizar que todos los módulos mantengan la misma calidad
científica, experiencia de usuario y estilo editorial.

Este documento complementa a **CODE_STYLE.md**.

-------------------------------------------------------------------------------

# 2. Project Philosophy

ItemSemanticLab is not simply a statistical software package.

It is an educational platform designed to improve statistical decision making.

Every module must therefore:

• teach;

• justify;

• explain;

• recommend;

• document.

Every programming decision should reflect these principles.

-------------------------------------------------------------------------------

# Filosofía del proyecto

ItemSemanticLab no es simplemente un programa estadístico.

Es una plataforma educativa diseñada para mejorar la toma de decisiones
metodológicas.

Cada módulo debe:

• enseñar;

• justificar;

• explicar;

• recomendar;

• documentar.

Toda decisión de programación debe reflejar estos principios.

-------------------------------------------------------------------------------

# 3. Project Structure

The project follows the standard Jamovi architecture.

```
ItemSemanticLab/

│

├── R/

├── jamovi/

│   └── icons/

├── inst/

│   └── i18n/

├── data/

├── data-raw/

├── docs/

├── tests/

│

├── README.md

├── LICENSE

├── CODE_STYLE.md

├── DEVELOPER_GUIDE.md

├── ARCHITECTURE.md

├── NEWS.md

└── DESCRIPTION
```

-------------------------------------------------------------------------------

# Estructura del proyecto

Cada directorio tiene una responsabilidad específica.

**R/**

Statistical algorithms.

**jamovi/**

User interface definitions, plus the ribbon icon `jamovi/icons/itemsemanticlab.svg`
(declared with `menuIcons:` in `0000.yaml`) and the translations in `jamovi/i18n/`.

**inst/**

Package-installed translations (`inst/i18n/`), the catalog of models `inst/models.csv`
and the plain-text `CITATION` file.

**data/ and data-raw/**

`data/` ships the example datasets shown inside jamovi; `data-raw/` holds the
script that generates the synthetic responses used by the tests reproducibly.

**docs/**

Project documentation.

**tests/**

Validation scripts.

-------------------------------------------------------------------------------

# 4. Understanding a Jamovi Module

Every statistical analysis consists of four main files.

```
analysis.a.yaml

analysis.u.yaml

analysis.r.yaml

analysis.b.R
```

-------------------------------------------------------------------------------

## analysis.a.yaml

Defines the analysis options available to the user.

Responsibilities

• Variables

• Factors

• Covariates

• Checkboxes

• Radio buttons

• Option defaults

-------------------------------------------------------------------------------

## analysis.u.yaml

Defines the visual interface.

Responsibilities

• Layout

• Groups

• Controls

• Icons

• User experience

-------------------------------------------------------------------------------

## analysis.r.yaml

Defines the result objects.

Responsibilities

• Tables

• Images

• HTML

• Text

• References

-------------------------------------------------------------------------------

## analysis.b.R

Implements the statistical engine.

Responsibilities

• Validation

• Data preparation

• Statistical analysis

• Diagnostics

• Graphics

• Interpretations

• Report generation

-------------------------------------------------------------------------------

# 5. Development Workflow

Every new module should follow the same workflow.

```
Research

↓

Design

↓

Interface

↓

Implementation

↓

Interpretation

↓

Graphics

↓

Documentation

↓

Testing

↓

Review

↓

Release
```

Never implement a module without first defining its methodological objective.

-------------------------------------------------------------------------------

# Flujo de desarrollo

Todo módulo debe seguir exactamente este proceso.

Nunca comenzar programando.

Siempre comenzar diseñando el análisis.

-------------------------------------------------------------------------------

# 6. Creating a New Analysis

Recommended sequence.

Step 1

Define the methodological objective.

Step 2

Define the functions of the underlying package (edgemodelr, lavaan) and the methodological decisions involved.

Step 3

Identify required diagnostics.

Step 4

Design the interface.

Step 5

Implement calculations.

Step 6

Develop graphical diagnostics.

Step 7

Write methodological interpretations.

Step 8

Generate report.

Step 9

Document code.

Step 10

Validate results.

-------------------------------------------------------------------------------

# 7. User Interface Standards

The interface should always be intuitive.

Recommended order.

```
Variables

↓

Grouping variables

↓

Statistical options

↓

Diagnostics

↓

Graphs

↓

Report options
```

Avoid crowded interfaces.

Group related options.

Use consistent terminology.

-------------------------------------------------------------------------------

# Estándares de interfaz

La interfaz debe ser consistente entre todos los módulos.

El usuario nunca debe aprender una nueva organización al cambiar de análisis.

-------------------------------------------------------------------------------

# 8. Statistical Workflow

Every analysis should follow the same internal sequence.

```
Input validation (Category A)

↓

Item text preparation (.is_prepare_texts: one text per item, empty or
duplicated texts reported, model prefix applied) and, for the psychometric
link, response preparation (.is_prepare_responses: missing-data rule chosen by
the user and reported)

↓

Model check (SHA-256 of the included model, once per session) and embedding calls,
wrapped in .is_capture() (errors -> reject or Category B, warnings ->
translated jamovi notices, console output discarded)

↓

Teaching guides ("How to read" blocks, "About your choices")

↓

Tables (Category B rows on failure, with the specific reason)

↓

Plots (state = what is drawn only; shared plot settings)

↓

Interpretation (texts.R, four questions) and key findings

↓

Recommendations (next analysis to run)

↓

Report
```

-------------------------------------------------------------------------------

# Flujo estadístico

Este flujo constituye la arquitectura lógica oficial de ItemSemanticLab.

No debe alterarse sin una justificación metodológica.

-------------------------------------------------------------------------------

# 9. Report Generation

Reports should be educational.

Every report should answer four questions.

What happened?

Why?

How should it be interpreted?

What should the researcher do next?

Never report numbers without interpretation.

A blocking condition (missing variable, wrong factor-level count, a model
that fails to fit entirely) is not the same failure as one diagnostic test
failing while the rest of the analysis succeeds. See CODE_STYLE.md §19.1
for the Category A/Category B distinction — the first calls
`jmvcore::reject()`, the second always renders its row as "Not computable"
with a specific footnote. Never silently drop a row.

-------------------------------------------------------------------------------

# Generación del informe

El informe constituye el principal producto del análisis.

Debe ser útil tanto para estudiantes como para investigadores.

Una condición bloqueante no es la misma falla que una prueba diagnóstica
individual que falla mientras el resto del análisis se completa. Ver
CODE_STYLE.md §19.1 para la distinción entre Categoría A y Categoría B —
la primera llama a `jmvcore::reject()`, la segunda siempre renderiza su
fila como "No computable" con una nota al pie específica. Nunca descartar
una fila en silencio.

-------------------------------------------------------------------------------

# 10. Graphical Standards

Graphics are methodological tools.

They are not decorative elements.

Recommended order.

Scalability

↓

Item selection

↓

Assumptions

↓

Two-level scalability and norms

All graphics should maintain a consistent visual identity.

Visual identity comes from jamovi itself, not from a module-level
reimplementation. Every render function signature is
`function(image, ggtheme, theme, ...)`; build the plot on `+ ggtheme` so it
follows the user's own jamovi Theme/Palette settings. Derive fixed colors
(point, line, alert, ref) from `theme$color`/`theme$fill` via a small
`.plotColors(theme)` helper — see AssumptionsLab's `logcheck.b.R` for the
reference pattern. Every plot also reads the shared plot settings through `.is_plot_style()`,
`.is_plot_theme()` and `.is_set_size()` (ARCHITECTURE.md §10); a new plot must
honor all of them.
Series colours come from jamovi's palette through `.is_global_palette()`
(`jmvcore::colorPalette()`); never add a module palette or `plotStyle`
option, which would duplicate jamovi's own Theme and Palette controls. When a manual N-category
scale is needed, apply it via `scale_color_manual()`/`scale_fill_manual()`
placed *after* `+ ggtheme` in the chain — ggtheme's own discrete scale
otherwise silently wins.

-------------------------------------------------------------------------------

# Estándares gráficos

Los gráficos deben apoyar la interpretación metodológica.

Nunca deben incluirse únicamente por motivos estéticos.

La identidad visual proviene del propio jamovi, no de una reimplementación
a nivel de módulo. Toda función de render tiene la firma
`function(image, ggtheme, theme, ...)`; construir el gráfico sobre
`+ ggtheme` para que siga los ajustes de Tema/Paleta que el usuario ya
tiene configurados en jamovi. Derivar los colores fijos (punto, línea,
alerta, referencia) desde `theme$color`/`theme$fill` mediante un pequeño
ayudante `.plotColors(theme)` — ver `logcheck.b.R` de AssumptionsLab como patrón de
referencia. Los colores de las series vienen de la paleta de jamovi
mediante `.is_global_palette()` (`jmvcore::colorPalette()`); nunca agregar
una opción de paleta o `plotStyle` propia, que duplicaría los controles de
Tema y Paleta de jamovi. Cuando se necesite una escala manual de N categorías, aplicarla
vía `scale_color_manual()`/`scale_fill_manual()` colocada *después* de
`+ ggtheme` en la cadena — de lo contrario, la escala discreta propia de
ggtheme gana en silencio.

-------------------------------------------------------------------------------

# 11. Methodological Interpretations

Every statistical result should include an interpretation.

Interpretations should explain

what,

why,

importance,

limitations,

recommendations.

Never interpret only p-values.

Always explain methodological implications.

-------------------------------------------------------------------------------

# Interpretaciones metodológicas

ItemSemanticLab is an educational project.

Interpretations therefore have higher priority than numerical results.

-------------------------------------------------------------------------------

# 12. Documentation Standards

All source files must comply with CODE_STYLE.md.

Documentation must explain

purpose,

design,

methodology,

architecture,

limitations.

Comments should answer questions that code alone cannot answer.

-------------------------------------------------------------------------------

# Estándares de documentación

Toda documentación debe mantenerse bilingüe.

English

↓

Spanish

ItemSemanticLab has two separate bilingual mechanisms — do not confuse
them.

1. **Source comments.** Every `.R`/`.yaml` comment: English, then a
   Spanish `# ES:` block immediately below. Governed by CODE_STYLE.md.
2. **Interface and report.** jamovi's own native i18n mechanism
   (`jamovi/i18n/catalog.pot` + `es.po`). It covers option-panel titles,
   descriptions, result and table headers, and every `.()` string of the
   report (`R/texts.R`). Everything follows jamovi's language setting;
   there is no module language option. See ARCHITECTURE.md §12.

-------------------------------------------------------------------------------

# ES:

ItemSemanticLab tiene dos mecanismos bilingües separados — no
confundirlos.

1. **Comentarios de código fuente.** Cada comentario `.R`/`.yaml`: inglés,
   seguido de un bloque `# ES:` en español inmediatamente debajo. Regido
   por CODE_STYLE.md.
2. **Interfaz e informe.** El propio mecanismo nativo de i18n de jamovi
   (`jamovi/i18n/catalog.pot` + `es.po`). Cubre los títulos del panel de
   opciones, las descripciones, los encabezados de resultados y tablas, y
   cada string `.()` del informe (`R/texts.R`). Todo sigue el idioma
   configurado en jamovi; el módulo no tiene opción de idioma. Ver
   ARCHITECTURE.md §12.

-------------------------------------------------------------------------------

# 13. Coding Standards

Code must be

Readable.

Modular.

Consistent.

Maintainable.

Avoid duplicated code.

Avoid unnecessary complexity.

Prefer explicit names.

Document methodological decisions.

A small helper (formula-quoting, a `Table$addRow()` wrapper, an HTML
block builder) declared identically as a local closure in two or more
`.b.R` files belongs in `shared-helpers.R` instead, as a top-level `.is_*()`
function. This is not only style: a formula-quoting bug that crashed on
variable names with spaces went unnoticed for months because one file's
local copy of the fix was simply never written — a duplicated helper is a
duplicated place to forget the fix. Alias it locally
(`qname <- .is_qname`) rather than rewriting every call site, so the
shared logic still reads with a short name.

-------------------------------------------------------------------------------

# Estándares de programación

El objetivo no es escribir menos código.

El objetivo es escribir mejor código.

Un ayudante pequeño (entrecomillado de fórmulas, un envoltorio de
`Table$addRow()`, un constructor de bloque HTML) declarado idéntico como
closure local en dos o más archivos `.b.R` pertenece en `shared-helpers.R`
en su lugar, como función `.is_*()` de nivel superior. Esto no es solo
estilo: un bug de entrecomillado de fórmulas que se caía con nombres de
variable con espacio pasó desapercibido por meses porque a un archivo
simplemente le faltaba la copia local del arreglo — un ayudante duplicado
es un lugar duplicado donde olvidar el arreglo. Crear un alias local
(`qname <- .is_qname`) en vez de reescribir cada punto de llamada, para
que la lógica compartida se siga leyendo con un nombre corto.

-------------------------------------------------------------------------------

# 14. Testing

Before releasing any module verify

□ Compiles correctly.

□ No warnings.

□ No runtime errors.

□ Numerical validation completed.

□ Graphics generated correctly.

□ Interpretations consistent.

□ Documentation updated.

□ Translation verified.

□ User interface reviewed.

□ Plots render correctly under jamovi's default theme and at least one
  other jamovi palette.

□ If any `.a.yaml`/`.u.yaml`/`.r.yaml` text or any `.("...")` string in `R/` changed, `jmvtools::i18nUpdate("es")`
  was run and every new string has a translation.

-------------------------------------------------------------------------------

# Pruebas

Ningún módulo debe considerarse terminado sin completar esta lista.

-------------------------------------------------------------------------------

# 15. Version Control

Every significant modification should include

Description

Reason

Files modified

Potential impact

Future considerations

Maintain a clear project history.

-------------------------------------------------------------------------------

# Control de versiones

Todo cambio debe poder justificarse.

-------------------------------------------------------------------------------

# 16. Scientific Integrity

Never

modify calculations to obtain expected results.

Never

hide methodological limitations.

Never

remove observations without justification.

Always

prioritize methodological transparency.

Scientific integrity has priority over software convenience.

-------------------------------------------------------------------------------

# Integridad científica

La credibilidad del proyecto depende de la transparencia de sus decisiones.

-------------------------------------------------------------------------------

# 17. Release Checklist

Before publishing a new version verify

□ GPL header.

□ Documentation updated.

□ CODE_STYLE compliance.

□ Bilingual comments.

□ NEWS updated.

□ README updated.

□ Version updated.

□ Tests completed.

□ Examples verified.

□ Repository synchronized.

□ `jamovi/i18n/catalog.pot`/`es.po` regenerated if any interface text
  or report text changed (`jmvtools::i18nUpdate("es")`).

□ `R/*.h.R` and `R/00jmv.R` regenerated with `jmvtools::prepare()` after any
  `.yaml` change.

□ Numerical agreement with direct edgemodelr and lavaan calls confirmed
  (`validation/`), and with the Python reference matrices of the model
  catalog workflow.

□ `.jmo` built and installed with `jmvtools::install()` on Windows, macOS and
  Linux (edgemodelr compiles C++ code through Rcpp; build with the `--mirror`
  option described in section 19).

-------------------------------------------------------------------------------

# Lista de publicación

Una versión solo se considera lista cuando todos los elementos anteriores han
sido completados.

-------------------------------------------------------------------------------

# 18. Future Development

The roadmap lives in `docs/DESIGN.md` and ARCHITECTURE.md §14. A new
embedding model is added as one row of `models.csv`; a new psychometric
comparison becomes options and results of the analysis it belongs to, or a
new analysis.

Every new analysis should integrate seamlessly with the existing project.

-------------------------------------------------------------------------------

# 19. Local Models and jamovi Packaging

These rules come from the packaging test of edgemodelr inside a jamovi module
(Windows 11, jamovi 2.7.41, R 4.5.0, edgemodelr 0.7.0; tag
`packaging-test-v1`). Every one was observed, not assumed.

- **Build with a mirror.** For R 4.5.0 jamovi's compiler resolves
  dependencies from a frozen CRAN copy (2025-05-25) in which edgemodelr does
  not exist, so `jmvtools::install()` fails with "package 'edgemodelr' is not
  available for this version of R". Call jamovi-compiler's `index.js` with
  `--install . --home <jamovi> --mirror
  "https://repo.jamovi.org/cran/2025-05-25,https://cloud.r-project.org"`. The
  current CRAN binaries of edgemodelr and Rcpp load in jamovi's R 4.5.0
  without DLL conflicts.
- **Cache folder.** Up to 1.2.0 the model was joined into
  `tools::R_user_dir("ItemSemanticLab", "cache")`; since 1.3.0
  `.is_remove_old_copies()` only deletes that old copy (`.gguf` and leftover
  `.tmp` files, once per engine). jamovi's engine on Windows does not pass
  `LOCALAPPDATA`, and then `R_user_dir()` returns `/R/cache/...` (`C:\R\...`).
  `.is_cache_dir()` rebuilds `LOCALAPPDATA` from `USERPROFILE` first.
- **No downloads.** The included model is one GGUF file in `inst/models`
  (96.4 MB: the jamovi Library accepts one file of less than 100 MB; layers Q8_0,
  token table Q5_0, see docs/MODEL.md and docs/THIRD_PARTY.md).
  `.is_ensure_model()` verifies its SHA-256 from `models.csv` once per engine and
  returns the path where the module is installed; a file that does not match is
  never loaded. A new model must be one file under 100 MB: for an XLM-R
  vocabulary use `llama-quantize --token-embedding-type q5_0 ... Q8_0`, since
  K-quants do not apply to 384-dimensional tensors.
- **Model memory.** The model context is kept in a package-level environment
  and reused while jamovi's R engine lives; it is freed
  (`edgemodelr::edge_free_model()`) before another model loads or the file is
  replaced, because Windows will not delete a file that is memory-mapped.
- **Run button.** An `Action` option (`ActionButton`) fires one calculation:
  it is disabled while computing and available again afterwards. Changing a
  model or option clears the results and does not recalculate.
- **Tables are filled in `.run()`.** `.init()` receives header-only data
  (zero rows, one at most); build data-dependent rows and columns in `.run()`.
- **`compilerMode: tame`** in every `.u.yaml` once the layout is hand-written:
  `aggressive` regenerates the file and discards CollapseBox sections.
- **Ribbon icon in the .jmo.** The jamovi-compiler published on npm (0.3.5,
  inside jmvtools) does not copy the `menuIcons` files, so a .jmo built with
  it has no `icons/` folder and jamovi shows no icon for the menu group. Only
  the compiler kept in jamovi's own repository copies them. After building, run
  `Rscript tools/add_menu_icons.R ItemSemanticLab_<version>.jmo` from the
  repository root: it adds every icon of `menuIcons` to the .jmo (or, given the
  folder of an installed module, copies them there). Same script as
  AssumptionsLab; EGAnetLab does it in its release workflow.
- **Never claim a model is available without checking.** The model catalog
  (`models.csv`) records origin, commit, size, SHA-256, licence, prefix and
  dimension; the module reads descriptions from it.

-------------------------------------------------------------------------------

# 19. Modelos locales y empaquetado en jamovi

Estas reglas salen de la prueba de empaquetado de edgemodelr dentro de un
módulo de jamovi (Windows 11, jamovi 2.7.41, R 4.5.0, edgemodelr 0.7.0; etiqueta
`packaging-test-v1`). Cada una se observó, no se supuso.

- **Compilar con espejo.** Para R 4.5.0 el compilador de jamovi resuelve las
  dependencias desde una copia congelada de CRAN (2025-05-25) donde edgemodelr
  no existe; se llama al `index.js` del compilador con `--mirror` (copia
  congelada primero, CRAN actual después).
- **Carpeta de caché.** `tools::R_user_dir("ItemSemanticLab", "cache")`; en
  Windows el motor de jamovi no recibe `LOCALAPPDATA`, así que `.is_cache_dir()`
  la reconstruye desde `USERPROFILE`.
- **Descargas.** A `<modelo>.part`, verificación SHA-256 y renombrado; un
  archivo `.lock` permite una sola descarga a la vez, y una ejecución nueva
  espera en lugar de borrar el `.part` ajeno. La descarga forzada ocurre una vez
  por marcado.
- **Memoria del modelo.** El contexto se conserva mientras viva el motor R de
  jamovi y se libera antes de cargar otro modelo o reemplazar el archivo.
- **Botón de ejecución.** Una opción `Action` dispara un solo cálculo; cambiar
  modelo u opciones borra los resultados y no recalcula.
- **Las tablas se llenan en `.run()`**, porque `.init()` recibe datos sin filas.
- **`compilerMode: tame`** en los `.u.yaml` escritos a mano.
- **Icono de la cinta en el .jmo.** El jamovi-compiler publicado en npm (0.3.5,
  dentro de jmvtools) no copia los archivos de `menuIcons`: el .jmo queda sin
  carpeta `icons/` y jamovi no muestra el icono del grupo de menú. Solo el
  compilador del repositorio de jamovi los copia. Después de compilar, ejecuta
  `Rscript tools/add_menu_icons.R ItemSemanticLab_<versión>.jmo` desde la raíz
  del repositorio: añade al .jmo cada icono de `menuIcons` (o, con la carpeta de
  un módulo instalado, los copia allí).

-------------------------------------------------------------------------------

# Final Statement

ItemSemanticLab is designed to become a reference for relating the wording of
scale items to their psychometric behaviour through transparent, reproducible
and educational software.

Every contributor shares the responsibility of preserving these principles.

-------------------------------------------------------------------------------

# Declaración final

ItemSemanticLab aspira a convertirse en una referencia para relacionar la
redacción de los ítems de una escala con su comportamiento psicométrico
mediante un software transparente, reproducible y educativo.

Todo desarrollador que contribuya al proyecto comparte la responsabilidad de
preservar estos principios.

-------------------------------------------------------------------------------

End of document.
