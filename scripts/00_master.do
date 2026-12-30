*==============================================================
* PROYECTO : Características del hogar y pobreza monetaria en la
*            región Cusco: evidencia de la ENAHO 2019 y 2025
* ARCHIVO  : 00_master.do  (ejecuta TODO el proyecto)
* CURSO    : Análisis de Datos Económicos - UNSAAC
* AUTORES  : Aguilar Mamani, Deysi; Aguilar Moreano, Analia Nicole;
*            Chilo Baez, Rubi Mariluz; Quispe Tacca, Everth Arturo
* SOFTWARE : Stata 16
*==============================================================
* INSTRUCCIONES PARA REPRODUCIR EL PROYECTO
*  1. Clone o descargue el repositorio. Los microdatos del INEI ya vienen
*     en datos_raw (.zip) y se descomprimen solos la primera vez.
*  2. En Stata: Archivo > Cambiar directorio de trabajo > elija la
*     carpeta del proyecto. TODAS las rutas son relativas a esa carpeta:
*     no hay que editar ningún script.
*  3. Necesita conexión a internet: se instalan paquetes de SSC
*     (ineqdeco, glcurve, estout) y se descarga el IPC del BCRP.
*  4. Ejecute este archivo con Ctrl + D. Demora menos de un minuto.
*
* FLUJO DEL PROYECTO
*  Unidad I  : 01_exploracion -> 02_limpieza   (base depurada)
*  Unidad II : 03_indicadores -> 04_graficos -> 05_modelos
*  Unidad III: 06_series      -> 07_pronostico -> 08_informe (reporte)
*==============================================================
version 16
clear all
set more off

*--------------------------------------------------------------
* PASO 1. CARPETA DEL PROYECTO (ruta relativa)
*--------------------------------------------------------------
* Si Stata está en scripts/ o reportes/, sube un nivel automáticamente.
global root = subinstr("`c(pwd)'", "\", "/", .)
if inlist(substr("$root", -8, .), "/scripts", "reportes") {
    quietly cd ..
    global root = subinstr("`c(pwd)'", "\", "/", .)
}

local scripts "01_exploracion 02_limpieza 03_indicadores 04_graficos 05_modelos 06_series 07_pronostico 08_informe"

* Verificación: ¿estamos en la carpeta correcta y están todos los scripts?
local faltan ""
foreach s of local scripts {
    capture confirm file "$root/scripts/`s'.do"
    if _rc local faltan "`faltan' `s'.do"
}
if "`faltan'" != "" {
    display as error _newline "No se encontraron estos archivos en $root/scripts:"
    foreach m of local faltan {
        display as error "   - `m'"
    }
    display as error "Use Archivo > Cambiar directorio de trabajo y elija la carpeta del proyecto."
    exit 601
}

* Verificación: ¿están los microdatos del INEI (.zip o ya descomprimidos)?
local sin_datos ""
foreach f in 687-Modulo34/sumaria-2019    687-Modulo03/enaho01a-2019-300 ///
             1031-Modulo34/sumaria-2025   1031-Modulo03/enaho01a-2025-300 {
    local modulo = substr("`f'", 1, strpos("`f'", "/") - 1)
    capture confirm file "$root/datos_raw/`f'.dta"
    if _rc {
        capture confirm file "$root/datos_raw/`modulo'.zip"
        if _rc local sin_datos "`sin_datos' `modulo'.zip"
    }
}
if "`sin_datos'" != "" {
    display as error _newline "Faltan microdatos del INEI en datos_raw:`sin_datos'"
    display as error "Siga las instrucciones de datos_raw/LEEME.md y vuelva a ejecutar."
    exit 601
}
display as result _newline "Carpeta del proyecto: $root"

*--------------------------------------------------------------
* PASO 2. EJECUCIÓN EN ORDEN
*--------------------------------------------------------------
local inicio "`c(current_time)'"
local n = 0
foreach s of local scripts {
    local ++n
    display as result _newline "{hline 70}"
    display as result "[`n'/8] Ejecutando `s'.do   (hora: `c(current_time)')"
    display as result "{hline 70}"
    capture noisily do "$root/scripts/`s'.do"
    if _rc {
        local err = _rc
        capture log close _all
        display as error _newline "ERROR en `s'.do, código r(`err'). Revise el mensaje en rojo de arriba."
        exit `err'
    }
}

*--------------------------------------------------------------
* PASO 3. RESUMEN
*--------------------------------------------------------------
display as result _newline "{hline 70}"
display as result "PROYECTO COMPLETO.  Inicio: `inicio'   Fin: `c(current_time)'"
display as result "{hline 70}"
display as text "Bases limpias : $root/datos_clean"
display as text "Gráficos      : $root/outputs/graficos  (Figuras 1 a 10)"
display as text "Bitácoras     : $root/outputs  (bitacora_*.log)"
display as text "Regresiones   : $root/outputs/tabla_regresiones.rtf"
display as text "INFORME FINAL : $root/reportes/informe_final.html"
*============================ FIN ==============================
