# Vigia pos-atualizacao + manutencao semanal do XPC Booster OS.
#  -Instalar : fotografa os ajustes como ficaram (estado-aplicado.json) e cria a tarefa agendada
#  -Verificar: roda pela tarefa (logon e 1x por semana). Se o Windows Update instalou algo desde a
#              ultima vez, volta so o que a atualizacao desfez. Sem atualizacao, so conta (nao mexe:
#              pode ter sido voce que mudou de proposito). -Forcar reaplica mesmo sem atualizacao.
#  -Remover  : apaga a tarefa (usado pelo Desfazer)
param([switch]$Instalar, [switch]$Verificar, [switch]$Forcar, [switch]$Remover, [switch]$SoManutencao)
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$estadoArq = Join-Path $pasta 'estado-aplicado.json'
$resArq = Join-Path $pasta 'vigia.json'
$logArq = Join-Path $pasta 'vigia.log'
$bkArq = Join-Path $pasta 'backup-vigia.json'
$tarefa = 'XPC Booster OS - vigia'
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'dd/MM HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
function Gravar($obj, $arq) { [IO.File]::WriteAllText($arq, ($obj | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding $false)) }
# apps de propaganda que atualizacoes do Windows costumam trazer de volta
$propaganda = 'Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingSearch','Microsoft.GetHelp','Microsoft.MicrosoftOfficeHub',
  'Microsoft.MicrosoftSolitaireCollection','Microsoft.OutlookForWindows','Microsoft.PowerAutomateDesktop','Microsoft.Todos','Microsoft.Windows.DevHome',
  'Microsoft.WindowsFeedbackHub','Microsoft.XboxGamingOverlay','Microsoft.GamingApp','Microsoft.YourPhone','MSTeams','MicrosoftTeams',
  'Microsoft.Copilot','Microsoft.549981C3F5F10','Microsoft.People','Microsoft.WindowsMaps','MicrosoftWindows.CrossDevice'

