*==============================================================
* PROYECTO : Pobreza monetaria en Cusco, ENAHO 2019 y 2025
* OBJETIVO : Limpiar y unir las bases (Entrega 1)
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

* Bitácora: guarda todo lo que pasa en un archivo de texto
capture log close
log using "$out/bitacora_entrega1.log", replace text

*--------------------------------------------------------------
* PASO 1. CODIFICACIÓN UTF-8 (solo 2019)
*--------------------------------------------------------------
* Las bases 2019 vienen en Latin-1 (tildes mal leídas).
* Las de 2025 ya vienen en UTF-8, no necesitan corrección.
clear
cd "$raw/687-Modulo34"
unicode encoding set "latin1"
unicode translate "sumaria-2019.dta"

cd "$raw/687-Modulo03"
unicode encoding set "latin1"
unicode translate "enaho01a-2019-300.dta"

cd "$root"

* Comprobación: las etiquetas deben verse con tildes
use "$raw/687-Modulo34/sumaria-2019.dta", clear
describe conglome ubigeo factor07

*--------------------------------------------------------------
* PASO 2. SUMARIA 2019: FILTRO CUSCO Y DUPLICADOS
*--------------------------------------------------------------
use "$raw/687-Modulo34/sumaria-2019.dta", clear
display "Hogares en el Perú 2019: " _N

* Cusco: ubigeo empieza con "08"
keep if substr(ubigeo, 1, 2) == "08"
display "Hogares en Cusco 2019: " _N

* Duplicados: cada hogar debe aparecer una sola vez
duplicates report conglome vivienda hogar
isid conglome vivienda hogar

* Variable del año (para unir 2019 y 2025 después)
gen anio = 2019

save "$clean/sumaria_cusco_2019.dta", replace

*--------------------------------------------------------------
* PASO 3. SUMARIA 2025: FILTRO CUSCO Y DUPLICADOS
*--------------------------------------------------------------
use "$raw/1031-Modulo34/sumaria-2025.dta", clear
display "Hogares en el Perú 2025: " _N

* Cusco: ubigeo empieza con "08"
keep if substr(ubigeo, 1, 2) == "08"
display "Hogares en Cusco 2025: " _N

* Duplicados: cada hogar debe aparecer una sola vez
duplicates report conglome vivienda hogar
isid conglome vivienda hogar

* Variable del año
gen anio = 2025

save "$clean/sumaria_cusco_2025.dta", replace

*--------------------------------------------------------------
* PASO 4. EDUCACIÓN DEL JEFE DE HOGAR (2019 y 2025)
*--------------------------------------------------------------
* La base de educación tiene una fila por PERSONA.
* Nos quedamos solo con el jefe de hogar (p203 == 1),
* así queda una fila por HOGAR, igual que la Sumaria.

*--- 4a. Año 2019 ---
use "$raw/687-Modulo03/enaho01a-2019-300.dta", clear
display "Personas 2019: " _N
keep if p203 == 1
display "Jefes de hogar 2019: " _N
count if missing(p301a)
display "Jefes sin dato de educación 2019: " r(N)

* Agrupar el nivel educativo en 4 categorías ordenadas
* (básica especial, código 12, se agrupa con primaria)
recode p301a (1 2   = 1 "Sin nivel o inicial") ///
             (3 4 12 = 2 "Primaria")           ///
             (5 6   = 3 "Secundaria")          ///
             (7/11  = 4 "Superior"), generate(educ_jefe)
label variable educ_jefe "Nivel educativo del jefe de hogar"

* Verificación: cada código original debe caer en su grupo
tab p301a educ_jefe, missing

keep conglome vivienda hogar educ_jefe
isid conglome vivienda hogar
save "$clean/educ_jefe_2019.dta", replace

*--- 4b. Año 2025 ---
use "$raw/1031-Modulo03/enaho01a-2025-300.dta", clear
display "Personas 2025: " _N
keep if p203 == 1
display "Jefes de hogar 2025: " _N
count if missing(p301a)
display "Jefes sin dato de educación 2025: " r(N)

recode p301a (1 2   = 1 "Sin nivel o inicial") ///
             (3 4 12 = 2 "Primaria")           ///
             (5 6   = 3 "Secundaria")          ///
             (7/11  = 4 "Superior"), generate(educ_jefe)
label variable educ_jefe "Nivel educativo del jefe de hogar"

tab p301a educ_jefe, missing

