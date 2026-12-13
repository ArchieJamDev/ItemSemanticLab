# ItemSemanticLab: textos de ayuda retirados de los resultados (1.0.5)

Hasta la versión 1.0.4 estos textos formaban parte de los resultados del análisis de Similitud semántica. jamovi pidió sacar la ayuda, las guías y la interpretación de los resultados (revisión de la 1.0.4, diciembre de 2026), así que se conservan aquí, palabra por palabra, para el panel de ayuda de jamovi y para el manual. El texto con marcas %s, %d o %.2f es una plantilla que el módulo llenaba con los resultados.

> Desde la versión en desarrollo posterior a la 1.0.5, los hallazgos clave y la interpretación aplicada vuelven al informe en versión breve, solo con las oraciones que dependen de los datos (`R/interpretation.R`); el texto genérico sigue en el panel de ayuda.
>
> La ayuda para el panel de ayuda de jamovi está ahora en `jamovi/docs/semsim.md` (con `jamovi/docs/index.md`), con el formato de los análisis propios de jamovi. Este archivo conserva los textos tal como estaban en los resultados hasta la 1.0.4.

## Antes de empezar

**Qué hace este módulo.** ItemSemanticLab muestra cuánto se parecen entre sí en significado los ítems de una escala, solo por su redacción, y lo pone junto a la psicometría de la escala. Los ítems que dicen casi lo mismo pueden compartir una varianza que el modelo factorial no explica (dependencia local) o preguntar dos veces lo mismo.

- Qué pares y grupos de ítems están más cerca en significado, y si los ítems de un factor están más cerca entre sí que de los de los otros factores.

- Cómo coinciden dos modelos, o un archivo de modelo propio, sobre los mismos ítems.

- Con las respuestas de tus participantes: si los pares con redacción parecida tienen correlaciones residuales más altas en un modelo factorial, y qué ítems funcionan distinto entre grupos (funcionamiento diferencial de los ítems).

- Un análisis factorial exploratorio opcional de la redacción.

**Cómo funciona.** Un modelo de lenguaje convierte el texto de cada ítem en una lista de números, y el módulo compara dos ítems con el coseno de sus listas: cuanto más cerca de 1, más cerca en significado. La similitud describe la redacción, no las respuestas de nadie, y nunca dice que un ítem deba eliminarse.

**Los modelos se ejecutan en tu propia computadora.** El modelo que elijas se descarga una sola vez a una carpeta de tu computadora (se muestra abajo) y después se usa sin conexión. Los textos de tus ítems nunca salen de tu computadora, y no se necesita cuenta ni clave de API.

- El tiempo de descarga depende del tamaño del modelo (de unos 126 MB a 605 MB) y de tu conexión.

- El tiempo de cálculo depende del tamaño del modelo y de las características de tu computadora (procesador y memoria). El módulo calcula con el procesador, sin tarjeta gráfica.

- Necesitas espacio libre en disco para el modelo. Para liberarlo, borra el archivo del modelo en la carpeta que se muestra en la tabla de estado.

- **Este módulo no se puede usar en la nube (jamovi en la nube o versiones alojadas): necesita la versión de escritorio de jamovi, porque el modelo se descarga y se ejecuta en la misma computadora.**

Para continuar: escribe los textos de los ítems en el editor de la parte superior del panel, elige el modelo en «Modelo Semántico», marca «Permitir descargar el modelo», espera a que el estado diga «En caché» y pulsa «Activar cálculos».

**Cómo escribir los textos de los ítems.** Una línea por ítem. Empieza la línea con el nombre de la variable y dos puntos (A06: texto), o un punto, un paréntesis de cierre, un tabulador o un guion entre espacios (A06. texto, A06) texto): el texto queda unido a esa variable, sea cual sea el orden de las líneas. Una línea sin nombre se une por posición, la primera a la primera variable de las cajas de factores y así sucesivamente. Sin variables, cada línea es un ítem y su nombre es solo una etiqueta.

**Qué hace el botón.** «Activar cálculos» solo hace falta para ejecutar el modelo, que tarda: púlsalo la primera vez y cada vez que cambies los textos de los ítems o el modelo. Todas las demás opciones (umbral, guías, vínculo psicométrico, variable de agrupación...) actualizan los resultados por sí solas, sin volver a ejecutar el modelo, y un archivo guardado muestra sus resultados al reabrirlo.

## Acerca del modelo elegido

### multilingual-e5-small

Un modelo multilingüe pequeño para unos 100 idiomas, entrenado a partir de un codificador multilingüe compacto para recuperación de textos; sus autores advierten que en idiomas con pocos recursos puede rendir peor. Se entrenó con un prefijo antes de cada texto («query: »), que el módulo añade por ti.

**Ventajas**

- Pequeño (126 MB) y rápido: permite probar el análisis con rapidez.
- Unos 100 idiomas en un mismo espacio, así que se pueden comparar ítems en idiomas distintos.
- Entrenado para encontrar textos de significado parecido, que es lo que mide el coseno de dos ítems.

**A tener en cuenta**

