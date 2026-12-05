## Ejercicio 1.3. Una pregunta en tres lenguajes

* **Pregunta del dominio:** ¿Qué tickets (ticket) incluyen todos los productos registrados en el catálogo (productos)?

### 1. Álgebra relacional
```text
π ticket, cod_barra (incluir) ÷ π cod_barra (productos)
```

<img width="646" height="481" alt="image" src="https://github.com/user-attachments/assets/8b42c8a6-e1fb-4540-a15c-afa48124e4a2" />

---
### 2. Cálculo relacional de tuplas (TRC)

{ i1.ticket | incluir(i1) and not exists p (productos(p) and not exists i2 (incluir(i2) and i2.ticket = i1.ticket and i2.cod_barra = p.cod_barra)) }

<img width="1366" height="768" alt="image" src="https://github.com/user-attachments/assets/6ca67b5d-a3d6-4e31-a0f3-219bbf575cdd" />

<img width="654" height="330" alt="image" src="https://github.com/user-attachments/assets/d0a2e37f-dad6-4ae6-92f9-8e2834fff1a5" />

---

### 3. SQL (PostgreSQL)

SELECT DISTINCT i1.ticket
FROM incluir i1
WHERE NOT EXISTS (
    SELECT p.cod_barra
    FROM productos p
    WHERE NOT EXISTS (
        SELECT 1
        FROM incluir i2
        WHERE i2.ticket = i1.ticket
          AND i2.cod_barra = p.cod_barra
    )
);

<img width="562" height="443" alt="image" src="https://github.com/user-attachments/assets/0ac3ae0c-7984-4373-a3bc-7bdab13d9a1f" />

---

### Comparación: ¿Qué lenguaje dice cómo y cuáles dicen qué?
* **Dice cómo obtener el resultado (lenguaje procedural):** El **Álgebra Relacional**, porque especifica explícitamente la secuencia de operaciones y transformaciones sobre los conjuntos de datos: primero proyectar los pares (ticket, cod_barra) de incluir , después proyectar todos los cod_barra de productos, y finalmente aplicar el operador de división entre ambos resultados.
* **Dicen solo qué se quiere obtener (lenguajes declarativos):** Tanto el **Cálculo Relacional de Tuplas** como **SQL**, porque describen únicamente la propiedad lógica que deben cumplir las filas resultantes ("tickets tales que no exista ningún producto del catálogo que falte en ese ticket"), sin indicar el orden de ejecución ni el algoritmo interno que el motor debe seguir para evaluarlas.

### Comprobación de equivalencia
Al ejecutar las tres consultas sobre el mismo conjunto de datos (11 filas en incluir y 20 filas en productos), **los tres lenguajes devuelven exactamente el mismo resultado: 0 filas (conjunto vacío)**, confirmando que ningún ticket contiene la totalidad de los productos del catálogo










