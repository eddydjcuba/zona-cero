@echo off
cd /d "%~dp0"
title Zona Cero - Servidor dedicado
echo Zona Cero / Servidor dedicado / UDP 27740
echo Deja esta consola abierta mientras dure la partida.
".\ZonaCero.console.exe" --headless -- --server
if errorlevel 1 pause
