# Fallecidos en accidentes de tránsito en Ecuador (2016-2021)
### Análisis exploratorio y multivariante con SQL Server + R

Proyecto de **Ingeniería de Datos** (ESPOL) · Autor: **José León Veliz**

> **Nota:** el script de R (y la parte final del SQL: calidad de datos y vista `lvSiniestros`) es una **reconstrucción** del análisis original, hecha a partir de los pasos documentados en el informe del taller. Los archivos originales no se conservaron y esta versión todavía no se ha vuelto a ejecutar. Las cifras de la sección *Resultados* (Dim1 ≈ 49,8 %, Dim2 ≈ 25,4 % y los 3 grupos) vienen de la corrida original.

**Stack:** SQL Server (T-SQL, vistas, pivot con `CASE WHEN`) · R (`DBI`/`odbc`, `FactoMineR`, `factoextra`) · PCA · clustering jerárquico

## ¿Qué pregunta responde?
¿Qué tipos de accidente de tránsito tienen un perfil de víctimas parecido? Por ejemplo, ¿en cuáles mueren sobre todo peatones y en cuáles ocupantes del vehículo? ¿Influyen el género o el estado civil?

## Flujo de trabajo
```
CSV (16.526 registros)  ──►  SQL Server  ──►  vista lvSiniestros  ──►  R (ODBC)  ──►  PCA + clusters
     datos abiertos          limpieza y        1 fila por tipo de        proporciones     gráficos e
                             exploración       accidente                 y escalado       interpretación
```

1. **Importación y exploración en SQL Server** (`sql/01_exploracion_y_vista.sql`): frecuencias y porcentajes por género, tipo de accidente, condición de la víctima, estado civil y cantón.
2. **Calidad de datos:**
   - 88 registros sin tipo de accidente se excluyen del análisis multivariante.
   - La fecha venía como texto `DD/MM/AAAA` y se convirtió con `TRY_CONVERT(DATE, campo, 103)`.
   - 163 registros con fecha anterior a 2016 se mantienen: son cobros rezagados que sí pertenecen al período oficial.
3. **Decisión de diseño:** el primer pivot por provincia mostraba que Guayas y Pichincha dominaban solo por su tamaño. Por eso la unidad de análisis pasó a ser el **tipo de accidente** (choque, atropello, volcamiento, caída, desconocido).
4. **Vista `lvSiniestros`:** una fila por tipo de accidente y columnas con el conteo de víctimas por género, condición (ocupante, peatón, bicicleta) y estado civil.
5. **Análisis en R** (`R/analisis_multivariante.R`):
   - Conversión de conteos a **proporciones por fila**, para comparar perfiles y no volúmenes (choque tiene más de 8.500 casos y caída solo unos 400).
   - Estandarización y **PCA** (scree plot, cos², círculo de correlaciones, biplot).
   - **Clustering jerárquico** (distancia euclídea, método de Ward) y corte en 3 grupos.

## Resultados principales
*(De la corrida original del taller.)*

- Las dos primeras dimensiones explican cerca del **75 %** de la variabilidad (Dim1 ≈ 49,8 %, Dim2 ≈ 25,4 %).
- **Dim1** separa los accidentes de **ocupantes** (choque, volcamiento) de los de **peatones** (atropello).
- **Dim2** se asocia sobre todo con el **género** de la víctima.
- El dendrograma forma 3 grupos:
  | Grupo | Tipos de accidente | Perfil |
  |---|---|---|
  | 1 | Choque, Volcamiento, Caída | Predominan las víctimas que iban dentro del vehículo |
  | 2 | Atropello | Alrededor del 90 % de las víctimas son peatones |
  | 3 | Desconocido | Perfil mixto, sin un patrón claro |
- Choque y volcamiento son los tipos más parecidos entre sí; choque y atropello, los más distintos.

## Estructura
```
.
├── sql/
│   └── 01_exploracion_y_vista.sql   # exploración, calidad de datos y vista lvSiniestros
├── R/
│   └── analisis_multivariante.R     # proporciones, PCA y clustering (comentado línea por línea)
└── data/
    └── README.md                    # cómo obtener e importar los datos
```

## Cómo reproducir
1. Importar el CSV a SQL Server (ver `data/README.md`).
2. Ejecutar `sql/01_exploracion_y_vista.sql` para crear la vista `lvSiniestros`.
3. Crear un DSN ODBC llamado `dsn_talleres` que apunte a la base.
4. Definir las variables de entorno `DB_USER` y `DB_PASS` y correr `R/analisis_multivariante.R`. Los gráficos se guardan en `graficos_siniestros.pdf`.

## Limitaciones
- Con solo 5 tipos de accidente, el PCA y los clusters son **descriptivos**: muestran patrones, no permiten inferencia.
- El dataset solo incluye fallecidos cuyos beneficiarios cobraron la protección, así que no representa todos los siniestros del país.
