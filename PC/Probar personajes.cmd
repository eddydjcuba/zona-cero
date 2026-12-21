@echo off
cd /d "%~dp0"
echo Elige un superviviente para entrenamiento
echo 1 Bruno
echo 2 Ines
echo 3 Dario
echo 4 Vera
choice /c 1234 /n /m "Seleccion: "
if errorlevel 4 goto vera
if errorlevel 3 goto dario
if errorlevel 2 goto ines
start "Zona Cero Bruno" ".\ZonaCero.exe" -- --training --personaje=bruno
exit /b
:ines
start "Zona Cero Ines" ".\ZonaCero.exe" -- --training --personaje=ines
exit /b
:dario
start "Zona Cero Dario" ".\ZonaCero.exe" -- --training --personaje=dario
exit /b
:vera
start "Zona Cero Vera" ".\ZonaCero.exe" -- --training --personaje=vera
