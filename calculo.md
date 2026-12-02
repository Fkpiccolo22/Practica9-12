# Ejercicio 1.1: Consultas en Calculo Relacional de Tuplas (TRC)

Proyecto: Base de Datos Supermercado 
Herramientas: RelaX (pestaña TRC) y PostgreSQL

---

## Consulta 1: Productos con categoria asignada (uso de exists / EXISTS)

* Pregunta del dominio: Que productos (codigo de barras, nombre y precio) pertenecen a alguna categoria registrada en categoria?
* Expresion en Calculo de Tuplas (TRC):
  { p.cod_barra, p.nombre, p.precio | productos(p) and exists c (categoria(c) and c.cod_barra = p.cod_barra) }
* Captura de ejecucion en RelaX:
  
  <img width="656" height="280" alt="ev1 4" src="https://github.com/user-attachments/assets/67ef6b64-6145-4ac4-b115-fd0296b19ef0" />

  <img width="648" height="551" alt="ev1" src="https://github.com/user-attachments/assets/7d5aa02d-9206-47a4-94b8-7aadebd82c44" />

  <img width="402" height="458" alt="ev1 1" src="https://github.com/user-attachments/assets/c1ca874d-a5c2-4fa2-ab15-ddb6ef9d408a" />


* Consulta SQL equivalente:
  SELECT p.cod_barra, p.nombre, p.precio FROM productos p WHERE EXISTS (SELECT 1 FROM categoria c WHERE c.cod_barra = p.cod_barra);
* Comprobacion en el gestor: En RelaX se obtuvieron las filas correspondientes al subconjunto exportado (por ejemplo, '750100000366' - 'Articulo_366' - 468.04, '750100000005' - 'Articulo_5' - 412.77, etc.), y en PostgreSQL se obtuvieron las 500 filas totales de productos asociados a categorias, coincidiendo exactamente los registros presentes en ambos entornos.

<img width="785" height="576" alt="ev1 2" src="https://github.com/user-attachments/assets/7d3e70f7-bdb8-48a8-aa7a-7d9d9564abea" />

---

## Consulta 2: Categorias asociadas a todos los productos (uso de forall / NOT EXISTS)

* Pregunta del dominio: Que identificadores de categoria (identificador en categoria) estan asociados a todos los productos registrados en productos?
* Expresion en Calculo de Tuplas (TRC):
  { c.identificador | categoria(c) and not exists p (productos(p) and not exists c2 (categoria(c2) and c2.identificador = c.identificador and c2.cod_barra = p.cod_barra)) }
* Captura de ejecucion en RelaX:
  <img width="654" height="315" alt="ev2 4" src="https://github.com/user-attachments/assets/49806da3-e5b3-4840-b5fa-0eb0b5e46eb7" />

  <img width="662" height="557" alt="ev2 1" src="https://github.com/user-attachments/assets/53614a67-8235-42b1-af5a-7ec00e851781" />



* Consulta SQL equivalente:
  SELECT DISTINCT c.identificador FROM categoria c WHERE NOT EXISTS (SELECT 1 FROM productos p WHERE NOT EXISTS (SELECT 1 FROM categoria c2 WHERE c2.identificador = c.identificador AND c2.cod_barra = p.cod_barra));
* Comprobacion en el gestor: Tanto en RelaX como en PostgreSQL la consulta devuelve 0 filas, comprobando que en ambos entornos ninguna categoria abarca la totalidad de los productos existentes.

---

## Consulta 3: Ventas con al menos un producto incluido (uso de exists / EXISTS)

* Pregunta del dominio: Que ventas (ticket y total) tienen al menos un producto registrado en la relacion incluir?
* Expresion en Calculo de Tuplas (TRC):
  { v.ticket, v.total | venta(v) and exists i (incluir(i) and i.ticket = v.ticket) }
* Captura de ejecucion en RelaX:
  ![Captura Consulta 3 RelaX](ruta/a/captura_consulta_3.png)
* Consulta SQL equivalente:
  SELECT v.ticket, v.total FROM venta v WHERE EXISTS (SELECT 1 FROM incluir i WHERE i.ticket = v.ticket);
* Comprobacion en el gestor: Los tickets y totales obtenidos en RelaX coinciden exactamente con las tuplas devueltas por la consulta SQL en PostgreSQL para los registros del conjunto exportado.

---

## Consulta 4: Productos pertenecientes a la categoria 'Limpieza'

* Pregunta del dominio: Que productos (cod_barra, nombre y precio) pertenecen a la categoria 'Limpieza'?
* Expresion en Calculo de Tuplas (TRC):
  { p.cod_barra, p.nombre, p.precio | productos(p) and exists c (categoria(c) and c.cod_barra = p.cod_barra and exists cc (categoria_catalogo(cc) and cc.id_categoria = c.identificador and cc.nombre = 'Limpieza')) }
* Captura de ejecucion en RelaX:
  ![Captura Consulta 4 RelaX](ruta/a/captura_consulta_4.png)
* Consulta SQL equivalente:
  SELECT p.cod_barra, p.nombre, p.precio FROM productos p WHERE EXISTS (SELECT 1 FROM categoria c JOIN categoria_catalogo cc ON cc.id_categoria = c.identificador WHERE c.cod_barra = p.cod_barra AND cc.nombre = 'Limpieza');
* Comprobacion en el gestor: Se verifico que los productos de la categoria 'Limpieza' devueltos en RelaX coinciden con los resultados obtenidos en PostgreSQL.

---

## Consulta 5: Productos de marca 'Danone' con precio mayor a 400

* Pregunta del dominio: Que productos (cod_barra, nombre, marca y precio) tienen un precio mayor a 400 y pertenecen a la marca 'Danone'?
* Expresion en Calculo de Tuplas (TRC):
  { p.cod_barra, p.nombre, p.marca, p.precio | productos(p) and p.precio > 400 and p.marca = 'Danone' }
* Captura de ejecucion en RelaX:
  ![Captura Consulta 5 RelaX](ruta/a/captura_consulta_5.png)
* Consulta SQL equivalente:
  SELECT p.cod_barra, p.nombre, p.marca, p.precio FROM productos p WHERE p.precio > 400 AND p.marca = 'Danone';
* Comprobacion en el gestor: Se comprobo que los registros filtrados en RelaX (como '750100000366' y '750100000005') coinciden exactamente con las filas correspondientes devueltas en PostgreSQL.
