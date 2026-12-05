# Reporte de oortabilidad: (PostgreSQL 18 a SQLite 3)

## 1. Objetivo del ejercicio

Evaluar y documentar la portabilidad del esquema relacional, la carga de datos desde archivos CSV y la ejecucion de consultas analiticas de entre **PostgreSQL 18** (localhost:5432) y un segundo gestor embebido, **SQLite 3** (version 3.54.1), asegurando compatibilidad sintactica y estandarizacion de identificadores.

---

## 2. Configuracion del segundo gestor (SQLite)

* **Ejecutable:** sqlite3.exe (3.54.1) ubicado en C:\sqlite\sqlite3.exe (/c/sqlite/sqlite3.exe desde Git Bash).
* **Base de datos local:** supermercado_sqlite.db dentro del directorio del proyecto (Supermercado-proyecto).
* **Script de esquema adaptado:** esquema_sqlite.sql.
* **Fuente de datos:** 13 archivos CSV ubicados en datos/.

---

## 3. Diferencias y adaptaciones del esquema (esquema_sqlite.sql)

| Elemento | PostgreSQL 18 | SQLite 3 (3.54.1) | Adaptacion aplicada |
| :--- | :--- | :--- | :--- |
| Borrado en cascada en DROP TABLE | Soporta DROP TABLE IF EXISTS tabla CASCADE; | No soporta CASCADE en DROP TABLE | Se elimino CASCADE y se ordeno el borrado de tablas hijas antes de tablas padre |
| Llaves foraneas (FOREIGN KEY) | Habilitadas por defecto en cada sesion | Deshabilitadas por defecto al abrir conexion | Se incluyo PRAGMA foreign_keys = ON; al inicio del script y en cada sesion |
| Tipos de datos (VARCHAR, DECIMAL, DATE, INT) | Validacion estricta de tipos y longitudes | Afinidad de tipos (TEXT, INTEGER, NUMERIC) sin truncar VARCHAR(N) | Se conservaron los tipos estandar para legibilidad y compatibilidad DDL |
| Nombres de tablas y columnas | Sin acentos ni ñ en base estandarizada | Sensible o insensible segun configuracion; se evitan caracteres especiales | Se estandarizaron PersonaTelefono (Telefono) y Venta (Anio) |
| Carga masiva desde CSV | \copy tabla FROM ruta.csv WITH (FORMAT csv, HEADER true, ...) | .mode csv y .import --skip 1 ruta.csv Tabla | Se cargo primero el catalogo base y al final las tablas con llaves foraneas |

---

## 4. Carga de datos y verificacion de filas

Se importaron los 13 archivos CSV en supermercado_sqlite.db con PRAGMA foreign_keys = ON; y .import --skip 1, obteniendo los siguientes conteos por tabla:

| Tabla | Filas cargadas |
| :--- | :---: |
| `Persona` | 300 |
| `Cliente` | 200 |
| `Empleado` | 100 |
| `Proveedores` | 50 |
| `PersonaTelefono` | 350 |
| `ClienteCorreo` | 200 |
| `ProveedorCorreo` | 50 |
| `Productos` | 500 |
| `Categoria` | 500 |
| `Inventario` | 500 |
| `Surtir` | 594 |
| `Venta` | 1000 |
| `Incluir` | 1738 |

---

## 5. Validacion de las 5 consultas clave

Todas las consultas se ejecutaron en SQLite sin errores de sintaxis ni columnas faltantes, empleando uniones (`JOIN`, `LEFT JOIN`), agrupaciones (`GROUP BY`, `HAVING`), funciones de agregacion (`COUNT`, `SUM`, `ROUND`), concatenacion de cadenas (`||`) y ordenamiento/limite (`ORDER BY`, `LIMIT`).

### 5 consultas que se realizaron
```text

SELECT '--- CONSULTA 1: Ventas totales por anio y mes ---' AS info;
SELECT Anio, Mes, COUNT(*) AS total_tickets, ROUND(SUM(Total), 2) AS monto_total
FROM Venta
GROUP BY Anio, Mes
ORDER BY Anio, Mes;

SELECT '--- CONSULTA 2: Top 10 productos por cantidad de ventas ---' AS info;
SELECT p.Cod_Barra, p.Nombre, p.Marca, COUNT(i.Ticket) AS veces_vendido, ROUND(SUM(v.Total), 2) AS suma_tickets
FROM Incluir i
JOIN Productos p ON i.Cod_Barra = p.Cod_Barra
JOIN Venta v ON i.Ticket = v.Ticket
GROUP BY p.Cod_Barra, p.Nombre, p.Marca
ORDER BY veces_vendido DESC, p.Nombre ASC
LIMIT 10;

SELECT '--- CONSULTA 3: Clientes con mayor gasto acumulado ---' AS info;
SELECT c.Identificador,
       (pe.PrimerNombre || ' ' || pe.ApellidoPaterno) AS nombre_cliente,
       COUNT(v.Ticket) AS compras,
       ROUND(SUM(v.Total), 2) AS gasto_total
FROM Cliente c
JOIN Persona pe ON c.Identificador = pe.Identificador
JOIN Venta v ON c.Identificador = v.Identificador_cliente
GROUP BY c.Identificador, pe.PrimerNombre, pe.ApellidoPaterno
ORDER BY gasto_total DESC
LIMIT 10;

SELECT '--- CONSULTA 4: Productos con inventario total menor a 50 unidades ---' AS info;
SELECT p.Cod_Barra, p.Nombre, SUM(inv.Cantidad) AS stock_total
FROM Productos p
JOIN Inventario inv ON p.Cod_Barra = inv.Cod_Barra
GROUP BY p.Cod_Barra, p.Nombre
HAVING SUM(inv.Cantidad) < 50
ORDER BY stock_total ASC;

SELECT '--- CONSULTA 5: Proveedores y cantidad de productos que surten ---' AS info;
SELECT pr.Identificador,
       (pe.PrimerNombre || ' ' || pe.ApellidoPaterno) AS proveedor,
       pr.Ciudad,
       COUNT(s.Cod_Barra) AS productos_surte
FROM Proveedores pr
JOIN Persona pe ON pr.Identificador = pe.Identificador
LEFT JOIN Surtir s ON pr.Identificador = s.Identificador
GROUP BY pr.Identificador, pe.PrimerNombre, pe.ApellidoPaterno, pr.Ciudad
ORDER BY productos_surte DESC, proveedor ASC
LIMIT 10;
EOF
```
