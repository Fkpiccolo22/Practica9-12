# Parte 4 — Ejercicio 4.2: Disparadores de su proyecto (`PracticaCompleta` — Supermercado)

En este ejercicio se diseñaron, implementaron y validaron tres disparadores (`TRIGGER`) sobre la base de datos de supermercado (`PracticaCompleta`), cubriendo validación preventiva de reglas de negocio (`BEFORE`), bitácora de auditoría (`AFTER`) y mantenimiento automático de un atributo derivado (`AFTER`).

---

## 1. Disparador 1 (`BEFORE`): Validación de precio en `productos`

### Regla del dominio
Ningún producto del supermercado puede registrarse o actualizarse con un precio menor o igual a cero (`precio <= 0`), ni sufrir un incremento repentino mayor al **100 %** respecto a su precio anterior en una sola operación (`NEW.precio > OLD.precio * 2`), protegiendo el catálogo ante errores de captura.

### Granularidad
* **Tipo:** `FOR EACH ROW` (por fila) y `BEFORE INSERT OR UPDATE OF precio`.
* **Justificación:** Se evalúa fila por fila porque cada producto posee su propio `OLD.precio` y `NEW.precio`, y debe ejecutarse `BEFORE` para abortar la escritura en disco mediante `RAISE EXCEPTION` antes de que se persista un precio inválido.

### Código SQL
```sql
CREATE OR REPLACE FUNCTION fn_validar_precio_producto()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.precio IS NULL OR NEW.precio <= 0 THEN
        RAISE EXCEPTION 'Regla de negocio violada: el precio del producto (%) debe ser mayor a 0. Valor recibido: %',
            NEW.cod_barra, NEW.precio;
    END IF;

    IF TG_OP = 'UPDATE' AND OLD.precio > 0 AND NEW.precio > OLD.precio * 2 THEN
        RAISE EXCEPTION 'Regla de negocio violada: incremento excesivo en precio para (%) de % a % (supera el 100%% permitido).',
            NEW.cod_barra, OLD.precio, NEW.precio;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_precio_producto
BEFORE INSERT OR UPDATE OF precio ON productos
FOR EACH ROW
EXECUTE FUNCTION fn_validar_precio_producto();
```

![Creación del disparador trg_validar_precio_producto](Cap_Consultas/C1.jpeg)

### Pruebas de comportamiento
* **Prueba 1A — Donde ACTÚA (rechazo de precio negativo):**
  ```sql
  UPDATE productos
  SET precio = -15.00
  WHERE cod_barra = '750100000001';
  ```
  * **Resultado:** PostgreSQL bloqueó la operación lanzando `ERROR: Regla de negocio violada: el precio del producto (750100000001) debe ser mayor a 0. Valor recibido: -15.00` (`SQL state: P0001`).

  ![Prueba 1A donde actúa el trigger BEFORE](Cap_Consultas/C1A.jpeg)

* **Prueba 1B — Donde NO DEBE ACTUAR (actualización sin modificar `precio`):**
  ```sql
  UPDATE productos
  SET nombre = nombre
  WHERE cod_barra = '750100000001';
  ```
  * **Resultado:** Al estar definido como `UPDATE OF precio`, modificar únicamente `nombre` no dispara la función y la sentencia finaliza exitosamente (`UPDATE 1`).

  ![Prueba 1B donde no actúa el trigger BEFORE](Cap_Consultas/C1B.jpeg)

---

## 2. Disparador 2 (`AFTER` de auditoría): Bitácora de cambios en `inventario`

### Regla del dominio
Todo cambio efectivo en las existencias físicas de un producto (`UPDATE` donde cambie `cantidad`, o `DELETE` en la tabla `inventario`) debe quedar registrado automáticamente en una tabla auxiliar `auditoria_inventario`, almacenando la operación, el `cod_barra`, la cantidad anterior, la cantidad nueva, el usuario de base de datos que ejecutó el movimiento (`session_user`) y la marca de tiempo exacta (`clock_timestamp()`).

### Granularidad
* **Tipo:** `FOR EACH ROW` (por fila) y `AFTER UPDATE OR DELETE`.
* **Justificación:** Se requiere granularidad por fila para comparar `OLD.cantidad` contra `NEW.cantidad` en cada artículo afectado y registrar únicamente los movimientos confirmados (`AFTER`).

### Código SQL
```sql
CREATE TABLE IF NOT EXISTS auditoria_inventario (
    id_auditoria     SERIAL PRIMARY KEY,
    operacion        VARCHAR(10) NOT NULL,
    cod_barra        VARCHAR(50) NOT NULL,
    cantidad_antes   INTEGER,
    cantidad_despues INTEGER,
    usuario_bd       NAME NOT NULL DEFAULT session_user,
    fecha_hora       TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION fn_auditar_inventario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.cantidad IS DISTINCT FROM OLD.cantidad THEN
            INSERT INTO auditoria_inventario (operacion, cod_barra, cantidad_antes, cantidad_despues)
            VALUES ('UPDATE', NEW.cod_barra, OLD.cantidad, NEW.cantidad);
        END IF;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO auditoria_inventario (operacion, cod_barra, cantidad_antes, cantidad_despues)
        VALUES ('DELETE', OLD.cod_barra, OLD.cantidad, NULL);
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_auditar_inventario
AFTER UPDATE OR DELETE ON inventario
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_inventario();
```