- Necesita el prefijo «query: », que el módulo añade; sus autores dicen que la calidad baja sin él.
- Sus cosenos se concentran entre aproximadamente 0.7 y 1.0 (ficha del modelo), así que las diferencias entre ítems parecen pequeñas: léelas frente al resto de la matriz.
- En idiomas con pocos recursos puede rendir peor (sus autores).

### paraphrase-multilingual-MiniLM-L12-v2

Un modelo multilingüe pequeño entrenado con datos de paráfrasis, que lleva las oraciones a un espacio de 384 dimensiones; su ficha enumera unos cincuenta idiomas. Es ligero y rápido, con menos capacidad que los modelos más grandes.

**Ventajas**

- Pequeño (126 MB) y rápido.
- Entrenado con paráfrasis: reconoce oraciones que dicen lo mismo con otras palabras, algo cercano a detectar ítems redundantes.
- No necesita prefijo.

**A tener en cuenta**

- Su ficha recomienda textos de hasta 128 tokens: un ítem largo o con dos ideas puede representarse peor.
- Unos 50 idiomas, menos que los demás modelos.
- Su capacidad es menor que la de los modelos grandes, así que puede difuminar diferencias finas de significado.

### LaBSE

Un modelo independiente del idioma que lleva 109 idiomas a un mismo espacio; se construyó para emparejar oraciones con sus traducciones, así que sirve para comparar dos versiones de una escala en distintos idiomas. No necesita prefijo.

**Ventajas**

- 109 idiomas en un mismo espacio.
- Creado para emparejar oraciones con sus traducciones: la elección natural para comparar dos versiones de una escala en distintos idiomas.
- No necesita prefijo.

**A tener en cuenta**

- Más grande (489 MB) y más lento que los modelos pequeños.
- Se creó para emparejar traducciones, así que cuando compares ítems de un solo idioma contrástalo con un segundo modelo.

### bge-m3

El modelo más grande de la lista: más de 100 idiomas y textos de hasta 8192 tokens. Su ficha describe también la recuperación dispersa y multivectorial; el módulo solo usa los vectores densos. Es el más lento y el que más memoria usa.

**Ventajas**

- Más de 100 idiomas.
- La mayor capacidad de la lista, y textos de hasta 8192 tokens.
- No necesita prefijo.

**A tener en cuenta**

- La descarga más grande (605 MB), el modelo más lento y el que más memoria usa.
- Sus funciones adicionales (recuperación dispersa y multivectorial) no se usan aquí, solo sus vectores densos.

### Modelo propio

Un archivo de modelo que aportas tú. El módulo no lo eligió, no lo ha probado y no puede verificar su origen, su licencia ni su calidad: eres responsable de usar un modelo GGUF hecho para producir incrustaciones de texto.

**A tener en cuenta**

- Un modelo grande necesita mucha memoria y tiempo: el módulo calcula con el procesador, sin tarjeta gráfica, y los textos se procesan uno a uno.
- Su licencia y su origen te toca comprobarlos antes de informar o publicar resultados.
- Para repetir el análisis, conserva el mismo archivo: el registro de reproducibilidad anota su ruta, su tamaño y su SHA-256.

## Acerca de tus elecciones

Cada decisión se explica a continuación para la opción seleccionada ahora, con orientación sobre cuándo convendría otra alternativa.

Plantillas: el módulo elegía los párrafos según las opciones y llenaba las marcas %.

### Modelo: %s.

El modelo decide qué significa «similar». Los modelos de la lista leen muchos idiomas, pero se entrenaron con datos y objetivos distintos, así que dan cosenos distintos y pueden ordenar los pares de otra manera. Un modelo más pequeño es más rápido; uno más grande suele captar diferencias de significado más finas. Repite el análisis con un segundo modelo: las conclusiones que se mantienen con ambos son más seguras.

### Prefijo del texto: %s.

El módulo añade antes de cada ítem el prefijo con el que se entrenó este modelo (en los modelos multilingual-e5 es 'query: ' (Wang et al., 2024; ver referencias); los demás modelos no lo necesitan). Deja la caja vacía salvo que sepas que otro prefijo conviene a tus textos.

Fijaste tu propio prefijo, que el módulo añade antes de cada ítem en lugar del del modelo. Un modelo entrenado con prefijo, como los e5, da peores resultados sin él.

### Umbral: %s.

No hay umbral, así que el módulo lista los pares más similares y no forma grupos. No existe un umbral universal, porque el coseno depende del modelo: elige uno después de mirar la matriz.

Se listan los pares iguales o superiores al valor que fijaste y se unen en grupos. Como la escala del coseno depende del modelo, un valor que funciona con un modelo puede resultar demasiado bajo o demasiado alto con otro.

El umbral es el coseno que deja por encima el porcentaje superior de todos los pares que fijes. Un umbral relativo es más fácil de comparar entre modelos, porque depende del orden de los pares y no de la escala del coseno.

### Vínculo de los textos con las variables: %s.

Cada línea que empieza con el nombre de una variable, seguido de dos puntos, un punto, un paréntesis de cierre, un tabulador o un guion entre espacios, queda unida a esa variable, sea cual sea su posición, así que el orden de las líneas no importa.

Las líneas sin nombre toman las variables en el orden de las cajas de factores, factor por factor, así que las líneas deben seguir ese mismo orden.

