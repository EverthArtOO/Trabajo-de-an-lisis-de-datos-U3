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

*--- PASO 0: descomprimir las bases del INEI (solo la primera vez) ---
* El repositorio guarda los .zip originales, porque las bases descomprimidas
* superan el límite de 100 MB por archivo de GitHub.
* Se trabaja dentro de datos_raw con nombres cortos: unzipfile puede fallar si
* la ruta completa tiene tildes o eñes. Si falla, se usa el descompresor del
* sistema operativo (tar en Windows 10/11 y Mac, unzip en Linux).
capture program drop descomprime
program define descomprime
    args zip base
    confirm file "`zip'"
    display as text "Descomprimiendo `zip' ..."
    capture unzipfile "`zip'", replace
    local falla = _rc
    capture confirm file "`base'"
    if _rc | `falla' {
        if "`c(os)'" == "Unix" {
            shell unzip -o -q "`zip'"
        }
        else {
            shell tar -xf "`zip'"
        }
    }
    confirm file "`base'"
end

cd "$raw"
foreach f in 687-Modulo34/sumaria-2019    687-Modulo03/enaho01a-2019-300 ///
             1031-Modulo34/sumaria-2025   1031-Modulo03/enaho01a-2025-300 {
    capture confirm file "`f'.dta"
    if _rc {
        local modulo = substr("`f'", 1, strpos("`f'", "/") - 1)
        descomprime "`modulo'.zip" "`f'.dta"
    }
}

* Deflactores del INEI: vienen en otro .zip dentro del módulo 34 de 2025
local metod "ConstVarGasto-Metodologia actualizada_2025"
cd "$raw/1031-Modulo34"
capture mkdir "`metod'"
cd "`metod'"
capture confirm file "Gasto2025/Bases/deflactores_base2025_new.dta"
if _rc {
    descomprime "../`metod'.zip" "Gasto2025/Bases/deflactores_base2025_new.dta"
}
cd "$root"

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