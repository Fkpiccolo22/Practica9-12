# Entrega individual 

## 1. Tres consultas propias

### Consulta 1 (con INNER JOIN)
* **Pregunta:** ¿Qué productos han sido incluidos en al menos un ticket de venta, mostrando el ticket, el código de barra, el nombre y el precio del producto?
* **SQL:**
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
* **Álgebra relacional:**
  
 $$\pi_{\mathrm{ticket},\, \mathrm{codBarra},\, \mathrm{nombre},\, \mathrm{precio}}\left(\mathrm{Productos} \bowtie_{\mathrm{Productos.codBarra} = \mathrm{Incluir.codBarra}} \mathrm{Incluir}\right)$$
 
* **Resultado:** Devuelve las filas donde coincide cod_barra entre Productos e Incluir, mostrando ticket, cod_barra, nombre y precio de los artículos vendidos (con los datos base de prueba regresa las partidas del ticket TK-001 para los códigos 7501000001 y 7501000002).

### Consulta 2 (con subconsulta escalar en WHERE)
* **Pregunta:** ¿Qué productos tienen un precio mayor al precio promedio de todo el catálogo?
* **SQL:**
  ```sql
  SELECT cod_barra, nombre, marca, precio
  FROM productos
  WHERE precio > (
      SELECT AVG(precio)
      FROM productos
  )
  ORDER BY precio DESC, cod_barra;
  ```
* **Cálculo relacional de tuplas:**
  
 $$\pi_{\mathrm{codBarra},\, \mathrm{nombre},\, \mathrm{marca},\, \mathrm{precio}}\left(\sigma_{\mathrm{precio} > \overline{\mathrm{precio}}}\left(\mathrm{Productos}\right)\right)$$

* **Resultado:** Devuelve únicamente los productos cuyo precio supera el promedio calculado sobre todos los registros de Productos (con los datos base de prueba, donde el promedio es 34.33, devuelve 7501000002 *Pan de Caja* con precio 48.00).

### Consulta 3 (subconsulta correlacionada con EXISTS)
* **Pregunta:** ¿Qué productos tienen al menos una aparición registrada en Incluir?
* **SQL:**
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
* **Álgebra relacional:**
* 
  $$\pi_{\mathrm{codBarra},\, \mathrm{nombre},\, \mathrm{precio}}\left(\mathrm{Productos} \ltimes_{\mathrm{Productos.codBarra} = \mathrm{Incluir.codBarra}} \mathrm{Incluir}\right)$$
  
* **Resultado:** Regresa los productos de Productos para los cuales existe al menos una fila relacionada en Incluir por cod_barra (con los datos base devuelve 7501000001 y 7501000002, y deja fuera 7501000003 porque aún no aparece en ningún ticket).

---

## 2. Explicación de un disparador de la Parte 4

* **Disparador seleccionado:** trg_validar_precio_producto (asociado a fn_validar_precio_producto()).
* **Explicación:** Este disparador se ejecuta de forma preventiva (BEFORE) por cada fila (FOR EACH ROW) cuando se inserta un producto o se actualiza su precio en la tabla productos. Su función es revisar que el precio no sea nulo ni menor o igual a cero, y que en una actualización el nuevo precio no duplique ni supere el doble del precio anterior (OLD.precio * 2). Si se rompe alguna de estas reglas, detiene la operación con una excepción antes de guardar el cambio, mientras que si solo se modifica otro campo (como el nombre), no interfiere. De este modo evita errores de captura y saltos bruscos de precio en el catálogo del supermercado.
