*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* ARCHIVO  : 04_graficos.do  (Entrega 2 - Unidad II)
* OBJETIVO : Galería de gráficos de calidad editorial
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
capture mkdir "$out/graficos"
global graf  "$out/graficos"

use "$clean/base_unidad2.dta", clear
set scheme s1color
set dp comma

* Paleta accesible Okabe-Ito (distinguible con daltonismo)
local azul    "0 114 178"
local naranja "230 159 0"
local rojo    "213 94 0"
local fuente  "Fuente: INEI - ENAHO 2019 y 2025. Elaboración propia."

gen pobre100 = 100 * pobre

*--- Figura 1. Pobreza por área de residencia (barras) ---
graph bar (mean) pobre100 [aw = facpob], over(rural) over(anio) asyvars    ///
    bar(1, color("`azul'")) bar(2, color("`naranja'"))                      ///
    blabel(bar, format(%4,1f))                                              ///
    ytitle("% de personas en pobreza")                                      ///
    ylabel(0(10)40, angle(0)) yscale(range(0 42))                           ///
    title("Pobreza monetaria en Cusco por área de residencia")              ///
    subtitle("Porcentaje de la población, 2019 y 2025")                     ///
    legend(order(1 "Urbano" 2 "Rural") rows(1)) note("`fuente'")
graph export "$graf/fig1_pobreza_area.png", width(2000) replace

*--- Figura 2. Pobreza según educación del jefe (barras, H4) ---
graph bar (mean) pobre100 [aw = facpob], over(anio) over(educ_jefe) asyvars ///
    bar(1, color("`azul'")) bar(2, color("`naranja'"))                      ///
    blabel(bar, format(%4,1f) size(small))                                  ///
    ytitle("% de personas en pobreza") ylabel(, angle(0))                   ///
    title("Pobreza según nivel educativo del jefe de hogar")                ///
    subtitle("Cusco, 2019 y 2025")                                          ///
    legend(order(1 "2019" 2 "2025") rows(1)) note("`fuente'")
graph export "$graf/fig2_pobreza_educacion.png", width(2000) replace

*--- Figura 3. Distribución del gasto real (cajas, H2) ---
graph box gasto_pc_real [aw = facpob], over(rural) over(anio) asyvars nooutsides ///
    box(1, color("`azul'")) box(2, color("`naranja'"))                      ///
    ytitle("Soles de 2025 por persona al mes") ylabel(, angle(0) format(%9.0fc)) ///
    title("Distribución del gasto per cápita real")                         ///
    subtitle("Cusco, por área y año (sin valores extremos)")                ///
    legend(order(1 "Urbano" 2 "Rural") rows(1)) note("`fuente'")
graph export "$graf/fig3_cajas_gasto.png", width(2000) replace

*--- Figura 4. Curva de Lorenz 2019 vs 2025 ---
capture which glcurve
if _rc ssc install glcurve
capture which ineqdeco
if _rc ssc install ineqdeco

quietly ineqdeco gasto_pc_real [aw = facpob] if anio == 2019
local g19 = string(r(gini), "%5,3f")
quietly ineqdeco gasto_pc_real [aw = facpob] if anio == 2025
local g25 = string(r(gini), "%5,3f")

glcurve gasto_pc_real [aw = facpob], lorenz pvar(p_lor) glvar(L) ///
        by(anio) split nograph replace
twoway (line L_2019 p_lor, sort lcolor("`azul'") lwidth(medthick))                 ///
       (line L_2025 p_lor, sort lcolor("`naranja'") lwidth(medthick) lpattern(dash)) ///
       (function y = x, range(0 1) lcolor(gs10)),                                  ///
       xsize(6) ysize(6)                                                          ///
       xlabel(0(.2)1, format(%3,1f)) ylabel(0(.2)1, angle(0) format(%3,1f))        ///
       xtitle("Proporción acumulada de personas")                                  ///
       ytitle("Proporción acumulada del gasto")                                    ///
       title("Curva de Lorenz del gasto per cápita real", size(medium))            ///
       subtitle("Gini 2019 = `g19'   |   Gini 2025 = `g25'", size(medsmall))       ///
       legend(order(1 "2019" 2 "2025" 3 "Igualdad perfecta") cols(1)              ///
              ring(0) position(11) size(small) region(lcolor(gs12)))               ///
       note("`fuente'")
graph export "$graf/fig4_lorenz.png", width(2000) replace

*--- Figura 5. Dependencia económica y gasto (dispersión, H1) ---
twoway (scatter log_gasto_pc_real miembros_por_perceptor, msize(vsmall)        ///
            mcolor("`azul'%35") jitter(4))                                      ///
       (lfit log_gasto_pc_real miembros_por_perceptor [aw = facpob],           ///
            lcolor("`rojo'") lwidth(thick)),                                    ///
       by(anio, title("Miembros por perceptor y gasto per cápita real")        ///
            note("`fuente'") legend(off))                                       ///
       xtitle("Miembros del hogar por perceptor de ingreso")                    ///
       ytitle("Log del gasto per cápita real") ylabel(, angle(0))
graph export "$graf/fig5_dispersion_perceptores.png", width(2000) replace

set dp period