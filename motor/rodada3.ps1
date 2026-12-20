# Rodada 3 - XPC Booster OS. Itens VERDES do CATALOGO.md (numeros entre colchetes = item do catalogo).
# Sem acentos de proposito (PowerShell 5.1 le .ps1 sem BOM como ANSI).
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
$logArq = Join-Path $pasta 'rodada3.log'
$bkArq  = Join-Path $pasta 'backup-rodada3.json'
if (Test-Path $bkArq) { 'Backup ja existe - rodada3 ja foi aplicada.' | Out-File $logArq -Append; exit 1 }
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
function Salvar { $script:bk | ConvertTo-Json -Depth 6 | Out-File $bkArq -Encoding utf8 }

$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); tarefas = @(); chaves = @(); extra = [ordered]@{} }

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
function Set-Svc($nome, $tipo, $motivo) {
  if (Protegido $nome) { return }
  $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$nome"
  if (-not (Test-Path $k)) { return }
  $antes = (Get-ItemProperty $k).Start
  $novo = @{ Automatic = 2; Manual = 3; Disabled = 4 }[$tipo]
  if ($null -eq $antes -or $antes -eq $novo -or $antes -lt 2 -or ($antes -gt $novo)) { return }
  $s = Get-Service $nome -ErrorAction SilentlyContinue
  $script:bk.svc += [ordered]@{ nome = $nome; start = $antes; rodando = ($s -and $s.Status -eq 'Running'); delayed = (Get-ItemProperty $k).DelayedAutostart }
  Set-ItemProperty $k Start $novo
  Log "  $nome -> $tipo ($motivo)"
}
function Desliga-Tarefa($caminho) {
  $pt = (Split-Path $caminho -Parent).TrimEnd('\') + '\'; $nm = Split-Path $caminho -Leaf
  $t = Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue
  if (-not $t -or $t.State -eq 'Disabled') { return }
  Disable-ScheduledTask -InputObject $t -ErrorAction SilentlyContinue | Out-Null
  if ($?) { $script:bk.tarefas += $caminho; Log "  tarefa desativada: $caminho" } else { Log "  tarefa protegida: $caminho" }
}
function Medir($rotulo) {
  $os = Get-CimInstance Win32_OperatingSystem
  Log ("MEDIDA {0}: RAM livre {1:N2} GB | processos {2} | svchost {3} | servicos rodando {4} | C: livre {5:N1} GB" -f $rotulo, ($os.FreePhysicalMemory/1MB), (Get-Process).Count, (Get-Process svchost).Count, (Get-Service | Where-Object Status -eq Running).Count, ((Get-PSDrive C).Free/1GB))
}

$build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
$win11 = $build -ge 22000
$temBateria = [bool](Get-CimInstance Win32_Battery)
$ramGB = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB
Log "=== RODADA 3 - inicio === build $build | win11=$win11 | bateria=$temBateria | RAM $([math]::Round($ramGB,1)) GB"
Medir 'ANTES'

# ================= 1. ENERGIA =================
if (-not (Pular 'rodada3.1')) {
Log '1. Energia:'
$bk.extra.planoAnterior = ((powercfg /getactivescheme) -replace '.*:\s*([0-9a-f-]{36}).*', '$1').Trim()
$dup = powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61
$sup = [regex]::Match(($dup -join ' '), '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}').Value
if (-not $sup) { $dup = powercfg -duplicatescheme 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c; $sup = [regex]::Match(($dup -join ' '), '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}').Value; Log '  Supremo indisponivel - usando copia do Alto desempenho' }
$bk.extra.planoCriado = $sup
powercfg /changename $sup 'XPC Booster OS - Supremo' 'Desempenho maximo - criado por Xerife Tech' | Out-Null
$ajustes = @(
  @('SUB_PROCESSOR', 'PROCTHROTTLEMIN', 100, '[3] processador minimo 100%'),
  @('SUB_PROCESSOR', 'PROCTHROTTLEMAX', 100, ''),
  @('SUB_PROCESSOR', 'CPMINCORES', 100, '[4] sem estacionar nucleos'),
  @('SUB_PROCESSOR', 'PERFBOOSTMODE', 2, '[5] boost agressivo'),
  @('2a737441-1930-4402-8d77-b2bebba308a3', '48e6b7a6-50f5-4782-a5d4-53bb8f07e226', 0, '[6] USB sem suspensao seletiva'),
  @('SUB_PCIEXPRESS', 'ASPM', 0, '[7] PCIe sem economia'),
  @('SUB_DISK', 'DISKIDLE', 0, '[8] disco nunca desliga'),
  @('SUB_SLEEP', 'RTCWAKE', 0, '[11] sem despertar por temporizador'))
foreach ($a in $ajustes) {
  powercfg /setacvalueindex $sup $a[0] $a[1] $a[2] 2>$null | Out-Null
  if (-not $temBateria) { powercfg /setdcvalueindex $sup $a[0] $a[1] $a[2] 2>$null | Out-Null }
  if ($a[3]) { Log "  $($a[3])" }
}
powercfg /setacvalueindex $sup SUB_SLEEP STANDBYIDLE 0 | Out-Null
powercfg /setactive $sup
Log "  [2] Plano 'XPC Booster OS - Supremo' ativo ($sup) [12] bateria detectada: $temBateria"
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'WakeUp' 0
Log '  [78] manutencao automatica nao acorda o PC'
}
Salvar

# ================= 2. VISUAL =================
if (-not (Pular 'rodada3.2')) {
Log '2. Visual e interface:'
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'DisableAcrylicBackgroundOnLogon' 1
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' 'EnableFirstLogonAnimation' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'EnableFirstLogonAnimation' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\BootAnimation' 'DisableStartupSound' 1
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\EditionOverrides' 'UserSetting_DisableStartupSound' 1
Log '  [20][21][22] entrada sem desfoque, sem animacao de primeiro login, sem som de inicializacao'
Set-Reg $adv 'ShowTaskViewButton' 0
Set-Reg $adv 'LaunchTo' 1
Set-Reg $adv 'HideFileExt' 0
Set-Reg $adv 'Start_TrackDocs' 0
Set-Reg $adv 'EnableSnapAssistFlyout' 0
Set-Reg $adv 'EnableSnapBar' 0
Set-Reg $adv 'ExtendedUIHoverTime' 100
Set-Reg $adv 'PersistBrowsers' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' 'ShowRecent' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' 'ShowFrequent' 0
Log '  [25][29][30][31][34][120][130] sem Visao de Tarefas, Explorador em Este Computador, extensoes visiveis, sem recentes, sem barra de Snap, miniaturas rapidas'
Set-Reg 'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}' 'System.IsPinnedToNameSpaceTree' 0
Set-Reg 'HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}' 'System.IsPinnedToNameSpaceTree' 0
if (-not $op.manterOneDrive) { Set-Reg 'HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}' 'System.IsPinnedToNameSpaceTree' 0 }
Log '  [31][32] Galeria, Inicio e OneDrive fora do painel do Explorador'
# [28] menu classico NAO aplicado: o usuario quer a leveza do Win7, nao o visual antigo
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested' 'Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsDynamicSearchBoxEnabled' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'EnableDynamicContentInWSB' 0
Log '  [33][36] sem notificacoes de sugestao, sem destaques na busca'
# acessibilidade: atalhos de teclas de aderencia/filtro/alternancia desligados
Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'
Set-Reg 'HKCU:\Control Panel\Accessibility\Keyboard Response' 'Flags' '122' 'String'
Set-Reg 'HKCU:\Control Panel\Accessibility\ToggleKeys' 'Flags' '58' 'String'
Log '  [123] atalhos de Teclas de Aderencia/Filtro desligados'
Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AllowAutoGameMode' 1
Log '  [124] Modo de Jogo ligado'
Set-Reg 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon' 'RestartApps' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'DisableAutomaticRestartSignOn' 1
Log '  [129] nao reabre apps sozinho ao entrar'
}
Salvar

# ================= 3. SERVICOS conforme o hardware =================
if (-not (Pular 'rodada3.3')) {
Log '3. Servicos (conforme o hardware):'
$pnp = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue
if (-not ($pnp | Where-Object Class -eq 'Biometric')) { Set-Svc 'WbioSrvc' 'Disabled' '[58] sem leitor biometrico' }
if (-not ($pnp | Where-Object Class -eq 'Sensor')) { Set-Svc 'SensorService' 'Manual' '[59] sem sensores'; Set-Svc 'SensrSvc' 'Manual' '[59]'; Set-Svc 'SensorDataService' 'Manual' '[59]' }
if (-not ($pnp | Where-Object { $_.Class -eq 'HIDClass' -and $_.FriendlyName -match 'touch|pen|caneta|digitizer' })) { Set-Svc 'TabletInputService' 'Manual' '[60] sem touch/caneta' }
if (-not ($pnp | Where-Object Class -eq 'SmartCardReader')) { Set-Svc 'SCardSvr' 'Manual' '[61] sem leitor smart card'; Set-Svc 'ScDeviceEnum' 'Manual' '[61]'; Set-Svc 'SCPolicySvc' 'Manual' '[61]' }
if (-not (Get-CimInstance Win32_ComputerSystem).HypervisorPresent) { foreach ($v in 'vmickvpexchange','vmicguestinterface','vmicshutdown','vmicheartbeat','vmicvmsession','vmicrdv','vmictimesync','vmicvss') { Set-Svc $v 'Manual' '[62] nao e maquina virtual' } }
if (-not ($pnp | Where-Object Class -eq 'Bluetooth')) { foreach ($v in 'bthserv','BTAGService','BthAvctpSvc') { Set-Svc $v 'Manual' '[56] sem Bluetooth' } } else { Log '  [56] Bluetooth presente - mantido' }
if (-not (Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.PhysicalMediaType -match '802.11' -or $_.InterfaceDescription -match 'Wireless|Wi-Fi|WLAN' })) { Set-Svc 'WlanSvc' 'Manual' '[57] sem Wi-Fi' } else { Log '  [57] Wi-Fi presente - mantido' }
if (-not $op.manterXbox) { foreach ($v in 'XblAuthManager','XblGameSave','XboxNetApiSvc','XboxGipSvc') { Set-Svc $v 'Manual' '[63] Xbox' } }
foreach ($v in 'PhoneSvc','MessagingService','PimIndexMaintenanceSvc','OneSyncSvc') { Set-Svc $v 'Manual' '[64] telefone/mensagens/contatos/sincronizacao' }
Set-Svc 'SEMgrSvc' 'Disabled' '[65] pagamentos NFC'
Set-Svc 'RetailDemo' 'Disabled' '[65] demonstracao'
foreach ($v in 'WalletService','WpcMonSvc') { Set-Svc $v 'Manual' '[66] carteira/controle dos pais' }
foreach ($v in 'WMPNetworkSvc','SSDPSRV','upnphost') { Set-Svc $v 'Manual' '[67] compartilhamento de midia/UPnP' }
foreach ($v in 'Fax','RemoteRegistry','RemoteAccess') { Set-Svc $v 'Disabled' '[68] fax/registro remoto/roteamento' }
foreach ($v in 'wisvc','diagsvc','diagnosticshub.standardcollector.service') { Set-Svc $v 'Manual' '[69] Insider/diagnostico' }
foreach ($v in 'icssvc','SharedAccess') { Set-Svc $v 'Manual' '[71] hotspot/conexao compartilhada' }
foreach ($v in 'SDRSVC','fhsvc') { Set-Svc $v 'Manual' '[72] backup/historico de arquivos' }
}
Salvar

