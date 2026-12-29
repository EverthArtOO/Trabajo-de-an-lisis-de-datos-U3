*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* ARCHIVO  : 06_series.do  (Entrega final - Unidad III)
* OBJETIVO : Descargar el IPC mensual (BCRP) y descomponer la serie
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
global raw   "$root/datos_raw"
global clean "$root/datos_clean"
global out   "$root/outputs"
capture mkdir "$out/graficos"
global graf  "$out/graficos"

capture log close
log using "$out/bitacora_series.log", replace text

*--------------------------------------------------------------
* PASO 1. DESCARGA AUTOMÁTICA DESDE LA API DEL BCRP
*--------------------------------------------------------------
* Serie PN38705PM: IPC Lima Metropolitana (índice dic.2021 = 100)
local url     "https://estadisticas.bcrp.gob.pe/estadisticas/series/api/PN38705PM/csv/2010-1/2026-11"
local archivo "$raw/ipc_bcrp_api.txt"

* Intento 1: descarga con Stata
capture copy "`url'" "`archivo'", replace

* Intento 2: si Stata no puede, se usa curl (incluido en Windows 10/11)
if _rc {
    display "La descarga con Stata falló; se intenta con curl de Windows..."
    shell curl -s -L -o "`archivo'" "`url'"
}

* Verificación: el archivo debe existir
capture confirm file "`archivo'"
if _rc {
    display as error "No se pudo descargar la serie desde la API del BCRP."
    display as error "Alternativa: abrir la dirección en el navegador, guardar la"
    display as error "página como ipc_bcrp_api.txt en datos_raw y volver a correr."
    exit 601
}

* La API separa las filas con la etiqueta <br>: se cambian por saltos de línea
filefilter "`archivo'" "$raw/ipc_paso1.txt", from("<br>") to("\n") replace

* Cada fila viene como "Ene.2010","96.32": el separador "," se cambia por |
filefilter "$raw/ipc_paso1.txt" "$raw/ipc_bcrp.csv", from("\Q,\Q") to("|") replace

* Importación (la fila 1 es el encabezado, por eso se lee desde la fila 2)
import delimited using "$raw/ipc_bcrp.csv", delimiter("|") varnames(nonames) ///
       rowrange(2) stringcols(_all) encoding("utf-8") clear
describe
list in 1/5

* Limpieza: se quitan comillas, espacios y cualquier carácter extra
* Si las dos columnas vinieron juntas en v1, se separan por la barra |
capture confirm variable v2
if _rc {
    split v1, parse("|") generate(col)
    rename col1 periodo
    rename col2 ipc_txt
    drop v1
}
else {
    rename v1 periodo
    rename v2 ipc_txt
}
replace periodo = ustrtrim(subinstr(periodo, char(34), "", .))
replace ipc_txt = ustrregexra(ipc_txt, "[^0-9.,-]", "")
replace ipc_txt = subinstr(ipc_txt, ",", ".", .) if strpos(ipc_txt, ".") == 0
gen ipc = real(ipc_txt)

*--------------------------------------------------------------
* PASO 2. FECHA MENSUAL Y DECLARACIÓN DE SERIE DE TIEMPO
*--------------------------------------------------------------
* El periodo viene como "Ene.2010": mes en texto + año
gen mes_txt = lower(substr(periodo, 1, 3))
gen anio = real(ustrregexs(0)) if ustrregexm(periodo, "[0-9][0-9][0-9][0-9]")
gen mes  = .
local i = 1
foreach m in ene feb mar abr may jun jul ago sep oct nov dic {
    replace mes = `i' if mes_txt == "`m'"
    local ++i
}
replace mes = 9 if mes_txt == "set"          // por si setiembre viene como "Set"

* Diagnóstico: muestra las filas que no se pudieron leer (si hay)
list periodo ipc_txt if missing(mes, anio, ipc)
drop if missing(mes, anio, ipc)
assert _N >= 200

gen fecha = ym(anio, mes)
format fecha %tm
tsset fecha
label variable ipc "IPC Lima Metropolitana (dic.2021 = 100)"

*--------------------------------------------------------------
* PASO 3. TRANSFORMACIONES: INFLACIÓN MENSUAL Y A 12 MESES
*--------------------------------------------------------------
gen infl_m  = 100 * (ipc / L.ipc   - 1)
gen infl_12 = 100 * (ipc / L12.ipc - 1)
label variable infl_m  "Inflación mensual (%)"
label variable infl_12 "Inflación en 12 meses (%)"
tabstat infl_12, by(anio) stat(mean min max) format(%5.2f)

*--------------------------------------------------------------
* PASO 4. DESCOMPOSICIÓN CLÁSICA MULTIPLICATIVA
*--------------------------------------------------------------
* 4a. Tendencia-ciclo: media móvil centrada 2x12
tssmooth ma tc = ipc, weights(0.5 1 1 1 1 1 <1> 1 1 1 1 1 0.5)
label variable tc "Tendencia-ciclo (media móvil 2x12)"

