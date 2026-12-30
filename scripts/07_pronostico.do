*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* ARCHIVO  : 07_pronostico.do  (Entrega final - Unidad III)
* OBJETIVO : Pronosticar el IPC y validar fuera de muestra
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
global clean "$root/datos_clean"
global out   "$root/outputs"
global graf  "$out/graficos"

capture log close
log using "$out/bitacora_pronostico.log", replace text

*--------------------------------------------------------------
* PROGRAMA AUXILIAR: búsqueda en grilla de los parámetros de Holt-Winters
*--------------------------------------------------------------
* Prueba combinaciones de alpha (nivel), beta (tendencia) y gamma
* (estacionalidad) y elige la que minimiza la suma de errores al
* cuadrado (RSS) de los pronósticos un paso adelante.
capture program drop hw_grid
program define hw_grid, rclass
    syntax varname
    local best = .
    foreach a of numlist 0.1(0.1)0.9 {
        foreach b of numlist 0.01 0.05 0.1 0.2 0.3 {
            foreach g of numlist 0.1(0.1)0.6 {
                capture drop _hwtmp
                quietly tssmooth shwinters _hwtmp = `varlist', ///
                        parms(`a' `b' `g') period(12)
                tempvar e2
                quietly gen double `e2' = (`varlist' - _hwtmp)^2 if _n > 12
                quietly summarize `e2'
                if r(sum) < `best' {
                    local best = r(sum)
                    local ba = `a'
                    local bb = `b'
                    local bg = `g'
                }
                drop `e2'
            }
        }
    }
    capture drop _hwtmp
    return scalar alpha = `ba'
    return scalar beta  = `bb'
    return scalar gamma = `bg'
    return scalar rss   = `best'
end

use "$clean/ipc_mensual.dta", clear
keep fecha anio mes ipc infl_m infl_12
tsset fecha

*--------------------------------------------------------------
* PASO 1. MUESTRA DE ENTRENAMIENTO Y DE PRUEBA
*--------------------------------------------------------------
gen t      = fecha - tm(2010m1) + 1
gen ln_ipc = ln(ipc)
gen train  = (fecha <= tm(2024m12))
gen test   = (fecha >= tm(2025m1))
label variable train "Entrenamiento: ene.2010-dic.2024"
label variable test  "Prueba: ene.2025-nov.2026"
tab train test

*--------------------------------------------------------------
* PASO 2. MODELOS (estimados SOLO con la muestra de entrenamiento)
*--------------------------------------------------------------
* 2a. Naive: el pronóstico es el último valor observado (dic. 2024)
quietly summarize ipc if fecha == tm(2024m12)
local yT = r(mean)
gen f_naive = `yT' if test

* 2b. Naive estacional: cada mes toma el valor del mismo mes de 2024
egen ipc_2024 = max(cond(anio == 2024, ipc, .)), by(mes)
gen f_snaive = ipc_2024 if test

* 2c. Holt-Winters estacional con parámetros de la búsqueda en grilla
preserve
keep if train
hw_grid ipc
local a = r(alpha)
local b = r(beta)
local g = r(gamma)
display _newline "Holt-Winters (entrenamiento): alpha = `a'   beta = `b'   gamma = `g'"
tssmooth shwinters hw = ipc, parms(`a' `b' `g') period(12) forecast(23)
keep fecha hw
tempfile hw_test
save `hw_test'
restore
merge 1:1 fecha using `hw_test', nogenerate
tsset fecha
gen f_hw = hw if test

* 2d. Tendencia lineal + dummies estacionales (en logaritmos),
*     con corrección de nivel: se ancla al último dato observado (dic. 2024)
regress ln_ipc c.t i.mes if train
predict ln_td, xb
quietly summarize ipc if fecha == tm(2024m12)
local obs = r(mean)
quietly summarize ln_td if fecha == tm(2024m12)
local ajuste = `obs' / exp(r(mean))
display "Corrección de nivel (observado / ajustado en dic. 2024) = " %6.4f `ajuste'
gen f_td = exp(ln_td) * `ajuste' if test

