# Parte 3 — Ejercicio 3.2: Cuestionario `universidad_avanzada` (Preguntas 21 a 40)

Respuestas y sentencias SQL correspondientes a las preguntas 21 a 40 sobre la base de datos `universidad_avanzada` (versión revisada para el semestre 2027-1).

---

### 21. Lista el nombre completo de todos los profesores con su departamento

* **R:** Se devuelven los **15 profesores** registrados junto con su nombre completo y el nombre del departamento al que pertenecen (`LEFT JOIN` garantiza que ningún profesor quede fuera en caso de tener `id_departamento` nulo).
* **SQL:**

```sql
SELECT p.DNI,
       p.nombre || ' ' || p.apellido AS nombre_completo,
       d.nombre AS departamento
FROM profesores p
LEFT JOIN departamentos d ON p.id_departamento = d.id_departamento
ORDER BY p.DNI;
```
![Consulta 1](Cap_Consultas2/Cp1.jpeg)
---

### 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?

* **R:** **6 estudiantes distintos** (`2024-001`, `2024-002`, `2023-001`, `2023-002`, `2023-003` y `2022-002`), distribuidos en **8 registros de inscripción** dentro de asignaturas de ese departamento.
* **SQL:**

```sql
SELECT COUNT(DISTINCT i.matricula_estudiante) AS estudiantes_distintos,
       COUNT(*) AS total_inscripciones
FROM inscripciones i
JOIN grupos g ON i.id_grupo = g.id_grupo
JOIN asignaturas a ON g.codigo_asignatura = a.codigo
JOIN departamentos d ON a.id_departamento = d.id_departamento
WHERE d.nombre = 'Ciencias de la Computación';
```
![Consulta 1](Cap_Consultas2/Cp2.jpeg)
---

### 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)

* **R:** Se listan las **19 relaciones de prerequisitos** mostrando el código y nombre de la asignatura, el código y nombre de su prerequisito, y si es obligatorio.
* **SQL:**

```sql
SELECT a1.codigo AS codigo_asignatura,
       a1.nombre AS asignatura,
       a2.codigo AS codigo_prerequisito,
       a2.nombre AS prerequisito,
       pr.obligatorio
FROM prerequisitos pr
JOIN asignaturas a1 ON pr.asignatura = a1.codigo
JOIN asignaturas a2 ON pr.prerequisito = a2.codigo
ORDER BY a1.codigo, a2.codigo;
```
![Consulta 1](Cap_Consultas2/Cp3.jpeg)
---

### 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?

* **R:** **6 profesores** titulares (`P001`, `P003`, `P005`, `P007`, `P010` y `P012`).
* **SQL:**

```sql
SELECT COUNT(DISTINCT p.DNI) AS profesores_titulares
FROM profesores p
JOIN grupos g ON p.DNI = g.dni_profesor
WHERE p.categoria = 'TIT'
  AND g.semestre = '2024-1';
```
![Consulta 1](Cap_Consultas2/Cp4.jpeg)
---

### 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?

* **R:** **2 estudiantes** (`2023-004` Laura Sánchez Torres y `2023-005` Diego Ramírez Cruz, tutorados por `P003` María López Fernández).
* **SQL:**

```sql
SELECT COUNT(*) AS total_estudiantes
FROM estudiantes e
JOIN profesores p ON e.tutor_dni = p.DNI
JOIN departamentos d ON p.id_departamento = d.id_departamento
WHERE d.nombre = 'Matemáticas';
```
![Consulta 1](Cap_Consultas2/Cp5.jpeg)
---

### 26. ¿Cuál es el nombre del profesor con el salario más alto?

* **R:** **Patricia Hernández Cruz** (`P007`), con un salario de `$60,000.00`. *(La subconsulta escalar con `MAX` soporta empates en caso de existir).*
* **SQL:**

```sql
SELECT nombre || ' ' || apellido AS nombre_completo, salario
FROM profesores
WHERE salario = (SELECT MAX(salario) FROM profesores);
```
![Consulta 1](Cap_Consultas2/Cp6.jpeg)
---

### 27. ¿Cuántos profesores ganan más que el salario promedio?