# ================= 4. TAREFAS =================
if (-not (Pular 'rodada3.4')) {
Log '4. Tarefas agendadas:'
'\Microsoft\Windows\Shell\FamilySafetyMonitor','\Microsoft\Windows\Shell\FamilySafetyRefreshTask',
'\Microsoft\Windows\Work Folders\Work Folders Logon Synchronization','\Microsoft\Windows\Work Folders\Work Folders Maintenance Work',
'\Microsoft\Windows\Speech\SpeechModelDownloadTask','\Microsoft\Windows\RetailDemo\CleanupOfflineContent','\Microsoft\XblGameSave\XblGameSaveTask',
'\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser' | ForEach-Object { Desliga-Tarefa $_ }
# [77] Appraiser e protegida: desliga como SYSTEM por uma tarefa temporaria
$ap = Get-ScheduledTask -TaskPath '\Microsoft\Windows\Application Experience\' -TaskName 'Microsoft Compatibility Appraiser' -ErrorAction SilentlyContinue
if ($ap -and $ap.State -ne 'Disabled') {
  $act = New-ScheduledTaskAction -Execute 'schtasks.exe' -Argument '/Change /TN "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser" /Disable'
  Register-ScheduledTask -TaskName 'XPC-temp-appraiser' -Action $act -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
  Start-ScheduledTask -TaskName 'XPC-temp-appraiser'; Start-Sleep 6
  Unregister-ScheduledTask -TaskName 'XPC-temp-appraiser' -Confirm:$false
  $ap = Get-ScheduledTask -TaskPath '\Microsoft\Windows\Application Experience\' -TaskName 'Microsoft Compatibility Appraiser'
  if ($ap.State -eq 'Disabled') { $bk.tarefas += '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'; Log '  [77] Compatibility Appraiser desativada (como SYSTEM)' } else { Log '  [77] Appraiser continua ativa' }
}
}
Salvar

