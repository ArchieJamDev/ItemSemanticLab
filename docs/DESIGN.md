# ItemSemanticLab v1 — Documento de diseño

Estado: borrador con decisiones registradas (28 nov 2026). Se apoya en la prueba de empaquetado, cuyo registro
está en la rama `packaging-test` (etiqueta `packaging-test-v1`, archivo `docs/RESULTADOS_EMPAQUETADO.md`) y
cuyos hallazgos están en DEVELOPER_GUIDE.md §19.

## Propósito

Ver cuánto se parecen entre sí los ítems de una misma escala, hasta el punto de afectar aspectos
psicométricos de esa escala: correlaciones residuales de un AFC (dependencia local) y funcionamiento
diferencial de los ítems (DIF). La similitud dentro de la escala es el análisis principal; comparar dos
versiones en distintos idiomas es un uso secundario de la misma similitud.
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
- Variables de respuesta (cuando se usa el enlace psicométrico).
- **Textos de los ítems (decidido):** una caja de texto del módulo, un ítem por línea y en el mismo orden que las
  variables de respuesta. Sin respuestas (solo similitud), los textos bastan.
- Identificadores (opcional): si faltan, se usan los nombres de las variables o «Ítem 1…».
- Segunda versión del texto (opcional, uso secundario: otro idioma): activa la matriz entre versiones y la
  similitud de cada ítem con su propia traducción.
- Botón **Activar cálculos**: calcula una vez con un solo modelo. Para otro modelo, se cambia y se pulsa de nuevo.

## Resultados

1. Estado del modelo.
2. Matriz de similitud coseno ítem × ítem (tabla) y mapa de calor.
3. Pares más similares (N configurable, umbral opcional).
4. Uso secundario, con segunda versión: matriz entre versiones y similitud de cada ítem con su traducción.
5. Información técnica (colapsada): versiones, rutas, tiempos.

## Alcance de la primera versión (decidido por Archie, 28 nov 2026)

Similitud (matriz, mapa de calor, pares más similares) **y** el enlace psicométrico con correlaciones
residuales del AFC y con DIF. El enlace psicométrico ya no es una fase 2.

### Enlace psicométrico (boceto, por detallar)

- **Residuales del AFC (decidido: con lavaan, empaquetado en el módulo):** el módulo ajusta el AFC con las
  respuestas (factores definidos por el usuario),
  obtiene la matriz de correlaciones residuales y la compara con la matriz de similitud sobre los pares de
  ítems: correlación (Spearman) entre similitud y residual, con una prueba de permutación tipo Mantel porque los
  pares comparten ítems y no son independientes; gráfico de dispersión y lista de pares con alta similitud y
  residual grande (candidatos a dependencia local).
- **DIF entre grupos (incluidos idiomas):** relacionar la magnitud del DIF de cada ítem con cuánto se parece al
  resto de ítems de la escala (análisis principal); con una segunda versión, también con la similitud con su
  traducción (uso secundario). El método de DIF está por decidir.
- **Dato clave de diseño (resuelto):** los textos (una fila por ítem) y las respuestas (una fila por persona)
  tienen forma distinta; por eso los textos entran por una caja de texto del módulo y no por la hoja de datos.

## Resultados adicionales propuestos (por decidir, nada construido aún)

Pregunta de Archie (28 nov 2026): además de la matriz, ¿qué más se puede decir sobre en qué se basa la
similitud y sobre las similitudes que se repiten?

**Lo que se puede y lo que no.** El modelo entrega un vector por ítem; la similitud es el coseno entre vectores.
Todo lo que sale de esa matriz (promedios, umbrales, agrupamientos, valores atípicos) es **descriptivo y barato**:
no vuelve a llamar al modelo. En cambio, **el vector en sí no es interpretable**: sus dimensiones no tienen
nombre, y el modelo no devuelve qué palabras pesaron. Por eso el módulo puede mostrar *cuánto* y *entre quiénes*
se parecen los ítems, y dar pistas sobre *por qué* (palabras compartidas), pero no puede afirmar la base de la
similitud. Esa advertencia debe ir en el bloque «Cómo leer» de cada tabla.

### Evaluación

