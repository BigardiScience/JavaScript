param([ValidateSet('jogar','arena','testar','editor')][string]$Modo='jogar')
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$candidates=@($env:GODOT_EXE,(Join-Path $PSScriptRoot 'Godot/Godot_v4.7.2-stable_win64_console.exe'),(Join-Path $env:USERPROFILE 'Downloads/Godot/Godot_v4.7.2-stable_win64_console.exe'),(Join-Path $env:USERPROFILE 'Downloads/Godot/Godot_v4.7.2-stable_win64.exe'))
$onPath=Get-Command godot -ErrorAction SilentlyContinue
if($onPath){$candidates+=$onPath.Source}
$engine=$candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
if(-not $engine){throw 'Godot 4.7 nao encontrado. Instale-o em Downloads/Godot ou defina GODOT_EXE com o caminho do executavel.'}
$env:APPDATA=(New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot 'dados')).FullName
$logs=New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot 'testes')
& $engine --headless --path $PSScriptRoot --import *> (Join-Path $logs.FullName 'importacao.log')
if($LASTEXITCODE -ne 0){throw 'Importacao falhou. Consulte testes/importacao.log.'}
switch($Modo){
 'jogar' { & $engine --path $PSScriptRoot; exit $LASTEXITCODE }
 'arena' { & $engine --path $PSScriptRoot -- --arena; exit $LASTEXITCODE }
 'editor' { & $engine --editor --path $PSScriptRoot; exit $LASTEXITCODE }
 'testar' {
  & $engine --headless --path $PSScriptRoot -- --rpg-test *> (Join-Path $logs.FullName 'integracao.log')
  if($LASTEXITCODE -ne 0){throw 'Testes RPG falharam; consulte testes/integracao.log.'}
  & $engine --headless --path $PSScriptRoot -s addons/gut/gut_cmdln.gd -gdir=res://tests/narrative -gexit *> (Join-Path $logs.FullName 'narrativa.log')
  if($LASTEXITCODE -ne 0){throw 'Testes GUT falharam; consulte testes/narrativa.log.'}
  & $engine --headless --path $PSScriptRoot -- --auto *> (Join-Path $logs.FullName 'capitulo.log')
  if($LASTEXITCODE -ne 0){throw 'Percurso do capitulo falhou; consulte testes/capitulo.log.'}
  Write-Host 'Testes concluidos. Consulte a pasta testes.'
 }
}