# Criterios fijados de antemano para el enriquecimiento del paper

Fecha: 2026-12-07. Este archivo se commitea **antes** de ejecutar cualquiera de los análisis que describe.
Lo que se aparte de este plan se reportará en `RESULTADOS_ENRIQUECIMIENTO.md` bajo el título "Desviaciones del plan", con su motivo.

## 0. Lo que ya se vio antes de fijar el plan (declaración)

Durante el estudio de factibilidad (`FACTIBILIDAD_ENRIQUECIMIENTO.md`) ya se observó:

- Los totales agregados INDECI frente a SINADEF por año y por departamento (69 frente a 593). No se hizo ningún enlace de registros.
- Las correlaciones y los VIF de las covariables con la altitud. No dependen del desenlace.
- Una corrida exploratoria con el desenlace: quasi-Poisson sin errores de Conley, con siete covariables incluida pobreza, que dio una razón por duplicar altitud de 2.26 (y otra sin densidad, 5.24). **Esas corridas no cuentan como resultado y no se usaron para elegir variables**: la lista de variables de la sección 2 es la que fijó la autora o el autor del pedido, por razones conceptuales, y la pobreza queda fuera del modelo principal por un motivo de medición (intervalo sin estimación puntual), no por su efecto.
- No se vio ningún resultado de años de vida perdidos ni del contrafactual.

## 1. Fase 1: enlace INDECI con SINADEF

**Fuentes.** INDECI: `BD_2003-2025_EMERGENCIAS.csv`, emergencias con `PELIGRO` = "TORMENTA ELECTRICA", años 2017-2024, columna `FALLECIDOS`. SINADEF: cohorte validada de 593 muertes (`rayo_validado_nacional.rds`).

**Unidad.** La muerte. Una emergencia de INDECI con k fallecidos aporta k muertes.

**Asimetría conocida, declarada.** SINADEF trae el distrito de **domicilio** del fallecido y la fecha de **defunción**; INDECI trae el distrito y la fecha de **ocurrencia** de la emergencia. Un enlace exacto por distrito subestima la coincidencia cuando la persona murió fuera de su distrito de residencia o días después.

**Regla principal de enlace (R1).** Mismo ubigeo de 6 dígitos y |fecha SINADEF − fecha INDECI| ≤ 1 día. Dentro de cada grupo enlazado, el número de muertes coincidentes es el mínimo entre las de INDECI y las de SINADEF; el excedente de cada lado queda como "solo en" ese sistema. Si una muerte de SINADEF puede enlazarse con dos emergencias, se asigna a la de fecha más cercana y, en empate, a la anterior.

**Reglas de sensibilidad, en este orden.**
- R2: mismo distrito, ±3 días.
- R3: mismo distrito, ±7 días.
- R4: misma **provincia** (4 dígitos), ±1 día.
- R5: misma provincia, ±7 días (cota superior de coincidencia).

**Se reporta** para R1 (y en una tabla aparte para R2-R5): muertes en ambos, solo SINADEF, solo INDECI; lo mismo por año y por departamento. Las 2 muertes de SINADEF sin departamento se reportan en su propia fila. Ninguna salida contiene pares distrito-fecha.

**Captura-recaptura de dos fuentes.** Estimador de Chapman con intervalo de confianza al 95%. Se considerará **defendible como estimación** solo si se cumplen las cuatro condiciones:
1. Coincidentes bajo R1 ≥ 20.
2. La proporción de muertes de INDECI encontradas en SINADEF bajo R5 es ≥ 80% (si no, o las definiciones de caso difieren o el enlace falla, y el estimador se infla).
3. No hay heterogeneidad fuerte de la captación de INDECI: prueba de homogeneidad entre departamentos con ≥ 20 muertes en SINADEF, p ≥ 0.05, y lo mismo entre años.
4. La captación de INDECI no depende del tamaño del evento: proporción captada similar entre muertes de eventos de una víctima y de varias en SINADEF (prueba exacta de Fisher, p ≥ 0.05).

La independencia entre fuentes no se puede probar con dos fuentes; se discutirá su dirección esperada. Si falla cualquiera de las cuatro condiciones, **no se presenta un total estimado**: se reportan las frecuencias cruzadas y, como mucho, el Chapman como ejercicio rotulado "no defendible", con la condición que falló.

## 2. Fase 2: bloque de vulnerabilidad

**Presentación.** Ajuste y atenuación del gradiente altitudinal. Nunca mediación causal: no se usarán las palabras "mediación", "efecto indirecto" ni "explicado por" en sentido causal.

**Modelo.** El mismo del análisis principal: quasi-Poisson, enlace log, desenlace muertes por distrito 2017-2024, offset log(personas-año/10⁶), altitud como log(altitud media), densidad como log(max(densidad, 0.412787)). Errores estándar de Conley con núcleo de Bartlett a 250 km, con la misma función `conley_vcov` de `repo_original/scripts/06_spatial_diagnostics.R`. Razón de tasas por duplicar altitud = exp(β·ln 2), IC 95% = exp((β ± 1.96·EE)·ln 2).

**Variables de vulnerabilidad** (todas del Censo 2017, a nivel distrito):
1. % de viviendas con paredes de adobe o tapia.
2. % de viviendas con techo de material precario.
3. % de viviendas sin alumbrado eléctrico por red pública.
4. log(número de centros poblados).
5. log(tamaño medio de centro poblado).
6. % de población en centros poblados de menos de 2,000 habitantes.
7. % de población rural según la definición censal, **si se consigue** en cuadros publicados fuera del sistema interactivo. Si no se consigue, se omite y se dice.

