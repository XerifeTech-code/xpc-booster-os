# Rodada 5b - XPC Booster OS. O que ainda subia no boot depois da Rodada 5 (varredura5b.txt).
# Sem acentos de proposito (PowerShell 5.1 le .ps1 sem BOM como ANSI). Precisa de administrador.
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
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
$logArq = Join-Path $pasta 'rodada5b.log'
$bkArq  = Join-Path $pasta 'backup-rodada5b.json'
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Log 'ERRO: precisa de administrador.'; exit 2 }
if (Test-Path $bkArq) { Log 'Backup ja existe - rodada5b ja foi aplicada.'; exit 1 }
function Salvar { $script:bk | ConvertTo-Json -Depth 6 | Out-File $bkArq -Encoding utf8 }

$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); tarefas = @(); chaves = @(); capacidades = @(); apps = @(); extra = [ordered]@{} }

function Set-Reg($path, $name, $value, $type = 'DWord') {
  $existe = $false; $antigo = $null; $tipoAntigo = $null
  if (Test-Path $path) {
    $p = Get-ItemProperty $path -Name $name -ErrorAction SilentlyContinue
    if ($null -ne $p) { $existe = $true; $antigo = $p.$name; $tipoAntigo = (Get-Item $path).GetValueKind($name).ToString() }
  } else { New-Item -Path $path -Force | Out-Null }
  $script:bk.reg += [ordered]@{ path = $path; name = $name; existe = $existe; valor = $antigo; tipo = $tipoAntigo }
  New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force -ErrorAction SilentlyContinue | Out-Null
  if (-not $?) { Log "  AVISO: nao gravou $path\$name" }
}
function Del-Reg($path, $name) {
  $p = Get-ItemProperty $path -Name $name -ErrorAction SilentlyContinue
  if ($null -eq $p) { return }
  $script:bk.reg += [ordered]@{ path = $path; name = $name; existe = $true; valor = $p.$name; tipo = (Get-Item $path).GetValueKind($name).ToString() }
  Remove-ItemProperty $path -Name $name -ErrorAction SilentlyContinue
}
function Set-Svc($nome, $tipo, $motivo) {
  if (Protegido $nome) { return }
  $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$nome"
  if (-not (Test-Path $k)) { return }
  $antes = (Get-ItemProperty $k).Start
  $novo = @{ Automatic = 2; Manual = 3; Disabled = 4 }[$tipo]
  if ($null -eq $antes -or $antes -eq $novo -or $antes -lt 2 -or ($antes -gt $novo)) { return }
  $s = Get-Service $nome -ErrorAction SilentlyContinue
  $script:bk.svc += [ordered]@{ nome = $nome; start = $antes; rodando = ($s -and $s.Status -eq 'Running'); delayed = (Get-ItemProperty $k).DelayedAutostart }
  Set-ItemProperty $k Start $novo -ErrorAction SilentlyContinue
  if ($?) { Log "  $nome -> $tipo ($motivo)" } else { Log "  $nome protegido pelo Windows ($motivo)" }
}
function Desliga-Tarefa($caminho) {
  $pt = (Split-Path $caminho -Parent).TrimEnd('\') + '\'; $nm = Split-Path $caminho -Leaf
  $t = Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue
  if (-not $t -or $t.State -eq 'Disabled') { return }
  Disable-ScheduledTask -InputObject $t -ErrorAction SilentlyContinue | Out-Null
  if ($?) { $script:bk.tarefas += $caminho; Log "  tarefa desativada: $caminho" } else { Log "  tarefa protegida: $caminho" }
}
function Desliga-Pasta($pastaTarefa, $exceto = @()) {
  Get-ScheduledTask -TaskPath $pastaTarefa -ErrorAction SilentlyContinue | Where-Object { $exceto -notcontains $_.TaskName } | ForEach-Object { Desliga-Tarefa ($_.TaskPath + $_.TaskName) }
}
function Medir($rotulo) {
  $os = Get-CimInstance Win32_OperatingSystem
  Log ("MEDIDA {0}: RAM livre {1:N2} GB | processos {2} | svchost {3} | servicos rodando {4} | tarefas ativas {5} | C: livre {6:N1} GB" -f $rotulo, ($os.FreePhysicalMemory/1MB), (Get-Process).Count, (Get-Process svchost).Count, (Get-Service | Where-Object Status -eq Running).Count, (Get-ScheduledTask | Where-Object State -ne 'Disabled').Count, ((Get-PSDrive C).Free/1GB))
}

$pnp = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue
$ssd = [bool](Get-PhysicalDisk | Where-Object { $_.MediaType -eq 'SSD' -and $_.DeviceId -eq ((Get-Partition -DriveLetter C | Get-Disk).Number) })
$temImpressora = [bool](Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.PortName -notmatch '^(PORTPROMPT:|nul:|FILE:|XPS|SHRFAX:|ONENOTE|PDF)' })
$temBateria = [bool](Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
$btPareados = @($pnp | Where-Object { $_.InstanceId -match '^(BTHENUM\\DEV_|BTHLE\\DEV_|BTHENUM\\\{[0-9A-F-]+\}_VID|BTHLEDEVICE\\)' })
$temVpn = [bool](Get-VpnConnection -ErrorAction SilentlyContinue) -or [bool](Get-VpnConnection -AllUserConnection -ErrorAction SilentlyContinue)
$compart = @(Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '\$$' })