# ================= 5. PRIVACIDADE =================
if (-not (Pular 'rodada3.5')) {
Log '5. Privacidade:'
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 1
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 1
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' 'HarvestContacts' 0
Set-Reg 'HKCU:\Software\Microsoft\Personalization\Settings' 'AcceptedPrivacyPolicy' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync' 'DisableSettingSync' 2
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync' 'DisableSettingSyncUserOverride' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent' 'DisableTailoredExperiencesWithDiagnosticData' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice' 'AllowFindMyDevice' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 1
Log '  [84]-[89] sem coleta de digitacao, sem sincronizar configuracoes, sem experiencias personalizadas, sem Encontrar Dispositivo, apps sem segundo plano, sem pedidos de feedback'
}
Salvar

# ================= 6. MEMORIA =================
if (-not (Pular 'rodada3.6')) {
Log '6. Memoria:'
$cs = Get-CimInstance Win32_ComputerSystem
$pfAtual = Get-CimInstance Win32_PageFileSetting
$bk.extra.paginacao = [ordered]@{ auto = $cs.AutomaticManagedPagefile; arquivos = @($pfAtual | ForEach-Object { [ordered]@{ nome = $_.Name; ini = $_.InitialSize; max = $_.MaximumSize } }) }
$alvo = [int][math]::Min(16384, [math]::Ceiling($ramGB * 1.5) * 1024)
if (((Get-PSDrive C).Free / 1MB) -gt ($alvo + 20480)) {
  Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false } | Out-Null
  $pf = Get-CimInstance Win32_PageFileSetting | Where-Object Name -like 'C:*'
  if (-not $pf) { $pf = New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = 'C:\pagefile.sys' } }
  Set-CimInstance -InputObject $pf -Property @{ InitialSize = [uint32]$alvo; MaximumSize = [uint32]$alvo } | Out-Null
  Log "  [90] arquivo de paginacao fixo: $alvo MB (vale apos reiniciar)"
} else { Log '  [90] pouco espaco - paginacao mantida automatica' }
$mm = Get-MMAgent
$bk.extra.prelaunch = $mm.ApplicationPreLaunch
if ($mm.ApplicationPreLaunch) { Disable-MMAgent -ApplicationPreLaunch | Out-Null; Log '  [92] pre-lancamento de apps desligado' }
if ($ramGB -ge 7.5) { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'DisablePagingExecutive' 1; Log '  [93] kernel fica na RAM (DisablePagingExecutive)' }
$rs = (Dism.exe /Online /Get-ReservedStorageState) -join ' '
$bk.extra.reservado = $rs
if ($rs -match 'Enabled|Habilitad') {
  Dism.exe /Online /Set-ReservedStorageState /State:Disabled /Quiet | Out-Null
  Log ("  [95] armazenamento reservado desligado (codigo $LASTEXITCODE)")
} else { Log '  [95] armazenamento reservado ja estava desligado' }
}
Salvar

