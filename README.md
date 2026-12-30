# Características del hogar y pobreza monetaria en la región Cusco: evidencia de la ENAHO 2019 y 2025

Proyecto integrador del curso **Análisis de Datos Económicos**, Facultad de Economía, Universidad Nacional de San Antonio Abad del Cusco (UNSAAC).
Docente: Olga Vargas Zapata.

**Integrantes:** Aguilar Mamani, Deysi · Aguilar Moreano, Analia Nicole · Chilo Baez, Rubi Mariluz · Quispe Tacca, Everth Arturo

## Pregunta de investigación

¿Qué características del hogar (tamaño, miembros por perceptor de ingreso, área de residencia y educación del jefe de hogar) se asocian con la probabilidad de que un hogar del Cusco sea pobre monetario, y cómo cambió esa situación entre 2019 y 2025? Como extensión: ¿qué inflación cabe esperar hasta 2027 y qué implica para el poder adquisitivo de los hogares pobres?

## Resultados principales

| Indicador | 2019 | 2025 |
|---|---|---|
| Pobreza monetaria (% de personas) | 23,0 | 18,8 |
| Pobreza rural (% de personas) | 35,4 | 24,3 |
| Coeficiente de Gini del gasto real | 0,347 | 0,298 |

- La caída de la pobreza solo es estadísticamente significativa en el área rural (p = 0,008).
- La educación del jefe de hogar es el factor más asociado con menor pobreza; el tamaño del hogar y la dependencia económica, con mayor pobreza.
- La inflación de Lima llegó a 6,3 % en noviembre de 2026. Para diciembre de 2027 los modelos proyectan entre 3,3 % (tendencia + dummies) y 6,2 % (Holt-Winters), frente al 2,0 % del BCRP.

El informe completo está en [`reportes/informe_final.html`](reportes/informe_final.html) (descárguelo y ábralo en el navegador).

## Unidad III (a): series de tiempo

- Serie: IPC de Lima Metropolitana (BCRP, PN38705PM), enero 2010 - noviembre 2026, descargada automáticamente con la API del BCRP.
- Transformaciones: inflación mensual y a 12 meses.
- Descomposición multiplicativa: tendencia-ciclo (media móvil 2x12), factores estacionales, ciclo (filtro Hodrick-Prescott, lambda = 14 400) y componente irregular.
- Estacionalidad: marzo es el mes con mayor inflación promedio (inicio del año escolar y lluvias).
- Figuras 6, 7 y 8 en outputs/graficos.


## Unidad III (b): pronóstico y backtesting

- Modelos: Naive, Naive estacional, Holt-Winters (búsqueda en grilla de alfa, beta y gamma) y tendencia lineal + dummies estacionales.
- Validación fuera de muestra: estimación 2010-2024 y prueba enero 2025 - noviembre 2026.
- Mejor modelo a corto plazo (2025): Holt-Winters (MAPE 0,19 %). En todo el periodo de prueba: tendencia + dummies (MAPE 0,73 %).
- Pronóstico a diciembre de 2027: entre 3,3 % y 6,2 %, frente al 2,0 % del BCRP.
- Figuras 9 y 10 en outputs/graficos.
  
## Estructura del repositorio

```
├── datos_raw/        Microdatos del INEI (NO se suben a GitHub; ver datos_raw/LEEME.md)
├── datos_clean/      Bases generadas por el código (se recrean con 00_master.do)
├── scripts/
│   ├── 00_master.do        Ejecuta todo el proyecto en orden
│   ├── 01_exploracion.do   Unidad I:  revisión de las bases
│   ├── 02_limpieza.do      Unidad I:  depuración, fusiones y svyset
│   ├── 03_indicadores.do   Unidad II: deflactación, pobreza, gasto y Gini
│   ├── 04_graficos.do      Unidad II: Figuras 1 a 5
│   ├── 05_modelos.do       Unidad II: pruebas de hipótesis y regresiones
│   ├── 06_series.do        Unidad III: IPC del BCRP (API) y descomposición
│   ├── 07_pronostico.do    Unidad III: Naive, Holt-Winters, tendencia + dummies, backtesting
│   └── 08_informe.do       Compila el reporte dinámico con dyndoc
├── outputs/          Bitácoras (.log), gráficos (.png) y tabla de regresiones (.rtf)
└── reportes/         informe_final.txt (fuente dyndoc) e informe_final.html (informe)
```

## Cómo reproducir

1. Clonar el repositorio (GitHub Desktop: *File > Clone repository*).
2. Colocar los microdatos del INEI en `datos_raw/` según [`datos_raw/LEEME.md`](datos_raw/LEEME.md).
3. Descarga directa: [datos_raw.zip](https://drive.google.com/file/d/1PqXOxSehtBJ0_xXXVNc4YXGVaCCA8Q98/view?usp=sharing).
4. Abrir Stata 16 y elegir la carpeta del repositorio como carpeta de trabajo: *Archivo > Cambiar directorio de trabajo*.
5. Ejecutar `scripts/00_master.do`. Todas las rutas son relativas; no hay que editar ningún script.

Requiere conexión a internet: se instalan los paquetes `ineqdeco`, `glcurve` y `estout` de SSC y se descarga el IPC desde la API del BCRP.

## Fuentes

- INEI. Encuesta Nacional de Hogares (ENAHO) 2019 (código 687) y 2025 (código 1031), módulos 34 y 03.
- INEI. Deflactores temporales y espaciales del gasto, base 2025.
- BCRP. Serie PN38705PM, Índice de precios Lima Metropolitana (API de series estadísticas).
- BCRP. Reportes de Inflación de diciembre de 2025 y diciembre de 2026.

## Cómo colaborar

1. Antes de empezar: **Fetch origin / Pull** para tener la última versión.
2. Crear una rama con su nombre y la tarea (por ejemplo, `deysi/modelo-logit`).
3. Hacer los cambios, probar que `00_master.do` corre sin errores y hacer *commit* con un mensaje claro.
4. Subir la rama (*Push*) y abrir un *Pull Request* para que otro integrante lo revise antes de unirlo a `main`.
