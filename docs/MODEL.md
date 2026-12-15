# The included model: why multilingual-e5-small

## English

Since 1.0.5 ItemSemanticLab includes one embedding model, so that the analysis runs
without downloading anything (a requirement of the jamovi Library). Earlier versions
offered four models, downloaded on first use. The facts below come from each model's
card and from `inst/models.csv` (1.0.4 for the three models that left the list).

| Model | GGUF Q8_0 | Languages | Max. text length | Dimensions | Licence |
|---|---|---|---|---|---|
| **multilingual-e5-small** (included) | 126 MB | about 100 | 512 tokens | 384 | MIT |
| paraphrase-multilingual-MiniLM-L12-v2 | 126 MB | about 50 | 128 tokens | 384 | Apache-2.0 |
| LaBSE | 489 MB | 109 | 256 tokens | 768 | Apache-2.0 |
| bge-m3 | 605 MB | more than 100 | 8192 tokens | 1024 | MIT |

**The main reason is size.** The model travels inside the module: every byte adds to
the `.jmo` that each user installs, and to the repository from which jamovi builds it
(GitHub refuses files of more than 100 MB, so the file is stored in three pieces). The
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
  versions stay comparable: the file is byte for byte the same (SHA-256
  `c7ee8051…3b29425`).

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

## Español

Desde la 1.0.5 ItemSemanticLab incluye un solo modelo de incrustación, para que el
análisis funcione sin descargar nada (requisito de la biblioteca de jamovi). Las
versiones anteriores ofrecían cuatro modelos que se descargaban la primera vez. Los
datos de la tabla de arriba salen de la ficha de cada modelo y de `inst/models.csv`.

**La razón principal es el tamaño.** El modelo viaja dentro del módulo: cada byte se
suma al `.jmo` que instala cada usuario y al repositorio desde el que jamovi lo compila
(GitHub no acepta archivos de más de 100 MB, por eso el archivo se guarda en tres
piezas). Los dos modelos pequeños pesan 126 MB; LaBSE y bge-m3 añadirían de cuatro a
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
  anteriores siguen siendo comparables: el archivo es idéntico byte a byte.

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