* **R:** **6 profesores** ganan más que el salario promedio (`$46,266.67`); corresponden a los 6 profesores titulares cuyos salarios van de `$55,000.00` a `$60,000.00`.
* **SQL:**

```sql
SELECT COUNT(*) AS profesores_arriba_promedio
FROM profesores
WHERE salario > (SELECT AVG(salario) FROM profesores);
```
![Consulta 1](Cap_Consultas2/Cp7.jpeg)
---

### 28. ¿Cuál es el nombre del estudiante con el promedio más alto?

* **R:** **Carmen Flores Vega** (`2022-001`), con un promedio de `9.50`. *(La subconsulta con `MAX` contempla posibles empates).*
* **SQL:**

```sql
SELECT nombre || ' ' || apellido AS nombre_completo, promedio
FROM estudiantes
WHERE promedio = (SELECT MAX(promedio) FROM estudiantes);
```
![Consulta 1](Cap_Consultas2/Cp8.jpeg)
---

### 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?

* **R:** **5 asignaturas** superan el promedio general de créditos totales (`6.14`), sumando `7.0` créditos cada una (`CS202`, `CS302`, `SE202`, `NET201` y `SEC401`).
* **SQL:**

```sql
SELECT COUNT(*) AS asignaturas_arriba_promedio
FROM asignaturas
WHERE (creditos_teoria + creditos_practica) > (
    SELECT AVG(creditos_teoria + creditos_practica) FROM asignaturas
);
```
![Consulta 1](Cap_Consultas2/Cp9.jpeg)
---

### 30. ¿Qué departamento tiene el mayor presupuesto? (nombre)

* **R:** **Inteligencia Artificial**, con un presupuesto de `$600,000.00`. *(La subconsulta con `MAX` soporta empates).*
* **SQL:**

```sql
SELECT nombre, presupuesto
FROM departamentos
WHERE presupuesto = (SELECT MAX(presupuesto) FROM departamentos);
```
![Consulta 1](Cap_Consultas2/Cp10.jpeg)
---

### 31. ¿Qué departamento tiene más profesores? (nombre y cantidad)

* **R:** **Ciencias de la Computación**, con **3 profesores** (`P001`, `P002` y `P008`). *(Se usa `DENSE_RANK()` para incluir empates si los hubiera).*
* **SQL:**

```sql
WITH conteo_depto AS (
    SELECT d.nombre,
           COUNT(p.DNI) AS cantidad_profesores,
           DENSE_RANK() OVER (ORDER BY COUNT(p.DNI) DESC) AS rnk
    FROM departamentos d
    LEFT JOIN profesores p ON d.id_departamento = p.id_departamento
    GROUP BY d.id_departamento, d.nombre
)
SELECT nombre, cantidad_profesores
FROM conteo_depto
WHERE rnk = 1;
```
![Consulta 1](Cap_Consultas2/Cp11.jpeg)
---

### 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (nombre completo)

* **R:** **Ana García Martínez** (`P001`), con **4 grupos** (`CS101-A`, `CS102-A`, `CS102-B` y `CS202-A`). *(Se usa `DENSE_RANK()` para preservar empates).*
* **SQL:**

```sql
WITH grupos_prof AS (
    SELECT p.nombre || ' ' || p.apellido AS nombre_completo,
           COUNT(g.id_grupo) AS total_grupos,
           DENSE_RANK() OVER (ORDER BY COUNT(g.id_grupo) DESC) AS rnk
    FROM profesores p
    JOIN grupos g ON p.DNI = g.dni_profesor
    WHERE g.semestre = '2024-1'
    GROUP BY p.DNI, p.nombre, p.apellido
)
SELECT nombre_completo, total_grupos
FROM grupos_prof
WHERE rnk = 1;
```
![Consulta 1](Cap_Consultas2/Cp12.jpeg)
---

### 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)

* **R:** Únicamente **Ana García Martínez** (`P001`) tiene más de 2 estudiantes tutorados, con un total de **3 estudiantes** (`2023-001`, `2023-002` y `2021-003`).
* **SQL:**

```sql
SELECT p.DNI,
       p.nombre || ' ' || p.apellido AS tutor,
       COUNT(e.matricula) AS total_estudiantes
FROM profesores p
JOIN estudiantes e ON p.DNI = e.tutor_dni
GROUP BY p.DNI, p.nombre, p.apellido
HAVING COUNT(e.matricula) > 2
ORDER BY total_estudiantes DESC;
```
![Consulta 1](Cap_Consultas2/Cp13.jpeg)
---