function Forca-Svc($nome, $tipo, $motivo) {
  # tenta pelo registro; se o Windows proteger, tenta pelo sc.exe (com backup igual)
  $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$nome"
  if (-not (Test-Path $k)) { return }
  $antes = (Get-ItemProperty $k).Start
  $novo = @{ Manual = 3; Disabled = 4 }[$tipo]
  if ($antes -ge $novo) { return }
  Set-Svc $nome $tipo $motivo
  if ((Get-ItemProperty $k).Start -ne $novo) {
    $st = @{ 3 = 'demand'; 4 = 'disabled' }[$novo]
    $r = sc.exe config $nome start= $st
    if ((Get-ItemProperty $k).Start -eq $novo) {
      if (-not ($script:bk.svc | Where-Object nome -eq $nome)) { $s = Get-Service $nome -ErrorAction SilentlyContinue; $script:bk.svc += [ordered]@{ nome = $nome; start = $antes; rodando = ($s -and $s.Status -eq 'Running'); delayed = (Get-ItemProperty $k).DelayedAutostart } }
      Log "  $nome -> $tipo via sc.exe ($motivo)"
    } else { Log "  $nome continua protegido: $r" }
  }
  if ($novo -eq 4) { Stop-Service $nome -Force -ErrorAction SilentlyContinue }
}

Log "=== RODADA 5b - inicio === BT pareados=$($btPareados.Count) | SSD=$ssd"
Medir 'ANTES'
Salvar

# Servicos que a atualizacao do Windows religou ou que sao acionados no boot
if (-not (Pular 'rodada5b.1')) {
Log 'Servicos'
if ($ssd) { Forca-Svc 'SysMain' 'Disabled' '[412] SysMain voltou para Auto depois da atualizacao' }
Forca-Svc 'TrkWks' 'Disabled' '[411] rastreio de atalhos (protegido na R5)'
Forca-Svc 'CDPSvc' 'Disabled' '[5b-1] Plataforma de Dispositivos Conectados (alimenta o CrossDeviceResume)'
Forca-Svc 'CDPUserSvc' 'Disabled' '[5b-1] template por usuario'
if ($btPareados.Count -eq 0) {
  Forca-Svc 'BTAGService' 'Disabled' '[5b-2] audio Bluetooth maos-livres, nenhum pareado'
  Forca-Svc 'BthAvctpSvc' 'Disabled' '[5b-2] controle de midia Bluetooth, nenhum pareado'
}
}
Salvar

# Processos que ainda abrem no logon
if (-not (Pular 'rodada5b.2')) {
Log 'Processos no logon'
$ifeo = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
if (-not (Test-Path "$ifeo\CrossDeviceResume.exe")) { $bk.chaves += "$ifeo\CrossDeviceResume.exe" }
Set-Reg "$ifeo\CrossDeviceResume.exe" 'Debugger' "$env:windir\System32\systray.exe" 'String'
Get-Process CrossDeviceResume -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Log '  [5b-3] CrossDeviceResume bloqueado (a chave IsResumeAllowed sozinha nao bastou)'
Get-ScheduledTask -TaskName 'MicrosoftEdgeUpdateTaskMachineCore*' -ErrorAction SilentlyContinue | ForEach-Object { Desliga-Tarefa ($_.TaskPath + $_.TaskName) }
Log '  [5b-4] atualizador do Edge nao abre mais no logon (a tarefa UA semanal continua e o Edge se atualiza quando aberto)'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableWebSearch' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'ConnectedSearchUseWeb' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCloudSearch' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 0
Log '  [5b-5] busca 100% local (sem web, sem nuvem, sem Cortana). O SearchHost com WebView continua: a tela de busca do Win11 e feita nele'
}
Salvar

# Tarefas com gatilho de logon/boot que nao servem em PC domestico
if (-not (Pular 'rodada5b.3')) {
Log 'Tarefas de logon/boot'
foreach ($t in '\Microsoft\Windows\AccountHealth\RecoverabilityToastTask',
  '\Microsoft\Windows\Active Directory Rights Management Services Client\AD RMS Rights Policy Template Management (Manual)',
  '\Microsoft\Windows\Active Directory Rights Management Services Client\AD RMS Rights Policy Template Management (Automated)',
  '\Microsoft\Windows\DirectX\DirectXDatabaseUpdater',
  '\Microsoft\Windows\ExploitGuard\ExploitGuard MDM policy Refresh',
  '\Microsoft\Windows\Hotpatch\Monitoring',
  '\Microsoft\Windows\Setup\PITRTask',
  '\Microsoft\Windows\WindowsAI\Recall\PolicyConfiguration',
  '\Microsoft\Windows\WindowsAI\Settings\InitialConfiguration',
  '\Microsoft\Windows\Data Integrity Scan\Data Integrity Check And Scan',
  '\Microsoft\Windows\Device Information\Device',
  '\Microsoft\Windows\Device Information\Device User') { Desliga-Tarefa $t }
}
Salvar

Medir 'DEPOIS (sem reiniciar)'
Log '=== RODADA 5b - fim (reiniciar para valer) ==='

