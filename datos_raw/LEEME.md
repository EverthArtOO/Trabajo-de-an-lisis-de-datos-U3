# Datos de origen (datos_raw)

Los microdatos del INEI **no se suben a GitHub** porque son pesados. Cada integrante debe colocarlos en esta carpeta con la estructura exacta de abajo. Se pueden descargar del Portal de Microdatos del INEI o copiar de la carpeta compartida del grupo.

**Descarga directa (recomendada):** [datos_raw.zip en Google Drive](https://drive.google.com/file/d/1PqXOxSehtBJ0_xXXVNc4YXGVaCCA8Q98/view?usp=sharing). Descomprima el archivo dentro de esta carpeta para obtener la estructura de abajo.

## Archivos necesarios

```
datos_raw/
├── 687-Modulo34/
│   └── sumaria-2019.dta
├── 687-Modulo03/
│   └── enaho01a-2019-300.dta
├── 1031-Modulo34/
│   ├── sumaria-2025.dta
│   └── ConstVarGasto-Metodologia actualizada_2025/Gasto2025/Bases/
│       └── deflactores_base2025_new.dta
└── 1031-Modulo03/
    └── enaho01a-2025-300.dta
```

## Cómo descargarlos

1. Ingresar al Portal de Microdatos del INEI: https://proyectos.inei.gob.pe/microdatos/
2. Consulta por encuestas > ENAHO Metodología actualizada > Condiciones de vida y pobreza - ENAHO.
3. Año 2019, periodo anual (código 687): descargar en formato STATA los módulos 34 (Sumarias) y 03 (Educación).
4. Año 2025, periodo anual (código 1031): descargar en formato STATA los módulos 34 y 03.
5. Descomprimir cada archivo dentro de esta carpeta con los nombres de arriba (sin carpetas anidadas).

El IPC de Lima Metropolitana **no hay que descargarlo**: `scripts/06_series.do` lo obtiene automáticamente de la API del BCRP.
