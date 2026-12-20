# Rodada 1 - XPC Booster OS. Cada bloco = 1 item do programa final (detectar / backup / aplicar).
# Sem acentos nas strings de proposito (PowerShell 5.1 le .ps1 sem BOM como ANSI).
$ErrorActionPreference = 'Continue'
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$op = Get-Content -LiteralPath $env:XPCOS_OPCOES -Raw -Encoding UTF8 | ConvertFrom-Json
# modo avancado: grupos desmarcados pela pessoa ficam em $op.pular
function Pular($s) { if ($op -and $op.pular -and (@($op.pular) -contains $s)) { Log "  (grupo $s pulado: desmarcado no modo avancado)"; return $true }; return $false }
# apps que a pessoa pediu para manter (Xbox, Outlook/Teams, OneDrive)
function Extras-Manter {
  $x = @()
  if ($op.manterXbox) { $x += 'Microsoft.GamingApp','Microsoft.XboxGamingOverlay','Microsoft.XboxGameOverlay','Microsoft.XboxIdentityProvider','Microsoft.XboxSpeechToTextOverlay','Microsoft.Xbox.TCUI','Microsoft.XboxApp' }
  if ($op.manterOutlookTeams) { $x += 'Microsoft.OutlookForWindows','MSTeams','MicrosoftTeams','Microsoft.Todos' }
  if ($op.manterOneDrive) { $x += 'Microsoft.OneDriveSync' }
  $x
}
# servicos que ficam como estao por causa das opcoes (rede de escritorio, Xbox)
function Protegido($nome) {
  if ($op.manterRede -and $nome -in 'LanmanServer','LanmanWorkstation','lmhosts','FDResPub','fdPHost','SSDPSRV','upnphost','NetBT','Browser') { Log "  $nome mantido (compartilhamento de rede)"; return $true }
  if ($op.manterXbox -and $nome -match '^(Xbl|Xbox)') { return $true }
  return $false
}
New-Item -ItemType Directory -Force $pasta | Out-Null
$logArq = Join-Path $pasta 'rodada1.log'
$bkArq  = Join-Path $pasta 'backup-rodada1.json'
if (Test-Path $bkArq) { 'Backup ja existe - rodada1 ja foi aplicada. Rode desfazer-rodada1.ps1 antes de repetir.' | Out-File $logArq -Append; exit 1 }
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }

$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); run = @(); plano = $null; apps = @(); defender = $null }

