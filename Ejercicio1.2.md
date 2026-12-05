## Ejercicio 1.2. Cálculo de dominios

Tomando como base la **Consulta 1** (*¿Qué productos —código de barras, nombre y precio— pertenecen a alguna categoría registrada en categoría?*)

* **Expresión en Cálculo de Dominios (DRC):**
  { <cb, nom, prec> | ∃ marca (productos(cb, nom, marca, prec)) ∧ ∃ id_cat, nom_cat (categoria(cb, id_cat, nom_cat)) }

* **Comparación con Cálculo de Tuplas (TRC):**
  * **Versión TRC:** { p.cod_barra, p.nombre, p.precio | productos(p) and exists c (categoria(c) and c.cod_barra = p.cod_barra) }
  * **Variables que aparecen en cada una:**
    * En **cálculo de tuplas**, aparecen únicamente **2 variables de tupla**: p (que representa una fila completa de productos) y c (que representa una fila completa de categoria).
    * En **cálculo de dominios**, aparecen **7 variables escalares o de dominio** (una por cada columna de ambas tablas): cb, nom, marca y prec para los atributos de productos, más cb (compartida para igualar el código de barras), id_cat y nom_cat para los atributos de categoria.
  * **¿Cuál resulta más clara y por qué?**
    * Resulta más clara la versión en **cálculo de tuplas (TRC)**, porque permite referenciar los atributos directamente por su nombre mediante notación de punto (p.cod_barra, p.nombre, p.precio) sin tener que declarar variables existenciales extra para columnas que no intervienen en la consulta (como marca, identificador o el nombre de la categoría), ni depender estrictamente de la posición de cada columna dentro de la tabla.