Entran en escala original; para reportar sus coeficientes se estandarizan (razón de tasas por desviación estándar). La ocupación agropecuaria, si se consigue, entra **solo** en la sensibilidad S7. La pobreza 2018 entra **solo** en la sensibilidad S6.

**Secuencia de modelos (orden fijo).**
- M0: log(altitud).
- M1: M0 + log(densidad). Es el Modelo 2 publicado.
- M2: M1 + vivienda (variables 1 a 3).
- M3: M2 + poblamiento (variables 4 a 7). **Modelo principal del bloque.**

**Regla de colinealidad, independiente del desenlace.** Se calcula el VIF en M3. Si algún término de vulnerabilidad supera 5, se elimina uno por vez, en este orden de descarte, hasta que todos queden en 5 o menos: variable 6, luego 5, luego 4. La variable 7 (rural) no se descarta. Se reportan M3 completo y M3 depurado; el principal es el depurado.

**Muestra.** Distritos del panel (1,891) con todas las covariables. Los 17 distritos creados después del censo y cualquier distrito con dato faltante quedan fuera de la muestra principal (casos completos). M0 y M1 se reestiman en esa misma muestra para que la comparación sea entre modelos con los mismos distritos, y se muestran junto a los valores publicados en 1,891 distritos (6.81 y 4.12).

**Qué se considera atenuación.** A = 100 × (1 − β_altitud(M3) / β_altitud(M1)), sobre el coeficiente en escala log. También se reporta la atenuación de M2 respecto de M1 y la de M1 respecto de M0. Intervalo de confianza de A por bootstrap por conglomerados de provincia (196), 1,999 réplicas, semilla 20260825, percentiles 2.5 y 97.5.
- A < 10% o intervalo que incluye 0: **sin atenuación demostrable**.
- 10% ≤ A < 25%, intervalo que excluye 0: atenuación modesta.
- A ≥ 25%, intervalo que excluye 0: atenuación sustantiva.

**Qué contaría como evidencia en contra** de la lectura "exposición y vulnerabilidad estructural":
- A < 10%, o intervalo de A que incluye 0.
- Que la razón por duplicar altitud **aumente** al agregar vulnerabilidad.
- Que las variables de vulnerabilidad tengan en M3 signo contrario al esperado con intervalo de Conley que excluye 1. Signos esperados: positivo para 1, 2, 3, 4, 6 y 7; negativo para 5.
- Que ninguna variable de vulnerabilidad tenga intervalo que excluya 1.

En cualquier caso, si la razón por duplicar altitud en M3 conserva un intervalo que excluye 1, se dirá que **la vulnerabilidad medida no da cuenta del gradiente completo**.

**Análisis de sensibilidad (todos sobre M3 depurado, se reportan todos).**
- S1: anchos de banda de Conley de 100 y 500 km.
- S2: binomial negativa en lugar de quasi-Poisson.
- S3: desenlace eventos (pares distrito-fecha distintos) en lugar de muertes.
- S4: solo distritos de 2,500 m o más.
- S5: los 17 distritos nuevos incluidos, imputando a cada uno la mediana de su provincia.
- S6: M3 + pobreza monetaria 2018 (punto medio del intervalo publicado), declarada como sensibilidad.
- S7: M3 + % de población ocupada en actividades agropecuarias, si se consigue.
- S8: excluyendo Cusco y Puno, uno por vez.
- S9: paredes "no nobles" en lugar de adobe o tapia.

## 3. Fase 3: dos cálculos

**Años de vida perdidos.** Por cada muerte, esperanza de vida restante a la edad exacta de defunción según la tabla de vida de Perú por sexo. Fuente preferida: tablas de vida de la OMS (Observatorio Mundial de la Salud) para Perú, año 2019, por ser el último anterior a la pandemia; si no están accesibles, tablas del INEI, y se declara. Interpolación lineal de e(x) dentro de cada grupo de edad. Sin descuento ni ponderación por edad. Muertes sin edad o sin sexo: se excluyen y se cuentan. Se reporta total, media por muerte, y por estrato altitudinal (los cinco del paper): años perdidos y tasa por millón de personas-año. Sensibilidad: tabla de vida de ambos sexos combinados.

**Contrafactual.** Muertes evitables en distritos sobre 3,500 m = observadas − personas-año del estrato × tasa de referencia. Dos referencias, ambas reportadas: (a) la **tasa nacional** (todas las muertes geocodificadas sobre todas las personas-año), que es la pedida y la principal; (b) la tasa del resto del país (bajo 3,500 m). Intervalo al 95% tratando las observadas como Poisson (exacto) y la referencia como fija. Se reporta también como fracción de las muertes del estrato y del total nacional. Se presenta como magnitud descriptiva, no como efecto de una intervención.

## 4. Fase 4: informe y auditoría

`RESULTADOS_ENRIQUECIMIENTO.md` con todo lo anterior, incluidos los resultados nulos o contrarios. Un script de auditoría comprobará cada cifra del informe contra las tablas CSV generadas por los scripts, con la misma lógica que `verificar_cifras.py` (tolerancia de media unidad del último dígito). No se modifica `MANUSCRITO_SUSTAINABILITY_v1.md` ni `repo_original/`.
