@echo off
rem Testa o sistema RPG e o capitulo 1 (resultados na pasta testes)
cd /d "%~dp0"
if not exist testes mkdir testes
echo Importando...
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import > testes\importacao.txt 2>&1
echo Testes do RPG...
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --path . -- --rpg-test > testes\rpg.txt 2>&1
echo Teste do capitulo 1...
"%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64_console.exe" --path . -- --auto > testes\capitulo.txt 2>&1
echo Pronto.
