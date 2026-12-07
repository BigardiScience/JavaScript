@echo off
setlocal
pushd "%~dp0"
set "GODOT_JOGO=%USERPROFILE%\Downloads\Godot\Godot_v4.7.2-stable_win64.exe"
if defined GODOT_EXE set "GODOT_JOGO=%GODOT_EXE%"
if not exist "%GODOT_JOGO%" (
    echo Godot 4.7.2 nao encontrado. Instale em Downloads\Godot ou defina GODOT_EXE.
    goto :falha
)
if not exist testes mkdir testes
echo Preparando os recursos do jogo. Aguarde...
start "" /wait "%GODOT_JOGO%" --headless --path . --import --log-file testes/importacao-jogar.log
if errorlevel 1 (
    echo A importacao falhou. Consulte testes\importacao-jogar.log.
    goto :falha
)
start "" "%GODOT_JOGO%" --path . --log-file testes/jogar.log
popd
exit /b 0

:falha
pause
popd
exit /b 1
