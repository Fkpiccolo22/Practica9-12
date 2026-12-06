# Parte 3 — Ejercicio 3.1: Consultas en SQL


## 1. Proyección, duplicados y orden

### Consulta 1 (1.1)
* **Pregunta:** ¿Cuáles son las combinaciones distintas de categoría y marca registradas en el catálogo de productos, ordenadas por categoría y luego por marca?
* **Archivo SQL:** `consultas/01_distinct_orden.sql`
* **Sentencia SQL:**
```sql
SELECT DISTINCT id_categoria, marca
FROM productos
ORDER BY id_categoria ASC, marca ASC;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C1.jpeg)
* **Verificación:** Se comprobó que no existan pares repetidos comparando contra el conteo de combinaciones únicas en la tabla `productos`.

### Consulta 2 (1.2)
* **Pregunta:** ¿Cómo se listan las personas registradas ordenadas por apellido paterno, apellido materno y primer nombre?
* **Archivo SQL:** `consultas/02_proyeccion_orden.sql`
* **Sentencia SQL:**
```sql
SELECT id_persona, apellidopaterno, apellidomaterno, primernombre
FROM persona
ORDER BY apellidopaterno ASC NULLS LAST,
         apellidomaterno ASC NULLS LAST,
         primernombre ASC;
```
* **Resultado y número de filas:** ![Consulta 2](Cap_Consultas/C2.jpeg)
* **Verificación:** El total de filas coincide con `SELECT COUNT(*) FROM persona` y el orden alfabético respeta los tres niveles solicitados dejando los `NULL` al final.

---

## 2. Condiciones

### Consulta 3 (2.1)
* **Pregunta:** ¿Qué productos pertenecen a las categorías `CAT-01` o `CAT-02` y contienen la palabra `leche` sin importar mayúsculas o acentos?
* **Archivo SQL:** `consultas/03_like_in.sql`
* **Sentencia SQL:**
```sql
SELECT id_producto, nombre, precio_unitario, id_categoria
FROM productos
WHERE id_categoria IN ('CAT-01', 'CAT-02')
  AND nombre ILIKE '%leche%';
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C3.jpeg)
* **Verificación:** Se verificó que cada fila devuelta cumpla simultáneamente con pertenecer a `CAT-01` o `CAT-02` y contener la subcadena `leche`.

### Consulta 4 (2.2)
* **Pregunta:** ¿Qué personas con `id_persona` entre 1 y 100 no tienen registrado segundo nombre (`NULL`)?
* **Archivo SQL:** `consultas/04_between_null.sql`
* **Sentencia SQL:**
```sql
SELECT identificador, primernombre, segundonombre, apellidopaterno
FROM persona
WHERE identificador::integer BETWEEN 1 AND 100
  AND segundonombre IS NULL;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C4.jpeg)
* **Verificación:** Se comprobó que todos los registros resultantes tengan `segundonombre` vacío (`NULL`) y su identificador dentro del rango $[1, 100]$.

### Consulta 5 (2.3)
* **Pregunta:** ¿Qué productos tienen precio unitario entre 20 y 150 mostrando un texto por defecto cuando `marca` venga en `NULL`?
* **Archivo SQL:** `consultas/05_between_coalesce.sql`
* **Sentencia SQL:**
```sql
SELECT id_producto,
       nombre,
       COALESCE(marca, 'Sin marca') AS marca_limpia,
       precio_unitario
FROM productos
WHERE precio_unitario BETWEEN 20 AND 150;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C5.jpeg)
* **Verificación:** Se validó que todos los precios estén en $[20, 150]$ y que ningún valor de `marca_limpia` aparezca como `NULL`.

---

## 3. Funciones agregadas

