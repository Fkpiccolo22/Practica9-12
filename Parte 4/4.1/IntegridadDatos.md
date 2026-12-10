# Parte 4 — Ejercicio 4.1: El dato derivado de la Práctica 5.1 (`grupos.inscritos`)

## 1. Preparación del entorno y punto de partida coherente

Para proteger la base de datos original, se clonó la instancia de universidad hacia la base `universidad_4_1` en el servidor `P5` y se recalculó la columna derivada `grupos.inscritos` a partir del conteo real de registros en `inscripciones`:

```sql
-- Clonación de la base de datos de universidad
CREATE DATABASE universidad_4_1
WITH TEMPLATE postgres;

-- Recálculo inicial de grupos.inscritos
UPDATE grupos g
SET inscritos = COALESCE((
    SELECT COUNT(*)
    FROM inscripciones i
    WHERE i.id_grupo = g.id_grupo
), 0);
```

## 2. Función y disparador (`TRIGGER`) de sincronización automática

Se creó la función `fn_actualizar_inscritos_grupo()` y el disparador `trg_actualizar_inscritos_grupo` sobre `inscripciones` (`AFTER INSERT OR UPDATE OR DELETE FOR EACH ROW`) para mantener actualizada la columna `grupos.inscritos` ante altas, bajas y cambios de grupo:

```sql
CREATE OR REPLACE FUNCTION fn_actualizar_inscritos_grupo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE grupos
        SET inscritos = inscritos + 1
        WHERE id_grupo = NEW.id_grupo;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE grupos
        SET inscritos = GREATEST(inscritos - 1, 0)
        WHERE id_grupo = OLD.id_grupo;
        RETURN OLD;

    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.id_grupo IS DISTINCT FROM OLD.id_grupo THEN
            IF OLD.id_grupo IS NOT NULL THEN
                UPDATE grupos
                SET inscritos = GREATEST(inscritos - 1, 0)
                WHERE id_grupo = OLD.id_grupo;
            END IF;
            IF NEW.id_grupo IS NOT NULL THEN
                UPDATE grupos
                SET inscritos = inscritos + 1
                WHERE id_grupo = NEW.id_grupo;
            END IF;
        END IF;
        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_actualizar_inscritos_grupo ON inscripciones;

CREATE TRIGGER trg_actualizar_inscritos_grupo
AFTER INSERT OR UPDATE OR DELETE ON inscripciones
FOR EACH ROW
EXECUTE FUNCTION fn_actualizar_inscritos_grupo();
```

![Creación de función y trigger](Cap_Consultas/C1.jpeg)

### Consulta de comprobación de consistencia

Después de cada operación DML se ejecutó la siguiente consulta para verificar que ningún grupo presentara diferencias entre `grupos.inscritos` y el conteo real en `inscripciones` (resultado esperado: **0 filas**):

```sql
SELECT
    g.id_grupo,
    g.inscritos AS inscritos_columna,
    COUNT(i.*) AS inscritos_reales,
    g.inscritos - COUNT(i.*) AS diferencia
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.*);
```
![Creación de función y trigger](Cap_Consultas/C2.jpeg)

## 3. Pruebas de operaciones sobre inscripciones

### Punto 1: Alta de una inscripción (`INSERT`)

Se insertó una nueva inscripción para el estudiante `'2021-001'` en el grupo `2` (`CS101-B`, que contaba con `0` inscritos), respetando la restricción `chk_insc_estado` (`'Cursando'`):

```sql
INSERT INTO inscripciones (
    matricula_estudiante,
    id_grupo,
    fecha_inscripcion,
    estado
)
VALUES (
    '2021-001',
    2,
    CURRENT_DATE,
    'Cursando'
);
```

* **Resultado:** El disparador incrementó `grupos.inscritos` del grupo `2` de `0` a `1`. La consulta de comprobación devolvió **0 filas** (ningún grupo descuadrado).


![Alta de inscripción y comprobación](Cap_Consultas/C2.jpeg)

### Punto 2: Cambio de grupo (`UPDATE`)

Se transfirió la inscripción de `'2021-001'` desde el grupo `2` hacia el grupo `4` (`CS102-B`, que contaba con `1` inscrito):

```sql
UPDATE inscripciones
SET id_grupo = 4
WHERE matricula_estudiante = '2021-001'
  AND id_grupo = 2;
```

* **Resultado:** El disparador decrementó `grupos.inscritos` del grupo `2` (de `1` a `0`) e incrementó el del grupo `4` (de `1` a `2`). La consulta de comprobación devolvió **0 filas**.


