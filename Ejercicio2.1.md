# Ejercicio 2.1 - Automatizacion y carga masiva (desde_cero.sql)

## Objetivo
Recreacion idempotente de la base de datos supermercado_db en PostgreSQL 18, aplicacion en orden del esquema y migraciones, carga masiva de los 13 archivos CSV desde PowerShell y verificacion del conteo de renglones por tabla.

## Infraestructura y entorno
* Servidor PostgreSQL en `localhost:5432`
* Base de control: `postgres`
* Base de trabajo: `supermercado_db`
* Ejecucion en PowerShell con `C:\Program Files\PostgreSQL\18\bin\psql.exe`

## Script (desde_cero.sql)

```sql
\set ON_ERROR_STOP on

\connect postgres

SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE datname = 'supermercado_db'
  AND pid <> pg_backend_pid();

DROP DATABASE IF EXISTS supermercado_db;
CREATE DATABASE supermercado_db;

\connect supermercado_db

-- 1. Esquema y migraciones en orden
\ir esquema.sql
\ir migrations/001-dominios.sql

-- 2. Carga de datos en orden de dependencias 
\copy persona FROM 'datos/persona.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy "PersonaTeléfono" FROM 'datos/personatelefono.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy cliente FROM 'datos/cliente.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy clientecorreo FROM 'datos/clientecorreo.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy empleado FROM 'datos/empleado.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy proveedores FROM 'datos/proveedores.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy proveedorcorreo FROM 'datos/proveedorcorreo.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy productos FROM 'datos/productos.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy categoria FROM 'datos/categoria.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy inventario FROM 'datos/inventario.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy surtir FROM 'datos/surtir.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy venta FROM 'datos/venta.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy incluir FROM 'datos/incluir.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 3. Conteo de renglones por tabla
SELECT 'persona' AS tabla, COUNT(*) AS renglones FROM persona
UNION ALL SELECT 'personatelefono', (xpath('/row/cnt/text()', query_to_xml('SELECT COUNT(*) AS cnt FROM "personateléfono"', false, true, '')))[1]::text::bigint
UNION ALL SELECT 'cliente', COUNT(*) FROM cliente
UNION ALL SELECT 'clientecorreo', COUNT(*) FROM clientecorreo
UNION ALL SELECT 'empleado', COUNT(*) FROM empleado
UNION ALL SELECT 'proveedores', COUNT(*) FROM proveedores
UNION ALL SELECT 'proveedorcorreo', COUNT(*) FROM proveedorcorreo
UNION ALL SELECT 'productos', COUNT(*) FROM productos
UNION ALL SELECT 'categoria', COUNT(*) FROM categoria
UNION ALL SELECT 'inventario', COUNT(*) FROM inventario
UNION ALL SELECT 'surtir', COUNT(*) FROM surtir
UNION ALL SELECT 'venta', COUNT(*) FROM venta
UNION ALL SELECT 'incluir', COUNT(*) FROM incluir
ORDER BY tabla;
```

## Ejecucion en PowerShell

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -h localhost -p 5432 -f desde_cero.sql
```

## Evidencias

### 1. Primera ejecucion y carga de CSV
<img width="1366" height="730" alt="cero1" src="https://github.com/user-attachments/assets/1f1cb88c-ce91-4c42-ba90-7467c469f7d6" />

<img width="1225" height="731" alt="cero2" src="https://github.com/user-attachments/assets/ef70b853-2194-47dd-b65a-c0d63abcfb1b" />


### 2. Segunda ejecucion y conteo final de tablas

<img width="1075" height="728" alt="cero3" src="https://github.com/user-attachments/assets/d2736297-f495-421e-8334-3a350baa4c97" />

<img width="1149" height="733" alt="cero4" src="https://github.com/user-attachments/assets/6ffbbc8f-ed75-4d49-b6c5-00d1540a39db" />

<img width="1059" height="260" alt="cero5" src="https://github.com/user-attachments/assets/b0541494-dd9c-459d-957a-688eb77855d5" />
