@echo off
rem Passa por todas as cenas sozinho e grava os erros em log_cenas.txt
cd /d "%~dp0"
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --auto > log_cenas.txt 2>&1