# ================= 7. DISCO =================
if (-not (Pular 'rodada3.7')) {
Log '7. Disco:'
$bk.extra.n83 = ((fsutil 8dot3name query C:) -join ' ')
$bk.extra.n83sistema = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem').NtfsDisable8dot3NameCreation
fsutil 8dot3name set 1 | Out-Null
Log '  [98] NTFS sem nomes curtos 8.3 (novos arquivos)'
$vol = Get-CimInstance Win32_Volume -Filter "DriveLetter='C:'"
$bk.extra.indexC = $vol.IndexingEnabled
if ($vol.IndexingEnabled) { Set-CimInstance -InputObject $vol -Property @{ IndexingEnabled = $false } | Out-Null; Log '  [100] indexacao desligada na raiz do C:' }
$dn = (fsutil behavior query DisableDeleteNotify) -join ' '
Log "  [105] TRIM: $dn"
$sp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
Set-Reg $sp '01' 1; Set-Reg $sp '2048' 30; Set-Reg $sp '04' 1; Set-Reg $sp '08' 1; Set-Reg $sp '256' 30; Set-Reg $sp '32' 0
Log '  [104] Sensor de Armazenamento: mensal, temporarios e lixeira com mais de 30 dias'
$antes = (Get-PSDrive C).Free
}
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep 1
Remove-Item "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db","$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -Force -ErrorAction SilentlyContinue
foreach ($p in 'C:\Windows\Minidump','C:\Windows\LiveKernelReports','C:\ProgramData\Microsoft\Windows\WER\ReportArchive','C:\ProgramData\Microsoft\Windows\WER\ReportQueue',"$env:LOCALAPPDATA\CrashDumps",'C:\Windows\Logs\CBS') {
  Get-ChildItem $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
Remove-Item 'C:\Windows\MEMORY.DMP' -Force -ErrorAction SilentlyContinue
Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
Get-ChildItem $env:TEMP -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-24) -and $_.FullName -notlike '*XPC Booster OS*' } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue   # so temporarios com mais de 24 h
Log ("  [101] dumps, relatorios de erro, cache de miniaturas, cache de entrega e logs CBS limpos: {0:N2} GB" -f (((Get-PSDrive C).Free - $antes)/1GB))
Salvar