### Consulta 6 (3.1)
* **Pregunta:** ¿Cuál es el total de productos, cuántos tienen marca registrada y cuáles son el precio mínimo, máximo y promedio?
* **Archivo SQL:** `consultas/06_agregados_productos.sql`
* **Sentencia SQL:**
```sql
SELECT COUNT(*) AS total_productos,
       COUNT(marca) AS productos_con_marca,
       MIN(precio_unitario) AS precio_minimo,
       MAX(precio_unitario) AS precio_maximo,
       ROUND(AVG(precio_unitario)::numeric, 2) AS precio_promedio
FROM productos;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C6.jpeg)
* **Verificación:** `COUNT(*)` cuenta todas las filas mientras `COUNT(marca)` excluye los `NULL`, confirmando la diferencia de registros sin marca.

### Consulta 7 (3.2)
* **Pregunta:** ¿Cuántas personas están registradas en total, cuántas tienen segundo nombre y apellido materno no nulos, y cuáles son el menor y mayor identificador registrados?
* **Archivo SQL:** `consultas/07_agregados_persona_null.sql`
* **Sentencia SQL:**
```sql
SELECT COUNT(*) AS total_personas,
       COUNT(segundonombre) AS con_segundo_nombre,
       COUNT(apellidomaterno) AS con_apellido_materno,
       MIN(identificador) AS menor_identificador,
       MAX(identificador) AS mayor_identificador
FROM persona;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C7.jpeg)
* **Verificación:** Se contrastó `COUNT(*)` frente a los conteos por columna opcional para confirmar que las funciones agregadas ignoran los valores `NULL`.

---

## 4. Agrupación

### Consulta 8 (4.1)
* **Pregunta:** ¿Qué categorías tienen 2 o más productos y cuál es su precio promedio?
* **Archivo SQL:** `consultas/08_group_having_categorias.sql`
* **Sentencia SQL:**
```sql
SELECT id_categoria,
       COUNT(*) AS total_productos,
       ROUND(AVG(precio_unitario)::numeric, 2) AS precio_promedio
FROM productos
GROUP BY id_categoria
HAVING COUNT(*) >= 2
ORDER BY total_productos DESC;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C8.jpeg)
* **Verificación:** Todos los grupos mostrados tienen `total_productos >= 2`; `HAVING` filtra los grupos ya agregados, a diferencia de `WHERE` que filtra filas individuales antes de agrupar.

### Consulta 9 (4.2)
* **Pregunta:** ¿Qué tickets incluyen 2 o más códigos de barra distintos en la tabla `incluir`?
* **Archivo SQL:** `consultas/09_group_having_tickets.sql`
* **Sentencia SQL:**
```sql
SELECT ticket,
       COUNT(DISTINCT cod_barra) AS total_codigos_distintos,
       COUNT(*) AS total_registros
FROM incluir
GROUP BY ticket
HAVING COUNT(DISTINCT cod_barra) >= 2
ORDER BY total_codigos_distintos DESC, ticket;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C9.jpeg)
* **Verificación:** Se comprobó en `incluir` que cada ticket devuelto tiene al menos dos códigos de barra diferentes.

### Consulta 10 (4.3)
* **Pregunta:** Considerando únicamente los registros con `cod_barra` no nulo, ¿qué códigos de barra aparecen en al menos 2 tickets distintos?
* **Archivo SQL:** `consultas/10_where_group_having_codigos.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra,
       COUNT(DISTINCT ticket) AS total_tickets,
       COUNT(*) AS total_apariciones
FROM incluir
WHERE cod_barra IS NOT NULL
GROUP BY cod_barra
HAVING COUNT(DISTINCT ticket) >= 2
ORDER BY total_tickets DESC, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C10.jpeg)
* **Verificación:** `WHERE` descarta registros sin `cod_barra` antes de agrupar y `HAVING` conserva únicamente los grupos con `total_tickets >= 2`.

---

## 5. Reunión

### Consulta 11 (5.1)
* **Pregunta:** ¿Qué productos han sido incluidos en al menos un ticket de venta, mostrando el ticket, el código de barra, el nombre y el precio del producto?
* **Archivo SQL:** `consultas/11_inner_join_productos_incluir.sql`
* **Sentencia SQL:**
```sql
SELECT i.ticket,
       p.cod_barra,
       p.nombre AS producto,
       p.precio
FROM productos p
INNER JOIN incluir i
    ON p.cod_barra = i.cod_barra
ORDER BY i.ticket, p.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C11.jpeg)
* **Verificación:** El número de filas coincide con los registros de `incluir` cuyo `cod_barra` existe en `productos`.
* **Nota de reunión (`JOIN`):** Esta reunión interna (`INNER JOIN`) omite los productos que nunca han aparecido en ningún ticket; una reunión externa (`LEFT JOIN` desde `productos`) conservaría esos productos con `ticket = NULL`.