function Set-Reg($path, $name, $value, $type = 'DWord') {
  $existe = $false; $antigo = $null; $tipoAntigo = $null
  if (Test-Path $path) {
    $p = Get-ItemProperty $path -Name $name -ErrorAction SilentlyContinue
    if ($null -ne $p) { $existe = $true; $antigo = $p.$name; $tipoAntigo = (Get-Item $path).GetValueKind($name).ToString() }
  } else { New-Item -Path $path -Force | Out-Null }
  $script:bk.reg += [ordered]@{ path = $path; name = $name; existe = $existe; valor = $antigo; tipo = $tipoAntigo }
  New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force | Out-Null
}
function Set-Svc($nome, $tipo) {
  if (Protegido $nome) { return }
  $s = Get-Service $nome -ErrorAction SilentlyContinue
  if (-not $s) { Log "  servico $nome nao existe - pulado"; return }
  $antes = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$nome").Start
  $script:bk.svc += [ordered]@{ nome = $nome; start = $antes; rodando = ($s.Status -eq 'Running') }
  if ($tipo -eq 'Disabled' -or $tipo -eq 'Manual') { Stop-Service $nome -Force -ErrorAction SilentlyContinue }
  Set-Service $nome -StartupType $tipo -ErrorAction SilentlyContinue
  if (-not $?) { $v = @{ Automatic = 2; Manual = 3; Disabled = 4 }[$tipo]; Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$nome" Start $v }
  Log "  servico $nome -> $tipo"
}
function Medir($rotulo) {
  $os = Get-CimInstance Win32_OperatingSystem
  Log ("MEDIDA {0}: RAM livre {1:N2} GB | processos {2} | servicos rodando {3}" -f $rotulo, ($os.FreePhysicalMemory/1MB), (Get-Process).Count, (Get-Service | Where-Object Status -eq Running).Count)
}

Log '=== RODADA 1 - inicio ==='
$os = Get-CimInstance Win32_OperatingSystem
Log "Windows: $($os.Caption) build $($os.BuildNumber)"
Medir 'ANTES'

# 1. ENERGIA - Alto desempenho (cria se nao existir)
if (-not (Pular 'rodada1.1')) {
$atual = ((powercfg /getactivescheme) -replace '.*:\s*([0-9a-f-]{36}).*', '$1').Trim()
$bk.plano = $atual
$alto = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
if (-not ((powercfg /list) -match $alto)) { powercfg -duplicatescheme $alto | Out-Null }
powercfg /setactive $alto
Log "1. Plano de energia: $atual -> Alto desempenho ($alto)"
}

# 2. VISUAL - melhor desempenho, mantendo fonte suave e miniaturas
if (-not (Pular 'rodada1.2')) {
$d = 'HKCU:\Control Panel\Desktop'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 3
Set-Reg $d 'UserPreferencesMask' ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) 'Binary'
Set-Reg $d 'FontSmoothing' '2' 'String'
Set-Reg $d 'DragFullWindows' '0' 'String'
Set-Reg $d 'MenuShowDelay' '0' 'String'
Set-Reg "$d\WindowMetrics" 'MinAnimate' '0' 'String'
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg $adv 'TaskbarAnimations' 0
Set-Reg $adv 'ListviewAlphaSelect' 0
Set-Reg $adv 'ListviewShadow' 0
Set-Reg $adv 'IconsOnly' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'EnableAeroPeek' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
Log '2. Efeitos visuais: desempenho (fonte suave e miniaturas mantidas), sem transparencia, sem animacoes'
}

# 3. INICIALIZACAO - OneDrive e pre-carregamento do Edge
if (-not (Pular 'rodada1.3')) {
$runK = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$run = Get-ItemProperty $runK
foreach ($p in $run.PSObject.Properties) {
  if (($p.Name -eq 'OneDrive' -and -not $op.manterOneDrive) -or $p.Name -like 'MicrosoftEdgeAutoLaunch*') {
    $bk.run += [ordered]@{ nome = $p.Name; valor = $p.Value }
    Remove-ItemProperty $runK -Name $p.Name
    Log "3. Removido da inicializacao: $($p.Name)"
  }
}
$edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
Set-Reg $edge 'StartupBoostEnabled' 0
Set-Reg $edge 'BackgroundModeEnabled' 0
if (-not $op.manterOneDrive) { Get-ScheduledTask -TaskName 'OneDrive Startup Task*' -ErrorAction SilentlyContinue | ForEach-Object { $bk.run += [ordered]@{ tarefa = $_.TaskName }; Disable-ScheduledTask -InputObject $_ | Out-Null; Log "3. Tarefa desativada: $($_.TaskName)" } }
Log '3. Edge: sem Startup Boost e sem rodar em segundo plano'
}

# 4. SERVICOS - telemetria, entrega, localizacao, indexacao
if (-not (Pular 'rodada1.4')) {
Log '4. Servicos:'
Set-Svc 'DiagTrack' 'Disabled'
Set-Svc 'dmwappushservice' 'Disabled'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 1
Log '  Otimizacao de Entrega -> so rede local (DODownloadMode=1)'
Set-Svc 'lfsvc' 'Disabled'
Set-Svc 'WSearch' 'Manual'
}

# 5. GAME DVR
if (-not (Pular 'rodada1.5')) {
if (-not $op.manterXbox) {
Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
Log '5. Game DVR desligado'
} else { Log '5. Game DVR e Game Bar mantidos (Xbox)' }
}