keep conglome vivienda hogar educ_jefe
isid conglome vivienda hogar
save "$clean/educ_jefe_2025.dta", replace


*--------------------------------------------------------------
* PASO 5. FUSIÓN HORIZONTAL (merge) Y VERTICAL (append)
*--------------------------------------------------------------
* Variables que usará el estudio
local vars conglome vivienda hogar ubigeo estrato factor07 ///
           pobreza mieperho percepho gashog2d anio educ_jefe

*--- 5a. Hogares de Cusco 2019 + educación del jefe ---
use "$clean/sumaria_cusco_2019.dta", clear
merge 1:1 conglome vivienda hogar using "$clean/educ_jefe_2019.dta", ///
      keep(master match)
tab _merge
drop _merge
keep `vars'
save "$clean/hogares_cusco_2019.dta", replace

*--- 5b. Hogares de Cusco 2025 + educación del jefe ---
use "$clean/sumaria_cusco_2025.dta", clear
merge 1:1 conglome vivienda hogar using "$clean/educ_jefe_2025.dta", ///
      keep(master match)
tab _merge
drop _merge
keep `vars'
save "$clean/hogares_cusco_2025.dta", replace

*--- 5c. Unir los dos años (una base debajo de la otra) ---
use "$clean/hogares_cusco_2019.dta", clear
append using "$clean/hogares_cusco_2025.dta"
tab anio

* La llave ahora incluye el año (un mismo conglomerado puede repetirse)
isid anio conglome vivienda hogar

save "$clean/hogares_cusco_2019_2025.dta", replace


*--------------------------------------------------------------
* PASO 6. VALORES PERDIDOS E INCONSISTENCIAS
*--------------------------------------------------------------
use "$clean/hogares_cusco_2019_2025.dta", clear

* 6a. Valores perdidos (solo lista las variables que tienen alguno)
misstable summarize pobreza mieperho percepho gashog2d estrato factor07 educ_jefe

* 6b. Inconsistencias: sin miembros o sin gasto no hay gasto per cápita
count if mieperho <= 0 | gashog2d <= 0
display "Hogares inconsistentes eliminados: " r(N)
drop if mieperho <= 0 | gashog2d <= 0

* 6c. Hogares sin perceptores de ingreso (se conservan)
count if percepho == 0
display "Hogares sin perceptores: " r(N)

*--------------------------------------------------------------
* PASO 7. CREACIÓN DE VARIABLES (TRANSFORMACIONES)
*--------------------------------------------------------------
* Dependiente: pobre = 1 si es pobre extremo (1) o pobre no extremo (2)
gen pobre = inlist(pobreza, 1, 2) if !missing(pobreza)
label define lpobre 0 "No pobre" 1 "Pobre"
label values pobre lpobre
label variable pobre "Hogar en pobreza monetaria"

* H2: área rural = estratos 6 a 8 (menos de 2 000 habitantes)
gen rural = (estrato >= 6) if !missing(estrato)
label define lrural 0 "Urbano" 1 "Rural"
label values rural lrural
label variable rural "Hogar en área rural"

* H1: miembros por perceptor (queda vacía si no hay perceptores)
gen miembros_por_perceptor = mieperho / percepho if percepho > 0
label variable miembros_por_perceptor "Miembros del hogar por perceptor de ingresos"

* Gasto per cápita MENSUAL (gashog2d es anual)
gen gasto_pc = gashog2d / (12 * mieperho)
label variable gasto_pc "Gasto per cápita mensual (soles corrientes)"

* Logaritmo del gasto per cápita (reduce la asimetría)
gen log_gasto_pc = ln(gasto_pc)
label variable log_gasto_pc "Logaritmo del gasto per cápita mensual"

* Factor de expansión de PERSONAS (para comparar con cifras oficiales del INEI)
gen facpob = factor07 * mieperho
label variable facpob "Factor de expansión de personas (factor07 x mieperho)"

* Verificaciones
tab pobreza pobre, missing
tab estrato rural, missing
tabstat miembros_por_perceptor gasto_pc log_gasto_pc, by(anio) stat(n mean p50 min max)


*--------------------------------------------------------------
* PASO 8. VALORES ATÍPICOS DEL GASTO PER CÁPITA
*--------------------------------------------------------------
* Se marcan (no se eliminan) los hogares fuera del rango p1-p99 de su año
gen atipico = 0
foreach a in 2019 2025 {
    _pctile gasto_pc if anio == `a', p(1 99)
    replace atipico = 1 if anio == `a' & (gasto_pc < r(r1) | gasto_pc > r(r2))
}
label define latip 0 "Normal" 1 "Atípico"
label values atipico latip
label variable atipico "Gasto per cápita fuera del rango p1-p99 de su año"
tab anio atipico