### Consulta 12 (5.2)
* **Pregunta:** ¿Cuántas veces aparece cada producto del catálogo en la tabla `incluir`, incluyendo los productos que nunca se han registrado en ningún ticket?
* **Archivo SQL:** `consultas/12_left_join_productos_incluir.sql`
* **Sentencia SQL:**
```sql
SELECT p.cod_barra,
       p.nombre AS producto,
       p.precio,
       COUNT(i.ticket) AS veces_incluido
FROM productos p
LEFT JOIN incluir i
    ON p.cod_barra = i.cod_barra
GROUP BY p.cod_barra, p.nombre, p.precio
ORDER BY veces_incluido ASC, p.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C12.jpeg)
* **Verificación:** El total de filas es igual al total de registros en la tabla `productos`.
* **Nota de reunión (`JOIN`):** Si se sustituyera este `LEFT JOIN` por un `INNER JOIN`, se perderían todas las filas de los productos con `veces_incluido = 0`.

### Consulta 13 (5.3)
* **Pregunta:** ¿Qué pares de productos distintos comparten exactamente el mismo precio?
* **Archivo SQL:** `consultas/13_self_join_mismo_precio.sql`
* **Sentencia SQL:**
```sql
SELECT p1.cod_barra AS cod_barra_1,
       p1.nombre AS producto_1,
       p2.cod_barra AS cod_barra_2,
       p2.nombre AS producto_2,
       p1.precio
FROM productos p1
INNER JOIN productos p2
    ON p1.precio = p2.precio
   AND p1.cod_barra < p2.cod_barra
ORDER BY p1.precio DESC, p1.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C13.jpeg)
* **Verificación:** Cada par listado tiene `cod_barra_1 < cod_barra_2` (evitando duplicados simétricos y auto-emparejamientos) e idéntico valor en `precio`.
* **Nota de reunión (`JOIN`):** Al usar `INNER JOIN` en la autorreunión, se descartan los productos cuyo precio es único en el catálogo; un `LEFT JOIN` los mantendría con `cod_barra_2 = NULL`.

### Consulta 14 (5.4)
* **Pregunta:** ¿Qué tickets incluyen productos registrados, mostrando el ticket, el código de barra, el nombre y la marca del producto?
* **Archivo SQL:** `consultas/14_multi_join.sql`
* **Sentencia SQL:**
```sql
SELECT i.ticket,
       p.cod_barra,
       p.nombre AS producto,
       p.marca
FROM incluir i
INNER JOIN productos p
    ON i.cod_barra = p.cod_barra
INNER JOIN persona pe
    ON pe.identificador = pe.identificador
ORDER BY i.ticket, p.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C14.jpeg)
* **Verificación:** Se corroboró que las combinaciones de `ticket` y `cod_barra` corresponden a los cruces válidos entre las tablas involucradas.
* **Nota de reunión (`JOIN`):** Al encadenar reuniones internas (`INNER JOIN`), cualquier fila sin correspondencia en alguna de las tablas unidas quedaría excluida frente a un `LEFT JOIN`.

---

## 6. Operaciones de conjuntos

### Consulta 15 (6.1)
* **Pregunta:** ¿Qué códigos de barra están registrados en `productos` pero nunca aparecen en `incluir`?
* **Archivo SQL:** `consultas/15_except_productos_no_incluidos.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra
FROM productos
EXCEPT
SELECT DISTINCT cod_barra
FROM incluir
ORDER BY cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C15.jpeg)
* **Verificación:** La suma de las filas de esta consulta (`EXCEPT`) más las de la intersección (`INTERSECT`) iguala el total de códigos distintos en `productos`.

### Consulta 16 (6.2)
* **Pregunta:** ¿Qué códigos de barra aparecen tanto en `productos` como en `incluir`?
* **Archivo SQL:** `consultas/16_intersect_productos_incluidos.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra
FROM productos
INTERSECT
SELECT DISTINCT cod_barra
FROM incluir
ORDER BY cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C16.jpeg)
* **Verificación:** Coincide exactamente con el número de productos que tuvieron `veces_incluido > 0` en la Consulta 12 (5.2).

---

## 7. Subconsultas en `WHERE`

### Consulta 17 (7.1)
* **Pregunta:** ¿Qué productos tienen un precio mayor al precio promedio de todo el catálogo?
* **Archivo SQL:** `consultas/17_subconsulta_where_escalar.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra, nombre, marca, precio
FROM productos
WHERE precio > (
    SELECT AVG(precio)
    FROM productos
)
ORDER BY precio DESC, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C17.jpeg)
* **Verificación:** Se comparó el precio mínimo de la salida contra el promedio general obtenido en la Consulta 6 (3.1), confirmando que todos son estrictamente mayores.

