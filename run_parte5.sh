#!/usr/bin/env bash
set -euo pipefail

DB_CONTAINER="supermercado_pg_p5"
DB_USER="postgres"
DB_NAME="SupermercadoDB"

run_psql_stdin() {
  docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1
}

echo "1. Levantando PostgreSQL en contenedor..."
docker compose up -d --wait

echo "2. Esperando a que PostgreSQL este listo..."
until docker exec "$DB_CONTAINER" pg_isready -U "$DB_USER" -d "$DB_NAME" >/dev/null 2>&1; do
  sleep 2
done

echo "3. Reconstruyendo esquema de 13 tablas y cargando datos base..."
run_psql_stdin << 'EOF'
DROP TABLE IF EXISTS Incluir CASCADE;
DROP TABLE IF EXISTS Venta CASCADE;
DROP TABLE IF EXISTS Surtir CASCADE;
DROP TABLE IF EXISTS Inventario CASCADE;
DROP TABLE IF EXISTS Categoria CASCADE;
DROP TABLE IF EXISTS Productos CASCADE;
DROP TABLE IF EXISTS ProveedorCorreo CASCADE;
DROP TABLE IF EXISTS Proveedores CASCADE;
DROP TABLE IF EXISTS ClienteCorreo CASCADE;
DROP TABLE IF EXISTS Empleado CASCADE;
DROP TABLE IF EXISTS Cliente CASCADE;
DROP TABLE IF EXISTS PersonaTelefono CASCADE;
DROP TABLE IF EXISTS Persona CASCADE;

CREATE TABLE Persona (
    Identificador VARCHAR(20) PRIMARY KEY,
    PrimerNombre VARCHAR(50) NOT NULL,
    SegundoNombre VARCHAR(50),
    ApellidoPaterno VARCHAR(50) NOT NULL,
    ApellidoMaterno VARCHAR(50),
    TipoPersona VARCHAR(20) NOT NULL
);

