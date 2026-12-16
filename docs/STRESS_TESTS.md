# Stress tests of the item texts and the construct definitions

The item texts and the construct definitions are typed or pasted into two free
text editors. Mistakes there are far more common than mistakes in the data:
users cut and paste from Word, PDF files, spreadsheets and web pages, number
their items, paste a block twice or write a name in other capitals. These tests
check every such mistake against one contract:

> The analysis either runs, or it stops with a message that names what is wrong
> and says what to do. It never ends in an error of R.

In code, "a message" means a `jmvcore::reject()` (an error that carries a
`code`, shown by jamovi as the message of the analysis) or a jamovi notice
above the results. Any other error makes the test fail.

The tests are in [`tests/testthat/test-text-stress.R`](../tests/testthat/test-text-stress.R).
They need no model file: the embeddings are replaced by deterministic vectors
built from the words of each text.

## How to run them

From the root of the repository, with the package installed (`R CMD INSTALL .`):

```r
# Only the stress tests
testthat::test_file("tests/testthat/test-text-stress.R",
                    package = "ItemSemanticLab", load_package = "installed")

# The whole suite
testthat::test_dir("tests/testthat", package = "ItemSemanticLab", load_package = "installed")
```

The test of a thousand items is skipped on CRAN; set `NOT_CRAN=true` in the
environment to run it. Run R in a UTF-8 locale (the default on Windows since
R 4.2 and on macOS) so that the messages print correctly; the module itself
also works in other locales.

## What happens to the text before it is read

Every editor goes through `.is_clean_text()` (R/shared-helpers.R) first:

| Input | What the module does |
|---|---|
| Line breaks of Windows (CR LF), old Mac (CR alone), Unicode (U+2028, U+2029, NEL) | Each one is a line break |
| Blank lines, spaces and tabs at the ends of a line | Skipped |
| Byte-order mark, zero-width characters, soft hyphen | Removed |
| No-break and other Unicode spaces | Become normal spaces |
| Other control characters | Become spaces |
| Text that is not valid UTF-8 (pasted as Windows-1252 or Latin-1) | Read as Windows-1252, never an error |

## Item texts: cases and expected results

| # | Case | Example | Expected result |
|---|---|---|---|
| I1 | Empty editor, or only spaces and tabs | `` | Stops: "These items have no text: a1, a2, p1, p2." |
| I2 | An item without text | 3 lines for 4 items | Stops: "These items have no text: p2." |
| I3 | A name that is not an item | `zz: what` | Stops: "These names in the editor are not among the items of the factors: zz." |
| I4 | A name with no text after it | `a1:` or `a1` or `a1 -` | Stops: "These items have a name in the editor but no text after it: a1." (before, `a1:` became the text of another item) |
| I5 | Two different texts for one item | `a1: x` and `a1: y` | Stops: "These items have more than one text: a1." |
| I6 | One line pasted twice | `a1: x` twice (also with other capitals or spaces) | Stops: "These items are written twice with the same text, probably pasted twice: a1. Delete one of the copies." |
| I7 | A block pasted twice without names | 8 lines for 4 items | Stops: "There are 4 texts without a name…" plus "4 of the lines without a name repeat a text written above…" |
| I8 | A numbered list | `1. I feel…` | Stops, naming 1, 2, 3, 4 and explaining that a number and a period are read as a name |
| I9 | A line with only a colon or one text too many | `:` | Stops: "There is 1 text without a name and no item left for it." |
| I10 | Names in other capitals | `A1:` for the variable `a1` | Runs; linked by name (only when no two variables differ only in capitals) |
| I11 | Invisible characters, no-break spaces, old Mac or Windows breaks, blank lines, tabs | | Runs with exactly the same texts as the clean editor |
| I12 | Extra colons, tabs, hyphens, periods after the name | `a1: Note: I pursue: my goals` | Runs; the text is everything after the first separator |
| I13 | Names that contain others or regex characters | `A1`, `A10`, `A1.1`, `q(1)`, `x+y` | Runs; each line goes to its exact variable |
| I14 | Unicode and accents, Chinese, Arabic, Greek, emoji | | Runs |
| I15 | Texts that are only numbers, one letter or a symbol | `a1: 1`, `p1: !` | Runs (the summary notes very short items) |
| I16 | Words R could misread, markup, format codes | `NA`, `NULL`, `TRUE`, `<script>`, `100% %s %d`, `\n` | Runs; shown as typed |
| I17 | Two items with the same text (also apart from capitals, spaces, punctuation) | `a1` and `p2` with one text | Runs, with a warning above the results naming `a1 = p2`; the pair is marked "Same text" in the table of pairs, and the findings and the interpretation start by saying that its cosine of 1 is the copy, not a finding |
| I18 | An item longer than the model reads | more than 300 words | Runs, with a warning naming the item: the model reads only the first 512 tokens |
| I19 | A huge item | 20 000 words | Runs; same warning |
| I20 | Thousands of items | 3000 named lines | Linked in under 30 s |

## Construct definitions: cases and expected results

A problem in the definitions never stops the items: the items are analysed
without the definitions and a notice says what to correct.

