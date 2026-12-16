# The included model: why multilingual-e5-small

## English

Since 1.0.5 ItemSemanticLab includes one embedding model, so that the analysis runs
without downloading anything (a requirement of the jamovi Library). Earlier versions
offered four models, downloaded on first use. The facts below come from each model's
card and from `inst/models.csv` (1.0.4 for the three models that left the list).

| Model | GGUF Q8_0 | Languages | Max. text length | Dimensions | Licence |
|---|---|---|---|---|---|
| **multilingual-e5-small** (included) | 126 MB (96 MB as included since 1.3.0, see below) | about 100 | 512 tokens | 384 | MIT |
| paraphrase-multilingual-MiniLM-L12-v2 | 126 MB | about 50 | 128 tokens | 384 | Apache-2.0 |
| LaBSE | 489 MB | 109 | 256 tokens | 768 | Apache-2.0 |
| bge-m3 | 605 MB | more than 100 | 8192 tokens | 1024 | MIT |

**The main reason is size.** The model travels inside the module: every byte adds to
the `.jmo` that each user installs, and to the repository from which jamovi builds it
(GitHub refuses files of more than 100 MB, and the jamovi Library accepts a bundled model
as one file of less than 100 MB; see "The file included" below). In Q8_0 the
two small models weigh 126 MB; LaBSE and bge-m3 would add four to five times as much.

Between the two small models, multilingual-e5-small was kept because:

- it covers about twice as many languages (about 100 against about 50), which matters
  for scales in several languages or in less common ones;
- it reads texts of up to 512 tokens, against 128 for MiniLM, so long or
  double-barrelled items are not cut;
- it was trained to find texts of similar meaning (retrieval), which is what the cosine
  between two items measures;
- its MIT licence lets the module redistribute it with a short notice
  (`inst/models/LICENSE-multilingual-e5-small.txt`);
- it was already the default model since 1.0.0, so results computed with earlier
  versions stay comparable: up to 1.2.0 the file was byte for byte the same (SHA-256
  `c7ee8051…3b29425`), and since 1.3.0 it differs from it only in the precision of the
  token table (see below).