*--------------------------------------------------------------
* PASO 3. VALIDACIÓN FUERA DE MUESTRA (BACKTESTING): RMSE Y MAPE
*--------------------------------------------------------------
tempname h
postfile `h' str20 modelo str10 periodo rmse mape ///
         using "$clean/metricas_pronostico.dta", replace
foreach v in naive snaive hw td {
    gen e2_`v'  = (ipc - f_`v')^2
    gen ape_`v' = 100 * abs(ipc - f_`v') / ipc
    foreach p in "2025-2026" "2025" "2026" {
        if "`p'" == "2025-2026" local cond "test"
        if "`p'" == "2025"      local cond "test & anio == 2025"
        if "`p'" == "2026"      local cond "test & anio == 2026"
        quietly summarize e2_`v' if `cond'
        local rmse = sqrt(r(mean))
        quietly summarize ape_`v' if `cond'
        local mape = r(mean)
        post `h' ("`v'") ("`p'") (`rmse') (`mape')
    }
}
postclose `h'

preserve
use "$clean/metricas_pronostico.dta", clear
replace modelo = "1. Naive"               if modelo == "naive"
replace modelo = "2. Naive estacional"    if modelo == "snaive"
replace modelo = "3. Holt-Winters"        if modelo == "hw"
replace modelo = "4. Tendencia + dummies" if modelo == "td"
save "$clean/metricas_pronostico.dta", replace
display _newline "RMSE (puntos del índice) y MAPE (%) por modelo y periodo de prueba"
table modelo periodo, contents(mean rmse mean mape) format(%6.2f)
restore

*--------------------------------------------------------------
* PASO 4. GRÁFICO DEL BACKTESTING
*--------------------------------------------------------------
set scheme s1color
set dp comma
local azul    "0 114 178"
local naranja "230 159 0"
local verde   "0 158 115"
local morado  "204 121 167"
local fuente  "Fuente: BCRP, serie PN38705PM. Elaboración propia."

*--- Figura 9. Pronósticos frente a lo observado (2025-2026) ---
twoway (line ipc      fecha if fecha >= tm(2022m1), lcolor(black) lwidth(medthick))      ///
       (line f_naive  fecha if fecha >= tm(2022m1), lcolor("`morado'") lpattern(dash))    ///
       (line f_snaive fecha if fecha >= tm(2022m1), lcolor("`verde'") lpattern(shortdash)) ///
       (line f_hw     fecha if fecha >= tm(2022m1), lcolor("`azul'") lwidth(medthick))    ///
       (line f_td     fecha if fecha >= tm(2022m1), lcolor("`naranja'") lwidth(medthick)  ///
                      lpattern(longdash)),                                                ///
       xline(`=tm(2024m12)', lcolor(gs10))                                                ///
       xlabel(`=tm(2022m1)'(12)`=tm(2026m1)', format(%tmCCYY))                            ///
       ytitle("IPC (dic.2021 = 100)") xtitle("") ylabel(, angle(0))                       ///
       title("Backtesting: pronósticos vs. IPC observado")                                ///
       subtitle("Modelos estimados hasta dic. 2024; prueba ene. 2025 - nov. 2026")        ///
       legend(order(1 "Observado" 2 "Naive" 3 "Naive estacional"                          ///
                    4 "Holt-Winters" 5 "Tendencia + dummies") rows(2) size(small))        ///
       note("`fuente'")
graph export "$graf/fig9_backtesting.png", width(2000) replace
set dp period

