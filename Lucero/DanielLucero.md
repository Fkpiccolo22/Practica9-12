# Entrega individual — Daniel Eduardo Lucero Peña

## 1. Tres consultas propias

### Consulta 1 (con `INNER JOIN` entre `venta`, `cliente` y `persona`)
- **Pregunta:** ¿Qué clientes han realizado compras en el supermercado durante el año 2026, mostrando el folio del ticket, el identificador del cliente, su nombre completo y el total de la venta?
- **SQL:**
  ```sql
  SELECT v.ticket,
         c.identificador AS id_cliente,
         p.nombre || ' ' || p.ap_paterno AS cliente,
         v.total
  FROM venta v
  INNER JOIN cliente c
      ON v.identificador_cliente = c.identificador
  INNER JOIN persona p
      ON c.identificador = p.identificador
  WHERE v.anio = 2026
  ORDER BY v.total DESC, v.ticket;
  ```
- **Álgebra relacional:**
  $$\pi_{\mathrm{ticket},\, \mathrm{id\_cliente},\, \mathrm{nombre},\, \mathrm{ap\_paterno},\, \mathrm{total}}\left(\sigma_{\mathrm{anio} = 2026}\left(\mathrm{Venta}\right) \bowtie_{\mathrm{identificador\_cliente} = \mathrm{Cliente.identificador}} \mathrm{Cliente} \bowtie_{\mathrm{Cliente.identificador} = \mathrm{Persona.identificador}} \mathrm{Persona}\right)$$
- **Resultado:** Devuelve únicamente los tickets emitidos en el año 2026 junto con los datos personales del cliente comprador y el monto total cobrado (incluyendo el ticket de prueba `TK-PRUEBA-01` por `$78.02` asociado al cliente `'1'`, ordenado de mayor a menor importe).

### Consulta 2 (con subconsulta escalar en `WHERE` sobre `inventario` y `productos`)
- **Pregunta:** ¿Qué artículos del catálogo tienen actualmente en inventario una existencia menor al promedio de unidades almacenadas de todo el supermercado, mostrando su código de barras, nombre, precio y stock disponible?
- **SQL:**
  ```sql
  SELECT p.cod_barra,
         p.nombre AS producto,
         p.precio,
         i.cantidad AS stock_actual
  FROM productos p
  INNER JOIN inventario i
      ON p.cod_barra = i.cod_barra
  WHERE i.cantidad < (
      SELECT AVG(cantidad)
      FROM inventario
  )
  ORDER BY i.cantidad ASC, p.cod_barra;
  ```
- **Álgebra relacional:**
  $$\pi_{\mathrm{cod\_barra},\, \mathrm{nombre},\, \mathrm{precio},\, \mathrm{cantidad}}\left(\sigma_{\mathrm{cantidad} < \overline{\mathrm{cantidad}}}\left(\mathrm{Productos} \bowtie_{\mathrm{Productos.cod\_barra} = \mathrm{Inventario.cod\_barra}} \mathrm{Inventario}\right)\right)$$
- **Resultado:** Filtra y ordena de menor a mayor existencia los productos cuyo nivel de stock se encuentra por debajo de la media general del almacén, permitiendo identificar rápidamente qué artículos requieren reabastecimiento prioritario.

### Consulta 3 (subconsulta correlacionada con `NOT EXISTS`)
- **Pregunta:** ¿Qué empleados registrados en el supermercado aún no han atendido ni registrado ninguna venta en el sistema?
- **SQL:**
  ```sql
  SELECT e.identificador AS id_empleado,
         p.nombre || ' ' || p.ap_paterno AS empleado
  FROM empleado e
  INNER JOIN persona p
      ON e.identificador = p.identificador
  WHERE NOT EXISTS (
      SELECT 1
      FROM venta v
      WHERE v.identificador_empleado = e.identificador
  )
  ORDER BY e.identificador;
  ```
- **Álgebra relacional (antijoin / diferencia):**
  $$\pi_{\mathrm{identificador},\, \mathrm{nombre},\, \mathrm{ap\_paterno}}\left(\left(\mathrm{Empleado} \triangleright_{\mathrm{Empleado.identificador} = \mathrm{Venta.identificador\_empleado}} \mathrm{Venta}\right) \bowtie_{\mathrm{Empleado.identificador} = \mathrm{Persona.identificador}} \mathrm{Persona}\right)$$
- **Resultado:** Evalúa fila por fila cada empleado y conserva únicamente aquellos para los cuales no existe ningún registro coincidente en `venta` (`identificador_empleado`), dejando fuera a empleados activos en caja como el `'201'`.

---

## 2. Explicación de un disparador de la Parte 4

- **Disparador seleccionado:** `trg_actualizar_total_venta` (asociado a la función `fn_actualizar_total_venta()`).
- **Explicación:** Este disparador actúa de manera posterior (`AFTER`) a cada cambio (`INSERT`, `UPDATE` o `DELETE`) a nivel de fila (`FOR EACH ROW`) sobre la tabla de detalle `incluir_rendimiento`. Cada vez que se agrega una partida a un ticket, se modifica la cantidad de un producto vendido o se elimina una línea, el disparador toma el número de `ticket` afectado (`COALESCE(NEW.ticket, OLD.ticket)`), recalcula automáticamente la suma de `cantidad * precio` cruzando `incluir_rendimiento` con `productos`, y actualiza el atributo derivado `total` en la tabla `venta`. Gracias a este mecanismo, el encabezado del ticket siempre refleja el importe exacto de sus partidas sin depender de cálculos manuales desde la aplicación y evitando inconsistencias entre el detalle y el total cobrado.