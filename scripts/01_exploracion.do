*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* OBJETIVO : Explorar las variables antes de limpiar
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

* Rutas relativas
global raw   "$root/datos_raw"
global clean "$root/datos_clean"
global out   "$root/outputs"

*--- BASE 1: Sumaria 2019 ---
use "$raw/687-Modulo34/sumaria-2019.dta", clear
describe, short
describe conglome vivienda hogar ubigeo estrato factor07 pobreza mieperho percepho gashog2d
codebook estrato pobreza, tabulate(10)  

*--- BASE 2: Sumaria 2025 ---
use "$raw/1031-Modulo34/sumaria-2025.dta", clear
describe, short
describe conglome vivienda hogar ubigeo estrato factor07 pobreza mieperho percepho gashog2d
codebook estrato pobreza, tabulate(10)

*--- BASE 3: Educación 2019 ---
use "$raw/687-Modulo03/enaho01a-2019-300.dta", clear
describe, short
describe conglome vivienda hogar codperso p203 p301a
codebook p203 p301a, tabulate(15)

*--- BASE 4: Educación 2025 ---
use "$raw/1031-Modulo03/enaho01a-2025-300.dta", clear
describe, short
describe conglome vivienda hogar codperso p203 p301a
codebook p203 p301a, tabulate(15)