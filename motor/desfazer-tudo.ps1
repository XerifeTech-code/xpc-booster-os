# Desfaz as etapas aplicadas pelo XPC Booster OS, da ultima para a primeira.
# -Etapas "rodada4,papel" desfaz so essas (desfazer por etapa); sem -Etapas desfaz tudo.
param([string]$Etapas)
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$ordem = 'vigia','posformatacao','edge','defender','update','rodada5b','rodada5','rodada4','rodada3','rodada2','rodada1','papel','extras'
$pedidas = @(); if ($Etapas) { $pedidas = @($Etapas -split '[,; ]+' | Where-Object { $_ }) }
$feitas = @($ordem | Where-Object { (Test-Path (Join-Path $pasta "backup-$_.json")) -and (-not $pedidas.Count -or $pedidas -contains $_) })
$total = $feitas.Count; $i = 0
if (-not $total) { 'Nada para desfazer: nenhuma etapa escolhida esta aplicada neste PC.' }
foreach ($e in $feitas) {
  $i++
  "##ETAPA|$i|$total|Desfazendo $e|desfazer:$e"
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "desfazer-$e.ps1") 2>&1 | ForEach-Object { "$_" }
  "##FIM|$i|$LASTEXITCODE"
}
# o vigia guarda uma fotografia dos ajustes: sem as etapas, ela nao vale mais
if ($feitas.Count -and -not (Test-Path (Join-Path $pasta 'backup-vigia.json'))) { Remove-Item (Join-Path $pasta 'estado-aplicado.json') -Force -ErrorAction SilentlyContinue }
elseif ($feitas.Count -and (Test-Path (Join-Path $pasta 'backup-vigia.json'))) {
  'Atualizando a fotografia do vigia (o que voce desfez nao sera reaplicado)...'
  $env:XPCOS_OPCOES = Join-Path $pasta 'opcoes-usadas.json'
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'vigia.ps1') -Instalar | Out-Null
}
if (-not $pedidas.Count) {
  Unregister-ScheduledTask -TaskName 'XPC Booster OS - resultado' -Confirm:$false -ErrorAction SilentlyContinue
  'Programas instalados pelo winget continuam no PC (desinstale pelo Painel de Controle se quiser).'
  'Se quiser voltar 100%, use tambem o ponto de restauracao "XPC Booster OS - antes de otimizar".'
}