![Cambio de grupo y comprobación](Cap_Consultas/C3.jpeg)

### Punto 3: Baja de una inscripción (`DELETE`)

Se eliminó la inscripción de `'2021-001'` en el grupo `4`:

```sql
DELETE FROM inscripciones
WHERE matricula_estudiante = '2021-001'
  AND id_grupo = 4;
```

* **Resultado:** El disparador decrementó `grupos.inscritos` del grupo `4` (de `2` a `1`). La consulta de comprobación devolvió **0 filas**.

![Baja de inscripción y comprobación](Cap_Consultas/C5.jpeg)

## 4. Punto 4: Repetición del experimento d de la Práctica 5.1 (borrado de un estudiante)

### Hallazgo 1: Rechazo por integridad referencial en `tutorias` (`2021-001`)

Al intentar eliminar directamente al estudiante `'2021-001'`:

```sql
DELETE FROM estudiantes
WHERE matricula = '2021-001';
```

PostgreSQL rechazó la eliminación con el error de clave foránea:

```text
ERROR:  update or delete on table "estudiantes" violates foreign key constraint "fk_tut_est" on table "tutorias"
Detail: Key (matricula)=(2021-001) is still referenced from table "tutorias".
SQL state: 23503
```

* **Explicación técnica:** Aunque la relación entre `estudiantes` e `inscripciones` permite eliminación en cascada, la tabla `tutorias` tiene definida la restricción `fk_tut_est` con comportamiento restrictivo (`NO ACTION` / `RESTRICT`). Al abortarse toda la sentencia `DELETE` por violación de clave foránea, no se borró ni al estudiante ni sus inscripciones, manteniendo `grupos.inscritos` sin alteraciones ni descuadres.

> **Espacio para captura 4A — Error de clave foránea `fk_tut_est` al intentar borrar a `'2021-001'`:**
![Error fk_tut_est al borrar estudiante](Cap_Consultas/C8.jpeg)

### Hallazgo 2: Identificación de estudiante sin tutorías (`2021-003`) y borrado en cascada exitoso

Para comprobar el comportamiento completo del disparador ante un borrado en cascada desde `estudiantes` hacia `inscripciones`, se localizó un estudiante que tuviera inscripciones activas pero sin registros dependientes en `tutorias`:

```sql
SELECT DISTINCT e.matricula, e.nombre, e.apellido
FROM estudiantes e
JOIN inscripciones i ON i.matricula_estudiante = e.matricula
WHERE NOT EXISTS (
    SELECT 1
    FROM tutorias t
    WHERE t.matricula_estudiante = e.matricula
);
```
![Error fk_tut_est al borrar estudiante](Cap_Consultas/C9.jpeg)

Se seleccionó la matrícula **`'2021-003'`** (Francisco Navarro Campos), se verificaron sus grupos inscritos y se ejecutó su eliminación seguida de la comprobación de integridad:

```sql
-- Consulta previa de grupos del estudiante '2021-003'
SELECT
    i.id_inscripcion,
    i.matricula_estudiante,
    i.id_grupo,
    i.estado,
    g.inscritos AS inscritos_antes
FROM inscripciones i
JOIN grupos g ON g.id_grupo = i.id_grupo
WHERE i.matricula_estudiante = '2021-003';

-- Eliminación del estudiante
DELETE FROM estudiantes
WHERE matricula = '2021-003';

-- Comprobación final de consistencia en grupos
SELECT
    g.id_grupo,
    g.inscritos AS inscritos_columna,
    COUNT(i.*) AS inscritos_reales,
    g.inscritos - COUNT(i.*) AS diferencia
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.*);
```

* **Resultado final:** Al eliminar a `'2021-003'`, la acción `ON DELETE CASCADE` de `inscripciones` borró automáticamente sus registros de inscripción y activó el disparador `trg_actualizar_inscritos_grupo` (`AFTER DELETE FOR EACH ROW`) por cada fila eliminada. La consulta final de comprobación devolvió **0 filas**, confirmando que `grupos.inscritos` se mantiene sincronizado incluso ante eliminaciones en cascada desde tablas padre.

![Error fk_tut_est al borrar estudiante](Cap_Consultas/C10.jpeg)
![Error fk_tut_est al borrar estudiante](Cap_Consultas/C11.jpeg)
![Error fk_tut_est al borrar estudiante](Cap_Consultas/C12.jpeg)