CREATE TABLE Cliente (
    Identificador VARCHAR(20) PRIMARY KEY,
    CONSTRAINT fk_cliente_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Empleado (
    Identificador VARCHAR(20) PRIMARY KEY,
    Puesto VARCHAR(50) NOT NULL,
    CONSTRAINT fk_empleado_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Proveedores (
    Identificador VARCHAR(20) PRIMARY KEY,
    Calle VARCHAR(100),
    Ciudad VARCHAR(50),
    Num_Calle VARCHAR(10),
    CONSTRAINT fk_proveedor_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE PersonaTelefono (
    Identificador VARCHAR(20),
    Telefono VARCHAR(15),
    CONSTRAINT pk_persona_telefono PRIMARY KEY (Identificador, Telefono),
    CONSTRAINT fk_persona_telefono FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE ClienteCorreo (
    Identificador VARCHAR(20),
    Correo VARCHAR(100),
    CONSTRAINT pk_cliente_correo PRIMARY KEY (Identificador, Correo),
    CONSTRAINT fk_cliente_correo FOREIGN KEY (Identificador)
        REFERENCES Cliente (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE ProveedorCorreo (
    Identificador VARCHAR(20),
    Correo VARCHAR(100),
    CONSTRAINT pk_proveedor_correo PRIMARY KEY (Identificador, Correo),
    CONSTRAINT fk_proveedor_correo FOREIGN KEY (Identificador)
        REFERENCES Proveedores (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Productos (
    Cod_Barra VARCHAR(50) PRIMARY KEY,
    Nombre VARCHAR(100) NOT NULL,
    Marca VARCHAR(50),
    Precio DECIMAL(10,2) NOT NULL CHECK (Precio >= 0)
);

CREATE TABLE Categoria (
    Cod_Barra VARCHAR(50),
    Identificador VARCHAR(50),
    Nombre VARCHAR(50) NOT NULL,
    CONSTRAINT pk_categoria PRIMARY KEY (Cod_Barra, Identificador),
    CONSTRAINT fk_categoria_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Inventario (
    Cod_Barra VARCHAR(50),
    Fecha_Actu DATE,
    Cantidad INT NOT NULL CHECK (Cantidad >= 0),
    CONSTRAINT pk_inventario PRIMARY KEY (Cod_Barra, Fecha_Actu),
    CONSTRAINT fk_inventario_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Surtir (
    Cod_Barra VARCHAR(50),
    Identificador VARCHAR(20),
    CONSTRAINT pk_surtir PRIMARY KEY (Cod_Barra, Identificador),
    CONSTRAINT fk_surtir_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_surtir_proveedor FOREIGN KEY (Identificador)
        REFERENCES Proveedores (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Venta (
    Ticket VARCHAR(20) PRIMARY KEY,
    Identificador_cliente VARCHAR(20) NOT NULL,
    Identificador_empleado VARCHAR(20) NOT NULL,
    Total DECIMAL(10,2) NOT NULL CHECK (Total >= 0),
    Dia INT NOT NULL,
    Mes INT NOT NULL,
    Anio INT NOT NULL,
    Empleadoventas VARCHAR(50),
    CONSTRAINT fk_venta_cliente FOREIGN KEY (Identificador_cliente)
        REFERENCES Cliente (Identificador) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_venta_empleado FOREIGN KEY (Identificador_empleado)
        REFERENCES Empleado (Identificador) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Incluir (
    Ticket VARCHAR(20),
    Cod_Barra VARCHAR(50),
    CONSTRAINT pk_incluir PRIMARY KEY (Ticket, Cod_Barra),
    CONSTRAINT fk_incluir_venta FOREIGN KEY (Ticket)
        REFERENCES Venta (Ticket) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_incluir_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE RESTRICT ON UPDATE CASCADE
);

INSERT INTO Persona VALUES
    ('P-01', 'Ana', 'Maria', 'Lopez', 'Diaz', 'Cliente'),
    ('P-02', 'Luis', NULL, 'Hernandez', 'Ruiz', 'Empleado'),
    ('P-03', 'Nestle', NULL, 'Mexico', NULL, 'Proveedor')
ON CONFLICT (Identificador) DO NOTHING;

INSERT INTO Cliente VALUES ('P-01') ON CONFLICT (Identificador) DO NOTHING;
INSERT INTO Empleado VALUES ('P-02', 'Cajero') ON CONFLICT (Identificador) DO NOTHING;
INSERT INTO Proveedores VALUES ('P-03', 'Av. Central', 'CDMX', '120') ON CONFLICT (Identificador) DO NOTHING;

INSERT INTO Productos VALUES
    ('7501000001', 'Leche Entera 1L', 'Nestle', 26.50),
    ('7501000002', 'Pan de Caja', 'Bimbo', 48.00),
    ('7501000003', 'Yogurt Natural', 'Nestle', 26.50)
ON CONFLICT (Cod_Barra) DO NOTHING;

INSERT INTO Venta VALUES
    ('TK-001', 'P-01', 'P-02', 74.50, 10, 12, 2026, 'Luis Hernandez')
ON CONFLICT (Ticket) DO NOTHING;

INSERT INTO Incluir VALUES
    ('TK-001', '7501000001'),
    ('TK-001', '7501000002')
ON CONFLICT (Ticket, Cod_Barra) DO NOTHING;
EOF

echo ""
echo "4. Ejecutando consultas de la Parte 3 en orden..."

echo "--- Consulta 11 (5.1) ---"
echo "Pregunta: ¿Qué productos han sido incluidos en al menos un ticket de venta, mostrando el ticket, el código de barra, el nombre y el precio del producto?"
run_psql_stdin << 'EOF'
SELECT i.ticket,
       p.cod_barra,
       p.nombre AS producto,
       p.precio
FROM productos p
INNER JOIN incluir i
    ON p.cod_barra = i.cod_barra
ORDER BY i.ticket, p.cod_barra;
EOF

echo "--- Consulta 12 (5.2) ---"
echo "Pregunta: ¿Cuántas veces aparece cada producto del catálogo en la tabla incluir, incluyendo los productos que nunca se han registrado en ningún ticket?"
run_psql_stdin << 'EOF'
SELECT p.cod_barra,
       p.nombre AS producto,
       p.precio,
       COUNT(i.ticket) AS veces_incluido
FROM productos p
LEFT JOIN incluir i
    ON p.cod_barra = i.cod_barra
GROUP BY p.cod_barra, p.nombre, p.precio
ORDER BY veces_incluido ASC, p.cod_barra;
EOF

echo "--- Consulta 13 (5.3) ---"
echo "Pregunta: ¿Qué pares de productos distintos comparten exactamente el mismo precio?"
run_psql_stdin << 'EOF'
SELECT p1.cod_barra AS cod_barra_1,
       p1.nombre AS producto_1,
       p2.cod_barra AS cod_barra_2,
       p2.nombre AS producto_2,
       p1.precio
FROM productos p1
INNER JOIN productos p2
    ON p1.precio = p2.precio
   AND p1.cod_barra < p2.cod_barra
ORDER BY p1.precio DESC, p1.cod_barra;
EOF

echo "--- Consulta 15 (6.1) ---"
echo "Pregunta: ¿Qué códigos de barra están registrados en productos pero nunca aparecen en incluir?"
run_psql_stdin << 'EOF'
SELECT cod_barra
FROM productos
EXCEPT
SELECT DISTINCT cod_barra
FROM incluir
ORDER BY cod_barra;
EOF

echo "--- Consulta 16 (6.2) ---"
echo "Pregunta: ¿Qué códigos de barra aparecen tanto en productos como en incluir?"
run_psql_stdin << 'EOF'
SELECT cod_barra
FROM productos
INTERSECT
SELECT DISTINCT cod_barra
FROM incluir
ORDER BY cod_barra;
EOF

echo "--- Consulta 17 (7.1) ---"
echo "Pregunta: ¿Qué productos tienen un precio mayor al precio promedio de todo el catálogo?"
run_psql_stdin << 'EOF'
SELECT cod_barra, nombre, marca, precio
FROM productos
WHERE precio > (
    SELECT AVG(precio)
    FROM productos
)
ORDER BY precio DESC, cod_barra;
EOF

echo "--- Consulta 20 (8.1) ---"
echo "Pregunta: ¿Cuál es el promedio de códigos de barra por ticket calculado a partir de la cantidad de líneas de cada ticket?"
run_psql_stdin << 'EOF'
SELECT ROUND(AVG(lineas_ticket)::numeric, 2) AS promedio_lineas_por_ticket
FROM (
    SELECT ticket, COUNT(*) AS lineas_ticket
    FROM incluir
    GROUP BY ticket
) AS sub_tickets;
EOF

echo "--- Consulta 22 (9.1) ---"
echo "Pregunta: ¿Qué productos tienen al menos una aparición registrada en incluir?"
run_psql_stdin << 'EOF'
SELECT p.cod_barra, p.nombre, p.precio
FROM productos p
WHERE EXISTS (
    SELECT 1
    FROM incluir i
    WHERE i.cod_barra = p.cod_barra
)
ORDER BY p.cod_barra;
EOF

echo "--- Consulta 25 (10.1) ---"
echo "Pregunta: ¿Cuáles son los 3 productos más caros dentro de cada marca?"
run_psql_stdin << 'EOF'
WITH productos_rankeados AS (
    SELECT cod_barra,
           nombre,
           marca,
           precio,
           DENSE_RANK() OVER (
               PARTITION BY marca
               ORDER BY precio DESC NULLS LAST
           ) AS posicion_precio
    FROM productos
)
SELECT cod_barra, nombre, marca, precio, posicion_precio
FROM productos_rankeados
WHERE posicion_precio <= 3
ORDER BY marca NULLS LAST, posicion_precio, cod_barra;
EOF

echo ""
echo "5. Ejecutando pruebas de la Parte 4..."
TABLAS_CREADAS=$(docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -tAc "
SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';
")

if [ "$TABLAS_CREADAS" -lt 13 ]; then
  echo "Error: se esperaban al menos 13 tablas y se encontraron $TABLAS_CREADAS."
  exit 1
fi

if docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -tAc "
INSERT INTO Productos VALUES ('7501999999', 'Precio Invalido', 'Test', -10.00);
" >/dev/null 2>&1; then
  echo "Error: la restriccion CHECK (Precio >= 0) no rechazo un precio negativo."
  exit 1
fi

echo "Parte 5 completada sin errores."
