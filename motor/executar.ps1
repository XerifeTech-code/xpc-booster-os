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

# conferencias antes de comecar
$livreGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
if ($livreGB -lt 2) { "ERRO: so $livreGB GB livres no C:. Libere pelo menos 2 GB e tente de novo (o ponto de restauracao e as etapas precisam de espaco)."; exit 3 }
$bat = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
if ($bat -and $bat.BatteryStatus -ne 2) { "AVISO: notebook na bateria ($($bat.EstimatedChargeRemaining)%). Deixe ligado na tomada ate o fim." }

# medida ANTES (a primeira vez vale para sempre: e o PC original)
$jaTinha = [bool](Get-ChildItem $pasta -Filter 'backup-rodada*.json' -ErrorAction SilentlyContinue)
$antesArq = Join-Path $pasta 'medida-antes.json'
if (-not $jaTinha -or -not (Test-Path $antesArq)) {
  'Medindo o PC antes de otimizar (processos, servicos, memoria, disco)...'
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'medir.ps1') -Salvar $antesArq | Out-Null
  Remove-Item (Join-Path $pasta 'medida-depois.json') -Force -ErrorAction SilentlyContinue
}

$pos = [bool]($op.mostrarOcultos -or $op.iconesDesktop -or $op.numLock -or $op.mouseSemAceleracao -or $op.netfx3)
$etapas = @(
  @{ n = 'ponto';     nome = 'Ponto de restauracao';                       se = [bool]$op.pontoRestauracao }
  @{ n = 'registro';  nome = 'Copia extra do registro';                    se = [bool]$op.backupRegistro }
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
  @{ n = 'posformatacao'; nome = 'Ajustes de pos-formatacao';              se = $pos }
  @{ n = 'programas'; nome = 'Instalar programas escolhidos';              se = (@($op.programas).Count -gt 0) }
  @{ n = 'vigia';     nome = 'Vigia pos-atualizacao e manutencao semanal'; se = [bool]$op.vigia }
) | Where-Object { $_.se }

$total = $etapas.Count; $i = 0
"XPC Booster OS - inicio $(Get-Date -f 'dd/MM/yyyy HH:mm') | $((Get-CimInstance Win32_OperatingSystem).Caption) build $([Environment]::OSVersion.Version.Build) | C: livre $livreGB GB"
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
    $extra = @(); if ($e.n -eq 'vigia') { $extra = @('-Instalar') }
    if (-not (Test-Path -LiteralPath $arq)) { "ERRO: script da etapa nao encontrado: $arq"; $cod = 2 }
    else {
      & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $arq @extra 2>&1 | ForEach-Object { "$_" }
      $cod = $LASTEXITCODE
    }
  }
  "##FIM|$i|$cod"
}

# resultado depois do reinicio: o programa abre sozinho 1 vez no proximo logon e mostra o Antes x Depois
if ($env:XPCOS_EXE -and (Test-Path -LiteralPath $env:XPCOS_EXE)) {
  try {
    $eu = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $acao = New-ScheduledTaskAction -Execute $env:XPCOS_EXE -Argument '--resultado'
    $gat = New-ScheduledTaskTrigger -AtLogOn -User $eu; $gat.Delay = 'PT2M'
    $quem = New-ScheduledTaskPrincipal -UserId $eu -LogonType Interactive -RunLevel Highest
    $cfg = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 2)
    Register-ScheduledTask -TaskName 'XPC Booster OS - resultado' -Action $acao -Trigger $gat -Principal $quem -Settings $cfg -Force -ErrorAction Stop | Out-Null
    'Depois de reiniciar, o XPC Booster OS abre sozinho uma vez para mostrar o Antes x Depois.'
  } catch { "Aviso: nao agendei a tela de resultado ($($_.Exception.Message))" }
}

# reabre o Explorer para o visual novo (tema, barra, menus) aparecer ja, antes de reiniciar
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
"XPC Booster OS - fim $(Get-Date -f 'HH:mm'). Reinicie o PC para valer tudo."