function Caminho($p, $sid) {
  if ($p -like 'HKCU:\*') { if (-not $sid) { return $null }; $h = "Registry::HKEY_USERS\$sid"; if (-not (Test-Path $h)) { return $null }; return $h + '\' + $p.Substring(6) }
  return $p
}
function Igual($a, $b) { return ((@($a) -join ',') -eq (@($b) -join ',')) }

if ($Remover) {
  Unregister-ScheduledTask -TaskName $tarefa -Confirm:$false -ErrorAction SilentlyContinue
  if (Test-Path $bkArq) { Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss')) }
  'Vigia e manutencao semanal desligados.'; exit 0
}

if ($Instalar) {
  $op = $null; if ($env:XPCOS_OPCOES -and (Test-Path $env:XPCOS_OPCOES)) { $op = Get-Content $env:XPCOS_OPCOES -Raw -Encoding UTF8 | ConvertFrom-Json }
  $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  $reg = @{}; $svc = @{}; $tar = @{}
  foreach ($f in Get-ChildItem $pasta -Filter 'backup-*.json') {
    if ($f.Name -eq 'backup-vigia.json') { continue }
    $b = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($r in @($b.reg)) {
      if (-not $r.path -or -not $r.name) { continue }
      $p = Get-ItemProperty -Path $r.path -Name $r.name -ErrorAction SilentlyContinue
      if ($null -eq $p) { continue }
      $tipo = (Get-Item $r.path).GetValueKind($r.name).ToString()
      $reg["$($r.path)|$($r.name)"] = [ordered]@{ path = $r.path; name = $r.name; valor = $p.($r.name); tipo = $tipo }
    }
    foreach ($s in @($b.svc)) {
      if (-not $s.nome) { continue }
      $st = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.nome)" -ErrorAction SilentlyContinue).Start
      if ($null -ne $st -and $st -ge 3) { $svc[$s.nome] = [int]$st }
    }
    foreach ($t in @($b.tarefas)) { if ($t -is [string] -and $t.StartsWith('\')) { $tar[$t] = 1 } }
  }
  $manter = @()
  if ($op.manterXbox) { $manter += 'Microsoft.GamingApp','Microsoft.XboxGamingOverlay' }
  if ($op.manterOutlookTeams) { $manter += 'Microsoft.OutlookForWindows','MSTeams','MicrosoftTeams','Microsoft.Todos' }
  $apps = @($propaganda | Where-Object { $_ -notin $manter -and -not (Get-AppxPackage -AllUsers -Name $_) })
  $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
  Gravar ([ordered]@{ data = (Get-Date).ToString('s'); sid = $sid; build = "$($cv.CurrentBuild).$($cv.UBR)"; manutencao = [bool]($op -and $op.manutencao -ne $false)
    reg = @($reg.Values); svc = $svc; tarefas = @($tar.Keys); apps = $apps }) $estadoArq
  "Fotografia dos ajustes: $($reg.Count) valores do registro, $($svc.Count) servicos, $($tar.Count) tarefas, $($apps.Count) apps de propaganda"
  # tarefa: no logon (5 min depois) e todo domingo 13h, como SYSTEM, mesmo na bateria
  $exe = Join-Path $pasta 'motor\vigia.ps1'
  $acao = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $exe + '" -Verificar')
  $g1 = New-ScheduledTaskTrigger -AtLogOn; $g1.Delay = 'PT5M'
  $g2 = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 13:00
  $cfg = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 30) -MultipleInstances IgnoreNew
  $quem = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
  Register-ScheduledTask -TaskName $tarefa -Action $acao -Trigger $g1, $g2 -Principal $quem -Settings $cfg -Description 'XPC Booster OS: volta os ajustes que uma atualizacao do Windows desfez e faz a limpeza leve semanal.' -Force | Out-Null
  if (Get-ScheduledTask -TaskName $tarefa) {
    Gravar ([ordered]@{ data = (Get-Date).ToString('s'); tarefa = $tarefa }) $bkArq
    "Vigia instalado: tarefa '$tarefa' (no logon e todo domingo)"; exit 0
  }
  'ERRO: nao consegui criar a tarefa do vigia'; exit 2
}

# ---------------- Verificar ----------------
if (-not (Test-Path $estadoArq)) { 'Sem fotografia dos ajustes (rode o XPC Booster OS antes).'; exit 1 }
$est = Get-Content $estadoArq -Raw -Encoding UTF8 | ConvertFrom-Json
$ant = $null; if (Test-Path $resArq) { $ant = Get-Content $resArq -Raw -Encoding UTF8 | ConvertFrom-Json }
$ultima = if ($ant -and $ant.data) { [datetime]$ant.data } else { [datetime]$est.data }
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build = "$($cv.CurrentBuild).$($cv.UBR)"
$buildAnt = if ($ant -and $ant.build) { $ant.build } else { $est.build }
$upd = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WindowsUpdateClient'; Id = 19; StartTime = $ultima } -ErrorAction SilentlyContinue)
$atualizou = ($build -ne $buildAnt) -or ($upd.Count -gt 0)
$mexer = $atualizou -or $Forcar
$det = [Collections.ArrayList]@(); $dif = 0; $feitos = 0
if (-not $SoManutencao) {
  foreach ($r in @($est.reg)) {
    $p = Caminho $r.path $est.sid; if (-not $p) { continue }
    $v = (Get-ItemProperty -Path $p -Name $r.name -ErrorAction SilentlyContinue).($r.name)
    if ($null -ne $v -and (Igual $v $r.valor)) { continue }
    $dif++
    if ($mexer) {
      if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
      $val = $r.valor; if ($r.tipo -eq 'Binary') { $val = [byte[]]@($r.valor) } elseif ($r.tipo -eq 'MultiString') { $val = [string[]]@($r.valor) }
      New-ItemProperty -Path $p -Name $r.name -Value $val -PropertyType $r.tipo -Force | Out-Null
      if ($?) { $feitos++; [void]$det.Add("registro: $($r.path)\$($r.name)") }
    }
  }
  foreach ($s in $est.svc.PSObject.Properties) {
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)"
    $st = (Get-ItemProperty $k -ErrorAction SilentlyContinue).Start
    if ($null -eq $st -or $st -ge $s.Value) { continue }
    $dif++
    if ($mexer) { Set-ItemProperty $k Start $s.Value; if ($?) { $feitos++; [void]$det.Add("servico: $($s.Name)") } }
  }
  foreach ($t in @($est.tarefas)) {
    $pt = (Split-Path $t -Parent).TrimEnd('\') + '\'; $nm = Split-Path $t -Leaf
    $x = Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue
    if (-not $x -or $x.State -eq 'Disabled') { continue }
    $dif++
    if ($mexer) { Disable-ScheduledTask -InputObject $x | Out-Null; if ($?) { $feitos++; [void]$det.Add("tarefa: $t") } }
  }
  foreach ($a in @($est.apps)) {
    $pk = @(Get-AppxPackage -AllUsers -Name $a -ErrorAction SilentlyContinue)
    if (-not $pk) { continue }
    $dif++
    if ($mexer) {
      foreach ($x in $pk) { Remove-AppxPackage -Package $x.PackageFullName -AllUsers -ErrorAction SilentlyContinue }
      foreach ($x in (Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $a)) { Remove-AppxProvisionedPackage -Online -PackageName $x.PackageName | Out-Null }
      if (-not (Get-AppxPackage -AllUsers -Name $a)) { $feitos++; [void]$det.Add("app de propaganda: $a") }
    }
  }
}
# ---------------- manutencao leve (1x por semana) ----------------
$man = if ($ant) { $ant.manutencao } else { $null }
$ultManut = if ($man -and $man.data) { [datetime]$man.data } else { [datetime]'2000-01-01' }
if ($est.manutencao -and ($SoManutencao -or ((Get-Date) - $ultManut).TotalDays -ge 6)) {
  $antes = (Get-PSDrive C).Free
  $temps = @("$env:SystemRoot\Temp") + @(Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'AppData\Local\Temp' })
  foreach ($t in $temps) { Get-ChildItem $t -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-24) -and $_.FullName -notlike '*XPC Booster OS*' } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
  Get-ChildItem "$env:SystemRoot\SoftwareDistribution\Download" -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-10) } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
  Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
  Get-ChildItem "$env:SystemRoot\Prefetch\*.pf" -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | Remove-Item -Force -ErrorAction SilentlyContinue
  $mb = [math]::Max(0, [math]::Round(((Get-PSDrive C).Free - $antes) / 1MB))
  $man = [ordered]@{ data = (Get-Date).ToString('s'); mb = $mb }
  Log "Manutencao semanal: $mb MB liberados"
}
$res = [ordered]@{ data = (Get-Date).ToString('s'); build = $build; atualizou = $atualizou; diferencas = $dif; reaplicados = $feitos; detalhes = @($det | Select-Object -First 60); manutencao = $man
  historico = @(@([ordered]@{ data = (Get-Date).ToString('s'); atualizou = $atualizou; reaplicados = $feitos; diferencas = $dif }) + @(if ($ant -and $ant.historico) { @($ant.historico) | Select-Object -First 19 })) }
Gravar $res $resArq
if ($mexer -and $feitos) { Log "Atualizacao do Windows detectada ($build): $feitos ajustes desfeitos por ela foram aplicados de novo" }
elseif ($dif) { Log "$dif ajustes diferentes, mas sem atualizacao do Windows: nada alterado (pode ter sido mudanca sua)" }
else { Log 'Tudo como o XPC Booster OS deixou' }
exit 0