# 6. APPS DE FABRICA
if (-not (Pular 'rodada1.6')) {
$remover = 'Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingSearch','Microsoft.GetHelp',
  'Microsoft.MicrosoftOfficeHub','Microsoft.MicrosoftSolitaireCollection','Microsoft.OutlookForWindows','Microsoft.PowerAutomateDesktop',
  'Microsoft.Todos','Microsoft.Windows.DevHome','Microsoft.WindowsFeedbackHub','Microsoft.XboxGamingOverlay','Microsoft.XboxSpeechToTextOverlay',
  'Microsoft.GamingApp','Microsoft.YourPhone','Microsoft.ZuneMusic','MSTeams','MicrosoftTeams','MicrosoftWindows.Client.WebExperience',
  'MicrosoftWindows.CrossDevice','Microsoft.Copilot','Microsoft.Windows.Ai.Copilot.Provider','Microsoft.549981C3F5F10','Microsoft.People','Microsoft.WindowsMaps'
$remover = @($remover | Where-Object { $_ -notin (Extras-Manter) })
Log '6. Apps de fabrica:'
foreach ($n in $remover) {
  $pk = Get-AppxPackage -AllUsers -Name $n -ErrorAction SilentlyContinue
  $prov = Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $n
  if (-not $pk -and -not $prov) { continue }
  $bk.apps += $n
  foreach ($x in $pk) { Remove-AppxPackage -Package $x.PackageFullName -AllUsers -ErrorAction SilentlyContinue }
  foreach ($x in $prov) { Remove-AppxProvisionedPackage -Online -PackageName $x.PackageName -ErrorAction SilentlyContinue | Out-Null }
  $ok = -not (Get-AppxPackage -AllUsers -Name $n -ErrorAction SilentlyContinue)
  Log ("  {0} -> {1}" -f $n, $(if ($ok) { 'removido' } else { 'FALHOU' }))
}
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
Log '  Widgets bloqueados por politica'
}

# 8. DEFENDER - limita CPU nas varreduras (antivirus continua LIGADO)
if (-not (Pular 'rodada1.8')) {
$mp = Get-MpPreference
$bk.defender = [ordered]@{ ScanAvgCPULoadFactor = $mp.ScanAvgCPULoadFactor; EnableLowCpuPriority = $mp.EnableLowCpuPriority }
Set-MpPreference -ScanAvgCPULoadFactor 20 -EnableLowCpuPriority $true
Log "8. Defender: CPU nas varreduras $($mp.ScanAvgCPULoadFactor)% -> 20%, prioridade baixa"
}

# grava backup ANTES da limpeza (limpeza nao tem desfazer)
$bk | ConvertTo-Json -Depth 5 | Out-File $bkArq -Encoding utf8
Log "Backup salvo em $bkArq"

# 7. LIMPEZA
if (-not (Pular 'rodada1.7')) {
$antes = (Get-PSDrive C).Free
foreach ($t in $env:TEMP, 'C:\Windows\Temp') { Get-ChildItem $t -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-24) -and $_.FullName -notlike '*XPC Booster OS*' } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }   # so temporarios com mais de 24 h: a versao portatil roda de dentro do TEMP
Stop-Service wuauserv, bits -Force -ErrorAction SilentlyContinue
Get-ChildItem 'C:\Windows\SoftwareDistribution\Download' -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Start-Service wuauserv -ErrorAction SilentlyContinue
Log '7. Temporarios e cache do Windows Update limpos. Limpando componentes (DISM, demora)...'
Dism.exe /Online /Cleanup-Image /StartComponentCleanup /Quiet | Out-Null
Log ("7. Espaco liberado: {0:N2} GB" -f (((Get-PSDrive C).Free - $antes)/1GB))
}

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Medir 'DEPOIS'
Log '=== RODADA 1 - fim (reiniciar para valer tudo) ==='