# ================= 8. REDE =================
if (-not (Pular 'rodada3.8')) {
Log '8. Rede:'
$bk.extra.netbios = @()
if (-not $op.manterRede) { Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces' -ErrorAction SilentlyContinue | ForEach-Object {
  $bk.extra.netbios += [ordered]@{ path = $_.PSPath; valor = (Get-ItemProperty $_.PSPath).NetbiosOptions }
  Set-ItemProperty $_.PSPath NetbiosOptions 2 } }
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' 'EnableMulticast' 0
Log '  [110] NetBIOS sobre TCP/IP e LLMNR desligados'
$v6 = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\TCPIP\v6Transition'
Set-Reg $v6 'Teredo_State' 'Disabled' 'String'; Set-Reg $v6 '6to4_State' 'Disabled' 'String'; Set-Reg $v6 'ISATAP_State' 'Disabled' 'String'
Log '  [111] Teredo, 6to4 e ISATAP desligados'
$smb1 = Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -ErrorAction SilentlyContinue
$bk.extra.smb1 = if ($smb1) { [string]$smb1.State } else { 'ausente' }
if ($smb1 -and $smb1.State -eq 'Enabled') { Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart | Out-Null; Log '  [114] SMB1 removido' } else { Log '  [114] SMB1 ja desligado' }
$bk.extra.nicPower = @()
foreach ($n in (Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
  $pm = Get-NetAdapterPowerManagement -Name $n.Name -ErrorAction SilentlyContinue
  if ($pm -and $pm.AllowComputerToTurnOffDevice -eq 'Enabled') {
    $bk.extra.nicPower += $n.Name
    Disable-NetAdapterPowerManagement -Name $n.Name -NoRestart -ErrorAction SilentlyContinue
    Log "  [112] economia de energia desligada: $($n.Name) (vale apos reiniciar)" }
}
}
Salvar