![Creación de tabla auxiliar y disparador trg_auditar_inventario](Cap_Consultas/C2.jpeg)

### Pruebas de comportamiento
* **Prueba 2A — Donde ACTÚA (modificación de `cantidad` en inventario):**
  ```sql
  UPDATE inventario
  SET cantidad = cantidad + 3,
      fecha_actu = CURRENT_DATE
  WHERE cod_barra = '750100000001';

  SELECT * FROM auditoria_inventario ORDER BY id_auditoria DESC;
  ```
  * **Resultado:** Se insertó automáticamente el registro `id_auditoria = 1` documentando `operacion = 'UPDATE'`, `cod_barra = '750100000001'`, `cantidad_antes = 173`, `cantidad_despues = 176`, `usuario_bd = 'admin_practica'` y la fecha/hora exacta.

  ![Prueba 2A donde actúa el trigger de auditoría](Cap_Consultas/C2A.jpeg)

* **Prueba 2B — Donde NO DEBE ACTUAR (actualización de `fecha_actu` sin cambio de stock):**
  ```sql
  UPDATE inventario
  SET fecha_actu = CURRENT_DATE
  WHERE cod_barra = '750100000001';

  SELECT * FROM auditoria_inventario ORDER BY id_auditoria DESC;
  ```
  * **Resultado:** Como `NEW.cantidad IS DISTINCT FROM OLD.cantidad` resultó falso, no se generó ningún registro redundante y la bitácora conservó únicamente 1 fila.

  ![Prueba 2B donde no actúa el trigger de auditoría](Cap_Consultas/C2B.jpeg)

---

## 3. Disparador 3 (Dato derivado): Mantenimiento de `venta.total` desde `incluir_rendimiento`

### Regla del dominio
Cada vez que se inserta (`INSERT`), actualiza (`UPDATE`) o elimina (`DELETE`) una línea de detalle en `incluir_rendimiento`, el atributo derivado `venta.total` del ticket correspondiente debe recalcularse automáticamente sumando el producto de `cantidad * precio` de todas sus partidas.

### Justificación de almacenamiento frente a cálculo al vuelo
En un sistema de punto de venta de supermercado, el monto `venta.total` se consulta constantemente para impresión de tickets, cortes de caja por cajero, reportes diarios/mensuales e integración contable. Almacenar este dato derivado evita ejecutar repetidamente operaciones `JOIN` entre `venta`, `incluir_rendimiento` y `productos` con agregación `SUM()` sobre cientos de miles de líneas de detalle, garantizando lecturas inmediatas en tiempo constante $O(1)$ sobre la tabla `venta`.

### Granularidad
* **Tipo:** `FOR EACH ROW` (por fila) y `AFTER INSERT OR UPDATE OR DELETE`.
* **Justificación:** Ante cada modificación en una partida de `incluir_rendimiento`, identifica el identificador de ticket afectado (`NEW.ticket` y/o `OLD.ticket`) y actualiza su monto acumulado en `venta`.

### Código SQL
```sql
-- Sincronización inicial para cuadrar los totales existentes
UPDATE venta v
SET total = COALESCE((
    SELECT SUM(ir.cantidad * p.precio)
    FROM incluir_rendimiento ir
    JOIN productos p ON p.cod_barra = ir.cod_barra
    WHERE ir.ticket = v.ticket
), 0);

CREATE OR REPLACE FUNCTION fn_actualizar_total_venta()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE venta
        SET total = COALESCE((
            SELECT SUM(ir.cantidad * p.precio)
            FROM incluir_rendimiento ir
            JOIN productos p ON p.cod_barra = ir.cod_barra
            WHERE ir.ticket = NEW.ticket
        ), 0)
        WHERE ticket = NEW.ticket;
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        UPDATE venta
        SET total = COALESCE((
            SELECT SUM(ir.cantidad * p.precio)
            FROM incluir_rendimiento ir
            JOIN productos p ON p.cod_barra = ir.cod_barra
            WHERE ir.ticket = NEW.ticket
        ), 0)
        WHERE ticket = NEW.ticket;

        IF OLD.ticket IS DISTINCT FROM NEW.ticket THEN
            UPDATE venta
            SET total = COALESCE((
                SELECT SUM(ir.cantidad * p.precio)
                FROM incluir_rendimiento ir
                JOIN productos p ON p.cod_barra = ir.cod_barra
                WHERE ir.ticket = OLD.ticket
            ), 0)
            WHERE ticket = OLD.ticket;
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE venta
        SET total = COALESCE((
            SELECT SUM(ir.cantidad * p.precio)
            FROM incluir_rendimiento ir
            JOIN productos p ON p.cod_barra = ir.cod_barra
            WHERE ir.ticket = OLD.ticket
        ), 0)
        WHERE ticket = OLD.ticket;
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_actualizar_total_venta
AFTER INSERT OR UPDATE OR DELETE ON incluir_rendimiento
FOR EACH ROW
EXECUTE FUNCTION fn_actualizar_total_venta();
```

