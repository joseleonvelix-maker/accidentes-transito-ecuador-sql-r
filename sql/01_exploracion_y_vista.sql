-- ============================================================
-- FALLECIDOS EN ACCIDENTES DE TRÁNSITO · ECUADOR 2016-2021
-- Exploración en SQL Server y vista para el análisis en R
-- Autor: José León Veliz
-- ============================================================
-- La tabla [datos_fallecidos_accidentes_transito] se importa desde el CSV
-- con el asistente de SSMS (Database > Tasks > Import Flat File).


-- ------------------------------------------------------------
-- 1. Exploración inicial
-- ------------------------------------------------------------

-- Visualizamos los datos
SELECT * FROM [dbo].[datos_fallecidos_accidentes_transito];

-- Total de registros (16.526)
SELECT COUNT(*) AS total_registros
FROM [dbo].[datos_fallecidos_accidentes_transito];


-- ------------------------------------------------------------
-- 2. Análisis univariante (frecuencias y porcentajes)
-- ------------------------------------------------------------

-- Género de la víctima
SELECT [Género_de_la_víctima], COUNT(*) AS n,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS porcentaje
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Género_de_la_víctima];

-- Tipo de accidente
SELECT [Tipo_de_accidente], COUNT(*) AS n,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS porcentaje
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Tipo_de_accidente]
ORDER BY n DESC;

-- Situación de la víctima en el momento del accidente
SELECT [Condición], COUNT(*) AS n
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Condición];

-- Estado civil de la víctima
SELECT [Estado_Civil_de_la_víctima], COUNT(*) AS n
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Estado_Civil_de_la_víctima];

-- Cantones
SELECT [Cantón], COUNT(*) AS n
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Cantón]
ORDER BY n DESC;


-- ------------------------------------------------------------
-- 3. Calidad de datos
-- ------------------------------------------------------------

-- Registros sin tipo de accidente (88): se excluyen del análisis multivariante
SELECT COUNT(*) AS sin_tipo
FROM [dbo].[datos_fallecidos_accidentes_transito]
WHERE [Tipo_de_accidente] IS NULL;

-- La fecha viene como texto DD/MM/AAAA: se convierte con TRY_CONVERT (estilo 103)
SELECT YEAR(TRY_CONVERT(DATE, [Fecha_Siniestro], 103)) AS anio, COUNT(*) AS n
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY YEAR(TRY_CONVERT(DATE, [Fecha_Siniestro], 103))
ORDER BY anio;
-- Nota: 163 registros tienen fecha anterior a 2016. Son casos rezagados:
-- el siniestro ocurrió antes, pero el cobro se hizo dentro del período 2016-2021.


-- ------------------------------------------------------------
-- 4. Pivot por provincia (primera exploración)
-- ------------------------------------------------------------
SELECT [Provincia],
       SUM(CASE WHEN [Género_de_la_víctima] = 'MASCULINO' THEN 1 ELSE 0 END) AS Masculino,
       SUM(CASE WHEN [Género_de_la_víctima] = 'FEMENINO'  THEN 1 ELSE 0 END) AS Femenino,
       SUM(CASE WHEN [Tipo_de_accidente] = 'CHOQUE'       THEN 1 ELSE 0 END) AS Choque,
       SUM(CASE WHEN [Tipo_de_accidente] = 'ATROPELLO'    THEN 1 ELSE 0 END) AS Atropello,
       SUM(CASE WHEN [Tipo_de_accidente] = 'VOLCAMIENTO'  THEN 1 ELSE 0 END) AS Volcamiento,
       SUM(CASE WHEN [Tipo_de_accidente] = 'CAIDA'        THEN 1 ELSE 0 END) AS Caida,
       SUM(CASE WHEN [Tipo_de_accidente] = 'DESCONOCIDO'  THEN 1 ELSE 0 END) AS Desconocido,
       COUNT(*) AS Total
FROM [dbo].[datos_fallecidos_accidentes_transito]
GROUP BY [Provincia]
ORDER BY Total DESC;
-- Por provincia, Guayas y Pichincha dominan solo por volumen.
-- Por eso la unidad de análisis final es el TIPO DE ACCIDENTE.


-- ------------------------------------------------------------
-- 5. Vista para R: perfil de víctimas por tipo de accidente
-- ------------------------------------------------------------
-- Usar CREATE VIEW la primera vez y ALTER VIEW si ya existe
CREATE VIEW lvSiniestros
AS
SELECT [Tipo_de_accidente],
       SUM(CASE WHEN [Género_de_la_víctima] = 'MASCULINO' THEN 1 ELSE 0 END)       AS Masculino,
       SUM(CASE WHEN [Género_de_la_víctima] = 'FEMENINO'  THEN 1 ELSE 0 END)       AS Femenino,
       SUM(CASE WHEN [Condición] = 'OCUPANTE'  THEN 1 ELSE 0 END)                  AS Ocupante,
       SUM(CASE WHEN [Condición] = 'PEATÓN'    THEN 1 ELSE 0 END)                  AS Peaton,
       SUM(CASE WHEN [Condición] = 'BICICLETA' THEN 1 ELSE 0 END)                  AS Bicicleta,
       SUM(CASE WHEN [Estado_Civil_de_la_víctima] = 'CASADO/A'     THEN 1 ELSE 0 END) AS Casado,
       SUM(CASE WHEN [Estado_Civil_de_la_víctima] = 'SOLTERO/A'    THEN 1 ELSE 0 END) AS Soltero,
       SUM(CASE WHEN [Estado_Civil_de_la_víctima] = 'DIVORCIADO/A' THEN 1 ELSE 0 END) AS Divorciado,
       SUM(CASE WHEN [Estado_Civil_de_la_víctima] = 'VIUDO/A'      THEN 1 ELSE 0 END) AS Viudo,
       COUNT(*) AS Total
FROM [dbo].[datos_fallecidos_accidentes_transito]
WHERE [Tipo_de_accidente] IS NOT NULL
GROUP BY [Tipo_de_accidente];

-- Verificar la vista
SELECT * FROM lvSiniestros ORDER BY Total DESC;