Las líneas con nombre se unen por nombre; las demás toman, en orden, las variables que aún no tienen texto, en el orden de las cajas de factores.

No se colocó ninguna variable en los factores, así que cada línea es un ítem y su nombre es solo una etiqueta. No hay factores ni comparación dentro y entre factores.

### Factores: %s.

Se usa un solo factor, como en una escala no dimensional. No es posible comparar dentro y entre factores, y los pares no se marcan como dentro o entre.

Los ítems se agrupan en %d factores, tal como los colocaste. Los factores solo clasifican los pares como dentro o entre; no cambian la similitud.

### Semilla: %s.

La semilla inicia el generador aleatorio de la prueba de permutación de la comparación dentro y entre factores, de modo que los mismos datos y la misma semilla dan siempre el mismo valor p. El módulo restaura después el estado aleatorio de jamovi.

## Hallazgos clave

Plantillas: el módulo elegía los párrafos según las opciones y llenaba las marcas %.

- `intro`: Un resumen de los resultados que siguen; cada línea indica de dónde sale. Lee las secciones para ver los detalles y las razones.
- `h_findings`: Hallazgos
- `h_uncertain`: Puntos de incertidumbre
- `h_warnings`: Advertencias
- `none_findings`: No hay hallazgos que informar.
- `none_uncertain`: No se detectaron puntos de incertidumbre.
- `none_warnings`: Sin advertencias.
- `f_overview`: Se compararon %d ítems con el modelo %s: la similitud media entre ítems es %.2f, entre %.2f y %.2f.
- `f_top`: El par más similar es %s y %s (coseno %.2f).
- `f_within_yes`: Los ítems del mismo factor están algo más cerca en significado que los de factores distintos (%.2f frente a %.2f, p de permutación %s).
- `f_within_no`: No hay evidencia de que los ítems del mismo factor estén más cerca en significado que los de factores distintos (%.2f frente a %.2f, p de permutación %s).
- `f_atypical`: Ítems atípicos (baja similitud con el resto de la escala): %s.
- `f_groups`: Grupos de ítems conectados al umbral que fijaste (%d): %s.
- `f_groups_complete`: Candidatos a redundancia (todos los pares del grupo alcanzan el umbral): %s.
- `f_cutoff_cos`: El umbral es un coseno de %s: %d de los %d pares lo alcanzan (%s).
- `f_cutoff_top`: El umbral es el %s %% superior de los pares, que equivale a un coseno de %s: %d de los %d pares lo alcanzan.
- `f_cutoff_none`: No se fijó ningún umbral, así que los pares solo se ordenan por similitud: un orden siempre tiene candidatos, incluso en una buena escala, y no es evidencia de redundancia.
- `u_cutoff_all`: El umbral conserva casi todos los pares (%d de %d), así que no distingue unos de otros: súbelo.
- `u_cutoff_none`: Ningún par alcanza el umbral: bájalo para ver los pares más similares.
- `u_models`: Los dos modelos discrepan en el orden de los pares (Spearman %.2f): las conclusiones sobre pares concretos dependen del modelo.
- `u_custom`: Uno de los modelos es un archivo que aportaste tú: el módulo no lo ha probado ni ha verificado su origen, así que comprueba que sea un modelo de incrustación de texto y compara el resultado con un modelo de la lista.
- `u_warnings`: El modelo factorial produjo advertencias (ver los avisos al inicio de los resultados): lee las correlaciones residuales con cuidado.
- `f_nogroups`: Con el umbral que fijaste no hay ítems unidos.
- `f_compare_high`: Los dos modelos (%s y %s) ordenan los pares casi igual (Spearman %.2f), y %d de los %d pares más similares son los mismos.
- `f_compare_low`: Los dos modelos (%s y %s) ordenan los pares de forma distinta (Spearman %.2f), y solo %d de los %d pares más similares son los mismos, de modo que las conclusiones sobre pares concretos dependen del modelo.
- `f_resid_pos`: En tus datos, los pares de ítems con redacción más similar tienden a tener correlaciones residuales más altas (Spearman %.2f, p de permutación %s).
- `f_resid_no`: No hay evidencia en tus datos de que los pares con redacción más similar tengan correlaciones residuales más altas (Spearman %.2f, p de permutación %s).
- `f_candidates`: Pares que son a la vez similares en redacción y tienen una correlación residual de al menos %.2f (%d): %s.
- `f_nocandidates`: Ningún par es a la vez similar en redacción y tiene una correlación residual de al menos %.2f.
- `f_dif`: Ítems con un efecto DIF moderado o grande y una p ajustada significativa: %s.
- `f_sfa`: Un análisis factorial semántico con %d factores coloca %s de los ítems en el factor semántico que corresponde a su propio factor. Describe lo que reproduce la redacción por sí sola y depende del modelo.
- `f_nodif`: Ningún ítem muestra un efecto DIF moderado o grande con una p ajustada significativa.
- `u_fit`: El ajuste del modelo factorial es limitado (CFI %.2f, RMSEA %.2f), así que las correlaciones residuales también pueden reflejar un modelo mal especificado.
- `u_resid_failed`: No se pudieron calcular las correlaciones residuales (ver su tabla).
- `f_compare_same`: El modelo de comparación es el mismo que el principal, así que no hay nada que comparar.
- `u_model`: Estos números pertenecen a este modelo. Repite el análisis con otro modelo antes de sacar conclusiones sobre ítems concretos.
- `u_small`: Con menos de 10 ítems no se aplica la marca de atípico, y la z de las medias es inestable.
- `u_notest`: No fue posible la comparación dentro y entre factores: necesita al menos dos factores, cada uno con ítems.
- `w_reversed`: La similitud no es acuerdo: un ítem y su negación están muy cerca en significado, de modo que los ítems invertidos requieren un cuidado especial cuando la similitud se compara con correlaciones.

