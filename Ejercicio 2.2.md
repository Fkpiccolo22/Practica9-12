# Ejercicio 2.2 - Vistas en PostgreSQL (CREATE VIEW)

## Objetivo
Crear tres vistas con CREATE VIEW en PostgreSQL, cada una con un proposito distinto: reporte con reunion de multiples tablas, seguridad ocultando columnas sensibles para rol_supermercado_lector y prueba de actualizacion (UPDATE) sobre una vista simple.

## 1. Vista de reporte (vista_reporte_ventas)
Oculta la complejidad de unir cuatro tablas (venta, incluir, productos y persona) para consultar el detalle de ventas, clientes y productos.

```sql
CREATE OR REPLACE VIEW vista_reporte_ventas AS
SELECT
    v.ticket,
    v.dia,
    v.mes,
    v.anio,
    p.primernombre || ' ' || p.apellidopaterno AS cliente_nombre,
    pr.cod_barra,
    pr.nombre AS producto_nombre,
    pr.marca,
    pr.precio,
    v.total AS total_ticket
FROM venta v
JOIN incluir i ON v.ticket = i.ticket
JOIN productos pr ON i.cod_barra = pr.cod_barra
JOIN persona p ON v.identificador_cliente = p.identificador;

SELECT * FROM vista_reporte_ventas LIMIT 10;
```

## 2. Vista de seguridad (vista_seguridad_personas)
Expone unicamente columnas no sensibles (identificador y tipopersona) de la tabla persona, otorga SELECT sobre la vista al rol rol_supermercado_lector y verifica que ese rol no pueda leer directamente la tabla base persona.

```sql
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_supermercado_lector') THEN
        CREATE ROLE rol_supermercado_lector LOGIN PASSWORD 'lector_seguro_2026';
    END IF;
END
$$;

CREATE OR REPLACE VIEW vista_seguridad_personas AS
SELECT
    identificador,
    tipopersona
FROM persona;

GRANT USAGE ON SCHEMA public TO rol_supermercado_lector;
GRANT SELECT ON vista_seguridad_personas TO rol_supermercado_lector;

SET ROLE rol_supermercado_lector;
SELECT * FROM vista_seguridad_personas LIMIT 10;
SELECT * FROM persona LIMIT 10;
RESET ROLE;
```

## 3. Vista actualizable con UPDATE (vista_productos_actualizable)

```sql
CREATE OR REPLACE VIEW vista_productos_actualizable AS
SELECT
    cod_barra,
    nombre,
    marca,
    precio
FROM productos;

SELECT * FROM vista_productos_actualizable LIMIT 5;

UPDATE vista_productos_actualizable
SET precio = precio + 1.00
WHERE cod_barra = '75010000001';

SELECT cod_barra, precio FROM vista_productos_actualizable WHERE cod_barra = '75010000001';
SELECT cod_barra, precio FROM productos WHERE cod_barra = '75010000001';
```
---

### Analisis: ¿El gestor la acepta como actualizable y por que?
Si, PostgreSQL acepta vista_productos_actualizable como automaticamente actualizable porque:
* Proviene de una sola tabla base (productos).
* Selecciona columnas directas de esa tabla sin expresiones complejas ni funciones de agregacion.
* No utiliza DISTINCT, GROUP BY, HAVING, LIMIT, OFFSET ni operadores de conjunto (UNION, INTERSECT, EXCEPT).
* Al ejecutar UPDATE, el gestor propaga el cambio directamente hacia la tabla productos y respeta sus restricciones de integridad.
  
---

## Evidencias

### 1. Vista de reporte (`vista_reporte_ventas`)

<img width="1078" height="580" alt="view2" src="https://github.com/user-attachments/assets/1adea7db-eac5-45de-a351-8f5aba83a6b2" />

### 2. Vista de seguridad y bloqueo a `persona` con `rol_supermercado_lector`

<img width="782" height="575" alt="view4" src="https://github.com/user-attachments/assets/25a801f6-c800-4d04-a941-10381f1f5eb3" />

<img width="777" height="399" alt="view5" src="https://github.com/user-attachments/assets/ed3954fc-57d4-4214-8ae7-b399a46005ff" />

### 3. Vista actualizable y prueba de `UPDATE`

<img width="791" height="372" alt="view8" src="https://github.com/user-attachments/assets/07ea37c1-beb1-49b6-97d7-adc71a522ac7" />

<img width="781" height="465" alt="view9" src="https://github.com/user-attachments/assets/c7dc568a-5e88-444f-90f8-67a35a82efe5" />




