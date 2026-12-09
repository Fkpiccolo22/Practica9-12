# Parte 3 — Ejercicio 3.4: Consultas Analíticas sobre el Almacén de Datos (`Data Warehouse CDMX`)

## 1. Consulta 1: Ranking de alcaldías por consumo total y participación en la CDMX

Agrupa la tabla de hechos `fact_consumo_agua` por la dimensión geográfica `dim_ubicacion` (`alcaldia`), desglosa el consumo por tipo de uso (doméstico, no doméstico y mixto) y aplica dos funciones de ventana: `SUM(...) OVER ()` para calcular la participación porcentual de cada alcaldía respecto al total de la Ciudad de México, y `RANK() OVER (ORDER BY SUM(f.consumo_total) DESC)` para clasificarlas.

```sql
SELECT
    u.alcaldia,
    COUNT(DISTINCT u.colonia) AS total_colonias,
    ROUND(SUM(f.consumo_total), 2) AS consumo_total_m3,
    ROUND(SUM(f.consumo_total_dom), 2) AS consumo_domestico_m3,
    ROUND(SUM(f.consumo_total_no_dom), 2) AS consumo_no_domestico_m3,
    ROUND(SUM(f.consumo_total_mixto), 2) AS consumo_mixto_m3,
    ROUND(
        100.0 * SUM(f.consumo_total) / NULLIF(SUM(SUM(f.consumo_total)) OVER (), 0),
        2
    ) AS porcentaje_cdmx,
    RANK() OVER (ORDER BY SUM(f.consumo_total) DESC) AS ranking_consumo
FROM fact_consumo_agua f
JOIN dim_ubicacion u ON f.id_ubicacion = u.id_ubicacion
GROUP BY u.alcaldia
ORDER BY ranking_consumo;
```

### Resultados obtenidos

| Ranking | Alcaldía | Colonias | Consumo Total ($\text{m}^3$) | Doméstico ($\text{m}^3$) | No Doméstico ($\text{m}^3$) | Mixto ($\text{m}^3$) | % CDMX |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | CUAUHTEMOC | 59 | 18,401,765.79 | 10,207,690.56 | 5,979,812.39 | 2,214,262.43 | 15.29% |
| 2 | MIGUEL HIDALGO | 87 | 14,490,397.15 | 8,640,462.96 | 4,687,309.46 | 1,162,625.38 | 12.04% |
| 3 | BENITO JUAREZ | 64 | 13,780,118.64 | 9,894,930.86 | 2,815,269.57 | 1,069,917.90 | 11.45% |
| 4 | GUSTAVO A. MADERO | 202 | 13,480,100.57 | 9,196,449.15 | 2,740,658.66 | 1,542,992.79 | 11.20% |
| 5 | ALVARO OBREGON | 193 | 9,608,545.20 | 6,590,161.41 | 2,492,906.66 | 525,476.88 | 7.98% |
| 6 | AZCAPOTZALCO | 103 | 8,969,567.32 | 6,153,754.56 | 1,897,004.54 | 918,808.67 | 7.45% |
| 7 | IZTAPALAPA | 244 | 8,313,477.95 | 5,263,027.24 | 2,213,097.79 | 837,352.80 | 6.91% |
| 8 | COYOACAN | 136 | 7,687,908.29 | 5,128,303.19 | 2,209,569.07 | 350,036.32 | 6.39% |
| 9 | VENUSTIANO CARRANZA | 76 | 7,169,204.79 | 5,007,007.89 | 1,286,678.39 | 875,518.47 | 5.96% |
| 10 | IZTACALCO | 55 | 6,260,630.65 | 4,663,497.74 | 909,975.23 | 687,157.63 | 5.20% |
| 11 | TLALPAN | 131 | 4,969,014.65 | 2,843,122.03 | 1,948,612.46 | 177,280.25 | 4.13% |
| 12 | CUAJIMALPA DE MORELOS | 34 | 2,945,010.61 | 2,064,264.12 | 733,614.84 | 147,131.73 | 2.45% |
| 13 | XOCHIMILCO | 69 | 2,034,878.27 | 1,304,112.51 | 492,263.07 | 238,502.55 | 1.69% |
| 14 | LA MAGDALENA CONTRERAS | 42 | 1,271,477.56 | 844,966.48 | 361,492.28 | 65,018.72 | 1.06% |
| 15 | TLAHUAC | 47 | 829,636.01 | 583,022.20 | 159,846.92 | 86,766.91 | 0.69% |
| 16 | MILPA ALTA | 11 | 145,411.88 | 69,125.04 | 46,693.70 | 29,593.14 | 0.12% |


