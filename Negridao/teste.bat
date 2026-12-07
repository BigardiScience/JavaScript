@echo off
rem Confere o projeto sem abrir janela e grava o resultado em log.txt
cd /d "%~dp0"
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import > log.txt 2>&1
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 120 >> log.txt 2>&1
