# ============================================================
# FALLECIDOS EN ACCIDENTES DE TRÁNSITO · ECUADOR 2016-2021
# Análisis exploratorio y multivariante (PCA + clustering jerárquico)
# Datos: vista lvSiniestros (SQL Server)
# Autor: José León Veliz
# NOTA: reconstrucción del script original (que no se conservó), siguiendo los
# pasos del informe del taller. Aún no se ha vuelto a ejecutar.
# ============================================================

# ---------- 1. Librerías ----------
# install.packages(c("DBI", "odbc", "FactoMineR", "factoextra", "corrplot"))  # una sola vez
library(DBI)          # interfaz genérica para bases de datos
library(odbc)         # driver ODBC para conectarse a SQL Server
library(FactoMineR)   # PCA()
library(factoextra)   # gráficos de PCA y clusters
library(corrplot)     # gráfico de cos2

# ---------- 2. Conexión y lectura de la vista ----------
# Las credenciales se leen de variables de entorno (no se escriben en el código)
con <- dbConnect(odbc::odbc(),
                 dsn = "dsn_talleres",                 # DSN configurado en Windows
                 uid = Sys.getenv("DB_USER"),          # usuario de SQL Server
                 pwd = Sys.getenv("DB_PASS"))          # contraseña de SQL Server
dat <- dbGetQuery(con, "select * from lvSiniestros")   # una fila por tipo de accidente
dbDisconnect(con)                                      # cerramos la conexión

# ---------- 3. Preparación ----------
row.names(dat) <- dat$Tipo_de_accidente                # nombres de fila = tipo de accidente
datosC <- dat[, setdiff(names(dat), c("Tipo_de_accidente", "Total"))]   # solo las variables de perfil
prop <- datosC / dat$Total                             # proporciones: quitamos el efecto del volumen
round(prop, 3)                                         # tabla de perfiles (ej. Atropello: 90 % peatones)
datosC <- scale(prop)                                  # estandarizamos (media 0, desv. 1)

# Guardamos todos los gráficos en un solo PDF
pdf("graficos_siniestros.pdf", width = 10, height = 7)

# ---------- 4. Exploración ----------
boxplot(prop, las = 2,                                 # proporciones sin estandarizar
        col = "lightblue",
        main = "Proporción de cada perfil de víctima por tipo de accidente")

# ---------- 5. Análisis de componentes principales ----------
pca <- PCA(datosC, scale.unit = FALSE, graph = FALSE)  # ya está estandarizado
print(get_eigenvalue(pca))                             # varianza explicada por componente
fviz_eig(pca, addlabels = TRUE)                        # scree plot
corrplot(get_pca_var(pca)$cos2, is.corr = FALSE)       # calidad de representación (cos2)
fviz_pca_var(pca, col.var = "cos2", repel = TRUE)      # círculo de correlaciones
fviz_pca_biplot(pca, repel = TRUE)                     # tipos de accidente + variables

# ---------- 6. Clustering jerárquico ----------
d <- dist(datosC, method = "euclidean")                # distancias entre tipos de accidente
fviz_dist(d) + labs(title = "Matriz de distancias")    # mapa de calor de distancias
hc <- hclust(d, method = "ward.D2")                    # método de Ward
fviz_dend(hc, k = 3, rect = TRUE)                      # dendrograma con 3 grupos
grupos <- cutree(hc, k = 3)                            # asignación de cada tipo a un grupo
fviz_cluster(list(data = datosC, cluster = grupos),    # grupos sobre las dos primeras dimensiones
             repel = TRUE, main = "Grupos de tipos de accidente")
print(grupos)                                          # resultado en consola

dev.off()                                              # cerramos el PDF