![Resultado Consulta 1 - Ranking por alcaldía](Cap_Consultas4/C1.jpeg)

---

## 2. Consulta 2: Evolución temporal, acumulado por alcaldía y variables climáticas

Cruza la tabla de hechos de consumo (`fact_consumo_agua`) con las dimensiones `dim_ubicacion` y `dim_tiempo` (`anio`, `bimestre`) y la tabla de hechos climáticos (`fact_clima`). Utiliza la función de ventana `SUM(SUM(f.consumo_total)) OVER (PARTITION BY u.alcaldia ORDER BY t.anio, t.bimestre ...)` para calcular el consumo acumulado progresivo por alcaldía a lo largo de los bimestres registrados de 2019.

```sql
SELECT
    u.alcaldia,
    t.anio,
    t.bimestre,
    ROUND(SUM(f.consumo_total), 2) AS consumo_bimestral_m3,
    ROUND(
        SUM(SUM(f.consumo_total)) OVER (
            PARTITION BY u.alcaldia
            ORDER BY t.anio, t.bimestre
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS consumo_acumulado_alcaldia_m3,
    ROUND(AVG(c.temp_maxima), 2) AS temp_max_promedio_c,
    ROUND(SUM(c.lluvia_total), 2) AS lluvia_acumulada_mm
FROM fact_consumo_agua f
JOIN dim_ubicacion u ON f.id_ubicacion = u.id_ubicacion
JOIN dim_tiempo t ON f.id_tiempo = t.id_tiempo
LEFT JOIN fact_clima c ON f.id_tiempo = c.id_tiempo
GROUP BY u.alcaldia, t.anio, t.bimestre
ORDER BY u.alcaldia, t.anio, t.bimestre;
```

### Resultados obtenidos (muestra de alcaldías líderes y contraste)

| Alcaldía | Año | Bimestre | Consumo Bimestral ($\text{m}^3$) | Consumo Acumulado Alcaldía ($\text{m}^3$) | Temp. Máx. Promedio ($^\circ\text{C}$) | Lluvia Acumulada ($\text{mm}$) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| ALVARO OBREGON | 2019 | 1 | 2,927,463.79 | 2,927,463.79 | 27.40 | 0.00 |
| ALVARO OBREGON | 2019 | 2 | 3,382,510.95 | 6,309,974.74 | 27.60 | 28,787.20 |
| ALVARO OBREGON | 2019 | 3 | 3,298,570.46 | 9,608,545.20 | 20.80 | 14,310.40 |
| BENITO JUAREZ | 2019 | 1 | 4,416,820.03 | 4,416,820.03 | 27.40 | 0.00 |
| BENITO JUAREZ | 2019 | 2 | 4,645,272.84 | 9,062,092.87 | 27.60 | 42,265.60 |
| BENITO JUAREZ | 2019 | 3 | 4,718,025.77 | 13,780,118.64 | 20.80 | 21,091.20 |
| CUAUHTEMOC | 2019 | 1 | 5,809,982.26 | 5,809,982.26 | 27.40 | 0.00 |
| CUAUHTEMOC | 2019 | 2 | 6,339,135.50 | 12,149,117.76 | 27.60 | 51,313.60 |
| CUAUHTEMOC | 2019 | 3 | 6,252,648.03 | 18,401,765.79 | 20.80 | 25,344.80 |
| MILPA ALTA | 2019 | 1 | 47,583.27 | 47,583.27 | 27.40 | 0.00 |
| MILPA ALTA | 2019 | 2 | 49,284.61 | 96,867.88 | 27.60 | 3,993.60 |
| MILPA ALTA | 2019 | 3 | 48,544.00 | 145,411.88 | 20.80 | 1,976.00 |