## Interpretación aplicada

Plantillas: el módulo elegía los párrafos según las opciones y llenaba las marcas %.

- `what`: Qué ocurrió. Se compararon %d ítems con el modelo %s. La similitud media entre ítems es %.2f. El par con la redacción más similar es %s y %s (%.2f), y el par con la redacción menos similar es %s y %s (%.2f).
- `why`: Por qué. El modelo mide la cercanía de significado solo a partir de la redacción. Los pares con valores altos suelen compartir el tema, la situación que describen o las mismas palabras; los de valores bajos difieren en contenido.
- `why_within_yes`: Los ítems del mismo factor están algo más cerca en significado que los de factores distintos (%.2f frente a %.2f; p de permutación %s), de modo que la redacción de los ítems refleja, hasta cierto punto, los factores propuestos.
- `why_within_no`: Los ítems del mismo factor no están claramente más cerca en significado que los de factores distintos (%.2f frente a %.2f; p de permutación %s), de modo que la redacción sola no separa los factores propuestos con este modelo.
- `means`: Qué significa. Una similitud alta entre dos ítems aumenta la posibilidad de que sus respuestas estén correlacionadas por la redacción, una forma de dependencia local (Yen, 1993; ver referencias); no demuestra que lo estén. La similitud no es acuerdo: un ítem y su negación están muy cerca en significado (Weijters y Baumgartner, 2012; ver referencias).
- `means_atypical`: Los ítems marcados como atípicos (%s) se parecen menos al resto de la escala que los demás; esto puede significar otro aspecto del constructo, otro estilo de redacción o un ítem fuera de tema, y es un motivo para leerlos, no para eliminarlos.
- `means_groups`: Los grupos de ítems conectados al umbral (%s) son conjuntos de ítems unidos por pares que lo alcanzan, no necesariamente ítems intercambiables; un grupo en el que todos los pares alcanzan el umbral es un candidato a redundancia, lo que puede inflar la consistencia interna sin aportar información sobre el rasgo (Clark y Watson, 1995; ver referencias). Decide con el contenido de los ítems.
- `psy`: Qué aportan las respuestas. Las correlaciones residuales de un modelo factorial muestran dónde las respuestas de los participantes se relacionan más allá de lo que explican los factores (dependencia local), y el funcionamiento diferencial de los ítems muestra los ítems que funcionan distinto entre grupos. Ambos se calculan con tus datos, así que, a diferencia de la similitud, sí describen las respuestas. Compáralos con los pares y grupos anteriores: los pares con redacción similar y correlación residual alta merecen una primera mirada.
- `next_`: Qué hacer ahora. Compara los pares y los grupos anteriores con tus datos: las correlaciones residuales del modelo factorial y las correlaciones ítem-resto muestran si la similitud de la redacción importa para las respuestas. Si dos ítems son casi redundantes y preguntan por el mismo aspecto, considera conservar el más claro y decide con el contenido de los ítems. Repite el análisis con un segundo modelo y confía en las conclusiones que se mantienen con ambos.

## Cómo leer cada tabla

### Qué hace este análisis

Qué hace: un modelo de lenguaje lee la redacción de cada ítem y la convierte en una lista de números (una incrustación) que sitúa el ítem en un espacio donde los textos de significado parecido quedan cerca (Reimers y Gurevych, 2019; ver referencias). El módulo compara dos ítems con el coseno de sus listas: cuanto más cerca de 1 está el coseno, más se parece el significado de las dos redacciones.

Por qué importa para la psicometría: cuando dos ítems dicen casi lo mismo, los participantes tienden a responderlos de forma parecida por la redacción y no solo por el rasgo. Eso puede inflar las correlaciones entre ítems, producir factores que solo reflejan la redacción y dejar residuos correlacionados tras ajustar un modelo factorial, una forma de dependencia local (Yen, 1993; Chen y Thissen, 1997; ver referencias).

Lo que muestra la literatura: en datos de encuestas, el solapamiento semántico de los ítems predice qué tan fuerte se correlacionan sus respuestas (Arnulf et al., 2014; Gefen y Larsen, 2017; Hommel y Arslan, 2024; ver referencias), y las incrustaciones de los textos de ítems pueden analizarse factorialmente o usarse para detectar solapamiento entre escalas (Guenole et al., 2024; Wulff y Mata, 2025; ver referencias).

Lo que no te dice: el coseno mide cercanía de significado, no acuerdo ni dirección. Un ítem y su negación están muy cerca en significado aunque los participantes los respondan en sentidos opuestos (Weijters y Baumgartner, 2012; ver referencias). Tampoco la similitud es un resultado psicométrico: describe la redacción, y que la redacción afecte a las respuestas lo pueden mostrar las correlaciones residuales y el funcionamiento diferencial de los ítems de tus datos.

