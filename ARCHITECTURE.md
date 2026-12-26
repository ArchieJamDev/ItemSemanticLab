# ItemSemanticLab Architecture

**Version:** 1.0 (2026-11-28: adopted from MokkenLab's ARCHITECTURE.md v1.0,
itself adopted from EGAnetLab's and AssumptionsLab's, keeping every
architectural rule that came out of jamovi's official review of
AssumptionsLab; sections 6, 10, 11, 14 and 16 rewritten for semantic
similarity of items and its psychometric link)  
**Project:** ItemSemanticLab  
**License:** GNU General Public License v3.0  
**Author:** Arquímedes De León Chacón Chacón

---

# Table of Contents

1. Introduction
2. Architectural Philosophy
3. High-Level Architecture
4. Directory Structure
5. Module Architecture
6. Data Flow
7. Analysis Lifecycle
8. Report Generation Architecture
9. Interpretation Engine
10. Graphical Architecture
11. Methodological Library
12. Internationalization
13. Documentation Architecture
14. Future Expansion
15. Design Principles
16. Embedding-Specific Architecture

---

# 1. Introduction

ItemSemanticLab has been designed as a modular scientific software platform
for relating the wording of scale items to their psychometric behaviour: it
computes the semantic similarity of items with sentence-embedding models that
run locally, and compares it with residual correlations of a confirmatory
factor analysis (local dependence) and with differential item functioning.

The architecture prioritizes

• scientific rigor;

• modularity;

• maintainability;

• educational value;

• reproducibility.

Every component has a clearly defined responsibility.

-------------------------------------------------------------------------------

# Introducción

ItemSemanticLab ha sido diseñado como una plataforma modular para relacionar
la redacción de los ítems de una escala con su comportamiento psicométrico:
calcula la similitud semántica de los ítems con modelos de incrustación de
oraciones que corren de forma local, y la compara con las correlaciones
residuales de un análisis factorial confirmatorio (dependencia local) y con el
funcionamiento diferencial de los ítems.

La arquitectura prioriza

• rigor científico;

• modularidad;

• mantenibilidad;

• valor educativo;

• reproducibilidad.

Cada componente posee una responsabilidad claramente definida.

-------------------------------------------------------------------------------

# 2. Architectural Philosophy

The architecture follows five fundamental principles.

### Separation of responsibilities

Each file performs one well-defined task.

### Progressive workflow

Every analysis follows the same logical sequence.

### Educational software

The software explains statistical decisions rather than merely producing
results.

### Scientific transparency

Every methodological decision can be identified inside the source code.

### Scalability

New analyses should integrate without modifying the existing architecture.

-------------------------------------------------------------------------------

# Filosofía arquitectónica

Cada nuevo módulo debe adaptarse a la arquitectura existente.

La arquitectura nunca debe adaptarse a un módulo específico.

-------------------------------------------------------------------------------

# 3. High-Level Architecture

```
                USER

                  │

                  ▼

        User Interface (.yaml)

                  │

                  ▼

        Analysis Engine (.R)

                  │

                  ▼

    Statistical Computations

                  │

                  ▼

      Diagnostic Evaluation

                  │

                  ▼

 Methodological Interpretation

                  │

                  ▼

        Report Generation

                  │

                  ▼

            Final Output
```

-------------------------------------------------------------------------------

# Arquitectura general

Toda información sigue un flujo unidireccional.

No existen ciclos innecesarios.

-------------------------------------------------------------------------------

# 4. Directory Structure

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

├── validation/

├── .github/

├── README.md

├── LICENSE

├── CODE_STYLE.md

├── DEVELOPER_GUIDE.md

├── ARCHITECTURE.md

├── CONTRIBUTING.md

├── NEWS.md

├── DESCRIPTION

