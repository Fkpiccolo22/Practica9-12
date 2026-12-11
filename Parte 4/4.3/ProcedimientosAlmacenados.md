# Ejercicio 4.3. Procedimientos almacenados

**Base de datos:** SuperMercado  
**Gestor:** pgAdmin

---

## 1. Procedimiento 1: `sp_registrar_venta_detalle`

Registra una nueva venta en `venta`, agrega el detalle en `incluir_rendimiento`, descuenta existencias en `inventario` y calcula el `total` del ticket en `venta` a partir de `productos.precio`. Valida cantidad positiva, existencia de cliente, empleado y producto, y disponibilidad de stock suficiente; ante cualquier fallo, lanza `RAISE EXCEPTION` y revierte los cambios mediante rollback automático.

### Código SQL

```sql
CREATE OR REPLACE PROCEDURE sp_registrar_venta_detalle(
    p_ticket     VARCHAR(20),
    p_cliente    VARCHAR(50),
    p_empleado   VARCHAR(50),
    p_cod_barra  VARCHAR(50),
    p_cantidad   INTEGER,
    p_dia        INTEGER,
    p_mes        INTEGER,
    p_anio       INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_precio     NUMERIC(10,2);
    v_stock_disp INTEGER;
    v_cod_limpio TEXT := regexp_replace(COALESCE(p_cod_barra, ''), '[^[:alnum:]]', '', 'g');
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        RAISE EXCEPTION 'Operación rechazada: la cantidad (%) debe ser mayor a 0.', p_cantidad;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM cliente
        WHERE regexp_replace(identificador::text, '[^[:alnum:]]', '', 'g') =
              regexp_replace(COALESCE(p_cliente, ''), '[^[:alnum:]]', '', 'g')
    ) THEN
        RAISE EXCEPTION 'Operación rechazada: el cliente "%" no existe.', p_cliente;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM empleado
        WHERE regexp_replace(identificador::text, '[^[:alnum:]]', '', 'g') =
              regexp_replace(COALESCE(p_empleado, ''), '[^[:alnum:]]', '', 'g')
    ) THEN
        RAISE EXCEPTION 'Operación rechazada: el empleado "%" no existe.', p_empleado;
    END IF;

    SELECT precio INTO v_precio
    FROM productos
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio
    LIMIT 1;

    IF v_precio IS NULL THEN
        RAISE EXCEPTION 'Operación rechazada: el producto "%" no existe en productos.', p_cod_barra;
    END IF;

    SELECT cantidad INTO v_stock_disp
    FROM inventario
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio
    LIMIT 1;

    IF v_stock_disp IS NULL OR v_stock_disp < p_cantidad THEN
        RAISE EXCEPTION 'Operación rechazada: stock insuficiente para "%" (solicitado: %, disponible: %).',
            p_cod_barra, p_cantidad, COALESCE(v_stock_disp, 0);
    END IF;

    INSERT INTO venta (ticket, identificador_cliente, identificador_empleado, total, dia, mes, anio)
    VALUES (p_ticket, p_cliente, p_empleado, 0.00, p_dia, p_mes, p_anio);

    INSERT INTO incluir_rendimiento (id_linea, ticket, cod_barra, cantidad)
    VALUES (
        (SELECT COALESCE(MAX(id_linea), 0) + 1 FROM incluir_rendimiento),
        p_ticket,
        p_cod_barra,
        p_cantidad
    );

    UPDATE inventario
    SET cantidad = cantidad - p_cantidad,
        fecha_actu = CURRENT_DATE
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio;

    UPDATE venta
    SET total = COALESCE((
        SELECT SUM(ir.cantidad * pr.precio)
        FROM incluir_rendimiento ir
        JOIN productos pr
          ON regexp_replace(pr.cod_barra::text, '[^[:alnum:]]', '', 'g') =
             regexp_replace(ir.cod_barra::text, '[^[:alnum:]]', '', 'g')
        WHERE ir.ticket = p_ticket
    ), 0)
    WHERE ticket = p_ticket;
END;
$$;
```

### Evidencias y pruebas — Procedimiento 1

* **Creación:** `CREATE PROCEDURE` ejecutado correctamente (`Query returned successfully`).
![Creación](Cap_Consultas/C1.1.jpeg)

* **Conteos antes:** `total_ventas = 1001`, `total_lineas = 145001`, `stock_prod = 176`.
![Conteo](Cap_Consultas/C1.2.jpeg)

* **Llamada exitosa:** Ticket `TK-PRUEBA-01` registrado con `total = 78.02`.
![Llamada exitosa](Cap_Consultas/C1.3.jpeg)

* **Conteos después de llamada exitosa:** `total_ventas = 1002`, `total_lineas = 145002`, `stock_prod = 175`.
![Conteo despues](Cap_Consultas/C1.4.jpeg)

