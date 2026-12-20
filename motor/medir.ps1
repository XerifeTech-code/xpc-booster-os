# Mede o PC (somente leitura) para a tela "Antes x Depois". -Salvar grava o JSON num arquivo.
param([string]$Salvar, [switch]$SeNaoExistir)
$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
if ($Salvar -and $SeNaoExistir -and (Test-Path -LiteralPath $Salvar)) { Get-Content -LiteralPath $Salvar -Raw; exit 0 }
$os = Get-CimInstance Win32_OperatingSystem
$boot = $os.LastBootUpTime
# tempo de boot medido pelo proprio Windows (evento 100 do Diagnostics-Performance), so do ultimo boot
$bootSeg = $null
$ev = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction SilentlyContinue
if ($ev -and $ev.TimeCreated -gt $boot) {
  $x = [xml]$ev.ToXml()
  $ms = ($x.Event.EventData.Data | Where-Object Name -eq 'BootTime').'#text'
  if ($ms) { $bootSeg = [math]::Round([int]$ms / 1000, 1) }
}
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$r = [ordered]@{
  data = (Get-Date).ToString('s')
  build = "$($cv.CurrentBuild).$($cv.UBR)"
  processos = (Get-Process).Count
  svchost = @(Get-Process svchost).Count
  servicos = @(Get-Service | Where-Object Status -eq Running).Count
  tarefas = @(Get-ScheduledTask | Where-Object State -ne 'Disabled').Count
  inicializacao = @(Get-CimInstance Win32_StartupCommand).Count
  apps = @(Get-AppxPackage | Where-Object { -not $_.IsFramework -and $_.SignatureKind -ne 'System' }).Count
  ramTotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
  ramUsadaGB = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 2)
  cLivreGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
  bootSeg = $bootSeg
  ligadoHaMin = [math]::Round(((Get-Date) - $boot).TotalMinutes)
}
$j = $r | ConvertTo-Json -Compress
if ($Salvar) { New-Item -ItemType Directory -Force (Split-Path $Salvar) | Out-Null; [IO.File]::WriteAllText($Salvar, $j, (New-Object Text.UTF8Encoding $false)) }
$j
