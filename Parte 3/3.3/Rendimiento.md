# Parte 3 — Ejercicio 3.3: Análisis de Rendimiento e Índices

## 1. Preparación de la tabla de prueba ($\ge 100,000$ renglones)

Para evaluar el comportamiento de los índices en PostgreSQL sobre el dominio del supermercado, se creó la tabla `incluir_rendimiento` (basada en la entidad `incluir` y vinculada a los códigos de barra reales de `productos`) y se pobló inicialmente con **120,000 renglones** mediante `generate_series`, ejecutando `ANALYZE` para actualizar las estadísticas del planificador.

```sql
CREATE TABLE incluir_rendimiento (
    id_linea SERIAL PRIMARY KEY,
    ticket VARCHAR(20) NOT NULL,
    cod_barra VARCHAR(50) NOT NULL,
    cantidad INTEGER NOT NULL
);

WITH prod_ordenados AS (
    SELECT cod_barra,
           ROW_NUMBER() OVER (ORDER BY cod_barra) AS rn,
           COUNT(*) OVER () AS total_prod
    FROM productos
    WHERE cod_barra IS NOT NULL
)
INSERT INTO incluir_rendimiento (ticket, cod_barra, cantidad)
SELECT
    'TCK-' || LPAD(((g - 1) % 30000 + 1)::text, 6, '0') AS ticket,
    p.cod_barra,
    ((g - 1) % 5 + 1) AS cantidad
FROM generate_series(1, 120000) AS g
JOIN prod_ordenados p
    ON p.rn = ((g - 1) % GREATEST(p.total_prod, 1)) + 1;

ANALYZE incluir_rendimiento;
```

* **Total de renglones iniciales:** `120,000` (tiempo de creación e inserción inicial: `5 s 930 ms`).

![Creación y conteo de 120,000 filas](Cap_Consultas3/C1.jpeg)

### Selección del parámetro de búsqueda

Se consultaron los primeros registros de `productos` para tomar un código de barra real existente (`750100000001`, correspondiente a `Articulo_1`):

```sql
SELECT cod_barra, nombre
FROM productos
LIMIT 5;
```

![Muestra de productos](Cap_Consultas3/C2.jpeg)

---

## 2. Consulta evaluada y medición ANTES del índice (`EXPLAIN ANALYZE`)

Se midió una búsqueda puntual por el código de barra seleccionado (`750100000001`) sin ningún índice secundario sobre `cod_barra`:

```sql
EXPLAIN ANALYZE
SELECT id_linea, ticket, cod_barra, cantidad
FROM incluir_rendimiento
WHERE cod_barra = '750100000001';
```

* **Operador utilizado:** `Seq Scan on incluir_rendimiento`
* **Detalles del plan:** PostgreSQL tuvo que leer secuencialmente las 120,000 filas (`Buffers: shared hit=883`), descartando `119,760` filas mediante filtro (`Rows Removed by Filter: 119760`) para devolver `240` renglones.
* **Planning Time:** `0.328 ms`
* **Execution Time:** **`20.913 ms`**

![EXPLAIN ANALYZE sin índice](Cap_Consultas3/C3.jpeg)

---

## 3. Creación del índice y medición DESPUÉS (`CREATE INDEX` + `ANALYZE`)

Se creó un índice B-Tree estándar sobre la columna `cod_barra` y se actualizaron las estadísticas con `ANALYZE`:

```sql
CREATE INDEX idx_incluir_rend_cod_barra ON incluir_rendimiento (cod_barra);
ANALYZE incluir_rendimiento;

EXPLAIN ANALYZE
SELECT id_linea, ticket, cod_barra, cantidad
FROM incluir_rendimiento
WHERE cod_barra = '750100000001';
```

* **Cambio de operador:** El planificador abandonó el recorrido secuencial (`Seq Scan`) y adoptó una estrategia en dos fases: **`Bitmap Index Scan on idx_incluir_rend_cod_barra`** (localizando los 240 apuntadores en apenas `0.364 ms`) seguida de **`Bitmap Heap Scan on incluir_rendimiento`** (leyendo únicamente `240` bloques exactos en lugar de los `883` bloques completos de la tabla).
* **Planning Time:** `0.928 ms`
* **Execution Time:** **`2.266 ms`**