| # | Case | Example | Expected result |
|---|---|---|---|
| D1 | A definition pasted twice | `Agency: x` twice | Notice: "These factors have their definition written twice with the same text, probably pasted twice: Agency." |
| D2 | Two definitions for one factor | `Agency: x` and `Agency: y` | Notice: "These factors have more than one definition: Agency." |
| D3 | One definition for two factors (also apart from capitals and spaces) | `Agency: x` and `Pathways: x` | Runs, with a notice: "These factors have the same definition…: Agency = Pathways…" |
| D4 | A name with no text | `Agency:` | Notice: "These factors have a name in the definitions but no text: Agency." |
| D5 | A name that is not a factor | `Agencyy: x` | Notice naming `Agencyy` |
| D6 | A definition left over | 3 lines for 2 factors | Notice: "There is 1 definition without a name and no factor left for it." |
| D7 | A factor without a definition | only `Agency: x` | Runs, with a notice naming Pathways |
| D8 | A definition for a factor box without items | `Other: x`, box empty | Runs; that definition is left out with its own notice (before, it was "not the name of a factor" and every definition was dropped) |
| D9 | Old Mac breaks, invisible characters, capitals | `﻿AGENCY: x\rpathways: y` | Runs with both definitions |
| D10 | Two factor boxes with the same name | `F` and `F` | Runs, with a notice: their items are taken as one factor |
| D11 | Factor boxes whose name was deleted | `""` and `" "` | Runs; called `Factor 1` and `Factor 2` (as jamovi names a new box), with a notice; definitions can use those names |
| D12 | Factor names with a colon or accents | `F: 1`, `Ágencia` | Runs; the definitions are linked |

## Size

| # | Case | Expected result |
|---|---|---|
| S1 | 1000 items in 4 factors, with definitions | Runs in under 120 s in the test (about 10 s on a laptop) |
| S2 | 3000 items | Runs (about 2 minutes; measured, not in the suite) |

Two changes made large scales usable. The permutation test within and between
factors (`.is_within_between()`, R/similarity.R) now adds the cosines by whole
columns with `rowsum()` instead of pair by pair; the result is the same (a test
compares it with the mean of the pairs) and 1000 items went from about 60 s to
about 10 s. The separation of the nodes of the network (`.is_separate()`,
R/diagram.R) is skipped above 200 nodes, where it cannot separate them anyway;
the network of 1000 items went from about 150 s to under 2 s.

## Adding a case

Add the input and the expected message to the right `test_that()` block: the
lists `cases` in the blocks of section 5 run the whole analysis, and
`stress_run()` already fails the test if the result is an error of R. If the case
needs a new message, write it as an English `.()` literal and add its Spanish
translation to `jamovi/i18n/es.po` and `inst/i18n/es.json`.

---

# Pruebas de estrés de los textos de los ítems y de las definiciones de constructo

Los textos de los ítems y las definiciones se escriben o pegan en dos editores de
texto libre. Los errores ahí son mucho más comunes que en los datos: se copia y
pega desde Word, PDF, hojas de cálculo y páginas web, se numeran los ítems, se pega
un bloque dos veces o se escribe un nombre con otras mayúsculas. Estas pruebas
comprueban cada uno de esos errores frente a un solo contrato:

> El análisis corre, o se detiene con un mensaje que nombra el problema y dice qué
> hacer. Nunca termina en un error de R.

En el código, «un mensaje» es un `jmvcore::reject()` (un error que lleva un `code`
y que jamovi muestra como mensaje del análisis) o un aviso de jamovi sobre los
resultados. Cualquier otro error hace fallar la prueba.

Las pruebas están en `tests/testthat/test-text-stress.R`. No necesitan el archivo
del modelo: las incrustaciones se reemplazan por vectores deterministas hechos con
las palabras de cada texto.

## Cómo ejecutarlas

Desde la raíz del repositorio, con el paquete instalado (`R CMD INSTALL .`):

```r
# Solo las pruebas de estrés
testthat::test_file("tests/testthat/test-text-stress.R",
                    package = "ItemSemanticLab", load_package = "installed")

# Toda la batería
testthat::test_dir("tests/testthat", package = "ItemSemanticLab", load_package = "installed")
```

La prueba de mil ítems se omite en CRAN; define `NOT_CRAN=true` para ejecutarla.
Usa R con una configuración regional UTF-8 (la predeterminada en Windows desde
R 4.2 y en macOS) para que los mensajes se impriman bien; el módulo funciona
también con otras.

## Qué le pasa al texto antes de leerlo

Cada editor pasa primero por `.is_clean_text()` (R/shared-helpers.R): todo salto de
línea (Windows, Mac antiguo, Unicode) cuenta como uno; se omiten las líneas en
blanco y los espacios de los extremos; se quitan la marca de orden de bytes, los
caracteres de ancho cero y el guion suave; los espacios de no separación pasan a
espacios normales; otros caracteres de control pasan a espacio; un texto que no es
UTF-8 válido se lee como Windows-1252, nunca da error.

## Textos de los ítems: casos y resultado esperado

Los números remiten a la tabla en inglés de arriba.