Cuánto fiarse de los números: cada modelo tiene su propia escala. Los espacios de incrustación no están centrados, de modo que textos sin relación no obtienen un coseno cercano a 0 (Ethayarajh, 2019; ver referencias), y los modelos multilingual-e5 concentran sus cosenos entre aproximadamente 0.7 y 1.0, como indican sus autores en la ficha del modelo. Compara los ítems entre sí dentro de un mismo modelo, nunca valores absolutos entre modelos, y repite el análisis con un segundo modelo antes de sacar conclusiones sobre ítems concretos.

### Cómo leer el vínculo entre variables y textos

Qué muestra la tabla: qué texto se asignó a cada variable, en qué factor está la variable y cómo se hizo el vínculo. Por nombre significa que la línea del editor empezaba con el nombre de la variable seguido de dos puntos (A06: texto) o de un punto, un paréntesis de cierre, un tabulador o un guion entre espacios (A06. texto); por posición significa que la línea no tenía nombre y tomó la siguiente variable en el orden de las cajas de factores.

Por qué importa: si una línea está desplazada, cada ítem recibe la redacción de otro ítem y todo el análisis describe ítems equivocados, sin que nada más en la salida te avise. Lee esta tabla una vez en cada análisis nuevo.

Si algo no encaja, el módulo no adivina: dice qué nombres no están entre los ítems, qué ítems tienen más de un texto, cuáles no tienen ninguno o cuántos textos sobran.

### Cómo leer la matriz de similitud

Qué es cada celda: la similitud coseno entre la redacción del ítem de la fila y la del ítem de la columna. Vale 1 en la diagonal (un ítem consigo mismo) y la matriz es simétrica.

Cómo leerla: más alto significa más cerca en significado, pero la escala depende del modelo, así que lee cada valor frente al resto de la matriz y no frente a un valor de referencia fijo. Un valor de .85 no significa 85 % de acuerdo ni 85 % de significado compartido.

Los ítems de una escala suelen tratar el mismo tema, así que la mayoría de los cosenos son altos; lo informativo es qué pares destacan por encima o por debajo de los demás. El mapa de calor y el dendrograma dan una vista de toda la matriz.

Error de lectura frecuente: leer la matriz como si fuera una matriz de correlaciones de respuestas. Describe solo la redacción; las respuestas de los participantes no intervienen.

### Cómo leer el resumen de ítems

Qué es cada columna: la similitud media del ítem con todos los demás, la similitud más alta que alcanza y con qué ítem, la puntuación z de su media (a cuántas desviaciones estándar está del promedio de los ítems), el número de palabras y una marca para los ítems atípicos.

Por qué ayuda: un ítem con una media muy alta puede duplicar a los demás, y uno con una media muy baja puede estar fuera de tema o redactado de forma muy distinta al resto de la escala. Un conjunto de ítems debe cubrir el constructo sin ítems redundantes (Clark y Watson, 1995; ver referencias).

Atípico significa una z menor que -2 y solo se aplica desde 10 ítems: con menos ítems la z es inestable. Es una descripción y no una prueba, y una similitud baja no es un defecto en sí misma, porque un constructo amplio necesita ítems sobre aspectos distintos.

Error de lectura frecuente: la longitud del ítem importa. Los ítems muy cortos o muy largos pueden diferir del resto en parte por su longitud, por eso se muestra el número de palabras.

### Cómo leer los pares

Qué muestra la tabla: los pares más similares o, si fijaste un umbral, los pares iguales o superiores a él (como máximo el número que elegiste). Factores indica si los dos ítems están en el mismo factor (dentro) o en factores distintos (entre). El solapamiento de palabras es la proporción de palabras que los dos ítems tienen en común, y Palabras compartidas las lista.

Por qué ayuda: los pares de ítems muy similares son candidatos a dependencia local y redundancia, porque pueden compartir varianza que el factor no explica (Yen, 1993; Chen y Thissen, 1997; ver referencias). Un par muy similar de factores distintos es candidato a cargas cruzadas o a errores correlacionados entre factores.

El umbral lo fijas tú: no hay un valor universal, porque la escala del coseno depende del modelo. Puedes dar un valor del coseno o el porcentaje superior de todos los pares.

La cercanía léxica es una fuente conocida de correlaciones infladas (Gefen y Larsen, 2017; ver referencias): una similitud alta con mucho solapamiento de palabras apunta a palabras repetidas, mientras que una similitud alta con poco solapamiento apunta a una paráfrasis. Las palabras compartidas son una pista sobre la redacción, no una explicación de lo que hizo el modelo.

Error de lectura frecuente: un par de ítems similares no es una prueba de que sus respuestas se correlacionen. Compruébalo con tus datos, por ejemplo con las correlaciones residuales del modelo factorial.

### Cómo leer la comparación dentro y entre factores

Qué muestra la tabla: la similitud media de los pares de ítems del mismo factor y de los pares de factores distintos, su diferencia y un valor p de permutación. La última columna cuenta los pares.