| Resultado | Qué aporta | Viabilidad | Primera versión |
|---|---|---|---|
| **Tabla por ítem**: similitud media con el resto de la escala, similitud máxima y con qué ítem, puntuación z, número de palabras | Qué ítems se parecen más al conjunto y cuáles menos; la longitud del ítem influye en los modelos de oraciones | Viable (sale de la matriz) | Sí |
| **Pares por encima de un umbral**, con el umbral dado como percentil (por defecto el 5 % superior) y también como valor del coseno | Lista corta de candidatos a redundancia o dependencia local | Viable. Los valores absolutos no son comparables entre modelos (con e5 casi todo cae entre 0,80 y 0,96); por eso el umbral por defecto es relativo y siempre se muestra el modelo | Sí |
| **Dentro frente a entre factores**: marcar cada par como del mismo factor o de factores distintos, similitud media dentro y entre, y una prueba de permutación de la diferencia | Responde si los ítems de un mismo factor se parecen más entre sí; es la conexión más directa con la psicometría | Viable si se indica a qué factor pertenece cada ítem (etiqueta opcional en el editor, p. ej. `Ho1 [Hope]: texto`, o cajas por factor como en el AFC) | Sí, con etiqueta opcional |
| **Agrupamiento jerárquico** de los ítems (1 − coseno, enlace promedio), ordenar el mapa de calor según el árbol y dendrograma | Muestra bloques de ítems parecidos y deja ver sub-factores | Viable (`stats::hclust`); el dendrograma se dibuja con ggplot a partir del resultado | Sí el orden del mapa de calor; dendrograma a decidir |
| **Grupos de ítems casi redundantes**: componentes conectados del grafo de pares sobre el umbral | Responde a «similitudes que se repiten»: ítems que se parecen a los mismos otros, no solo pares sueltos | Viable | Sí |
| **Ítems atípicos**: ítems cuya similitud media con el resto es baja (z menor que −2) | Posibles ítems fuera del constructo o mal redactados | Viable pero solo descriptivo; con pocos ítems (menos de unos 10) la z es inestable y no es una prueba | Sí, con aviso |
| **Palabras compartidas** en los pares listados y solapamiento léxico (Jaccard de palabras, sin palabras vacías) | Distingue parecidos por palabras repetidas de parecidos por significado (sinónimos o paráfrasis: alta similitud y poco solapamiento) | Viable sobre los textos, no sobre el modelo. Hacen falta listas de palabras vacías por idioma (inglés, español, alemán al menos) | Versión simple (palabras de más de 3 letras); listas por idioma después |
| **Mapa en red** de los ítems con aristas sobre el umbral | Vista alternativa de los grupos; la suite ya usa redes (EGAnetLab) | Viable, más trabajo gráfico | Después |
| **Explicar un par por oclusión**: recalcular la similitud del par quitando una palabra cada vez y ver cuánto baja | Única forma de acercarse a «qué palabras sostienen la similitud» con este motor | Viable pero lento (decenas de llamadas al modelo por par) y aproximado (depende del contexto); solo para unos pocos pares elegidos | Después, opcional |
| **Comparar dos modelos**: correlación entre las matrices de dos modelos | Comprueba que las conclusiones no dependen del modelo | Viable, pero con el diseño de un modelo por cálculo hay que guardar un resultado antes de cambiar | Después |
| **Interpretar las dimensiones del embedding** (componentes principales con nombre) | — | **No viable**: las dimensiones no son interpretables y cualquier nombre sería inventado | No |
| **Atribución por palabra con atención o gradientes** | — | **No viable** con edgemodelr: devuelve solo el vector del ítem, no los vectores por palabra ni la atención | No |

### Advertencias que deben ir en el informe

- La similitud mide cercanía de significado, **no acuerdo ni dirección**: un ítem y su negación suelen salir muy
  parecidos. Para comparar con correlaciones residuales hay que tenerlo presente (ítems invertidos).
- Un coseno alto con un modelo no es alto con otro; no se comparan valores absolutos entre modelos.
- «Atípico» y «redundante» son etiquetas descriptivas, no pruebas de hipótesis.
- Las palabras compartidas son una pista de la superficie del texto, no una explicación de lo que hizo el modelo.

### Para decidir

1. Cómo se da el factor de cada ítem cuando solo se analiza la similitud: etiqueta opcional en la línea del
   editor (`Ho1 [Hope]: texto`) o cajas por factor (como en el AFC).
2. Umbral por defecto: percentil superior (propuesto, 5 %) o un valor fijo del coseno por modelo.
3. Si el dendrograma entra en la primera versión.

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

Decidido el 28 nov 2026: alcance (similitud y enlace psicométrico con residuales y DIF), textos de los ítems en
una caja de texto, residuales con lavaan, construcción en `main` con el módulo en la raíz del repo, y modelos en
un repositorio aparte (solo releases, p. ej. `ItemSemanticLab-models`).

1. Qué método de DIF se usa (y con qué paquete) para relacionar el DIF con la similitud.
2. Redactar y verificar el texto descriptivo de cada modelo (idiomas, uso, cita) con su ficha.
3. Crear el repositorio de modelos, subir los GGUF verificados con su `manifest.csv` y avisar de licencias
   (MIT y Apache-2.0). Mientras tanto la release de prueba `models-test` de este repo se mantiene.
4. Verificación 10: construir y probar el `.jmo` en Mac y Linux (workflow de GitHub Actions).
5. Empaquetar lavaan en el `.jmo` y comprobar que carga en el R de jamovi.
