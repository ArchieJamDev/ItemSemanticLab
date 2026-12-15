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