Por qué ayuda: si los factores se definen por contenido, los ítems de un factor deberían estar algo más cerca en significado que los ítems de factores distintos. Si no es así, la redacción no refleja la estructura propuesta, o los factores son cercanos en contenido.

Cómo se obtiene el valor p: las etiquetas de los factores se barajan muchas veces entre los ítems y la diferencia se recalcula cada vez; el valor p es la proporción de barajados que dan una diferencia al menos tan grande como la observada (Good, 2005; ver referencias). Se usa una prueba de permutación porque los pares comparten ítems y no son independientes, de modo que una prueba ordinaria no sería válida. La semilla de las opciones hace reproducible el resultado.

Error de lectura frecuente: con muchos ítems una diferencia diminuta puede ser significativa, así que mira el tamaño de la diferencia y recuerda que depende del modelo: con otro modelo los mismos ítems pueden dar otro resultado.

La comparación necesita al menos dos factores, cada uno con ítems. Con un solo factor, como en una escala no dimensional, no hay nada que comparar.

### Cómo leer los grupos de ítems conectados al umbral

Qué muestra la tabla: grupos de ítems conectados a tu umbral. Dos ítems se unen cuando su similitud es igual o superior a él, y un grupo es un conjunto de ítems conectados por esos vínculos, de modo que los ítems que se parecen a los mismos otros terminan juntos y no solo los pares sueltos. Un grupo es un conjunto conectado, no un conjunto de ítems intercambiables: A puede estar unido a B y B a C sin que A y C se parezcan. La tabla da la similitud más baja dentro del grupo y la proporción de sus pares que alcanzan el umbral; solo un grupo en el que todos los pares lo alcanzan (proporción 1) es candidato a redundancia, a confirmar leyendo los ítems.

Por qué ayuda: un grupo candidato de tres o más ítems sugiere que una misma idea se pregunta varias veces, lo que puede inflar la consistencia interna sin aportar información sobre el rasgo (Clark y Watson, 1995; ver referencias).

El resultado depende del umbral: con un umbral bajo los vínculos se encadenan y aparece un grupo grande; sube el umbral o mira el dendrograma para ver cómo se forman los grupos. La tabla queda vacía hasta que fijes un umbral.

Error de lectura frecuente: un grupo describe la redacción; no es una recomendación de eliminar ítems. Decide con el contenido de los ítems y con los resultados psicométricos.

### Cómo leer el diagrama del modelo factorial

Qué muestra el diagrama: el modelo factorial ajustado a tus datos (el de la tabla de correlaciones residuales), dibujado como un diagrama de trayectorias: las elipses son factores, los rectángulos son ítems, las flechas llevan las cargas estandarizadas y las flechas dobles entre factores sus correlaciones (Rosseel, 2012; Kline, 2016; ver referencias). Con un factor de segundo orden, los factores cuelgan de él y llevan sus cargas; eso necesita al menos tres factores.

Los arcos discontinuos bajo los ítems son las correlaciones residuales iguales o superiores al valor que elegiste: lo que el modelo deja sin explicar entre dos ítems. El color de un arco es la similitud de la redacción del par, así que un arco grueso y oscuro es un par que los factores dejan sin explicar y cuya redacción es parecida, un candidato a dependencia local (Yen, 1993; ver referencias).

Una flecha más gruesa es una carga mayor. No hay un límite universal para una buena carga, así que compara los ítems entre sí y lee las cargas junto con el ajuste del modelo.

Error de lectura frecuente: los colores muestran la redacción, no la causa del residuo, y los residuos solo significan algo si el modelo factorial ajusta razonablemente (ver las medidas de ajuste de la tabla).

### Cómo leer el gráfico de similitud y residuos

Qué muestra el gráfico: cada par de ítems es un punto; el eje horizontal es la similitud de la redacción y el vertical la correlación residual del par en el modelo factorial. Los pares del mismo factor y los de factores distintos tienen colores distintos, la línea discontinua es la tendencia lineal, y la correlación de Spearman y el valor p de permutación son los de la tabla.

Cómo leerlo: si la redacción explica los residuos, los puntos suben hacia la derecha, y los pares de la esquina superior derecha (similares y con residuo alto) son los candidatos, nombrados en el gráfico. Una nube plana significa que, en estos datos, la similitud de la redacción dice poco de lo que los factores dejan sin explicar.

Error de lectura frecuente: unos pocos pares alejados de la tendencia pueden importar más que la correlación de todos, así que mira los pares nombrados y no solo la línea. Con pocos ítems hay pocos puntos y la tendencia es inestable.

### Cómo leer el gráfico de un modelo frente al otro

Qué muestra el gráfico: cada par de ítems es un punto; el eje horizontal es su coseno con el primer modelo y el vertical su coseno con el segundo. La línea discontinua es la tendencia lineal; la correlación de Spearman de la tabla dice qué tan bien coincide el orden de los pares.

Cómo leerlo: los puntos que suben a lo largo de una línea significan que ambos modelos ordenan los pares de forma parecida. Los pares nombrados son aquellos cuya posición más cambia entre los dos modelos: léelos con cuidado, porque su similitud depende del modelo.

Error de lectura frecuente: una escala distinta no es un desacuerdo. Un modelo cuyos cosenos son todos más altos que los del otro desplaza los puntos, pero no su orden.

