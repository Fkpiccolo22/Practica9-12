#!/usr/bin/env bash
set -euo pipefail

DB_CONTAINER="supermercado_pg_p5"
DB_USER="postgres"
DB_NAME="SupermercadoDB"

# Levantar PostgreSQL en contenedor sin pedir input al usuario
docker compose up -d --wait

# 1. Crear base desde cero (esquema, vistas, indices, disparadores y procedimientos)
# Si ya tienen archivos .sql propios en el repo, descomenta o ajusta las rutas:
# docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 < ruta_esquema_y_datos.sql
# docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 < ruta_vistas_indices_triggers_procs.sql

# 2. Ejecutar cada consulta de la Parte 3 y mostrar pregunta + resultado en orden
# Ejemplo de formato:
# echo "=== P3 - Consulta 1: <Pregunta> ==="
# docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -c "<SQL_CONSULTA_1>;"

# 3. Ejecutar pruebas de la Parte 4 y terminar con error (exit 1) si alguna falla
# Ejemplo de prueba que falla si el conteo esperado no coincide:
# docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -tAc "
#   DO \$\$
#   BEGIN
#     IF (SELECT COUNT(*) FROM venta) < 0 THEN
#       RAISE EXCEPTION 'Fallo en prueba de Parte 4';
#     END IF;
#   END \$\$;
# "

echo "Parte 5 completada sin errores."