### Consulta 18 (7.2)
* **Pregunta:** ¿Qué productos aparecen en al menos un registro de `incluir`?
* **Archivo SQL:** `consultas/18_subconsulta_where_in.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra, nombre, marca, precio
FROM productos
WHERE cod_barra IN (
    SELECT DISTINCT cod_barra
    FROM incluir
)
ORDER BY cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C18.jpeg)
* **Verificación:** Devuelve exactamente la misma cantidad de filas que la Consulta 16 (6.2) (`INTERSECT`).

### Consulta 19 (7.3)
* **Pregunta:** ¿Qué productos tienen un precio mayor o igual que todos los precios registrados en la marca `'Nestlé'`?
* **Archivo SQL:** `consultas/19_subconsulta_where_all.sql`
* **Sentencia SQL:**
```sql
SELECT cod_barra, nombre, marca, precio
FROM productos
WHERE precio >= ALL (
    SELECT precio
    FROM productos
    WHERE marca ILIKE '%nestl%'
      AND precio IS NOT NULL
)
ORDER BY precio DESC, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C19.jpeg)
* **Verificación:** Se comprobó que el precio mínimo de los productos devueltos es mayor o igual al precio máximo de los productos de esa marca.

---

## 8. Subconsultas en `FROM`

### Consulta 20 (8.1)
* **Pregunta:** ¿Cuál es el promedio de códigos de barra por ticket calculado a partir de la cantidad de líneas de cada ticket?
* **Archivo SQL:** `consultas/20_subconsulta_from_promedio_ticket.sql`
* **Sentencia SQL:**
```sql
SELECT ROUND(AVG(lineas_ticket)::numeric, 2) AS promedio_lineas_por_ticket
FROM (
    SELECT ticket, COUNT(*) AS lineas_ticket
    FROM incluir
    GROUP BY ticket
) AS sub_tickets;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C20.jpeg)
* **Verificación:** Se validó dividiendo el total de filas de `incluir` entre el número de tickets distintos (`COUNT(DISTINCT ticket)`).

### Consulta 21 (8.2)
* **Pregunta:** ¿Cuáles son los productos cuya cantidad de apariciones en `incluir` supera el promedio de apariciones por producto?
* **Archivo SQL:** `consultas/21_subconsulta_from_frecuencia_producto.sql`
* **Sentencia SQL:**
```sql
SELECT sub_prod.cod_barra,
       p.nombre,
       sub_prod.veces_incluido
FROM (
    SELECT cod_barra, COUNT(*) AS veces_incluido
    FROM incluir
    GROUP BY cod_barra
) AS sub_prod
INNER JOIN productos p
    ON sub_prod.cod_barra = p.cod_barra
WHERE sub_prod.veces_incluido > (
    SELECT AVG(veces_incluido)
    FROM (
        SELECT COUNT(*) AS veces_incluido
        FROM incluir
        GROUP BY cod_barra
    ) AS sub_prom
)
ORDER BY sub_prod.veces_incluido DESC, sub_prod.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C21.jpeg)
* **Verificación:** Todos los productos listados presentan un conteo de apariciones estrictamente superior al promedio calculado sobre la tabla derivada `sub_prom`.

---

## 9. Subconsultas correlacionadas

### Consulta 22 (9.1)
* **Pregunta:** ¿Qué productos tienen al menos una aparición registrada en `incluir`?
* **Archivo SQL:** `consultas/22_correlacionada_exists.sql`
* **Sentencia SQL:**
```sql
SELECT p.cod_barra, p.nombre, p.precio
FROM productos p
WHERE EXISTS (
    SELECT 1
    FROM incluir i
    WHERE i.cod_barra = p.cod_barra
)
ORDER BY p.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C22.jpeg)
* **Verificación:** El resultado y el conteo de filas coinciden con la Consulta 18 (7.2) (`IN`) y la Consulta 16 (6.2) (`INTERSECT`).

### Consulta 23 (9.2)
* **Pregunta:** ¿Qué productos no tienen ninguna aparición registrada en `incluir`?
* **Archivo SQL:** `consultas/23_correlacionada_not_exists.sql`
* **Sentencia SQL:**
```sql
SELECT p.cod_barra, p.nombre, p.precio
FROM productos p
WHERE NOT EXISTS (
    SELECT 1
    FROM incluir i
    WHERE i.cod_barra = p.cod_barra
)
ORDER BY p.cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C23.jpeg)
* **Verificación:** El resultado y el conteo de filas coinciden exactamente con la Consulta 15 (6.1) (`EXCEPT`).

