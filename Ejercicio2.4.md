# Ejercicio 2.4. Edición de valores en lote

## Situación del dominio (SupermercadoDB)
Archivar las ventas correspondientes al año 2025 (anio < 2026) y sus respectivos registros en incluir hacia las tablas históricas venta_historica e incluir_historico, actualizando el estado de cierre y ejecutando todo dentro de una transacción atómica (BEGIN ... COMMIT) para garantizar que no se pierdan ni se dupliquen renglones.

---

## 1. Creación de tablas históricas

```sql
CREATE TABLE IF NOT EXISTS venta_historica (
    ticket VARCHAR(20) PRIMARY KEY,
    identificador_cliente VARCHAR(20) NOT NULL,
    identificador_empleado VARCHAR(20) NOT NULL,
    total NUMERIC(10,2) NOT NULL CHECK (total >= 0),
    dia INT NOT NULL,
    mes INT NOT NULL,
    anio INT NOT NULL,
    estado_cierre VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE'
);

CREATE TABLE IF NOT EXISTS incluir_historico (
    ticket VARCHAR(20),
    cod_barra VARCHAR(50),
    CONSTRAINT pk_incluir_historico PRIMARY KEY (ticket, cod_barra),
    CONSTRAINT fk_incluir_hist_venta FOREIGN KEY (ticket)
        REFERENCES venta_historica (ticket) ON DELETE CASCADE ON UPDATE CASCADE
);
```

---

## 2. Conteos antes de la transacción

```sql
SELECT 'venta' AS tabla, COUNT(*) AS filas FROM venta
UNION ALL
SELECT 'incluir', COUNT(*) FROM incluir
UNION ALL
SELECT 'venta_historica', COUNT(*) FROM venta_historica
UNION ALL
SELECT 'incluir_historico', COUNT(*) FROM incluir_historico;
```

**Resultados obtenidos (ANTES):**
* venta: 1001 (1,000 de 2025 y 1 de 2026)
* incluir: 1738
* venta_historica: 0
* incluir_historico: 0

---

## 3. Transacción en lote (INSERT desde consulta + UPDATE + DELETE con subconsulta)

```sql
BEGIN;

-- 1. INSERT desde consulta: copiar ventas anteriores a 2026 al historico
INSERT INTO venta_historica (
    ticket, identificador_cliente, identificador_empleado,
    total, dia, mes, anio, estado_cierre
)
SELECT
    ticket, identificador_cliente, identificador_empleado,
    total, dia, mes, anio, 'PENDIENTE'
FROM venta
WHERE anio < 2026;

-- 2. INSERT desde consulta: copiar los detalles (incluir) de esas ventas al historico
INSERT INTO incluir_historico (ticket, cod_barra)
SELECT i.ticket, i.cod_barra
FROM incluir i
WHERE i.ticket IN (
    SELECT ticket FROM venta_historica WHERE estado_cierre = 'PENDIENTE'
);

-- 3. UPDATE en lote: marcar como archivadas las ventas ya copiadas
UPDATE venta_historica
SET estado_cierre = 'ARCHIVADA'
WHERE estado_cierre = 'PENDIENTE';

-- 4. DELETE con subconsulta: borrar de incluir y de venta los tickets archivados
DELETE FROM incluir
WHERE ticket IN (
    SELECT ticket FROM venta_historica WHERE estado_cierre = 'ARCHIVADA'
);

DELETE FROM venta
WHERE ticket IN (
    SELECT ticket FROM venta_historica WHERE estado_cierre = 'ARCHIVADA'
);

COMMIT;
```

---

## 4. Conteos después y comprobación de integridad

```sql
-- Conteos DESPUES
SELECT 'venta' AS tabla, COUNT(*) AS filas FROM venta
UNION ALL
SELECT 'incluir', COUNT(*) FROM incluir
UNION ALL
SELECT 'venta_historica', COUNT(*) FROM venta_historica
UNION ALL
SELECT 'incluir_historico', COUNT(*) FROM incluir_historico;

-- Comprobacion de duplicados en tickets (debe devolver 0)
SELECT COUNT(*) AS tickets_duplicados
FROM (
    SELECT ticket FROM venta
    INTERSECT
    SELECT ticket FROM venta_historica
) d;

-- Comprobacion de duplicados en detalles (debe devolver 0)
SELECT COUNT(*) AS detalles_duplicados
FROM (
    SELECT ticket, cod_barra FROM incluir
    INTERSECT
    SELECT ticket, cod_barra FROM incluir_historico
) d2;
```

**Resultados obtenidos (DESPUÉS):**
* venta: 1 (permanece el registro de 2026)
* incluir: 0
* venta_historica: 1000 (con estado_cierre = ARCHIVADA)
* incluir_historico: 1738
* tickets_duplicados: 0
* detalles_duplicados: 0

**Verificación de integridad:**
* **Sin pérdidas:** 1 + 1000 = 1001 en ventas y 0 + 1738 = 1738 en detalles (incluir).
* **Sin duplicados:** 0 coincidencias entre tablas activas e históricas en tickets y detalles, respaldado por BEGIN ... COMMIT.

---

## 5. Evidencias

<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/1a14a087-6635-420c-8dd2-a2a56df994a6" />

<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/8bd60dbc-b2f5-490c-abbe-349ffa03c1c2" />

<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/142b161d-7877-4357-8479-7b0295a4a7e0" />

<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/9bde7077-4b19-49f2-818d-443a0d6647ff" />