What it does not do as well: its cosines are concentrated between about 0.7 and 1.0, so
the differences between items look small and must be read against the rest of the
matrix; it needs the prefix `query: `, which the module adds; and low-resource languages
may perform worse (its authors' warning).

**The only model.** Versions 1.0.5 to 1.2.0 also accepted any GGUF embedding model as
"Your own model (.gguf file)", and a second model to compare with. Both were removed after
1.2.0 at the request of the jamovi Library: a file chosen by the user is saved inside the
`.omv` and loaded in native code, which the Library does not accept. The files of the
three models that left the list in 1.0.5 stay in the release
[ItemSemanticLab-models v1.0.0](https://github.com/ArchieJamDev/ItemSemanticLab-models/releases/tag/v1.0.0)
for work outside jamovi.

### The file included

| | |
|---|---|
| Model | `intfloat/multilingual-e5-small`, commit `614241f622f53c4eeff9890bdc4f31cfecc418b3` (Wang et al., 2024), MIT licence |
| File | `inst/models/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf`, one file |
| Size | 96,439,392 bytes (96.4 MB, 92.0 MiB) |
| SHA-256 | `c254f5a5d55dcbbe13e4ceb2b06f73446f2ab11981289b2ff705661c976d47e8` |
| Quantisation | transformer layers Q8_0; token embedding table (`token_embd`) Q5_0 |
| Derived from | `multilingual-e5-small-Q8_0.gguf` (SHA-256 `c7ee8051…3b29425`), the file of 1.0.0 to 1.2.0 |
| Tool | llama.cpp `llama-quantize` (commit `603610e`): `--allow-requantize --token-embedding-type q5_0 … Q8_0` |
| Check | the module compares the SHA-256 before the first use in each session; a file that does not match is not used |

**Why this quantisation.** The model uses the vocabulary of XLM-R: 250,037 tokens × 384
dimensions, 96 million weights in the token table alone (97 MiB in Q8_0), against about
21 million in the twelve transformer layers. The jamovi Library accepts a bundled model as
one GGUF file of less than 100 MB, and the Q8_0 file is 132.4 MB. The usual smaller
quantisations do not help: 384 is not a multiple of 256, so llama.cpp cannot apply the
K-quants (Q6_K, Q5_K_M, Q4_K_M) to these tensors and keeps the table in Q8_0 (Q4_K_M weighs
124.8 MB, Q4_0 121.8 MB). Quantising only the token table, with a block of 32 values, does:
the layers stay in Q8_0, exactly as before, and the table goes to Q5_0 (5.5 bits per weight).
Q5_1 would weigh 102.4 MB, over the limit. One row of the table is read per token of the
text; the layers that combine the tokens, where errors would add up, are unchanged.

**How much it changes the results.** Measured against the Q8_0 file on 144 public item
texts (BFI-25 in English and in a Spanish translation, SPI-70 of the IPIP, CPC-12R in English
and German), with the prefix `query: `: the embedding of every item keeps a cosine of at
least 0.9996 with its Q8_0 embedding; the cosines between pairs of items correlate at least
0.999 with those of the Q8_0 file, and no cosine moved by more than 0.004. The item closest
to each item changed in 5 of 144 items and the factor whose items are closest in 2 of 144,
always where two values were almost tied. Results of earlier versions therefore differ from
1.3.0 in the third decimal; an analysis saved with an earlier version shows its results
after pressing "Activate calculations" again, because the saved matrices belong to the
file that computed them. The variants tried (Q4_1 or Q4_0 for the table, Q5_0 or Q4_0 for
the layers) were smaller but changed the results more.

### Where the file is, and what the results say about it

**No copy, no cache folder.** The module reads the GGUF file where jamovi installed the
module (its `models` folder; from R, `system.file("models", package = "ItemSemanticLab")`).
Nothing is joined or copied, so there is no extra disk use and no first-run delay beyond the
SHA-256 check (a few seconds, once per session). Versions 1.0.5 to 1.2.0 shipped the model as
three `.part` files that were joined into a 126 MB copy in R's user cache folder (on Windows,
`%LOCALAPPDATA%/R/cache/R/ItemSemanticLab`); 1.3.0 deletes that copy the first time it runs.

**No path of the computer in the results.** The *Model status* table shows the model, the
size of its file and whether it is ready. The *Equivalent R code* names the file as
`path/to/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf` (and the NLI files the same way), with
a comment that gives its origin and the line that checks its SHA-256: replace `path/to/` with
the folder where the file is on your computer. The full path held the account name of the
user and only worked on the computer that ran the analysis.

**The similarity matrices travel with the analysis.** After "Activate calculations" the
matrices are kept in the state of the *Model status* table and saved inside the `.omv`
(numbers only, never the texts), under a key made of the texts, the SHA-256 of the model and
the prefix. A reopened file, or a change of a display option (cutoff, order of the heat map,
plots), shows the results again without the button; a change of the model, the prefix or the
texts needs it.

## Español

Desde la 1.0.5 ItemSemanticLab incluye un solo modelo de incrustación, para que el
análisis funcione sin descargar nada (requisito de la biblioteca de jamovi). Las
versiones anteriores ofrecían cuatro modelos que se descargaban la primera vez. Los
datos de la tabla de arriba salen de la ficha de cada modelo y de `inst/models.csv`.

**La razón principal es el tamaño.** El modelo viaja dentro del módulo: cada byte se
suma al `.jmo` que instala cada usuario y al repositorio desde el que jamovi lo compila
(GitHub no acepta archivos de más de 100 MB, y la biblioteca de jamovi acepta un modelo
incluido como un solo archivo de menos de 100 MB; ver «El archivo incluido» abajo). En
Q8_0 los dos modelos pequeños pesan 126 MB; LaBSE y bge-m3 añadirían de cuatro a
cinco veces más.

Entre los dos modelos pequeños se eligió multilingual-e5-small porque:

- cubre cerca del doble de idiomas (unos 100 frente a unos 50), lo que importa en
  escalas en varios idiomas o en idiomas menos comunes;
- lee textos de hasta 512 tokens, frente a 128 de MiniLM, así que los ítems largos o
  dobles no se recortan;
- se entrenó para encontrar textos de significado parecido, que es lo que mide el coseno
  entre dos ítems;
- su licencia MIT permite que el módulo lo redistribuya con un aviso breve;
- ya era el modelo por defecto desde la 1.0.0, así que los resultados de versiones
  anteriores siguen siendo comparables: hasta la 1.2.0 el archivo era idéntico byte a
  byte, y desde la 1.3.0 solo difiere en la precisión de la tabla de fichas (ver abajo).

Lo que no hace tan bien: sus cosenos se concentran entre 0,7 y 1,0, así que las
diferencias entre ítems parecen pequeñas y hay que leerlas frente al resto de la matriz;
necesita el prefijo `query: `, que el módulo añade; y sus autores advierten que los
idiomas con pocos recursos pueden funcionar peor.

**El único modelo.** De la 1.0.5 a la 1.2.0 también se podía usar cualquier modelo GGUF
de incrustaciones como «Tu propio modelo (archivo .gguf)» y comparar con un segundo modelo.
Las dos opciones se quitaron después de la 1.2.0 a petición de la biblioteca de jamovi: un
archivo elegido por el usuario se guarda dentro del `.omv` y se carga en código nativo, y la
biblioteca no lo acepta. Los archivos de los tres modelos que salieron de la lista en la
1.0.5 siguen en la release ItemSemanticLab-models v1.0.0 para trabajar fuera de jamovi.

### El archivo incluido

Desde la 1.3.0 el modelo es un solo archivo, `inst/models/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf`:
96.439.392 bytes (96,4 MB, 92,0 MiB), SHA-256
`c254f5a5d55dcbbe13e4ceb2b06f73446f2ab11981289b2ff705661c976d47e8`. Las capas del
transformador están en Q8_0, igual que antes, y la tabla de fichas (`token_embd`) en Q5_0.
Se obtuvo del archivo Q8_0 de las versiones 1.0.0 a 1.2.0 (SHA-256 `c7ee8051…3b29425`) con
`llama-quantize` de llama.cpp (commit `603610e`):
`--allow-requantize --token-embedding-type q5_0 … Q8_0`. El módulo comprueba el SHA-256 antes
del primer uso en cada sesión y no usa un archivo que no coincide.

**Por qué esta cuantización.** El modelo usa el vocabulario de XLM-R: 250.037 fichas × 384
dimensiones, 96 millones de pesos solo en la tabla de fichas (97 MiB en Q8_0), frente a unos
21 millones en las doce capas. La biblioteca de jamovi acepta un modelo incluido como un solo
archivo GGUF de menos de 100 MB, y el archivo Q8_0 pesa 132,4 MB. Las cuantizaciones K
(Q6_K, Q5_K_M, Q4_K_M) no sirven, porque 384 no es múltiplo de 256 y llama.cpp deja la tabla
en Q8_0 (Q4_K_M pesa 124,8 MB). Cuantizar solo la tabla con bloques de 32 valores sí: las
capas quedan como estaban y la tabla pasa a Q5_0. Q5_1 pesaría 102,4 MB, por encima del límite.

**Cuánto cambian los resultados.** Frente al archivo Q8_0, con 144 textos de ítems públicos
(BFI-25 en inglés y en una traducción al español, SPI-70 del IPIP, CPC-12R en inglés y en
alemán) y el prefijo `query: `: la incrustación de cada ítem conserva un coseno de al menos
0,9996 con la del Q8_0; los cosenos entre pares de ítems correlacionan al menos 0,999 con los
del Q8_0 y ningún coseno cambió más de 0,004. El ítem más cercano cambió en 5 de 144 ítems y
el factor más cercano en 2 de 144, siempre en casi empates. Los resultados de versiones
anteriores difieren de la 1.3.0 en la tercera cifra decimal; un análisis guardado con una
versión anterior muestra sus resultados al pulsar de nuevo «Activar cálculos», porque las
matrices guardadas pertenecen al archivo que las calculó.

### Dónde está el archivo y qué dicen de él los resultados

**Sin copia ni carpeta de caché.** El módulo lee el archivo GGUF donde jamovi instaló el
módulo (su carpeta `models`; desde R, `system.file("models", package = "ItemSemanticLab")`).
No se une ni se copia nada, así que no ocupa más disco ni demora el primer uso más allá de la
comprobación del SHA-256 (unos segundos, una vez por sesión). Las versiones 1.0.5 a 1.2.0
traían el modelo en tres archivos `.part` que se unían en una copia de 126 MB en la carpeta de
caché de R del usuario (en Windows, `%LOCALAPPDATA%/R/cache/R/ItemSemanticLab`); la 1.3.0
borra esa copia la primera vez que se ejecuta.

**Ninguna ruta del equipo en los resultados.** La tabla *Estado del modelo* muestra el
modelo, el tamaño de su archivo y si está listo. El *Código R equivalente* nombra el archivo
como `path/to/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf` (y los archivos del NLI igual), con
un comentario que indica su origen y la línea que comprueba su SHA-256: reemplace `path/to/`
por la carpeta donde está el archivo en su equipo. La ruta completa llevaba el nombre de la
cuenta del usuario y solo servía en el equipo que hizo el análisis.

**Las matrices de similitud viajan con el análisis.** Tras «Activar cálculos» las matrices
se guardan en el estado de la tabla *Estado del modelo* y dentro del `.omv` (solo números,
nunca los textos), con una clave hecha de los textos, el SHA-256 del modelo y el prefijo. Un
archivo reabierto, o un cambio de una opción de presentación (punto de corte, orden del mapa
de calor, gráficos), vuelve a mostrar los resultados sin el botón; un cambio del modelo, del
prefijo o de los textos lo necesita.

---

# The NLI model of the membership judgement

## English

The membership judgement (since version 1.3.0) uses a second model,
also included in the module: `MoritzLaurer/multilingual-MiniLMv2-L12-mnli-xnli` (commit
`0d55db36`, MIT licence), a 12-layer multilingual MiniLMv2 fine-tuned on MultiNLI and XNLI
(Laurer et al., 2024). Its authors report an XNLI accuracy of 0.82 in English and 0.78 in
Spanish (0.75 on average over 15 languages).

**Why this model.** The multilingual model that judged the test pairs best, mDeBERTa-v3-base
(1.1 GB), cannot be converted to GGUF, the format that edgemodelr runs: llama.cpp does not
convert DeBERTa. The MiniLMv2 models use the XLM-RoBERTa architecture, which it does convert.
Of the 6- and 12-layer versions, the 12-layer one placed the own definition first more often
and kept paraphrases as entailment in both languages; it is about twice as slow.

**How the files were made.** The sequence-classification model was split into its encoder and
its classification head with transformers. The encoder was saved with a sentence-transformers
pooling configuration that takes the CLS token and converted with llama.cpp's
`convert_hf_to_gguf.py --outtype q8_0` (132.4 MB; see *The file included* below). The head (a
dense layer of 384 x 384 with tanh, and an output layer of 3 x 384) was saved unchanged as
`multilingual-MiniLMv2-L12-mnli-xnli-head.rds`. The module gives the encoder the text
`premise</s></s>hypothesis` (XLM-RoBERTa's pair format), takes the CLS vector from
`edge_embeddings(normalize = FALSE)` and applies the head and a softmax in R. SHA-256 of both
files: docs/THIRD_PARTY.md.

**Check against the original model.** On 393 pairs written for the check (items and
definitions of the public BFI-25 with five definitions written for the test, plus a probe item
in English and Spanish with its paraphrase, negation, a sentence that shares its words with
another meaning, and a recipe), the probabilities of the GGUF version differ from those of the
original model in transformers by 0.007 on average; 391 of the 393 pairs differ by less than
0.05 (the largest difference is 0.10, from the Q8_0 quantisation), and the most probable label
is the same in 99 % of the pairs. `validation/nli_equivalence.R` repeats part of this check in
CI. In the probe, the paraphrase comes out as entailment (0.95 in English, 0.99 in Spanish), the
negation as contradiction (1.00 in both) and the recipe and the sentence with shared words as
neutral.

**The file included.** Since 1.3.0 the encoder is one file,
`inst/models/multilingual-MiniLMv2-L12-mnli-xnli-Q8_0-tokens-Q5_0.gguf`: 96,427,712 bytes
(96.4 MB, 92.0 MiB), SHA-256 `ee440c96f248431851e20efe8e69729f564ef257d4dd5da8d3e48c0f4a167d2a`.
As with the embedding model, the twelve layers stay in Q8_0 and only the token table
(`token_embd`) is quantised to Q5_0, so that the
file stays under the 100 MB that the jamovi Library accepts for a bundled model. It was derived
from the Q8_0 file above (SHA-256 `bf8aa9b1…d0e9`) with llama.cpp's `llama-quantize` (commit
`603610e`): `--allow-requantize --token-embedding-type q5_0 … Q8_0`; the quantisation is
deterministic. The classification head does not change. Against the Q8_0 file, on 250 public
pairs (BFI-25 items in English and Spanish against five hypotheses), the probabilities differ by
0.012 on average (largest 0.21), the most probable label is the same for 98.4 % of the pairs and
the factor with the highest entailment changed for 1 of 50 items. Against the original model,
`validation/nli_equivalence.R` still finds a largest difference of 0.0075 on its probe pairs. The
figures of the check above and of *Which hypothesis* were measured with the Q8_0 file; those of
*Facets of the definition* were repeated with the included file.

**Which hypothesis.** With the BFI-25 and short definitions written for the test, the own factor
had the highest entailment for 11 of 25 items when the hypothesis was the definition, for 9 with
a short sentence about the person ("This person cares about other people.") and for 4 with "This
item measures {factor}." (chance is 5). That is why the label sentence is not the default. The figures
also show the limits of the method: reversed items come out as contradiction of their own
definition (as expected), and many items written for a trait are read as neutral, because an
item is an example of a behaviour rather than a statement that implies the definition. With the
same items and definitions, the embeddings put 64 % of the items closest to their own
definition; NLI and the embeddings agreed on the closest definition for 40 %. The judgement is
a second, different reading, not a better one.

**Facets of the definition (default).** The same 25 items were judged against five definitions
of four facets each, written for the test and separated by semicolons (for example
"Getting upset or irritated easily; worrying often; frequent changes of mood; feeling sad or
overwhelmed."). With each item judged against its own definition and the two closest other
ones, the own factor came first for 9 of 25 items with the whole definition as hypothesis and
for 16 to 17 when each facet was a hypothesis and the facet the item implies most stood for the
definition (17 with the 2 facets closest to the item, 16 with 3 or all 4, 15 with 1). With every
definition judged, 7 against 15 to 16. The mean entailment with the own definition rose from
0.18 to 0.42, and NLI and the embeddings agreed on the closest definition for 72 % of the items
instead of 40 %. A whole definition that joins several ideas is rarely implied by one item, while
one facet often is; that is why facets are the default, with the 2 facets closest to the item in
the embeddings: they kept the result of all the facets with half the pairs. With a single facet,
fewer contradictions were found (1 against 7), since the facet that the item contradicts may not
be the closest one.

**Time.** On a computer with four processor threads the model judges 4.4 to 6.8 pairs per
second (160 pairs, Windows 11, R 4.5.0, edgemodelr 0.7.0). The size of each call of the model
(1 to 160 pairs) and sorting the pairs by length changed the speed by less than the variation
between repeated runs; the module uses calls of 16 pairs sorted by length, which keeps the
progress bar moving and lets jamovi stop an out-of-date run between calls. The prefilter matters
more: 50 items with 11 definitions are 550 pairs (about 100 seconds), but 150 when each item is
judged against its own definition and the two closest other ones (about 30 seconds). The 25
BFI items with five definitions (75 pairs) took 19 seconds. Facets are shorter texts, so each
pair is faster: the 25 items with 2 facets of 3 definitions (150 pairs) took 11 to 16 seconds,
9 to 13 pairs per second, and with all 4 facets (300 pairs) 22 to 36 seconds (repeated runs).

**Items worded in the negative (1.4.0).** The rules for the items declared reversed were
chosen with the public BFI-25 (its seven reversed items A1, C4, C5, E1, E2, O2 and O5, as keyed in
`data/itemsemanticlab_bfi_items.csv`, with the neuroticism items keyed positive), in English and in
the Spanish translation used above, definitions of four facets written for the test, and both
included models. A second run named the fifth factor *Emotional Stability*, so that its five items
were reversed too.

- *Embeddings.* Reversed items lay farther from their own definition (mean cosine 0.79 against 0.84
  in English, 0.84 against 0.87 in Spanish) and were closest to it for 2 of 7 (English) and 3 of 7
  (Spanish), against 14 and 15 of 18 positively worded items; 5 of the 9 English candidates for
  misassignment were reversed. A negation moves an item away from its definition while the topic
  stays, so reversed candidates are kept and marked, and the counts are given apart.
- *Pairs.* Of the 15 pairs in the top 5 %, 1 (English) and 5 (Spanish) joined items of opposite
  direction, among them C3 and C4 (*Do things according to a plan*, *Do things in a half-way
  manner*, cosine 0.90); with *Emotional Stability*, 5 and 8. Every group of the Spanish run held
  items of both directions.
- *Coverage.* With *Emotional Stability*, 3 of its 4 facets were covered only by reversed items in
  both languages; with neuroticism, the extraversion facet "being talkative and expressive" was
  covered only by E1 (*Don't talk a lot*).
- *NLI, every facet and every definition judged.* 6 of 7 reversed items contradicted their own
  definition in English and 5 in Spanish (11 and 10 of 12 with *Emotional Stability*); no
  positively worded item did in English. The definition a reversed item contradicts most was its
  own for only 1 of 7 (English) and 3 of 7 (Spanish): a negative statement contradicts several
  definitions at once (O2, *Avoid difficult reading material*, had contradictions of 0.54 to 0.72
  with four definitions), and its entailment is near zero with all of them. Neither probability
  chooses a definition for a reversed item, so reversed items are left out of the agreement and
  of "another definition is more probable". With the defaults of the module (the two closest other
  definitions, two facets each), leaving them out moved the share of items whose most probable
  definition is their own from 60 % of 25 to 72 % of 18 in English (48 % to 61 % in Spanish), and
  the items marked for review from 15 to 8 (18 to 13). No reversed item implied its own definition
  in English; in Spanish C4 (*Hago las cosas a medias*) and E2 (*Me cuesta acercarme a los
  demás*) did, reading errors of the small model with this translation. That is why the alarm
  asks the user to read the item and the declaration rather than concluding anything.
- *Semantic factor analysis* (centred, five factors). No semantic factor gathered reversed items of
  several factors; the note is there for scales where one does.

## Español

El juicio de pertenencia usa un segundo modelo, también incluido en el módulo:
`MoritzLaurer/multilingual-MiniLMv2-L12-mnli-xnli` (licencia MIT), un MiniLMv2 multilingüe de
12 capas ajustado con MultiNLI y XNLI. Sus autores informan una exactitud en XNLI de 0,82 en
inglés y 0,78 en español.

**Por qué este modelo.** El modelo multilingüe que mejor juzgó los pares de prueba,
mDeBERTa-v3-base (1,1 GB), no se puede convertir a GGUF: llama.cpp no convierte DeBERTa. Los
MiniLMv2 usan la arquitectura XLM-RoBERTa, que sí convierte. La versión de 12 capas puso primero
la definición propia más a menudo que la de 6 y mantuvo las paráfrasis como implicación en los
dos idiomas; es unas dos veces más lenta.

**Cómo se hicieron los archivos.** El codificador se convirtió a GGUF (Q8_0, agrupación CLS) con
`convert_hf_to_gguf.py` de llama.cpp, y la cabeza de clasificación se guardó sin cambios como
`.rds`. El módulo da al codificador el texto `premisa</s></s>hipótesis`, toma el vector CLS y
aplica la cabeza y un softmax en R.

**El archivo incluido.** Desde la 1.3.0 el codificador es un solo archivo,
`inst/models/multilingual-MiniLMv2-L12-mnli-xnli-Q8_0-tokens-Q5_0.gguf`: 96.427.712 bytes
(96,4 MB, 92,0 MiB), SHA-256 `ee440c96f248431851e20efe8e69729f564ef257d4dd5da8d3e48c0f4a167d2a`.
Igual que en el modelo de incrustaciones, las doce capas quedan en Q8_0 y solo la tabla de fichas
(`token_embd`) pasa a Q5_0, para que el archivo quede por debajo de los 100 MB que la biblioteca de
jamovi acepta para un modelo incluido. Se obtuvo del archivo Q8_0 (SHA-256 `bf8aa9b1…d0e9`) con
`llama-quantize` de llama.cpp (commit `603610e`):
`--allow-requantize --token-embedding-type q5_0 … Q8_0`. La cabeza no cambia. Frente al Q8_0, en
250 pares públicos (ítems del BFI-25 en inglés y en español frente a cinco hipótesis), las
probabilidades difieren en 0,012 de media (0,21 como máximo), la etiqueta más probable coincide
en el 98,4 % de los pares y el factor con más implicación cambió en 1 de 50 ítems. Las cifras de
la comprobación y de *Qué hipótesis* se midieron con el Q8_0; las de *Facetas* se repitieron con
el archivo incluido.

**Comprobación frente al modelo original.** En 393 pares escritos para la prueba, las
probabilidades difieren de las del modelo original en 0,007 de media; 391 de 393 pares difieren
en menos de 0,05 (la mayor diferencia, 0,10, se debe a la cuantización Q8_0) y la etiqueta más
probable coincide en el 99 % de los pares. La paráfrasis sale implicación, la negación
contradicción y la receta y la frase con palabras compartidas, neutral.

**Qué hipótesis.** Con el BFI-25 y definiciones breves escritas para la prueba, el factor propio
tuvo la implicación más alta en 11 de 25 ítems con la definición como hipótesis, en 9 con una
frase breve sobre la persona y en 4 con «Este ítem mide {factor}.» (el azar es 5). Por eso la frase
con la etiqueta no es la opción por defecto. Los ítems invertidos salen como contradicción de su
definición, como se espera, y muchos ítems salen neutrales. Con los mismos datos, las
incrustaciones ponen el 64 % de los ítems más cerca de su definición; NLI y las incrustaciones
coinciden en el 40 %. Es una segunda lectura, distinta, no una mejor.

**Facetas de la definición (opción por defecto).** Los mismos 25 ítems se juzgaron frente a
cinco definiciones de cuatro facetas, escritas para la prueba y separadas por punto y coma. Con
cada ítem frente a su definición y las dos más cercanas, el factor propio quedó primero en 9 de
25 ítems con la definición completa y en 16 o 17 con cada faceta como hipótesis, tomando la
faceta que el ítem más implica (17 con las 2 facetas más cercanas al ítem). Frente a todas las
definiciones, 7 frente a 15 o 16. La implicación media con la definición propia subió de 0,18 a
0,42, y NLI y las incrustaciones coincidieron en el 72 % de los ítems en lugar del 40 %. Una
definición que une varias ideas rara vez la implica un solo ítem, y una faceta a menudo sí; por
eso las facetas son la opción por defecto, con las 2 más cercanas al ítem, que dieron el mismo
resultado que todas con la mitad de los pares. Con una sola faceta se hallaron menos
contradicciones (1 frente a 7).

**Tiempo.** Con cuatro hilos de procesador el modelo juzga de 4,4 a 6,8 pares por segundo. El
tamaño de cada llamada y el orden por longitud cambiaron la velocidad menos que la variación
entre repeticiones; el módulo usa llamadas de 16 pares ordenados por longitud, que mantienen la
barra de progreso en movimiento y dejan que jamovi detenga una ejecución desactualizada. El
filtro previo pesa más: 50 ítems con 11 definiciones son 550 pares (unos 100 segundos), pero 150
si cada ítem se juzga con su definición y las dos ajenas más cercanas (unos 30 segundos).
Las facetas son textos más cortos, así que cada par es más rápido: los 25 ítems con 2 facetas de
3 definiciones (150 pares) tardaron de 11 a 16 segundos, de 9 a 13 pares por segundo.

**Ítems redactados en negativo (1.4.0).** Las reglas para los ítems declarados inversos se
eligieron con el BFI-25 público (sus siete ítems inversos A1, C4, C5, E1, E2, O2 y O5, según
`data/itemsemanticlab_bfi_items.csv`, con los ítems de neuroticismo en positivo), en inglés y en la
traducción al español usada arriba, definiciones de cuatro facetas escritas para la prueba y los
dos modelos incluidos. En una segunda ejecución el quinto factor fue *Estabilidad emocional*, de
modo que sus cinco ítems también eran inversos.

- *Incrustaciones.* Los ítems inversos quedaron más lejos de su definición (coseno medio 0,79
  frente a 0,84 en inglés y 0,84 frente a 0,87 en español) y fueron los más cercanos a ella en 2 de
  7 (inglés) y 3 de 7 (español), frente a 14 y 15 de 18 ítems en positivo; 5 de los 9 candidatos a
  mala asignación en inglés eran inversos. Por eso los candidatos inversos se conservan y se
  marcan, y los recuentos se dan por separado.
- *Pares.* De los 15 pares del 5 % superior, 1 (inglés) y 5 (español) unían ítems de sentido
  opuesto, entre ellos C3 y C4 (coseno 0,90); con *Estabilidad emocional*, 5 y 8.
- *Cobertura.* Con *Estabilidad emocional*, 3 de sus 4 facetas quedaron cubiertas solo por ítems
  inversos en ambos idiomas.
- *NLI, todas las facetas y definiciones.* 6 de 7 ítems inversos contradijeron su definición en
  inglés y 5 en español; ningún ítem en positivo lo hizo en inglés. La definición que un ítem
  inverso más contradice fue la propia solo en 1 de 7 (inglés) y 3 de 7 (español): una afirmación
  negativa contradice varias definiciones a la vez y su implicación es casi nula con todas, así
  que ninguna probabilidad elige una definición para él y los inversos quedan fuera del acuerdo.
  Con los valores por defecto, la proporción de ítems cuya definición más probable es la propia
  pasó de 60 % de 25 a 72 % de 18 en inglés (de 48 % a 61 % en español), y los ítems marcados para
  revisar de 15 a 8 (de 18 a 13). En español C4 y E2 aparecieron como inversos que implican su
  definición, errores de lectura del modelo pequeño con esta traducción: por eso la alarma pide
  leer el ítem y la declaración, no concluir.