### 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?

* **R:** **8.89** (`8.8947` sin redondeo, calculado sobre las 15 inscripciones con `estado = 'Aprobado'`).
* **SQL:**

```sql
SELECT ROUND(AVG(calificacion_final), 2) AS promedio_aprobados
FROM inscripciones
WHERE estado = 'Aprobado';
```
![Consulta 1](Cap_Consultas2/Cp14.jpeg)
---

### 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)

* **R:**
  * **Básico:** `4`
  * **Intermedio:** `8`
  * **Avanzado:** `7`
  * **Especialización:** `2`
* **SQL:**

```sql
SELECT nivel, COUNT(*) AS total_asignaturas
FROM asignaturas
GROUP BY nivel
ORDER BY CASE nivel
    WHEN 'Básico' THEN 1
    WHEN 'Intermedio' THEN 2
    WHEN 'Avanzado' THEN 3
    WHEN 'Especialización' THEN 4
END;
```
![Consulta 1](Cap_Consultas2/Cp15.jpeg)
---

### 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?

* **R:** **2 grupos** (`CS101-B` con `40/40` al límite y `MA101-B` con `46/45` en sobrecupo, evaluando la columna oficial `grupos.inscritos`).
* **SQL:**

```sql
SELECT COUNT(*) AS grupos_limite_o_sobrecupo
FROM grupos
WHERE inscritos >= cupo;
```
![Consulta 1](Cap_Consultas2/Cp16.jpeg)
---

### 37. ¿Cuántas asignaturas NO tienen prerequisitos?

* **R:** **6 asignaturas** (`CS101`, `MA101`, `SE201`, `SI201`, `NET201` y `SEC201`).
* **SQL:**

```sql
SELECT COUNT(*) AS asignaturas_sin_prerequisitos
FROM asignaturas a
WHERE NOT EXISTS (
    SELECT 1
    FROM prerequisitos pr
    WHERE pr.asignatura = a.codigo
);
```
![Consulta 1](Cap_Consultas2/Cp17.jpeg)
---

### 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?

* **R:** **1 profesor** (`Roberto Silva Moreno`, `P008`), tras la revisión 2027-1 donde el grupo `CS102-B` fue reasignado a `P001`.
* **SQL:**

```sql
SELECT COUNT(*) AS profesores_sin_grupos
FROM profesores p
WHERE NOT EXISTS (
    SELECT 1
    FROM grupos g
    WHERE g.dni_profesor = p.DNI
      AND g.semestre = '2024-1'
);
```
![Consulta 1](Cap_Consultas2/Cp18.jpeg)
---

### 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?

* **R:** **8 estudiantes** superan el promedio general (`8.66`), con promedios entre `8.70` y `9.50`.
* **SQL:**

```sql
SELECT COUNT(*) AS estudiantes_arriba_promedio
FROM estudiantes
WHERE promedio > (SELECT AVG(promedio) FROM estudiantes);
```
![Consulta 1](Cap_Consultas2/Cp19.jpeg)
---

### 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1?

* **R:** Existe un **triple empate** en el primer lugar con **3 inscripciones** cada una:
  1. `CS101` — **Introducción a la Programación**
  2. `CS102` — **Estructuras de Datos**
  3. `CS301` — **Inteligencia Artificial**
* **SQL:**

```sql
WITH popularidad AS (
    SELECT a.codigo,
           a.nombre AS asignatura,
           COUNT(i.id_inscripcion) AS total_inscripciones,
           DENSE_RANK() OVER (ORDER BY COUNT(i.id_inscripcion) DESC) AS rnk
    FROM asignaturas a
    JOIN grupos g ON a.codigo = g.codigo_asignatura
    JOIN inscripciones i ON g.id_grupo = i.id_grupo
    WHERE g.semestre = '2024-1'
    GROUP BY a.codigo, a.nombre
)
SELECT codigo, asignatura, total_inscripciones
FROM popularidad
WHERE rnk = 1
ORDER BY codigo;
```
![Consulta 1](Cap_Consultas2/Cp20.jpeg)