*(El conjunto completo devuelve 48 filas correspondientes a los 3 bimestres de 2019 para las 16 alcaldías, verificando que el acumulado del bimestre 3 coincide exactamente con el total anual por alcaldía de la Consulta 1).*


![Resultado Consulta 2 - Acumulado bimestral y clima](Cap_Consultas4/C2.jpeg)`

---

## 3. Consulta 3: Consumo, facturación y subsidios por Índice de Desarrollo Social y rango tarifario

Agrupa por las dimensiones socioeconómica (`dim_indice_des`) y tarifaria (`dim_tarifa_agua`), empleando `SUM(...) OVER (PARTITION BY d.indice_des)` para determinar la proporción del subsidio dentro de cada estrato de desarrollo y `DENSE_RANK() OVER (ORDER BY SUM(f.monto_subsidio_pesos) DESC)` para jerarquizar los segmentos por monto subsidiado.

```sql
SELECT
    d.indice_des AS nivel_desarrollo,
    ta.id_tarifa,
    ta.rango_m3_min || ' - ' || ta.rango_m3_max AS rango_tarifa_m3,
    ta.porcentaje_subsidio,
    COUNT(*) AS registros_medicion,
    ROUND(AVG(f.consumo_prom_dom), 2) AS consumo_prom_domestico_m3,
    ROUND(SUM(f.monto_facturado_estimado), 2) AS total_facturado_pesos,
    ROUND(SUM(f.monto_subsidio_pesos), 2) AS total_subsidio_pesos,
    ROUND(
        100.0 * SUM(f.monto_subsidio_pesos)
        / NULLIF(SUM(SUM(f.monto_subsidio_pesos)) OVER (PARTITION BY d.indice_des), 0),
        2
    ) AS pct_subsidio_en_estrato,
    DENSE_RANK() OVER (ORDER BY SUM(f.monto_subsidio_pesos) DESC) AS ranking_subsidio
FROM fact_consumo_agua f
JOIN dim_indice_des d ON f.id_indice_des = d.id_indice_des
JOIN dim_tarifa_agua ta ON f.id_tarifa = ta.id_tarifa
GROUP BY
    d.indice_des,
    ta.id_tarifa,
    ta.rango_m3_min,
    ta.rango_m3_max,
    ta.porcentaje_subsidio