![EXPLAIN ANALYZE con índice](Cap_Consultas3/C4.jpeg)

---

## 4. Comparativa y factor de mejora

| Métrica | Sin índice (`Seq Scan`) | Con índice (`Bitmap Index + Heap Scan`) | Diferencia / Mejora |
| :--- | :--- | :--- | :--- |
| **Operador principal** | `Seq Scan` | `Bitmap Heap Scan` + `Bitmap Index Scan` | Cambio de escaneo completo a acceso indexado |
| **Bloques leídos (`Buffers`)** | `883` bloques | `242` bloques (`240` heap + `2` índice) | $-72.6\%$ de lecturas de página |
| **Planning Time** | `0.328 ms` | `0.928 ms` | $+0.600\text{ ms}$ (evaluación del índice) |
| **Execution Time** | `20.913 ms` | `2.266 ms` | $-89.16\%$ ($-18.647\text{ ms}$) |

* **Factor de mejora en ejecución:**

$$\text{Factor de mejora} = \frac{20.913\text{ ms}}{2.266\text{ ms}} \approx \mathbf{9.23\times}$$

---

## 5. Consulta que NO utiliza el índice y explicación

Se ejecutó una consulta aplicando la función `LOWER()` sobre la columna indexada:

```sql
EXPLAIN ANALYZE
SELECT id_linea, ticket, cod_barra, cantidad
FROM incluir_rendimiento
WHERE LOWER(cod_barra) = LOWER('TU_COD_BARRA');
```

* **Operador utilizado:** `Seq Scan on incluir_rendimiento`
* **Execution Time:** **`168.726 ms`** (*Planning Time:* `26.634 ms`)
* **¿Por qué no usa el índice?:** El índice `idx_incluir_rend_cod_barra` es un árbol B-Tree construido sobre los valores exactos sin transformar de `cod_barra`. Al envolver la columna en una función (`LOWER(cod_barra)`), la condición deja de ser *sargable* (*Search ARGument ABLE*): el motor no puede navegar directamente por las claves ordenadas del árbol y se ve obligado a evaluar la función fila por fila recorriendo toda la tabla (`Seq Scan`), degradando el tiempo de ejecución a `168.726 ms` (más de $74\times$ más lento que la consulta indexada). *(Para que usara índice en ese caso se requeriría un índice funcional `CREATE INDEX ... ON incluir_rendimiento (LOWER(cod_barra))`)*.

![EXPLAIN ANALYZE sin uso de índice](Cap_Consultas3/C5.jpeg)

---

## 6. Tamaño del índice y costo en inserción masiva (`INSERT`)

### Tamaño en disco de la tabla y del índice

```sql
SELECT
    pg_size_pretty(pg_relation_size('incluir_rendimiento')) AS tamano_tabla,
    pg_size_pretty(pg_relation_size('idx_incluir_rend_cod_barra')) AS tamano_indice;
```

* **Tamaño de la tabla (`incluir_rendimiento`):** `7064 kB`
* **Tamaño del índice (`idx_incluir_rend_cod_barra`):** `912 kB` (representa aproximadamente el $12.9\%$ del espacio ocupado por la tabla base).

![Tamaño de tabla e índice](Cap_Consultas3/C6.jpeg)

### Tiempo de `INSERT` masivo con el índice activo

Se insertaron **25,000 renglones adicionales** con el índice ya creado:

```sql
INSERT INTO incluir_rendimiento (ticket, cod_barra, cantidad)
SELECT
    'TCK-M-' || LPAD(g::text, 6, '0'),
    'TU_COD_BARRA',
    (g % 4) + 1
FROM generate_series(1, 25000) AS g;
```

* **Filas insertadas:** `25,000` (llevando la tabla a `145,000` renglones).
* **Tiempo total de ejecución:** **`466 ms`** (`0.466 segundos`).
* **Análisis del impacto:** Aunque el índice acelera las lecturas en un factor de $9.23\times$, introduce un costo adicional en espacio en disco (`912 kB`) y penaliza las operaciones de escritura (`INSERT`, `UPDATE`, `DELETE`), ya que PostgreSQL debe insertar cada nuevo registro tanto en el *heap* de la tabla como mantener balanceada la estructura del árbol B-Tree.

![INSERT masivo con índice activo](Cap_Consultas3/C7.jpeg)