![Sincronización inicial y creación de trg_actualizar_total_venta](Cap_Consultas/C3.jpeg)

### Pruebas de comportamiento
* **Prueba 3A — Donde ACTÚA (inserción de partida en `incluir_rendimiento`):**
  ```sql
  -- Consulta previa
  SELECT ticket, total FROM venta WHERE ticket = '10001';

  -- Inserción de 2 unidades de '750100000002' (precio 269.17)
  INSERT INTO incluir_rendimiento (id_linea, ticket, cod_barra, cantidad)
  VALUES (
      (SELECT COALESCE(MAX(id_linea), 0) + 1 FROM incluir_rendimiento),
      '10001',
      '750100000002',
      2
  );

  -- Verificación posterior
  SELECT ticket, total FROM venta WHERE ticket = '10001';
  ```
  * **Resultado:** Al insertar la partida en `incluir_rendimiento`, el disparador se activó automáticamente y actualizó `venta.total` sumando el importe de las 2 unidades (`538.34`).

  ![Prueba 3A donde actúa el trigger de dato derivado](Cap_Consultas/C3A.jpeg)

* **Prueba 3B — Donde NO DEBE ACTUAR (operaciones de lectura `SELECT` sobre `venta`):**
  ```sql
  SELECT ticket, total FROM venta WHERE ticket = '10001';
  ```
  * **Resultado:** Las consultas de lectura (`SELECT`) sobre `venta` o modificaciones sobre tablas ajenas al detalle de venta no invocan el disparador ni generan recálculos innecesarios.

  ![Prueba 3B donde no actúa el trigger de dato derivado](Cap_Consultas/C3B.jpeg)

---

## 4. Análisis de impacto ante una carga masiva (100,000 activaciones)

Si una operación de carga masiva (como un `COPY` o un `INSERT/UPDATE` masivo de 100,000 registros) activara cada uno de estos disparadores 100,000 veces:

1. **Disparador 1 (`BEFORE` de validación en `productos` — `FOR EACH ROW`):**
   * **Impacto:** Bajo. Al evaluar únicamente expresiones aritméticas y condicionales en memoria (`NEW.precio <= 0`) sin realizar lecturas ni escrituras adicionales en disco, 100,000 invocaciones solo agregan una sobrecarga ligera de CPU por cambio de contexto hacia PL/pgSQL.
   * **Optimización:** Mantenerlo activo es seguro e incluso recomendable para garantizar la calidad del catálogo durante importaciones.

2. **Disparador 2 (`AFTER` de auditoría en `inventario` — `FOR EACH ROW`):**
   * **Impacto:** Alto en I/O y generación de WAL (*Write-Ahead Logging*). Por cada fila modificada en `inventario`, el disparador ejecuta un `INSERT` individual en `auditoria_inventario` y actualiza su índice primario (`SERIAL`), duplicando el volumen de escrituras a disco (100,000 escrituras extra) y alargando considerablemente el tiempo de la transacción.
   * **Optimización:** Para procesos batch (como un ajuste anual de inventario), conviene migrarlo a un disparador `FOR EACH STATEMENT` usando **tablas de transición** (`REFERENCING NEW TABLE AS new_rows OLD TABLE AS old_rows`) para insertar todas las filas modificadas en un único `INSERT INTO auditoria_inventario ... SELECT`, o deshabilitar temporalmente el disparador durante la carga masiva y registrar un único asiento resumen del lote.

3. **Disparador 3 (Dato derivado `venta.total` en `incluir_rendimiento` — `FOR EACH ROW`):**
   * **Impacto:** Muy alto (cuello de botella severo). Al estar definido `FOR EACH ROW` ejecutando una subconsulta agregada (`SELECT SUM(...) WHERE ticket = NEW.ticket`), si se insertan 100,000 partidas pertenecientes a un conjunto reducido de tickets, la base de datos ejecutará **100,000 escaneos y actualizaciones repetitivas** sobre `venta` y `incluir_rendimiento` (comportamiento cuadrático $O(N^2)$ sobre tickets con muchas líneas y alta contención de bloqueos a nivel de fila en `venta`).
   * **Optimización:** Rediseñarlo como un trigger **`FOR EACH STATEMENT`** con tablas de transición (`NEW TABLE` / `OLD TABLE`) para obtener los `DISTINCT ticket` afectados y recalcular cada ticket **una sola vez por sentencia**, o desactivar el disparador durante la carga histórica (`COPY`) y ejecutar un único `UPDATE` masivo de sincronización al concluir.