└── NAMESPACE
```

-------------------------------------------------------------------------------

## Responsibilities

### R/

Implements every algorithm. `R/shared-helpers.R` holds every small function
(`.is_*()`) duplicated identically across two or more analysis files —
translation, HTML block builders, row-adding wrappers, number cleaning, plot
palettes and shared plot settings, text and response preparation, the
check of the included model (SHA-256), and error capture. A new duplicate belongs there,
not copy-pasted into a third file. See DEVELOPER_GUIDE.md §13.

### jamovi/

Defines analysis options and user interfaces. Also holds the ribbon icon,
`jamovi/icons/itemsemanticlab.svg`, which `menuIcons:` in `0000.yaml` maps to the
*Item Semantic Lab* menu group; it is the module's only icon route (jamovi does not
read an `icon:` key), and the translations in `jamovi/i18n/`.

### inst/

Package-installed resources: the translations (`inst/i18n/`), the plain-text `CITATION` file and `inst/models.csv`,
the catalog of embedding models (origin, commit, file, size, SHA-256, licence,
prefix, dimension) that feeds the model list, and `inst/models/`, the included
model as one GGUF file of 96.4 MB (layers Q8_0, token table Q5_0) with its licence
(see docs/MODEL.md and docs/THIRD_PARTY.md).

### data/ and data-raw/

`data/` ships the bundled example datasets shown inside jamovi (registered
under `datasets:` in `jamovi/0000.yaml`): the item texts of the CPC-12R
(English and German) and of 70 IPIP items. `data-raw/` holds the script that
generates, reproducibly, the synthetic responses used by the tests and by the
end-to-end check (`validation/`).

### docs/

Contains project documentation, including `docs/DESIGN.md` (design of the
module) and `docs/Bibliography.md`.

### tests/ and validation/

`tests/` stores edge-case tests; `validation/` stores the scripts that prove
numerical equivalence with direct calls to edgemodelr and lavaan and with the
Python references.

-------------------------------------------------------------------------------

# 5. Module Architecture

Every analysis consists of four primary components.

```
analysis.a.yaml

↓

analysis.u.yaml

↓

analysis.r.yaml

↓

analysis.b.R
```

-------------------------------------------------------------------------------

## analysis.a.yaml

Defines

• options

• variables

• controls

• defaults

-------------------------------------------------------------------------------

## analysis.u.yaml

Defines

• layout

• groups

• visibility

• interface organization

-------------------------------------------------------------------------------

## analysis.r.yaml

Defines

• result tables

• images

• HTML outputs

• textual reports

-------------------------------------------------------------------------------

## analysis.b.R

Implements

• validation

• computations

• diagnostics

• graphics

• interpretations

• reporting

-------------------------------------------------------------------------------

# 6. Data Flow

```
Model choice (one model per calculation, from models.csv)

↓

Model check: the SHA-256 of the included model, once per session
(a calculation never starts without a verified model file)

↓

Item texts (a text box, one item per line, same order as the response
variables) and Input Validation (Category A: no empty text list, a different
number of texts and variables, nothing to compare)

↓

Embeddings, one item per call, with the model's prefix, normalized;
cosine similarity as E %*% t(E); computed once per run and reused
by tables, plots and interpretation

↓

Optional second text version (secondary use, other language): similarity between versions

↓

Psychometric link: responses -> lavaan CFA -> residual correlations;
DIF per item -> relation with similarity (Spearman with a permutation test
over item pairs)

↓

Teaching guides, plots (state = what is drawn only)

↓

Interpretation Engine (four questions) and key findings

↓

Output
```

-------------------------------------------------------------------------------

# Flujo de datos

Cada etapa depende únicamente de la anterior.

No deben existir cálculos redundantes: la matriz de similitud se calcula una
sola vez por ejecución y se reutiliza para tablas, gráficos e interpretación.
Un cálculo nunca comienza sin un archivo de modelo verificado, y las dos
decisiones previas (qué modelo y de dónde salen los textos) se informan
siempre.

-------------------------------------------------------------------------------

# 7. Analysis Lifecycle

Every module should follow exactly the same lifecycle.

```
Initialization

↓

Validation

↓

Preparation

↓

Analysis

↓

Diagnostics

↓

Interpretation

↓

Recommendations

↓

Report

↓

