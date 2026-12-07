@echo off
rem Passa pelas cenas e salva uma foto de cada uma na pasta fotos
cd /d "%~dp0"
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --path . -- --auto --fotos > log_fotos.txt 2>&1