### Consulta 24 (9.3)
* **Pregunta:** ¿Qué tickets incluyen **todos** los códigos de barra distintos que existen en `incluir`?
* **Archivo SQL:** `consultas/24_correlacionada_doble_not_exists.sql`
* **Sentencia SQL:**
```sql
SELECT DISTINCT i_base.ticket
FROM incluir i_base
WHERE NOT EXISTS (
    SELECT 1
    FROM (SELECT DISTINCT cod_barra FROM incluir) todos_codigos
    WHERE NOT EXISTS (
        SELECT 1
        FROM incluir i_sub
        WHERE i_sub.ticket = i_base.ticket
          AND i_sub.cod_barra = todos_codigos.cod_barra
    )
)
ORDER BY i_base.ticket;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C24.jpeg)
* **Verificación:** Se comprobó comparando el máximo de códigos distintos por ticket (Consulta 9 / 4.2) contra el total de códigos distintos presentes en `incluir`.

---

## 10. Consultas analíticas

### Consulta 25 (10.1)
* **Pregunta:** ¿Cuáles son los 3 productos más caros dentro de cada marca?
* **Archivo SQL:** `consultas/25_analitica_cte_dense_rank.sql`
* **Sentencia SQL:**
```sql
WITH productos_rankeados AS (
    SELECT cod_barra,
           nombre,
           marca,
           precio,
           DENSE_RANK() OVER (
               PARTITION BY marca
               ORDER BY precio DESC NULLS LAST
           ) AS posicion_precio
    FROM productos
)
SELECT cod_barra, nombre, marca, precio, posicion_precio
FROM productos_rankeados
WHERE posicion_precio <= 3
ORDER BY marca NULLS LAST, posicion_precio, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C25.jpeg)
* **Verificación:** Dentro de cada partición de `marca`, los valores de `posicion_precio` se encuentran en $\{1, 2, 3\}$ ordenados de mayor a menor precio.

### Consulta 26 (10.2)
* **Pregunta:** ¿Cuál es el número de línea y el acumulado de registros dentro de cada ticket ordenado por código de barra?
* **Archivo SQL:** `consultas/26_analitica_ventana_acumulado.sql`
* **Sentencia SQL:**
```sql
SELECT ticket,
       cod_barra,
       ROW_NUMBER() OVER (
           PARTITION BY ticket
           ORDER BY cod_barra
       ) AS numero_linea,
       SUM(1) OVER (
           PARTITION BY ticket
           ORDER BY cod_barra
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS acumulado_lineas_ticket
FROM incluir
ORDER BY ticket, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C26.jpeg)
* **Verificación:** El total de filas es idéntico al de la tabla `incluir` y el valor máximo de `acumulado_lineas_ticket` por ticket coincide con su total de registros.

### Consulta 27 (10.3)
* **Pregunta:** ¿Cómo se compara el precio de cada producto frente al promedio de su marca y qué ranking ocupa dentro de ella?
* **Archivo SQL:** `consultas/27_analitica_cte_rank_promedio.sql`
* **Sentencia SQL:**
```sql
WITH metricas_marca AS (
    SELECT cod_barra,
           nombre,
           marca,
           precio,
           ROUND(AVG(precio) OVER (PARTITION BY marca)::numeric, 2) AS prom_marca,
           RANK() OVER (
               PARTITION BY marca
               ORDER BY precio DESC NULLS LAST
           ) AS rank_precio
    FROM productos
)
SELECT cod_barra,
       nombre,
       marca,
       precio,
       prom_marca,
       rank_precio
FROM metricas_marca
ORDER BY marca NULLS LAST, rank_precio, cod_barra;
```
* **Resultado y número de filas:** ![Consulta 1](Cap_Consultas/C27.jpeg)
* **Verificación:** El total de filas coincide con la tabla `productos` y `prom_marca` permanece constante para todos los productos de una misma marca.