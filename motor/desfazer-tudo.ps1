# Desfaz todas as etapas aplicadas pelo XPC Booster OS, da ultima para a primeira.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$ordem = 'edge','defender','update','rodada5b','rodada5','rodada4','rodada3','rodada2','rodada1','papel','extras'
$feitas = @($ordem | Where-Object { Test-Path (Join-Path $pasta "backup-$_.json") })
$total = $feitas.Count; $i = 0
if (-not $total) { 'Nada para desfazer: nenhuma etapa aplicada neste PC.' }
foreach ($e in $feitas) {
  $i++
  "##ETAPA|$i|$total|Desfazendo $e|desfazer:$e"
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "desfazer-$e.ps1") 2>&1 | ForEach-Object { "$_" }
  "##FIM|$i|$LASTEXITCODE"
}
'Programas instalados pelo winget continuam no PC (desinstale pelo Painel de Controle se quiser).'
'Se quiser voltar 100%, use tambem o ponto de restauracao "XPC Booster OS - antes de otimizar".'