* 4b. Factores estacionales: promedio por mes de IPC / tendencia-ciclo
gen ratio = ipc / tc
egen fs = mean(ratio), by(mes)
quietly summarize fs if anio == 2011
replace fs = fs / r(mean)                   // los 12 factores promedian 1
gen est_pct = 100 * (fs - 1)
label variable est_pct "Efecto estacional (%)"

* 4c. Serie desestacionalizada, ciclo (filtro HP) e irregular
gen ipc_sa = ipc / fs
gen ln_sa  = ln(ipc_sa)
tsfilter hp ciclo = ln_sa, smooth(14400) trend(tend_hp)
replace ciclo = 100 * ciclo
label variable ciclo "Ciclo (% respecto de la tendencia HP)"
gen irr = 100 * (ratio / fs - 1)
label variable irr "Componente irregular (%)"

table mes, contents(mean est_pct) format(%6.3f)

save "$clean/ipc_mensual.dta", replace

*--------------------------------------------------------------
* PASO 5. GRÁFICOS
*--------------------------------------------------------------
set scheme s1color
set dp comma
local azul    "0 114 178"
local naranja "230 159 0"
local fuente  "Fuente: BCRP, serie PN38705PM. Elaboración propia."
local meses `"relabel(1 "Ene" 2 "Feb" 3 "Mar" 4 "Abr" 5 "May" 6 "Jun" 7 "Jul" 8 "Ago" 9 "Set" 10 "Oct" 11 "Nov" 12 "Dic")"'

*--- Figura 6. Inflación a 12 meses y rango meta del BCRP ---
twoway (line infl_12 fecha, lcolor("`azul'") lwidth(medthick)),               ///
    yline(1 3, lpattern(dash) lcolor(gs8)) yline(2, lcolor(gs12))             ///
    ytitle("Variación % en 12 meses") xtitle("")                              ///
    ylabel(, angle(0) format(%3,0f))                                          ///
    xlabel(`=tm(2011m1)'(24)`=tm(2025m1)', format(%tmCCYY))                   ///
    title("Inflación anual en Lima Metropolitana, 2011-2026")                 ///
    subtitle("Líneas punteadas: rango meta del BCRP (1 % a 3 %)")             ///
    legend(off) note("`fuente'")
graph export "$graf/fig6_inflacion_12m.png", width(2000) replace

*--- Figura 7. Descomposición de la serie (4 paneles) ---
twoway (line ipc fecha, lcolor(gs10)) (line tc fecha, lcolor("`azul'") lwidth(medthick)), ///
    title("a) Serie original y tendencia-ciclo", size(medsmall))              ///
    legend(order(1 "IPC" 2 "Tendencia-ciclo") rows(1) size(small))            ///
    xlabel(`=tm(2010m1)'(48)`=tm(2026m1)', format(%tmCCYY) labsize(small))     ///
    ytitle("Índice") xtitle("") ylabel(, angle(0)) name(g1, replace) nodraw
graph bar (mean) est_pct if anio == 2011, over(mes, `meses' label(labsize(vsmall))) ///
    bar(1, color("`naranja'")) title("b) Factores estacionales", size(medsmall)) ///
    ytitle("% sobre la tendencia") ylabel(, angle(0) format(%4,2f))           ///
    name(g2, replace) nodraw
twoway (line ciclo fecha, lcolor("`azul'")), yline(0, lcolor(gs10))           ///
    title("c) Ciclo (filtro Hodrick-Prescott)", size(medsmall))               ///
    ytitle("% de la tendencia") xtitle("") ylabel(, angle(0) format(%3,1f))   ///
    xlabel(`=tm(2010m1)'(48)`=tm(2026m1)', format(%tmCCYY) labsize(small))     ///
    name(g3, replace) nodraw
twoway (line irr fecha, lcolor(gs8)), yline(0, lcolor(gs10))                  ///
    title("d) Componente irregular", size(medsmall))                          ///
    ytitle("%") xtitle("") ylabel(, angle(0) format(%3,1f))                   ///
    xlabel(`=tm(2010m1)'(48)`=tm(2026m1)', format(%tmCCYY) labsize(small))     ///
    name(g4, replace) nodraw
graph combine g1 g2 g3 g4, cols(2) xsize(8) ysize(6)                          ///
    title("Descomposición del IPC de Lima Metropolitana, 2010-2026")          ///
    note("`fuente'")
graph export "$graf/fig7_descomposicion.png", width(2400) replace

*--- Figura 8. Patrón estacional de la inflación mensual ---
graph bar (mean) infl_m, over(mes, `meses')                                    ///
    bar(1, color("`azul'")) blabel(bar, format(%4,2f) size(small))             ///
    ytitle("Inflación mensual promedio (%)") ylabel(, angle(0) format(%4,2f))  ///
    title("Patrón estacional de la inflación mensual")                         ///
    subtitle("Promedio por mes, 2010-2026") note("`fuente'")
graph export "$graf/fig8_patron_estacional.png", width(2000) replace

set dp period
log close
