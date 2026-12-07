@echo off
setlocal
rem Abre no editor preservando o diretorio de dados do usuario.
if defined GODOT_EXE goto abrir
set "GODOT_EXE=%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64.exe"
if exist "%GODOT_EXE%" goto abrir
where godot.exe >nul 2>nul
if errorlevel 1 (
  echo Defina GODOT_EXE com o caminho do Godot 4.7.2.
  exit /b 1
)
set "GODOT_EXE=godot.exe"
:abrir
start "" "%GODOT_EXE%" --path "%~dp0." --editor
