# Resultados de la prueba de empaquetado (ISLtest)

Fecha: 28 de noviembre de 2026. Equipo: Windows 11, jamovi 2.7.41 (R 4.5.0 ucrt), edgemodelr 0.7.0.
Modelo: multilingual-e5-small Q8_0 (126,3 MB, SHA-256 `c7ee8051…b29425`), alojado en la release
`models-test` de este repo. Ítems: 12 ítems de CPC-12R en inglés (`text_en`), prefijo `query: `.

## Resumen

El módulo mínimo funciona en jamovi: edgemodelr carga dentro de jamovi, el modelo se descarga una sola vez
a la caché del usuario, se verifica con SHA-256 y la matriz coincide con la referencia (r = 0,99986).
Hubo dos obstáculos, ambos resueltos, y queda pendiente solo la verificación 10 (Mac y Linux).

## Verificaciones

| # | Verificación | Resultado |
|---|---|---|
| 1 | `jmvtools::install()` empaqueta edgemodelr en Windows | **Con ajuste.** Sin ajuste falla: el compilador usa una copia congelada de CRAN (25 de mayo de 2025) en la que edgemodelr no existe (`package 'edgemodelr' is not available for this version of R`). Se resuelve llamando al compilador con `--mirror "https://repo.jamovi.org/cran/2025-05-25,https://cloud.r-project.org"`; edgemodelr 0.7.0 y Rcpp se toman del CRAN actual como binarios. Ver "Hallazgos". |
| 2 | edgemodelr carga dentro de jamovi | **Sí.** Sin conflictos de DLL ni de versión de R. El binario de CRAN (compilado con un R 4.5.x posterior) funciona con el R 4.5.0 de jamovi. La DLL (`edgemodelr.dll`) pesa 6,6 MB. |
| 3 | Ruta de `tools::R_user_dir()` dentro de jamovi | **Problema, resuelto.** El motor de jamovi no recibe `LOCALAPPDATA` y la función devuelve `/R/cache/R/ItemSemanticLab`, que Windows interpreta como `C:\R\cache\R\ItemSemanticLab`. Con la corrección (reconstruir `LOCALAPPDATA` desde `USERPROFILE`) la ruta es `C:/Users/Archie/AppData/Local/R/cache/R/ItemSemanticLab`, igual que en R normal. |
| 4 | Casilla desmarcada | **Correcto.** Muestra "No descargado. Marque «Permitir descargar el modelo si no está en esta PC»." y no descarga nada. |
| 5 | Casilla marcada | **Correcto.** Descargó 126,3 MB en 47,5 s, verificó el SHA-256 (coincide con `manifest.csv`) y renombró el `.part`. El mensaje "Descargando modelo (1.ª vez)…" y el hash quedan en "Información técnica". |
| 6 | Cambiar una opción durante la descarga | **Correcto, con una salvedad.** Se borró el modelo, se marcó la casilla y se cambió el prefijo (`query: ` a `query`) durante la descarga. jamovi lanzó una segunda ejecución que informó "Se encontró un .part de una descarga anterior incompleta (126,3 MB)", lo borró y descargó de nuevo (42,9 s); el SHA-256 coincidió y el archivo se renombró. Tiempo total 50,4 s. La matriz cambió ligeramente con el nuevo prefijo (por ejemplo H1–H2: 0,829 frente a 0,826). Salvedad: el `.part` ya tenía el tamaño completo, es decir, la primera ejecución seguía escribiendo cuando empezó la segunda (`download.file()` es bloqueante y jamovi solo interrumpe en los `checkpoint`). Ver hallazgo 5. |
| 7 | Segunda ejecución | **Correcto.** No descarga. La primera carga tardó 3,5 a 4,5 s; las siguientes reutilizan el contexto ("contexto reutilizado", carga 0,00 s). Ejecución completa de 12 ítems: 4,3 s con contexto reutilizado y 7,7 s con carga nueva. |
| 8 | Matriz frente a `R_sim_cpc12r_en_multilingual-e5-small.csv` | **Coincide.** r = 0,99986, diferencia máxima 0,00098 (diferencias en el tercer decimal; la referencia es la del workflow, calculada con edgemodelr en Linux). Los valores de jamovi (12 × 12) se compararon fila a fila con la referencia. |
| 9 | Tamaño del `.jmo` | 3,16 MiB (3 311 910 bytes), con edgemodelr y Rcpp incluidos. |
| 10 | Mac y Linux | **Pendiente.** |

## Prototipo monomodelo (secciones «Modelo» y «Datos» + botón «Activar cálculos»)

Diseño propuesto por Archie: una sección desplegable «Modelo» (selector de modelo, descarga) y otra «Datos»
(cajas de variables, decisiones y el botón de ejecutar). Cada pulsación calcula con un solo modelo.

Resultado de la prueba en jamovi 2.7.41:

- El botón (opción de tipo `Action`) funciona como **disparador de una sola vez**: se desactiva mientras calcula
  y vuelve a quedar disponible (sin pulsar) cuando aparece la matriz. No hace falta ninguna marca en memoria para
  evitar cálculos repetidos: un cambio de opciones no recalcula hasta una nueva pulsación.
- Al cambiar de modelo o de opciones, los resultados anteriores desaparecen (jamovi los borra) y hay que pulsar
  el botón otra vez. Con los dos modelos ya en caché el cambio no vuelve a descargar nada.
- Consecuencia de diseño: para comparar modelos hay que exportar o copiar cada matriz antes de cambiar de modelo.
  Si se quiere conservar resultados de varios modelos, habría que añadirlos como tablas aparte (una por modelo
  activado), lo que queda fuera de este prototipo.

## Hallazgos

1. **Copia congelada de CRAN.** Para R 4.5.0 jamovi compila contra el CRAN del 25 de mayo de 2025. Un paquete
   publicado después no se instala con `jmvtools::install()` a secas. Para el módulo final hay que construir con
   `--mirror` (o tener un flujo de compilación que lo haga) y comprobar cada vez que los binarios del CRAN
   actual sigan siendo compatibles con el R de jamovi.
2. **`LOCALAPPDATA` vacía en jamovi (Windows).** `tools::R_user_dir()` cae a la raíz de la unidad.
   Hay que reconstruir la ruta antes de usarla (ver `.isl_cache_dir()` en `ISLtest/R/embedtest.b.R`).
3. **`private$.init` solo ve una fila de datos.** Las tablas dinámicas (matriz ítem × ítem) deben completarse
   en `.run`, no en `.init`.
4. **El contexto del modelo se conserva** entre ejecuciones mientras el motor R de jamovi siga vivo, así que
   solo la primera ejecución paga la carga. Reinstalar el módulo reinicia el motor.
5. **Descargas solapadas.** Al cambiar una opción durante la descarga, la ejecución anterior puede seguir
   escribiendo el mismo `.part` mientras la nueva lo borra y empieza otra descarga. En esta prueba terminó bien
   (hash verificado), pero en Windows ambos procesos escriben el mismo archivo. Para el módulo final conviene
   descargar a un nombre único (por ejemplo con el PID o una marca de tiempo), o usar un archivo de bloqueo,
   y descargar en trozos con `checkpoint` entre ellos para que jamovi pueda cancelar de verdad.