*--------------------------------------------------------------
* PASO 5. PRONÓSTICO FINAL CON TODA LA SERIE (hasta dic. 2027)
*--------------------------------------------------------------
* 5a. Holt-Winters con toda la muestra (nueva búsqueda en grilla), 13 meses adelante
preserve
keep fecha ipc
hw_grid ipc
local a = r(alpha)
local b = r(beta)
local g = r(gamma)
display _newline "Holt-Winters (muestra completa): alpha = `a'   beta = `b'   gamma = `g'"
tssmooth shwinters hwf = ipc, parms(`a' `b' `g') period(12) forecast(13)
keep fecha hwf
tempfile hw_final
save `hw_final'
restore
merge 1:1 fecha using `hw_final', nogenerate
tsset fecha
replace anio = year(dofm(fecha))  if missing(anio)
replace mes  = month(dofm(fecha)) if missing(mes)
replace t    = fecha - tm(2010m1) + 1 if missing(t)

* 5b. Tendencia + dummies con toda la muestra, anclada al último dato (nov. 2026)
regress ln_ipc c.t i.mes
predict ln_tdf, xb
quietly summarize ipc if fecha == tm(2026m11)
local obs = r(mean)
quietly summarize ln_tdf if fecha == tm(2026m11)
local ajuste = `obs' / exp(r(mean))
display "Corrección de nivel (observado / ajustado en nov. 2026) = " %6.4f `ajuste'
gen tdf = exp(ln_tdf) * `ajuste'

* 5c. Inflación a 12 meses: dato observado hasta nov. 2026 y pronóstico después
gen y_hw = cond(!missing(ipc), ipc, hwf)
gen y_td = cond(!missing(ipc), ipc, tdf)
gen pi12_hw = 100 * (y_hw / L12.y_hw - 1)
gen pi12_td = 100 * (y_td / L12.y_td - 1)
label variable pi12_hw "Inflación 12 meses proyectada - Holt-Winters"
label variable pi12_td "Inflación 12 meses proyectada - Tendencia + dummies"

display _newline "Inflación en 12 meses proyectada (%)"
list fecha pi12_hw pi12_td if fecha >= tm(2026m11), noobs sep(0)

foreach m in hw td {
    quietly summarize pi12_`m' if fecha == tm(2026m12)
    local p26 = r(mean)
    quietly summarize pi12_`m' if fecha == tm(2027m12)
    local p27 = r(mean)
    display "`m':  dic.2026 = " %5.2f `p26' " %    dic.2027 = " %5.2f `p27' ///
            " %    (proyección BCRP para 2027: 2,0 %)"
}

*--- Figura 10. Pronóstico de la inflación hasta dic. 2027 ---
set dp comma
twoway (line infl_12 fecha if fecha >= tm(2022m1), lcolor(black) lwidth(medthick))    ///
       (line pi12_hw fecha if fecha >= tm(2026m11), lcolor("`azul'") lwidth(medthick)  ///
                     lpattern(dash))                                                   ///
       (line pi12_td fecha if fecha >= tm(2026m11), lcolor("`naranja'")                ///
                     lwidth(medthick) lpattern(longdash)),                             ///
       yline(1 3, lpattern(dash) lcolor(gs8)) yline(2, lcolor(gs12))                   ///
       xline(`=tm(2026m11)', lcolor(gs10))                                             ///
       xlabel(`=tm(2022m1)'(12)`=tm(2027m1)', format(%tmCCYY))                         ///
       ytitle("Variación % en 12 meses") xtitle("")                                    ///
       ylabel(, angle(0) format(%3,0f))                                                ///
       title("Pronóstico de la inflación hasta dic. 2027")                             ///
       subtitle("Lima Metropolitana. Líneas punteadas: rango meta BCRP (1 % a 3 %)")   ///
       legend(order(1 "Observada" 2 "Holt-Winters" 3 "Tendencia + dummies")            ///
              rows(1) size(small))                                                     ///
       note("`fuente'")
graph export "$graf/fig10_pronostico.png", width(2000) replace
set dp period

save "$clean/pronosticos.dta", replace
log close
*============================ FIN ==============================
