# Prueba de empaquetado: edgemodelr dentro de un módulo jamovi

Objetivo: comprobar que un módulo jamovi (.jmo) puede calcular embeddings de ítems **solo con R**
(edgemodelr + un modelo GGUF), descargando el modelo una sola vez a la caché del usuario.
Es la prueba decisiva antes de construir ItemSemanticLab. No es el módulo final.

## Contexto ya validado (no repetir)

- `edgemodelr` (CRAN, 0.7.x) calcula embeddings con modelos GGUF y reproduce a Python con r ≥ .999.
  Llamada que funciona:
  ```r
  ctx <- edgemodelr::edge_load_model(ruta_gguf, embedding = TRUE)
  v   <- edgemodelr::edge_embeddings(ctx, texto, normalize = TRUE)   # un ítem por llamada
  ```
- Modelo para la prueba: **multilingual-e5-small Q8_0** (126 MB, licencia MIT). Requiere anteponer
  `"query: "` a cada texto. Lo genera el workflow `.github/workflows/gguf-catalog.yml`
  (artefacto `gguf-models`, retención 7 días; si caducó, relanzar el workflow con *Run workflow*).
- Ítems de prueba: `items/items_cpc12r.csv` (columnas id, factor, text_en, text_de).

## Paso 0: alojar el modelo de prueba (lo hace Archie, queda a su nombre)

```bash
gh run download 46171717653 -R ArchieJamDev/ItemSemanticLab -n gguf-models -D gguf   # corrida que incluye e5-small (caduca ~5 dic 2026)
gh release create models-test -R ArchieJamDev/ItemSemanticLab \
  --title "Test models" --notes "Q8_0 GGUF for the packaging test" \
  gguf/multilingual-e5-small-Q8_0.gguf gguf/manifest.csv
```
URL resultante:
`https://github.com/ArchieJamDev/ItemSemanticLab/releases/download/models-test/multilingual-e5-small-Q8_0.gguf`
El SHA-256 esperado está en `gguf/manifest.csv`.

## Paso 1: módulo mínimo `ISLtest`

Crear en una carpeta aparte (p. ej. `ISLtest/`) con `jmvtools`, un único análisis:

**Opciones (.a.yaml)**
- `items`: variable (texto) con los ítems; `ids`: variable opcional con identificadores.
- `prefix`: String, default `"query: "`.
- `allowDownload`: Bool, default `false`, título "Permitir descargar el modelo si no está en esta PC".

**Resultados (.r.yaml)**
- `status`: tabla (modelo, tamaño, estado, carpeta).
- `sim`: tabla con la matriz de similitud ítem × ítem (coseno).
- `info`: Preformatted con tiempos, versión de edgemodelr, ruta de caché, `R.version.string`.

**Lógica (.b.R)**
1. Carpeta: `tools::R_user_dir("ItemSemanticLab", "cache")`, crearla con `dir.create(recursive = TRUE)`.
2. Si el GGUF no existe:
   - con `allowDownload = FALSE` → llenar `status` con "No descargado" y terminar sin error;
   - con `allowDownload = TRUE` → mensaje "Descargando modelo (1.ª vez)…", `private$.checkpoint()`,
     `options(timeout = 3600)`, descargar a `archivo.part`, verificar SHA-256 (`digest` o
     `tools::md5sum` + hash conocido), renombrar.
3. Cargar con `edge_load_model(..., embedding = TRUE)`, embeber cada ítem con el prefijo,
   normalizar, calcular `E %*% t(E)`, llenar `sim`.
4. Cachear el contexto del modelo entre ejecuciones si es posible (variable de entorno del paquete),
   y medir cuánto tarda la primera carga frente a las siguientes.

**DESCRIPTION**: `Imports: jmvcore, R6, edgemodelr` (y `digest` si se usa).

## Paso 2: compilar e instalar

```r
jmvtools::check()      # verifica la ruta de jamovi
jmvtools::install()    # compila e instala en jamovi
```

## Qué hay que verificar y anotar

1. ¿`jmvtools::install()` empaqueta edgemodelr (binario con C++) sin errores en Windows?
2. ¿El análisis carga edgemodelr dentro de jamovi (sin conflictos de DLL ni de versión de R)?
3. ¿Qué ruta devuelve `tools::R_user_dir()` dentro de jamovi?
4. Con la casilla desmarcada: ¿mensaje correcto y sin descarga?
5. Con la casilla marcada: ¿descarga, verificación del hash y mensaje de progreso visibles?
6. Cambiar una opción durante la descarga: ¿queda un `.part` y se recupera bien en la siguiente ejecución?
7. Segunda ejecución: ¿usa la caché sin descargar? ¿Cuánto tarda?
8. ¿La matriz coincide con `R_sim_cpc12r_en_multilingual-e5-small.csv` del workflow (r ≈ 1)?
9. Tamaño del .jmo resultante.
10. (Después) Repetir en Mac y Linux, o con un workflow que construya el .jmo en los tres sistemas.

Registrar los resultados en `docs/RESULTADOS_EMPAQUETADO.md`.

## Reglas del repo

- Todos los commits solo con autoría de Arquímedes De León Chacón, **sin** líneas Co-Authored-By
  ni Claude-Session.
- Nunca guardar claves de API en opciones del módulo ni en el repo.