* **Llamada rechazada:** Intento con ticket `TK-PRUEBA-02` y cantidad `999999` rechazado con `Operación rechazada: stock insuficiente para "750100000001" (solicitado: 999999, disponible: 175)`.
![Llamada rechazada](Cap_Consultas/C1.5.jpeg)

* **Conteos después de llamada rechazada:** `total_ventas = 1002`, `total_lineas = 145002`, `stock_prod = 175` (sin alteraciones tras el rechazo).
![Conteo después](Cap_Consultas/C1.6.jpeg)

---

## 2. Procedimiento 2: `sp_ajustar_precio_producto`

Actualiza el precio de un producto en `productos` y refresca `fecha_actu` en `inventario`. Valida que el nuevo precio sea mayor a `0`, que el producto exista y que el aumento no supere el `50 %` del precio actual; si falla alguna regla, lanza `RAISE EXCEPTION` y deja la base sin cambios.

### Código SQL

```sql
CREATE OR REPLACE PROCEDURE sp_ajustar_precio_producto(
    p_cod_barra    VARCHAR(50),
    p_nuevo_precio NUMERIC(10,2)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_precio_actual NUMERIC(10,2);
    v_cod_limpio    TEXT := regexp_replace(COALESCE(p_cod_barra, ''), '[^[:alnum:]]', '', 'g');
BEGIN
    IF p_nuevo_precio IS NULL OR p_nuevo_precio <= 0 THEN
        RAISE EXCEPTION 'Operación rechazada: el nuevo precio (%) debe ser mayor a 0.', p_nuevo_precio;
    END IF;

    SELECT precio INTO v_precio_actual
    FROM productos
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio
    LIMIT 1;

    IF v_precio_actual IS NULL THEN
        RAISE EXCEPTION 'Operación rechazada: el producto "%" no existe en productos.', p_cod_barra;
    END IF;

    IF p_nuevo_precio > v_precio_actual * 1.50 THEN
        RAISE EXCEPTION 'Operación rechazada: el aumento de % a % excede el 50%% permitido.',
            v_precio_actual, p_nuevo_precio;
    END IF;

    UPDATE productos
    SET precio = p_nuevo_precio
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio;

    UPDATE inventario
    SET fecha_actu = CURRENT_DATE
    WHERE regexp_replace(cod_barra::text, '[^[:alnum:]]', '', 'g') = v_cod_limpio;
END;
$$;
```

### Evidencias y pruebas — Procedimiento 2

* **Estado antes:** Consulta de `cod_barra`, `precio` y `fecha_actu` previa al ajuste.
![Estado antes](Cap_Consultas/C2.1.jpeg)
![Conteo](Cap_Consultas/C2.2.jpeg)
* **Llamada exitosa:** Ajuste válido (`+1.00`) y verificación posterior en `productos` e `inventario` (`P2-2.jpeg` / `P2-3.jpeg`).
![Llamada exitosa](Cap_Consultas/C2.3.jpeg)
![Conteo después](Cap_Consultas/C2.4.jpeg)

* **Llamada rechazada:** Intento con precio negativo (`-20.00`) rechazado con `RAISE EXCEPTION` y verificación posterior sin cambios (`P2-4.jpeg` / `P2-5.jpeg`).
![Llamda rechazada](Cap_Consultas/C2.5.jpeg)
![Conteo después](Cap_Consultas/C2.6.jpeg)

---

## 3. Portabilidad entre gestores (PL/pgSQL vs. MySQL / otro gestor)

Los procedimientos almacenados tienen **baja portabilidad** entre sistemas gestores de bases de datos porque cada motor define su propio lenguaje procedural y semántica de excepciones/transacciones:

* **Declaración y bloque del cuerpo:** En PostgreSQL se usa `CREATE OR REPLACE PROCEDURE ... LANGUAGE plpgsql AS $$ DECLARE ... BEGIN ... END; $$;`. En MySQL se emplea `DELIMITER //`, `CREATE PROCEDURE ... BEGIN DECLARE ... END //` y se restaura `DELIMITER ;`.
* **Señalización de errores (`RAISE EXCEPTION` vs. `SIGNAL SQLSTATE`):** PL/pgSQL utiliza `RAISE EXCEPTION '...', vars;` con formateo `%`. En MySQL se utiliza `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '...';` y la concatenación de cadenas requiere `CONCAT(...)`.
* **Expresiones regulares y funciones de fecha/cadena:** `regexp_replace(..., '[^[:alnum:]]', '', 'g')` y `CURRENT_DATE` son específicos o presentan variaciones de sintaxis/soporte entre gestores (por ejemplo, `REGEXP_REPLACE` en MySQL 8+ o `CURDATE()`).
* **Control de transacciones y subconsultas en `CALL`:** En PostgreSQL, una excepción no atrapada en un procedimiento revierte la transacción/llamada actual de forma atómica, y `CALL` no admite subconsultas directas como argumentos (requiriendo variables previas o un bloque `DO`).