Finish
```

This workflow must remain consistent throughout the project.

-------------------------------------------------------------------------------

# Ciclo de vida del análisis

La experiencia del usuario debe ser idéntica en todos los módulos.

-------------------------------------------------------------------------------

# 8. Report Generation Architecture

Reports are generated after every statistical computation has been completed.

The report is composed of

Introduction

↓

Descriptive Statistics

↓

Assumption Diagnostics

↓

Interpretation

↓

Recommendations

↓

References

Each section should be generated independently.

A report is only ever fully blocked (`jmvcore::reject()`) by a condition
that prevents the whole analysis from running. A single failed diagnostic
test never blocks the report — its row always renders, tiered "Not
computable" with a specific footnote. See CODE_STYLE.md §19.1.

-------------------------------------------------------------------------------

# Arquitectura del informe

La generación del informe nunca debe mezclarse con los cálculos estadísticos.

Un informe solo queda completamente bloqueado (`jmvcore::reject()`) por
una condición que impide ejecutar todo el análisis. Una única prueba
diagnóstica fallida nunca bloquea el informe — su fila siempre se
renderiza, como "No computable" con una nota al pie específica. Ver
CODE_STYLE.md §19.1.

-------------------------------------------------------------------------------

# 9. Interpretation Engine

The interpretation engine represents one of the most important components of
ItemSemanticLab.

Its objective is to transform statistical outputs into methodological
recommendations.

```
Statistical Results

↓

Methodological Rules

↓

Interpretation Templates

↓

Educational Explanation

↓

Recommendations
```

The engine should never merely reproduce numerical values.

-------------------------------------------------------------------------------

# Motor de interpretación

Toda interpretación debe responder

¿Qué ocurrió?

¿Por qué?

¿Qué significa?

¿Qué debe hacer ahora el investigador?

-------------------------------------------------------------------------------

# 10. Graphical Architecture

Graphs are organized according to methodological purpose.

```
Similarity (heat map of the item × item matrix, ordered by factor
or by clustering)

↓

Most similar pairs (ranked bars with the chosen cut-off)

↓

Cross-version similarity (secondary use: each item with its translation)

↓

Psychometric link (scatter of similarity against residual correlation by
item pair, with the permutation result; DIF against similarity)
```

Every plot is built with ggplot from the result matrices, follows jamovi's
Theme/Palette through `ggtheme` and survives export (render functions read
only `image$state`, which holds only what is drawn). Colours come from
jamovi's own palette through `.is_global_palette()`
(`jmvcore::colorPalette()`), so plots match every other module; there is no
module palette option. Every plot reads one shared set of plot settings
through `.is_plot_style()`, `.is_plot_theme()` and `.is_set_size()`: width and
height (or automatic, scaled to the number of items), point size, legend
position, label angle and value labels.

-------------------------------------------------------------------------------

# Arquitectura gráfica

Los gráficos constituyen herramientas metodológicas.

No elementos decorativos.

Todos se construyen en ggplot a partir de las matrices de resultados, siguen
el Tema/Paleta de jamovi vía `ggtheme` y sobreviven a la exportación (las
funciones de render leen solo `image$state`). Los colores vienen de la paleta
de jamovi mediante `.is_global_palette()`; no hay opción de paleta propia.

-------------------------------------------------------------------------------

# 11. Methodological Library

Teaching lives inside every analysis rather than in a separate library
analysis: each table is preceded by a "How to read" block (option
"Help" in the Report Content box, off by default so the output stays compact;
it turns on or off every text that does not change with the data) that says what the statistic measures, how it works, what
values to expect and the most common misreading; an "About your choices"
block explains every decision currently selected (the model above all: its
languages, size, licence and when another model fits better); and the
interpretation answers the four questions of §9. All of this is text in
`texts.R`, wrapped in `.()` and translated through jamovi's catalog (§12).

Per-analysis citations use jamovi's native mechanism (`jamovi/00refs.yaml` +
`refs:` on each `Table`). The complete APA 7th edition reference list lives in
`docs/Bibliography.md`. There is no Bibliography analysis in the menu.

-------------------------------------------------------------------------------

# Biblioteca metodológica

La enseñanza vive dentro de cada análisis y no en un análisis de biblioteca
aparte: cada tabla va precedida de un bloque "Cómo leer"; un bloque "Acerca de
sus elecciones" explica cada decisión seleccionada (sobre todo el modelo:
idiomas, tamaño, licencia y cuándo conviene otro); y la interpretación
responde las cuatro preguntas de §9. Todo es texto de `texts.R`, envuelto en
`.()` y traducido con el catálogo de jamovi (§12).

Las citas por análisis usan el mecanismo nativo de jamovi
(`jamovi/00refs.yaml` + `refs:` en cada `Table`). La lista completa en APA 7.ª
edición vive en `docs/Bibliography.md`.

-------------------------------------------------------------------------------

# 12. Internationalization

ItemSemanticLab follows a bilingual philosophy, implemented as two separate
mechanisms that must not be confused with one another.

```
Source code                    Interface and report
comments                       (jamovi i18n)

