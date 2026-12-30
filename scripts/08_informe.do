*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* ARCHIVO  : 08_informe.do  (Entrega final - Unidad III)
* OBJETIVO : Compilar el reporte dinámico final con dyndoc
*            reportes/informe_final.txt  -->  reportes/informe_final.html
*==============================================================
* Requisitos: haber ejecutado antes los scripts 01 a 07 (o el 00_master),
* porque el reporte lee las bases de datos_clean y los gráficos de
* outputs/graficos. Los números del texto se calculan al compilar.
*==============================================================
clear all
set more off

* Ruta del proyecto (relativa): la carpeta de trabajo de Stata debe ser la
* carpeta del proyecto (Archivo > Cambiar directorio de trabajo). Si Stata
* está en scripts/ o reportes/, sube un nivel automáticamente.
global root = subinstr("`c(pwd)'", "\", "/", .)
if inlist(substr("$root", -8, .), "/scripts", "reportes") {
    quietly cd ..
    global root = subinstr("`c(pwd)'", "\", "/", .)
}
capture confirm file "$root/scripts/00_master.do"
if _rc {
    display as error "Stata no está en la carpeta del proyecto."
    display as error "Use Archivo > Cambiar directorio de trabajo y elija la carpeta del repositorio."
    exit 601
}

* dyndoc busca las imágenes desde la carpeta de trabajo: nos ubicamos en reportes/
cd "$root/reportes"

* embedimage incrusta las imágenes dentro del HTML: el informe queda
* en UN solo archivo que se puede enviar o abrir en cualquier computadora
capture noisily dyndoc "$root/reportes/informe_final.txt", ///
       saving("$root/reportes/informe_final.html") replace embedimage
local err = _rc
cd "$root"
if `err' exit `err'
display as result _newline "Reporte generado: $root/reportes/informe_final.html"
*============================ FIN ==============================