### Cómo leer la red de los ítems

Qué muestra la red: cada ítem es un nodo, y los ítems cercanos en significado se ubican cerca (un mapa de dos dimensiones hecho con 1 menos el coseno, con escalamiento multidimensional clásico). Las líneas unen los pares iguales o superiores a tu umbral (o, sin umbral, el 10 % de pares más similares); cuanto más gruesa y oscura la línea, más cerca en significado. Es la forma de dibujar de los gráficos de red de EGAnet, aquí con la similitud de la redacción en lugar de correlaciones parciales de las respuestas.

El tamaño de un nodo es el coseno medio del ítem con todos los demás, así que un nodo grande está redactado como el resto de la escala y uno pequeño se aparta de ella; el color es el factor que diste al ítem. Los ítems de un mismo color que forman un grupo están redactados de forma parecida; un nodo de un color dentro del grupo de otro está redactado como el otro factor.

Con dos o más factores puedes dibujar una red con todos los ítems, una red para cada factor, o ambas; un factor necesita al menos tres ítems para tener red propia. La red de un factor muestra cómo se ordenan sus ítems entre sí, con el mismo umbral, así que un ítem que queda lejos de los demás en la red de su factor está redactado de forma distinta.

Error de lectura frecuente: las distancias del mapa son aproximadas, porque dos dimensiones no pueden contener todas las distancias entre los ítems, y los ejes no tienen significado; lee las líneas y los tamaños, no las posiciones exactas. Un conglomerado en este mapa es un conglomerado de redacción, no de respuestas.

### Cómo leer las correlaciones residuales

Qué muestran las tablas: se ajusta a las respuestas de tus datos un modelo factorial confirmatorio, con un factor por caja, y la correlación residual de un par es lo que el modelo deja sin explicar de la asociación entre los dos ítems (Rosseel, 2012; ver referencias). La primera tabla da el ajuste del modelo; la segunda, la correlación de Spearman entre la similitud de la redacción y la correlación residual de todos los pares, y cuántos pares se señalan; la tercera lista los pares con mayor correlación residual.

Por qué importa: si los factores explican toda la asociación entre los ítems, los residuos son cercanos a cero. Una correlación residual claramente superior a cero entre dos ítems es señal de dependencia local (Yen, 1993; Chen y Thissen, 1997; ver referencias), y una redacción similar es una de las razones por las que puede ocurrir. Las correlaciones residuales absolutas superiores a .10 suelen considerarse dignas de una mirada más atenta (Kline, 2016; ver referencias).

Cómo se obtiene el valor p: los ítems se barajan entre las filas y columnas de una matriz y la correlación se recalcula muchas veces (una prueba de Mantel; Mantel, 1967; ver referencias). La prueba es unilateral, porque la hipótesis es que una redacción más similar va con residuos más altos, y la semilla de las opciones la hace reproducible.

Los candidatos son pares que a la vez se parecen en redacción (iguales o por encima de tu umbral o, si no fijaste ninguno, entre el cuarto más similar de los pares) y tienen una correlación residual igual o superior al valor que elegiste. Son candidatos a mirarlos de cerca, no una prueba de que la redacción cause la dependencia: hay otras causas, como un contexto compartido o un factor omitido.

Hasta qué punto fiarse de los números: los residuos solo tienen sentido si el modelo factorial ajusta razonablemente (por ejemplo CFI y TLI cerca de .95 o más y RMSEA cerca de .06 o menos; Hu y Bentler, 1999; ver referencias). Con categorías ordenadas el módulo usa WLSMV con correlaciones policóricas, la opción habitual con pocas categorías de respuesta (Li, 2016; ver referencias); usa la opción continua solo para escalas con muchas categorías.

Error de lectura frecuente: una asociación débil o ausente no significa que la redacción sea irrelevante, y una fuerte no significa que eliminar un ítem arreglará el modelo. Decide con el contenido de los ítems.

### Cómo leer el funcionamiento diferencial de los ítems

Qué muestra la tabla: para cada ítem, si participantes de grupos distintos con el mismo nivel en el resto de la escala lo responden de forma distinta (funcionamiento diferencial del ítem, DIF). Una regresión logística ordinal compara tres modelos: el ítem sobre la puntuación del resto, luego añadiendo el grupo (DIF uniforme) y luego la interacción (DIF no uniforme); el chi-cuadrado prueba el grupo y la interacción juntos (Zumbo, 1999; Swaminathan y Rogers, 1990; ver referencias).

Tamaño del efecto: el cambio en el R² de Nagelkerke se clasifica como despreciable (A, menos de .035), moderado (B, de .035 a .07) o grande (C, más de .07), porque con muchos participantes una diferencia diminuta puede ser significativa (Jodoin y Gierl, 2001; ver referencias). Los valores p se ajustan entre los ítems con el método de Holm (Holm, 1979; ver referencias).

Por qué importa aquí: cuando la redacción de un ítem difiere entre grupos, por ejemplo en dos versiones de idioma, una diferencia entre grupos en cómo se responde puede venir de la redacción. La similitud media muestra qué tan cerca en significado está el ítem de los demás.