English, then a Spanish        Follows jamovi's own language setting.
"# ES:" block below            jamovi/i18n/catalog.pot + es.po hold:
(CODE_STYLE.md)                 - every title/description/label in
                                  .a.yaml/.u.yaml/.r.yaml/0000.yaml,
                                  extracted with no markup;
                                - every .("...") string in R/*.R
                                  (texts.R, *.b.R, shared-helpers.R).
                               inst/i18n/es.json is built from es.po.
```

Both the interface and the report use jamovi's own catalog, not a custom
reimplementation. The compiler extracts the yaml strings and every `.()`
literal in the R sources; `jmvtools::i18nUpdate("es")` re-syncs `es.po` as
strings change, and `jmvtools::prepare()` writes `inst/i18n/es.json`. Because
gettext's model is one source string to one translation, every source string
is written in English.

Report text lives in `R/texts.R` as `.is_text_table(.)`, a function of the
translator, so every entry is a `.()` literal the compiler can see. Each run
builds it once with `.is_lang(options)` and reads it with `.is_text(lang,
section, key)`. Model descriptions in `models.csv` are English source text and
are translated through the same catalog.

`.()` does not freeze: `jmvcore::Options$translate()` creates its translator
for each `Options` object from the language jamovi sends with each run, so a
change of jamovi's language reaches the next run without a restart. The
module has no language option of its own.

The language of the item texts is independent of the interface language: the
module analyses whatever language the items are written in, and the model
description states which languages each model supports.

-------------------------------------------------------------------------------

# Internacionalización

La arquitectura de ItemSemanticLab sigue una filosofía bilingüe, implementada
como dos mecanismos separados que no deben confundirse entre sí:

• los comentarios del código fuente van en inglés, seguidos de un bloque
  "# ES:" en español (CODE_STYLE.md);

• la interfaz y el informe usan el catálogo i18n de jamovi (`catalog.pot` y
  `es.po`); todo string fuente se escribe en inglés y el compilador extrae
  los strings de los `.yaml` y cada literal `.()` de los fuentes R.

El texto del informe vive en `R/texts.R`. Las descripciones de los modelos de
`models.csv` son texto fuente en inglés y se traducen con el mismo catálogo.
El módulo no tiene opción de idioma propia: para leer los resultados en otro
idioma, el usuario cambia el idioma de jamovi.

El idioma de los textos de los ítems es independiente del de la interfaz: el
módulo analiza el idioma en que estén escritos los ítems, y la descripción de
cada modelo indica qué idiomas admite.

-------------------------------------------------------------------------------

# 13. Documentation Architecture

Documentation exists at four levels.

```
Repository

↓

Module

↓

Source File

↓

Function
```

Each level should answer progressively more detailed questions.

Repository

What is ItemSemanticLab?

Module

What analysis is implemented?

Source File

How is the analysis organized?

Function

How is each task performed?

-------------------------------------------------------------------------------

# Arquitectura documental

La documentación constituye un componente de la arquitectura.

No un elemento accesorio.

-------------------------------------------------------------------------------

# 14. Future Expansion

The design decisions of the module and the ideas for later live in
`docs/DESIGN.md`. The module maps its capabilities to one analysis:

| Analysis | Main functions |
| --- | --- |
| Semantic Similarity (`semsim`) | edgemodelr (`edge_load_model`, `edge_embeddings`), cosine similarity, most similar pairs and groups, cross-version similarity; lavaan (residual correlations), MASS (`polr`, DIF) and psych (`fa`, semantic factor analysis) |
| Psychometric Link (`semlink`) | lavaan (`cfa`, residual correlations), DIF, Spearman with a permutation test over item pairs |

A new embedding model is added as one row of `inst/models.csv` (and, if it
is not yet hosted, to the model repository), without structural changes. A
new comparison with psychometric results is added as options and results of
the analysis it belongs to, or as a new analysis.

-------------------------------------------------------------------------------

# Expansión futura

El diseño, el alcance y las decisiones abiertas del módulo viven en
`docs/DESIGN.md`. Un modelo de incrustación nuevo se agrega como una fila de
`inst/models.csv`, sin cambios estructurales. Una comparación nueva con
resultados psicométricos se agrega como opciones y resultados del análisis al
que pertenece, o como un análisis nuevo.

-------------------------------------------------------------------------------

# 15. Design Principles

Every architectural decision should satisfy the following principles.

### Scientific

Algorithms should faithfully implement accepted statistical procedures.

### Educational

Users should understand every methodological decision.

### Modular

Components should remain independent whenever possible.

### Transparent

Every important decision should be documented.

### Maintainable

Future developers should understand the architecture without external guidance.

### Consistent

Every module should behave as part of the same software ecosystem.

### Reproducible

Analyses should produce reproducible results from identical data.

-------------------------------------------------------------------------------

# Principios de diseño

La arquitectura de ItemSemanticLab pretende equilibrar

ingeniería del software,

metodología estadística,

experiencia del usuario

y

valor educativo.

Estos principios deberán preservarse durante toda la evolución del proyecto.

-------------------------------------------------------------------------------

# 16. Embedding-Specific Architecture

Five conditions shape every ItemSemanticLab analysis.

**Local models only.** Embeddings are computed on the user's computer with
edgemodelr and a GGUF model; no text leaves the computer and no API key
exists. Nothing is downloaded or copied: the included model is one GGUF file in
`inst/models` (96.4 MB, under the 100 MB that the jamovi Library accepts), loaded
where the module is installed after its SHA-256 matches the one in `models.csv`
(checked once per session). The copy that versions up to 1.2.0 joined into
`tools::R_user_dir("ItemSemanticLab", "cache")` is deleted.

**One model per calculation.** The "Activar cálculos" button (an `Action`
option) fires one calculation and is available again when it ends. Changing
the model or any option clears the results and recalculates nothing until the
next click, so a heavy model is never loaded by accident. The model context is
kept while jamovi's engine lives and is freed before another model loads or
its file is replaced.

**Heavy work and results.** Loading a model takes seconds and each item one
call. Results kept for reuse are small and capped (they are saved with the
.omv file), keyed by a hash of the texts, the model and every argument.
`private$.checkpoint()` is called between slow steps and every `tryCatch`
around code that may call it rethrows the restart error (CODE_STYLE.md,
DEVELOPER_GUIDE.md §19).

**Reproducibility record.** Every analysis ends with the software versions
(R, jamovi, edgemodelr, lavaan), the model with its SHA-256, the prefix, the
seed of the permutation test, and the equivalent R code with the exact calls it
made.

**Known quirks, handled explicitly.** Models that need a prefix (e5 models
need `query: `) get it from `models.csv`; the user may override it. Embeddings
of quantized models differ from the Python reference in the third decimal; the
included file (layers Q8_0, token table Q5_0) keeps the cosines between items
within 0.004 of the Q8_0 file (r > 0.999, docs/MODEL.md); `validation/` checks
that the module equals direct edgemodelr calls. `.init()` receives header-only
data, so tables whose shape depends on the data are built in `.run()`.

-------------------------------------------------------------------------------

# Arquitectura específica de incrustaciones

Cinco condiciones dan forma a cada análisis de ItemSemanticLab: modelos solo
locales (ningún texto sale de la computadora, descarga única con verificación
SHA-256, y el módulo no funciona en la nube), un modelo por cálculo (el botón
«Activar cálculos» dispara un cálculo y cambiar de modelo u opciones no
recalcula), trabajo pesado y resultados pequeños en caché, registro de
reproducibilidad (versiones, modelo con su SHA-256, prefijo y semilla) y
peculiaridades conocidas tratadas explícitamente (prefijos de los modelos,
diferencias de cuantización, datos sin filas en `.init()`).

-------------------------------------------------------------------------------

# Final Statement

ItemSemanticLab is designed to make the relation between the wording of items
and their psychometric behaviour teachable: every similarity it reports can be
traced to a named, verified model and explained in plain language.

-------------------------------------------------------------------------------

# Declaración final

ItemSemanticLab está diseñado para que la relación entre la redacción de los
ítems y su comportamiento psicométrico pueda enseñarse: cada similitud que
informa puede rastrearse hasta un modelo con nombre y verificado, y explicarse
en lenguaje claro.

-------------------------------------------------------------------------------


**End of document**