ORDER BY total_subsidio_pesos DESC;
```

### Resultados obtenidos

| Ranking | Nivel Desarrollo | ID Tarifa | Rango ($\text{m}^3$) | % Subsidio | Registros | Consumo Prom. Dom. ($\text{m}^3$) | Total Facturado ($\$$) | Total Subsidio ($\$$) | % en Estrato |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | BAJO | 8 | 20.01 - 50.00 | 40.00% | 26,929 | 30.96 | 723,379,713.90 | 482,253,143.34 | 99.97% |
| 2 | ALTO | 8 | 20.01 - 50.00 | 40.00% | 15,284 | 35.47 | 570,541,903.23 | 380,361,269.32 | 100.00% |
| 3 | POPULAR | 8 | 20.01 - 50.00 | 40.00% | 14,084 | 26.26 | 504,581,246.93 | 336,387,498.50 | 99.96% |
| 4 | MEDIO | 8 | 20.01 - 50.00 | 40.00% | 9,264 | 28.36 | 223,056,913.74 | 148,704,609.26 | 99.98% |
| 5 | BAJO | 7 | 0.00 - 20.00 | 75.00% | 2,235 | 0.55 | 46,476.14 | 139,426.53 | 0.03% |
| 6 | POPULAR | 7 | 0.00 - 20.00 | 75.00% | 2,395 | 0.38 | 39,943.66 | 119,829.72 | 0.04% |
| 7 | MEDIO | 7 | 0.00 - 20.00 | 75.00% | 484 | 1.14 | 10,257.76 | 30,773.05 | 0.02% |
| 8 | ALTO | 7 | 0.00 - 20.00 | 75.00% | 211 | 1.55 | 4,872.90 | 14,618.47 | 0.00% |


![Resultado Consulta 3 - Facturación y subsidios por estrato](Cap_Consultas4/C3.jpeg)

---

## 4. Comparación con el tablero del sistema y explicación de diferencias

Al contrastar los resultados directos del motor SQL (`Data Warehouse CDMX`) contra los indicadores visualizados en el tablero del proyecto, se observan las siguientes coincidencias y diferencias técnicas:

1. **Coincidencia en distribución geográfica y líderes de consumo (Consulta 1):**
   * Tanto en las consultas SQL directas como en el tablero del sistema, **Cuauhtémoc** ($18.40\text{ millones de m}^3$, $15.29\%$), **Miguel Hidalgo** ($14.49\text{ millones de m}^3$, $12.04\%$), **Benito Juárez** ($13.78\text{ millones de m}^3$, $11.45\%$) y **Gustavo A. Madero** ($13.48\text{ millones de m}^3$, $11.20\%$) encabezan el consumo total de agua en la CDMX, mientras que **Milpa Alta** ($0.12\%$) y **Tláhuac** ($0.69\%$) presentan los menores volúmenes.
   * **Diferencia de presentación/redondeo:** En el tablero web las cifras suelen mostrarse abreviadas en millones de $\text{m}^3$ (con 1 o 2 decimales) o filtradas por un bimestre/colonia específica, mientras que la consulta SQL agrega la totalidad de los registros históricos cargados ($120,357,145.67\text{ m}^3$ acumulados en los 3 bimestres de 2019) con precisión exacta de dos decimales.

2. **Estacionalidad bimestral y efecto de la unión en variables climáticas (Consulta 2):**
   * En el comportamiento temporal del consumo, todas las alcaldías reflejan un incremento marcado del **bimestre 1** (temporada seca/invernal, lluvia $0.00\text{ mm}$) al **bimestre 2** (temporada cálida previa a lluvias, temperatura máxima promedio de $27.60^\circ\text{C}$), estabilizándose ligeramente en el **bimestre 3** al descender la temperatura máxima promedio a $20.80^\circ\text{C}$.
   * **Diferencia por granularidad en `fact_clima`:** Mientras que el tablero consulta las series climáticas de forma independiente por fecha (`id_tiempo`), en la Consulta 2 el cruce `fact_consumo_agua LEFT JOIN fact_clima ON f.id_tiempo = c.id_tiempo` repite el valor de `lluvia_total` del bimestre por cada colonia medida en esa alcaldía. Por ello, `lluvia_acumulada_mm` en la tabla SQL refleja una suma ponderada por número de colonias/mediciones (por ejemplo, Iztapalapa con 244 colonias suma $72,904.00\text{ mm}$ frente a Milpa Alta con 11 colonias que suma $3,993.60\text{ mm}$), a diferencia de la precipitación puntual en milímetros que reporta la gráfica climática del tablero.

3. **Concentración de subsidios y facturación por estrato social (Consulta 3):**
   * El tablero y la consulta SQL coinciden en que el estrato **BAJO** concentra el mayor volumen de mediciones ($29,164$ registros totales) y el mayor monto absoluto subsidiado ($\$482.39\text{ millones de pesos}$), seguido por el estrato **ALTO** ($\$380.38\text{ millones}$) debido a su mayor consumo promedio doméstico ($35.47\text{ m}^3$).
   * **Diferencia por aplicación de tarifa:** Aunque la tarifa 7 (`0.00 - 20.00 m³`) otorga un $75\%$ de subsidio frente al $40\%$ de la tarifa 8 (`20.01 - 50.00 m³`), más del $99.96\%$ del monto económico subsidiado en todos los estratos proviene de la tarifa 8, ya que el consumo bimestral promedio de las colonias supera los $26\text{ m}^3$ y cae mayoritariamente dentro del segundo rango tarifario.