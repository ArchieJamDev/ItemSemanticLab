# Diseño del módulo ItemSemanticLab (borrador)

Estado: borrador para decidir. Se apoya en los resultados de `docs/RESULTADOS_EMPAQUETADO.md`.

## Propósito

Relacionar la similitud semántica de los ítems de una escala con resultados psicométricos: correlaciones
residuales de un AFC (dependencia local) y funcionamiento diferencial entre versiones en distintos idiomas.
El módulo calcula la matriz de similitud con modelos de embeddings que corren solo con R (edgemodelr + GGUF),
sin Python ni claves de API.

## Estructura del panel de opciones

**Sección «Modelo semántico»** (desplegable)
- **Instrucciones previas** (texto fijo, arriba de la sección, en lenguaje claro). Contenido mínimo:
  - Los modelos se **descargan a su computadora**, una sola vez por modelo, a la carpeta de caché del usuario
    (se muestra la ruta). Después se usan sin conexión.
  - El **tiempo de descarga depende del tamaño del modelo** (de ~126 MB a ~605 MB) y de su conexión.
    El **tiempo de cálculo depende del tamaño del modelo y de las características de su equipo** (procesador y
    memoria); el módulo calcula con CPU, sin tarjeta gráfica.
  - Es necesario tener **espacio libre en disco** y conexión a internet solo para la descarga.
  - **Este módulo no se puede usar en la nube** (jamovi Cloud ni versiones alojadas): necesita jamovi de
    escritorio, porque descarga y ejecuta el modelo en la misma computadora.
  - Los textos de los ítems **no salen de su computadora**: el cálculo es local y no usa servicios externos
    ni claves de API.
  - Cómo continuar: elegir el modelo, marcar «Permitir descargar el modelo», esperar a que el estado diga
    «En caché» y pulsar «Activar cálculos» en la sección «Datos».
  - Dónde se guardan los modelos y cómo liberar espacio (borrar la carpeta de caché).
- Modelo: desplegable con el catálogo (ver abajo). Cada modelo trae prefijo, dimensión, tamaño y licencia.
- **Descripción del modelo elegido** (panel informativo que cambia con la selección): nombre y origen, para qué
  sirve (idiomas, tipo de texto), tamaño de descarga, dimensión del vector, licencia y cita, prefijo que usa,
  y una nota de velocidad relativa (pequeño o grande).
- Prefijo: vacío = el del modelo (e5 necesita `query: `).
- Permitir descargar el modelo / Volver a descargar el modelo.
- Estado del modelo (tabla): nombre, tamaño, estado, carpeta.

**Sección «Datos»** (desplegable)
- Ítems (texto): una fila por ítem.
- Identificadores (opcional).
- Segunda versión del texto (opcional, otro idioma): activa la matriz entre versiones y la similitud de cada
  ítem con su propia traducción.
- Botón **Activar cálculos**: calcula una vez con un solo modelo. Para otro modelo, se cambia y se pulsa de nuevo.

## Resultados

1. Estado del modelo.
2. Matriz de similitud coseno ítem × ítem (tabla) y mapa de calor.
3. Pares más similares (N configurable, umbral opcional).
4. Con segunda versión: matriz entre versiones y similitud de cada ítem con su traducción.
5. Información técnica (colapsada): versiones, rutas, tiempos.

## Alcance de la primera versión (decidido por Archie, 28 nov 2026)

Similitud (matriz, mapa de calor, pares más similares) **y** el enlace psicométrico con correlaciones
residuales del AFC y con DIF. El enlace psicométrico ya no es una fase 2.

### Enlace psicométrico (boceto, por detallar)

- **Residuales del AFC:** el módulo ajusta el AFC con las respuestas (factores definidos por el usuario),
  obtiene la matriz de correlaciones residuales y la compara con la matriz de similitud sobre los pares de
  ítems: correlación (Spearman) entre similitud y residual, con una prueba de permutación tipo Mantel porque los
  pares comparten ítems y no son independientes; gráfico de dispersión y lista de pares con alta similitud y
  residual grande (candidatos a dependencia local).
- **DIF entre idiomas o grupos:** relacionar la magnitud del DIF de cada ítem con su similitud con la traducción
  (segunda versión) o con el resto de ítems. El método de DIF está por decidir.
- **Dato clave de diseño:** los textos de los ítems (una fila por ítem) y las respuestas (una fila por persona)
  tienen forma distinta. Hay que decidir cómo entra el texto de cada ítem cuando también hay respuestas.

## Catálogo de modelos

Archivo `models.csv` dentro del módulo (modelo, repositorio de origen, commit, archivo, tamaño, SHA-256,
licencia, prefijo, dimensión, URL de descarga). Semilla: los cuatro de la corrida del workflow.

| Modelo | Tamaño | Licencia | Prefijo | Dim. |
|---|---|---|---|---|
| multilingual-e5-small | 126,3 MB | MIT | `query: ` | 384 |
| paraphrase-multilingual-MiniLM-L12-v2 | 125,8 MB | Apache-2.0 | (ninguno) | 384 |
| LaBSE | 489,1 MB | Apache-2.0 | (ninguno) | 768 |
| bge-m3 | 605,2 MB | MIT | (ninguno) | 1024 |

## Decisiones técnicas ya validadas

- Compilar con `--mirror` (copia congelada de CRAN + CRAN actual) porque edgemodelr no está en la copia de jamovi.
- Reconstruir `LOCALAPPDATA` desde `USERPROFILE` si el motor de jamovi no la entrega, antes de `tools::R_user_dir()`.
- Calcular siempre en `.run` (en `.init` jamovi entrega una sola fila).
- Descarga a `.part`, SHA-256, renombrado y candado `.lock` para una sola descarga a la vez.
- Descarga forzada una sola vez por marcado; el contexto del modelo se reutiliza mientras el motor R siga vivo
  y se libera al cambiar de modelo.
- El botón `Action` dispara un solo cálculo y se libera al terminar.

## Catálogo: modelos seleccionados e información que se mostrará

La información de cada modelo vive en `models.csv` y alimenta tanto el desplegable como el panel descriptivo.
Campos previstos para la descripción: nombre, organización de origen, idiomas, tipo de uso recomendado, tamaño
de descarga, dimensión, licencia, cita, prefijo y enlace a la ficha del modelo. El texto descriptivo de cada
modelo (idiomas y para qué sirve) está por redactar y verificar con la ficha de cada uno antes de publicarlo.

## Por decidir

1. ~~Alcance de la primera versión~~: decidido, incluye similitud y enlace psicométrico (residuales y DIF).
2. Cómo se obtienen las correlaciones residuales: las calcula el módulo (lavaan, que hay que empaquetar porque
   no viene en la base de jamovi) o se importan de otro análisis.
2b. Cómo entran los textos de los ítems junto a las respuestas, y qué método de DIF se usa.
3. Alojamiento de los modelos: release del repo (≈ 1,4 GB en total) y avisos de licencia (MIT y Apache-2.0).
4. Verificación 10: construir y probar el `.jmo` en Mac y Linux.
