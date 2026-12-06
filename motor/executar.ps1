# Orquestrador do XPC Booster OS: roda as etapas na ordem, cada uma com backup proprio.
# Saida para o programa: "##ETAPA|n|total|nome|chave", "##FIM|n|codigo", demais linhas = log.
param([Parameter(Mandatory)][string]$Opcoes)
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:XPCOS_OPCOES = $Opcoes
$op = Get-Content -LiteralPath $Opcoes -Raw -Encoding UTF8 | ConvertFrom-Json
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
New-Item -ItemType Directory -Force $pasta | Out-Null
Copy-Item -LiteralPath $Opcoes (Join-Path $pasta 'opcoes-usadas.json') -Force

$etapas = @(
  @{ n = 'ponto';     nome = 'Ponto de restauracao';                       se = [bool]$op.pontoRestauracao }
  @{ n = 'extras';    nome = 'Tema escuro e extras';                       se = $true }
  @{ n = 'papel';     nome = 'Papeis de parede XPC Booster OS';            se = [bool]$op.papelParede }
  @{ n = 'rodada1';   nome = 'Energia, efeitos visuais, apps de fabrica';  se = $true }
  @{ n = 'rodada2';   nome = 'Apps, Iniciar, svchost, servicos, registro'; se = $true }
  @{ n = 'rodada3';   nome = 'Hardware, privacidade, memoria, disco, rede'; se = $true }
  @{ n = 'rodada4';   nome = 'IA, tarefas, recursos, interface, telemetria'; se = $true }
  @{ n = 'rodada5';   nome = 'Processos, CPU, disco e tempo de resposta';  se = $true }
  @{ n = 'rodada5b';  nome = 'Ultimos processos que sobem no boot';        se = $true }
  @{ n = 'update';    nome = 'Windows Update so seguranca';                se = ($op.windowsUpdate -eq 'seguranca') }
  @{ n = 'defender';  nome = 'Desligar o Microsoft Defender';              se = ($op.defender -eq 'desligar') }
  @{ n = 'edge';      nome = 'Remover o Microsoft Edge';                   se = ($op.edge -eq 'remover') }
  @{ n = 'programas'; nome = 'Instalar programas escolhidos';              se = (@($op.programas).Count -gt 0) }
) | Where-Object { $_.se }

$total = $etapas.Count; $i = 0
"XPC Booster OS - inicio $(Get-Date -f 'dd/MM/yyyy HH:mm') | $((Get-CimInstance Win32_OperatingSystem).Caption) build $([Environment]::OSVersion.Version.Build)"
foreach ($e in $etapas) {
  $i++
  "##ETAPA|$i|$total|$($e.nome)|$($e.n)"
  if ($e.n -eq 'ponto') {
    try {
      Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
      New-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -Name 'SystemRestorePointCreationFrequency' -Value 0 -PropertyType DWord -Force | Out-Null
      Checkpoint-Computer -Description 'XPC Booster OS - antes de otimizar' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
      'Ponto de restauracao criado (Restauracao do Sistema ligada no disco do Windows).'; $cod = 0
    } catch { "Ponto de restauracao nao criado: $($_.Exception.Message)"; $cod = 2 }
  } else {
    $arq = Join-Path $PSScriptRoot "$($e.n).ps1"
    if (-not (Test-Path -LiteralPath $arq)) { "ERRO: script da etapa nao encontrado: $arq"; $cod = 2 }
    else {
      & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $arq 2>&1 | ForEach-Object { "$_" }
      $cod = $LASTEXITCODE
    }
  }
  "##FIM|$i|$cod"
}
# reabre o Explorer para o visual novo (tema, barra, menus) aparecer ja, antes de reiniciar
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
"XPC Booster OS - fim $(Get-Date -f 'HH:mm'). Reinicie o PC para valer tudo."