Error de lectura frecuente: el DIF no significa que el ítem esté sesgado en sí mismo; significa que el mismo nivel en el resto de la escala da respuestas distintas en los grupos, y la causa hay que buscarla en el contenido, la traducción o la muestra.

### Cómo leer la comparación entre modelos

Qué muestra la tabla: cuánto coinciden los dos modelos sobre los mismos ítems. La primera tabla da la correlación de Spearman entre las similitudes de todos los pares en los dos modelos y cuántos de los pares más similares de un modelo están también entre los más similares del otro. La segunda tabla da, para cada ítem, el acuerdo de sus similitudes con todos los demás ítems y su ítem más similar en cada modelo.

Por qué ayuda: cada modelo tiene su propia escala y su propio entrenamiento, así que una conclusión sobre un par o un ítem concreto es más segura cuando dos modelos coinciden (Reimers y Gurevych, 2019; ver referencias). Lo que se puede comparar entre modelos es el orden de los pares, no los valores del coseno, por eso se usa una correlación de rangos (Ethayarajh, 2019; ver referencias).

Cómo leerlo: una correlación alta, por ejemplo superior a .80, significa que los dos modelos ordenan los pares casi igual y que las conclusiones probablemente se mantienen con cualquiera de ellos. Una correlación baja significa que el resultado depende del modelo; mira los ítems con menor acuerdo antes de confiar en lo que se diga de ellos. No hay un umbral universal: depende del número de ítems y de cuánto difieran los modelos.

Error de lectura frecuente: el acuerdo entre modelos no prueba que la similitud sea correcta, pues modelos entrenados con datos parecidos pueden compartir los mismos sesgos. Solo muestra que el resultado no depende de un modelo en particular.

### Cómo leer el análisis factorial semántico

Qué muestran las tablas: un análisis factorial exploratorio de la matriz de cosenos entre los ítems, sin respuestas de nadie, hecho con el método de mínimo residuo y una rotación oblicua (oblimin) (Revelle, psych; véanse las referencias). Pregunta qué grupos de ítems separa la propia redacción, y cada ítem recibe una carga en cada factor semántico, de modo que los factores semánticos se pueden comparar con los factores que definiste.

El número de factores lo eliges tú; por omisión es el número de factores que definiste. No se aplica ninguna regla automática: las reglas de retención pensadas para respuestas no son fiables con matrices de incrustaciones (en pruebas de este módulo, un análisis paralelo con los mismos 70 ítems dio de 1 a 19 factores según el modelo y la referencia). Los valores propios se muestran solo como orientación.

La mayor parte de la varianza de una matriz de cosenos suele estar en un factor general, porque todos los ítems de una escala hablan del mismo tema, y entonces el análisis separa poco. La opción «Quitar lo que comparten todos los textos» centra la matriz sobre el ítem medio, lo que saca esa parte común para que se vean las diferencias entre grupos de ítems; en nuestras pruebas ayudó con algunos modelos y con otros no, así que compara las dos formas.

Cómo leerlo: el coeficiente de congruencia de Tucker compara el patrón de cargas de un factor semántico con los ítems de uno de tus factores; los valores cercanos a 1 indican el mismo patrón, y entre .85 y .94 una similitud aceptable (Lorenzo-Seva y ten Berge, 2006; véanse las referencias). Cada uno de tus factores se empareja con el factor semántico al que más se parece, y la proporción de ítems en el factor que coincide dice cuánto de tu estructura reproduce la redacción por sí sola.

Error de lectura frecuente: un factor semántico no es un factor psicológico, y una coincidencia baja no demuestra que tu modelo esté equivocado. Los ítems de polos opuestos, como las redacciones positiva y negativa de un mismo rasgo, se parecen en significado y pueden caer juntos, y el resultado depende del modelo, así que compáralo con otro (Arnulf et al., 2014; véanse las referencias).

### Cómo leer el mapa de calor

Qué muestra el gráfico: la matriz de similitud como colores; cuanto más oscura la celda, más cerca en significado están los dos ítems. Los colores siguen la paleta de jamovi.

Los ítems se ordenan como el dendrograma (si dejaste esa opción activada), de modo que aparecen bloques de ítems similares a lo largo de la diagonal. Un bloque oscuro es un conjunto de ítems que se parecen entre sí; una fila pálida es un ítem que se parece poco a los demás.

Error de lectura frecuente: la escala de color es relativa a esta matriz (va de la similitud más baja a la más alta encontrada), de modo que el mismo color significa un coseno distinto con otros ítems o con otro modelo.

### Cómo leer el dendrograma

Qué muestra el gráfico: un agrupamiento jerárquico de los ítems (enlace promedio sobre la distancia 1 menos el coseno; Kaufman y Rousseeuw, 1990; ver referencias). Los ítems que se unen abajo están cerca en significado, y la altura a la que se unen dos ramas es la distancia entre los dos grupos.

Cómo usarlo: corta el árbol a una altura para obtener grupos. No hay una altura correcta única; un salto entre uniones sugiere un número natural de grupos. Compara los grupos con los factores que propusiste (Murtagh y Contreras, 2012; ver referencias, para una revisión de los métodos).

Error de lectura frecuente: el orden de las hojas dentro de una rama es arbitrario, porque una rama puede girarse sin cambiar el árbol; solo las alturas y las ramas aportan información.