- **I1-I2** Editor vacío o un ítem sin texto: se detiene y nombra los ítems sin texto.
- **I3** Un nombre que no es un ítem: se detiene y lo nombra.
- **I4** Un nombre sin texto (`a1:`, `a1`, `a1 -`): se detiene: «Estos ítems tienen un
  nombre en el editor pero ningún texto después: a1». Antes, `a1:` pasaba a ser el
  texto de otro ítem.
- **I5** Dos textos distintos para un ítem: se detiene y lo nombra.
- **I6** Una línea pegada dos veces (también con otras mayúsculas o espacios): se
  detiene: «…escritos dos veces con el mismo texto, probablemente pegados dos veces:
  a1. Borra una de las copias».
- **I7** Un bloque pegado dos veces sin nombres: se detiene, cuenta los textos que
  sobran y dice cuántos repiten un texto anterior.
- **I8** Una lista numerada (`1. Me siento…`): se detiene y explica que un número
  con punto se lee como nombre.
- **I9** Una línea con solo dos puntos o un texto de más: se detiene («Hay 1 texto
  sin nombre…»).
- **I10** Nombres con otras mayúsculas (`A1` por `a1`): corre, vinculado por nombre
  (solo si no hay dos variables que difieran solo en mayúsculas).
- **I11** Caracteres invisibles, espacios de no separación, saltos de Mac antiguo o
  Windows, líneas en blanco, tabuladores: corre con los mismos textos que el editor
  limpio.
- **I12-I13** Dos puntos de más, tabuladores, guiones, nombres que contienen a otros
  o caracteres especiales: corre; cada línea va a su variable exacta.
- **I14-I16** Unicode y acentos, otros alfabetos, emoji, textos solo numéricos o de
  una letra, `NA`, `NULL`, `TRUE`, HTML, `%s`: corre; se muestran como se escribieron.
- **I17** Dos ítems con el mismo texto (también salvo mayúsculas, espacios o
  puntuación): corre, con un aviso sobre los resultados que nombra `a1 = p2`; el par
  se marca «Mismo texto» en la tabla de pares, y los hallazgos y la interpretación
  empiezan diciendo que su coseno de 1 es la copia, no un hallazgo.
- **I18-I19** Un ítem de más de 300 palabras, o de 20 000: corre, con un aviso que lo
  nombra (el modelo lee solo los primeros 512 tokens).
- **I20** 3000 líneas con nombre: se vinculan en menos de 30 s.

## Definiciones de constructo: casos y resultado esperado

Un problema en las definiciones nunca detiene los ítems: se analizan sin las
definiciones y un aviso dice qué corregir.

- **D1** Una definición pegada dos veces: aviso «…escrita dos veces con el mismo texto…».
- **D2** Dos definiciones para un factor: aviso que lo nombra.
- **D3** Una misma definición para dos factores (también salvo mayúsculas y
  espacios): corre, con un aviso «Estos factores tienen la misma definición…:
  Agency = Pathways».
- **D4-D6** Un nombre sin texto, un nombre que no es un factor, una definición que
  sobra: aviso que nombra el problema.
- **D7** Un factor sin definición: corre, con un aviso que lo nombra.
- **D8** Una definición para una caja de factor sin ítems: corre; esa definición se
  deja fuera con su propio aviso (antes se tomaba como «no es un factor» y se
  descartaban todas las definiciones).
- **D9** Saltos de Mac antiguo, caracteres invisibles, mayúsculas: corre con las dos
  definiciones.
- **D10** Dos cajas de factor con el mismo nombre: corre, con un aviso de que sus
  ítems se toman como un solo factor.
- **D11** Cajas de factor cuyo nombre se borró: corre; se llaman `Factor 1` y
  `Factor 2` (como jamovi nombra una caja nueva), con un aviso; las definiciones
  pueden usar esos nombres.
- **D12** Nombres de factor con dos puntos o acentos: corre; las definiciones se vinculan.

## Tamaño

- **S1** 1000 ítems en 4 factores, con definiciones: corre en menos de 120 s en la
  prueba (unos 10 s en un portátil).
- **S2** 3000 ítems: corre (unos 2 minutos; medido, no está en la batería).

Dos cambios hicieron usables las escalas grandes. La prueba de permutación dentro y
entre factores (`.is_within_between()`) ahora suma los cosenos por columnas enteras
con `rowsum()` en lugar de par por par; el resultado es el mismo (una prueba lo
compara con la media de los pares) y 1000 ítems pasaron de unos 60 s a unos 10 s. La
separación de los nodos de la red (`.is_separate()`) se omite con más de 200 nodos,
donde de todos modos no puede separarlos; la red de 1000 ítems pasó de unos 150 s a
menos de 2 s.

## Añadir un caso

Agrega la entrada y el mensaje esperado al bloque `test_that()` que corresponda: las
listas `cases` de la sección 5 ejecutan el análisis completo, y `stress_run()` ya
hace fallar la prueba si el resultado es un error de R. Si el caso necesita un
mensaje nuevo, escríbelo como literal `.()` en inglés y añade su traducción al
español en `jamovi/i18n/es.po` y `inst/i18n/es.json`.
