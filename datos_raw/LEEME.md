# Datos de origen (datos_raw)

Los microdatos del INEI ya vienen en esta carpeta, en los `.zip` originales del portal. **No hay que hacer nada**: `scripts/01_exploracion.do` los descomprime la primera vez que se ejecuta el proyecto.

| Archivo | Contenido |
|---|---|
| `687-Modulo34.zip` | ENAHO 2019, Sumarias |
| `687-Modulo03.zip` | ENAHO 2019, Educación |
| `1031-Modulo34.zip` | ENAHO 2025, Sumarias y deflactores |
| `1031-Modulo03.zip` | ENAHO 2025, Educación |

Las bases descomprimidas no se suben a GitHub porque una de ellas pesa más de 400 MB y el límite es de 100 MB por archivo.

**Alternativa manual:** si la descompresión automática falla, descargue [datos_raw.zip de Google Drive](https://drive.google.com/file/d/1PqXOxSehtBJ0_xXXVNc4YXGVaCCA8Q98/view?usp=sharing) y descomprímalo en la carpeta principal del repositorio (la que contiene `scripts/`), porque ese archivo ya incluye la carpeta `datos_raw`.

## Estructura después de descomprimir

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

## Cómo descargarlos del INEI (opcional)

1. Ingresar al Portal de Microdatos del INEI: https://proyectos.inei.gob.pe/microdatos/
2. Consulta por encuestas > ENAHO Metodología actualizada > Condiciones de vida y pobreza - ENAHO.
3. Año 2019, periodo anual (código 687): descargar en formato STATA los módulos 34 (Sumarias) y 03 (Educación).
4. Año 2025, periodo anual (código 1031): descargar en formato STATA los módulos 34 y 03.
5. Descomprimir cada archivo dentro de esta carpeta con los nombres de arriba (sin carpetas anidadas).

El IPC de Lima Metropolitana **no hay que descargarlo**: `scripts/06_series.do` lo obtiene automáticamente de la API del BCRP.
