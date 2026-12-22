@echo off
setlocal
cd /d "%~dp0"
if defined GODOT_EXE goto launch
for %%I in (godot.exe godot4.exe Godot_v4.6.3-stable_win64.exe) do if not defined GODOT_EXE if not "%%~$PATH:I"=="" set "GODOT_EXE=%%~$PATH:I"
if not defined GODOT_EXE if exist "%LOCALAPPDATA%\Godot463\Godot_v4.6.3-stable_win64.exe" set "GODOT_EXE=%LOCALAPPDATA%\Godot463\Godot_v4.6.3-stable_win64.exe"
:launch
if not exist "%GODOT_EXE%" (
    echo Define GODOT_EXE con la ruta a Godot 4.6.3 o agrega godot.exe al PATH.
    pause
    exit /b 1
)
echo Comprobando recursos de Bahia. La primera importacion puede tardar varios minutos.
start "" /wait "%GODOT_EXE%" --headless --path . --import
if errorlevel 1 (
    echo Fallo la importacion. Abre project.godot para ver los errores.
    pause
    exit /b 1
)
start "" "%GODOT_EXE%" --path . --script res://bahia/recorrido.gd --windowed --resolution 1280x720