# ================= 9. BOOT, DEFENDER, WINDOWS UPDATE =================
if (-not (Pular 'rodada3.9')) {
Log '9. Boot / Defender / Windows Update:'
$bk.extra.bcdTimeout = [regex]::Match(((bcdedit /enum '{bootmgr}') -join ' '), 'timeout\s+(\d+)').Groups[1].Value
bcdedit /timeout 3 | Out-Null
Log "  [127] menu de boot: $($bk.extra.bcdTimeout) s -> 3 s"
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications' 'DisableEnhancedNotifications' 1
Log '  [135] Defender so com avisos importantes (protecao continua ligada)'
$ux = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
Set-Reg $ux 'SmartActiveHoursState' 0; Set-Reg $ux 'ActiveHoursStart' 8; Set-Reg $ux 'ActiveHoursEnd' 2
Set-Reg $ux 'IsContinuousInnovationOptedIn' 0
$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
Set-Reg $wu 'DeferFeatureUpdates' 1; Set-Reg $wu 'DeferFeatureUpdatesPeriodInDays' 365
Set-Reg "$wu\AU" 'NoAutoRebootWithLoggedOnUsers' 1
Log '  [136][138][139][140] horario ativo 8h-2h, recursos adiados 365 dias (seguranca continua), sem reinicio com usuario logado'
}
Salvar

# ================= 10. IDENTIDADE XPC BOOSTER OS =================
if (-not (Pular 'rodada3.10')) {
Log '10. Identidade:'
$papel = Get-ChildItem 'C:\Windows\Web\Wallpaper\XPC Booster' -Filter 'xpc-1-*.png' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($papel -and $op.papelParede) {
  $csp = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'
  Set-Reg $csp 'LockScreenImagePath' $papel.FullName 'String'; Set-Reg $csp 'LockScreenImageUrl' $papel.FullName 'String'; Set-Reg $csp 'LockScreenImageStatus' 1
  Log '  [19][141] tela de bloqueio com o papel XPC Booster (sem Spotlight)'
}
if ($op.identidade) {
Add-Type -AssemblyName System.Drawing
$logo = 'C:\Windows\System32\oobe\info\xpc-booster-logo.bmp'
New-Item -ItemType Directory -Force (Split-Path $logo) | Out-Null
$b = New-Object Drawing.Bitmap 120, 120; $gx = [Drawing.Graphics]::FromImage($b); $gx.SmoothingMode = 'AntiAlias'; $gx.TextRenderingHint = 'AntiAliasGridFit'
$gx.Clear([Drawing.Color]::FromArgb(7, 11, 18))
$pen = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(34, 225, 255)), 4; $gx.DrawRectangle($pen, 6, 6, 107, 107)
$fnt = New-Object Drawing.Font('Bahnschrift', 34, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$br = New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Rectangle 0, 0, 120, 120), [Drawing.Color]::FromArgb(34, 225, 255), [Drawing.Color]::FromArgb(61, 255, 154), 30)
$fmt = New-Object Drawing.StringFormat; $fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
$gx.DrawString('XPC', $fnt, $br, (New-Object Drawing.RectangleF 0, 0, 120, 120), $fmt)
$b.Save($logo, [Drawing.Imaging.ImageFormat]::Bmp); $gx.Dispose(); $b.Dispose()
$oem = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation'
Set-Reg $oem 'Manufacturer' 'Xerife Tech' 'String'
Set-Reg $oem 'Model' 'XPC Booster OS' 'String'
Set-Reg $oem 'SupportURL' 'https://xerifetech.com' 'String'
Set-Reg $oem 'SupportHours' 'Criado por Xerife Tech - youtube.com/@xerifetech' 'String'
Set-Reg $oem 'Logo' $logo 'String'
Log '  [142] Configuracoes > Sistema > Sobre: XPC Booster OS - Xerife Tech'
# cor de destaque ciano #22E1FF (ABGR 0xFFFFE122)
$abgr = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]4294959394), 0)   # 0xFFFFE122
$argb = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]3290620415), 0)   # 0xC422E1FF
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' 'AccentColorMenu' $abgr 'DWord'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' 'StartColorMenu' $abgr 'DWord'
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'AccentColor' $abgr 'DWord'
Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'ColorizationColor' $argb 'DWord'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'ColorPrevalence' 0
Log '  [144] cor de destaque ciano'
}
}
Salvar


Start-Process explorer.exe -ErrorAction SilentlyContinue
Medir 'DEPOIS'
Log '=== RODADA 3 - fim (reiniciar para valer tudo) ==='