*--------------------------------------------------------------
* PASO 9. BASE FINAL: SELECCIÓN, DISEÑO MUESTRAL Y GUARDADO
*--------------------------------------------------------------
keep anio conglome vivienda hogar ubigeo estrato factor07 facpob   ///
     pobre pobreza rural mieperho percepho miembros_por_perceptor  ///
     educ_jefe gasto_pc log_gasto_pc gashog2d atipico

label variable anio "Año de la encuesta"

* Diseño muestral con dos años: los conglomerados y estratos
* se identifican por separado en cada año
egen psu = group(anio conglome)
egen estrato_anio = group(anio estrato)
label variable psu "Unidad primaria de muestreo (conglomerado-año)"
label variable estrato_anio "Estrato geográfico por año"

svyset psu [pweight = factor07], strata(estrato_anio) singleunit(centered)
svydescribe

* Primera estimación ponderada: % de hogares pobres en Cusco por año
svy: mean pobre, over(anio)

order anio conglome vivienda hogar ubigeo estrato estrato_anio psu   ///
      factor07 facpob pobre pobreza rural mieperho percepho          ///
      miembros_por_perceptor educ_jefe gasto_pc log_gasto_pc gashog2d atipico

compress
label data "ENAHO 2019 y 2025 - Hogares del Cusco - base depurada"
save "$clean/base_final_cusco.dta", replace


*--------------------------------------------------------------
* PASO 10. DICCIONARIO DE VARIABLES (Excel)
*--------------------------------------------------------------
use "$clean/base_final_cusco.dta", clear
describe, replace clear
keep position name type vallab varlab
rename (position name type vallab varlab) ///
       (n variable tipo etiqueta_valores etiqueta)

* Unidad de medida o valores
gen unidad = ""
replace unidad = "Año (2019, 2025)"              if variable == "anio"
replace unidad = "Código"                        if inlist(variable, "conglome", "vivienda", "hogar", "psu", "estrato_anio")
replace unidad = "Código de 6 dígitos (08 = Cusco)" if variable == "ubigeo"
replace unidad = "Categorías 1 a 8"              if variable == "estrato"
replace unidad = "Hogares que representa"        if variable == "factor07"
replace unidad = "Personas que representa"       if variable == "facpob"
replace unidad = "Dummy (0/1)"                   if inlist(variable, "pobre", "rural", "atipico")
replace unidad = "1 extremo, 2 no extremo, 3 no pobre" if variable == "pobreza"
replace unidad = "Personas"                      if inlist(variable, "mieperho", "percepho")
replace unidad = "Personas por perceptor"        if variable == "miembros_por_perceptor"
replace unidad = "1 sin nivel, 2 primaria, 3 secundaria, 4 superior" if variable == "educ_jefe"
replace unidad = "Soles por persona al mes (corrientes)" if variable == "gasto_pc"
replace unidad = "Logaritmo natural de soles"    if variable == "log_gasto_pc"
replace unidad = "Soles al año (corrientes)"     if variable == "gashog2d"

* Origen de cada variable
gen origen = "INEI - Sumaria (módulo 34)"
replace origen = "Creada: año de la encuesta"         if variable == "anio"
replace origen = "Creada: anio + conglome"            if variable == "psu"
replace origen = "Creada: anio + estrato"             if variable == "estrato_anio"
replace origen = "Creada: factor07 x mieperho"        if variable == "facpob"
replace origen = "Creada: pobreza = 1 o 2"            if variable == "pobre"
replace origen = "Creada: estrato 6 a 8"              if variable == "rural"
replace origen = "Creada: mieperho / percepho"        if variable == "miembros_por_perceptor"
replace origen = "Creada: p301a del jefe (módulo 300)" if variable == "educ_jefe"
replace origen = "Creada: gashog2d / (12 x mieperho)" if variable == "gasto_pc"
replace origen = "Creada: ln(gasto_pc)"               if variable == "log_gasto_pc"
replace origen = "Creada: fuera de p1-p99 por año"    if variable == "atipico"

order n variable etiqueta tipo unidad etiqueta_valores origen
list, noobs abbreviate(20)

export excel using "$clean/diccionario_variables.xlsx", ///
       firstrow(variables) replace

log close