# Rodada 5 - XPC Booster OS. Itens verdes do CATALOGO-3.md (processos, CPU, disco, resposta).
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
$logArq = Join-Path $pasta 'rodada5.log'
$bkArq  = Join-Path $pasta 'backup-rodada5.json'
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Log 'ERRO: precisa de administrador.'; exit 2 }
if (Test-Path $bkArq) { Log 'Backup ja existe - rodada5 ja foi aplicada.'; exit 1 }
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
Log "=== RODADA 5 - inicio === SSD=$ssd | impressora=$temImpressora | bateria=$temBateria | BT pareados=$($btPareados.Count) | VPN=$temVpn | pastas compartilhadas=$($compart.Count)"
Medir 'ANTES'
Salvar


# ---------- Grupo 30: processos residentes ----------
if (-not (Pular 'rodada5.30')) {
Log 'Grupo 30 - processos residentes'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration' 'IsResumeAllowed' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableCrossDeviceResume' 1
Log '  [398] Continuar de onde parou (CrossDeviceResume) desligado'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'SetAutoRestartNotificationDisable' 1
Log '  [399] aviso de reinicio do Windows Update sem janela'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate' 'AutoUpdateCheckPeriodMinutes' 10080
Log '  [400] atualizador do Edge so 1x por semana'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsDynamicSearchBoxEnabled' 0
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'EnableDynamicContentInWSB' 0
Log '  [401] busca sem destaques/conteudo da web'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AppHost' 'EnableWebContentEvaluation' 0
Log '  [403] SmartScreen para apps da Loja off (o do Edge e do Explorer ficam)'
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 1
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 1
Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' 'HarvestContacts' 0
Set-Reg 'HKCU:\Software\Microsoft\Input\Settings' 'InsightsEnabled' 0
Log '  [404] historico de digitacao e insights do teclado off'
Del-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' 'SecurityHealth'
Log '  [405] icone da Seguranca do Windows fora da inicializacao (protecao continua)'
Set-Svc 'wmiApSrv' 'Disabled' '[406] adaptador de desempenho WMI'
}
Salvar

# ---------- Grupo 31: servicos ----------
if (-not (Pular 'rodada5.31')) {
Log 'Grupo 31 - servicos'
Set-Svc 'TrkWks' 'Disabled' '[411] rastreio de atalhos em rede'
if ($ssd) { Set-Svc 'SysMain' 'Disabled' '[412] SysMain em SSD' }
if ($compart.Count -eq 0) { Set-Svc 'LanmanServer' 'Disabled' '[413] sem pastas compartilhadas' } else { Log '  [413] LanmanServer mantido: ha pastas compartilhadas' }
Set-Svc 'NetSetupSvc' 'Manual' '[414]'
Set-Svc 'ShellHWDetection' 'Manual' '[415] reproducao automatica'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\AutoplayHandlers' 'DisableAutoplay' 1
Set-Svc 'DeviceAssociationService' 'Manual' '[416]'
Set-Svc 'NcbService' 'Manual' '[416]'
if ($btPareados.Count -eq 0) { foreach ($s in 'bthserv','BTAGService','BthAvctpSvc') { Set-Svc $s 'Manual' '[418] nenhum Bluetooth pareado' } } else { Log '  [418] Bluetooth mantido: ha dispositivo pareado' }
Set-Svc 'WFDSConMgrSvc' 'Disabled' '[419] Wi-Fi Direct'
if (-not $temVpn) { Set-Svc 'SstpSvc' 'Manual' '[420] sem VPN'; Set-Svc 'RasMan' 'Manual' '[420] sem VPN' }
Set-Svc 'lmhosts' 'Disabled' '[421] NetBIOS ja off'
Set-Svc 'SSDPSRV' 'Disabled' '[422] UPnP'
Set-Svc 'upnphost' 'Disabled' '[422] UPnP'
Set-Svc 'camsvc' 'Manual' '[423]'
foreach ($s in 'DevicesFlowUserSvc','NPSMSvc') { Set-Svc $s 'Manual' '[424] template por usuario' }
Set-Svc 'webthreatdefusersvc' 'Manual' '[426]'
Set-Svc 'webthreatdefsvc' 'Manual' '[426]'
Set-Svc 'DoSvc' 'Manual' '[427]'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0
Set-Svc 'StorSvc' 'Manual' '[429]'
foreach ($s in (@('MapsBroker','lfsvc','PhoneSvc','SharedAccess','icssvc','WalletService','SEMgrSvc','wisvc','XblAuthManager','XblGameSave','XboxNetApiSvc','RetailDemo','Fax','CscService') | Where-Object { -not ($op.manterXbox -and $_ -match '^Xb') })) { Set-Svc $s 'Disabled' '[439][505]' }
Set-Svc 'CSC' 'Disabled' '[505] driver de Arquivos Offline'
}
Salvar

# ---------- Grupo 33: tarefas ----------
if (-not (Pular 'rodada5.33')) {
Log 'Grupo 33 - tarefas'
$pastas = '\Microsoft\Windows\Application Experience\','\Microsoft\Windows\Customer Experience Improvement Program\','\Microsoft\Windows\DiskFootprint\',
  '\Microsoft\Windows\Feedback\Siuf\','\Microsoft\Windows\Location\','\Microsoft\Windows\Maps\','\Microsoft\Windows\Maintenance\','\Microsoft\Windows\CloudExperienceHost\',
  '\Microsoft\Windows\Speech\','\Microsoft\Windows\Workplace Join\','\Microsoft\Windows\UNP\','\Microsoft\Windows\UPnP\','\Microsoft\Windows\RetailDemo\',
  '\Microsoft\Windows\HelloFace\','\Microsoft\Windows\Management\Provisioning\','\Microsoft\Windows\PI\','\Microsoft\Windows\SpacePort\','\Microsoft\Windows\Sustainability\',
  '\Microsoft\Windows\MemoryDiagnostic\','\Microsoft\Windows\Power Efficiency Diagnostics\','\Microsoft\Windows\Diagnosis\','\Microsoft\Windows\DiskCleanup\',
  '\Microsoft\Windows\AppxDeploymentClient\','\Microsoft\Windows\Shell\','\Microsoft\Windows\WOF\','\Microsoft\Windows\Mobile Broadband Accounts\',
  '\Microsoft\Windows\Work Folders\','\Microsoft\Windows\Offline Files\','\Microsoft\Windows\Ras\','\Microsoft\Windows\SharedPC\',
  '\Microsoft\Windows\Bluetooth\','\Microsoft\Windows\Sysmain\','\Microsoft\Windows\WwanSvc\','\Microsoft\Windows\FileHistory\','\Microsoft\Windows\Kernel\'
if (-not $temImpressora) { $pastas += '\Microsoft\Windows\Printing\' }
foreach ($p in $pastas) { Desliga-Pasta $p @('IndexerAutomaticMaintenance','ThemesSyncedImageDownload','ThemeAssetTaskSyncedImageDownload') }
foreach ($t in '\Microsoft\Windows\StateRepository\MaintenanceTasks','\Microsoft\Windows\UpdateOrchestrator\Report policies','\Microsoft\Windows\SRUM\SRUM_TaskManager',
  '\Microsoft\Windows\Registry\RegIdleBackup','\Microsoft\Windows\Data Integrity Scan\Data Integrity Scan',
  '\Microsoft\Windows\Data Integrity Scan\Data Integrity Scan for Crash Recovery','\Microsoft\Windows\Chkdsk\SyspartRepair','\Microsoft\Windows\Defrag\ScheduledDefrag') {
  if ($t -like '*ScheduledDefrag' -and $ssd) { continue }   # em SSD o ScheduledDefrag faz o ReTrim: fica
  Desliga-Tarefa $t
}
}
Salvar

# ---------- Grupo 34: CPU e latencia ----------
if (-not (Pular 'rodada5.34')) {
Log 'Grupo 34 - CPU e latencia'
# [459] MSI so onde o driver ja declara suporte (chave MessageSignaledInterruptProperties existe)
$msi = @()
foreach ($d in ($pnp | Where-Object { $_.Class -in 'Display','SCSIAdapter','HDC','Net','USB' })) {
  $k = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($d.InstanceId)\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
  if (Test-Path $k) {
    $v = (Get-ItemProperty $k -Name MSISupported -ErrorAction SilentlyContinue).MSISupported
    if ($v -ne 1) { Set-Reg $k 'MSISupported' 1; $msi += $d.FriendlyName }
  }
}
Log "  [459] interrupcoes MSI ligadas em: $(if ($msi) { $msi -join '; ' } else { 'nenhum (ja estavam ou nao suportam)' })"
$plano = (powercfg /getactivescheme) -replace '.*:\s*([0-9a-f-]{36}).*', '$1'
powercfg /export (Join-Path $pasta 'plano-antes-r5.pow') $plano | Out-Null
$bk.extra.plano = $plano
powercfg /setacvalueindex $plano SUB_PROCESSOR PERFINCTHRESHOLD 10 | Out-Null
powercfg /setacvalueindex $plano SUB_PROCESSOR PERFDECTHRESHOLD 8 | Out-Null
powercfg /setacvalueindex $plano SUB_PROCESSOR PERFEPP 0 | Out-Null
powercfg /setacvalueindex $plano SUB_DISK 0b2d69d7-a2a1-449c-9680-f91c70521c60 0 | Out-Null
powercfg /setactive $plano | Out-Null
Log '  [462][475] CPU sobe o clock mais rapido (limiares 10/8, EPP 0) + link SATA sem economia (HIPM/DIPM off)'
if (-not $temBateria -and $op.hibernacaoOff) {
  $bk.extra.hiberfil = Test-Path 'C:\hiberfil.sys'
  Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
  powercfg /h off | Out-Null
  Log '  [468] Inicializacao rapida e hibernacao off (boot limpo, hiberfil.sys apagado)'
} else { Log '  [468] tem bateria: hibernacao mantida' }
$ifeo = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options'
foreach ($e in 'MicrosoftEdgeUpdate.exe','SearchIndexer.exe','MusNotification.exe','MoUsoCoreWorker.exe','TiWorker.exe') {
  if (-not (Test-Path "$ifeo\$e\PerfOptions")) { $bk.chaves += "$ifeo\$e\PerfOptions" }
  Set-Reg "$ifeo\$e\PerfOptions" 'CpuPriorityClass' 1
  Set-Reg "$ifeo\$e\PerfOptions" 'IoPriority' 0
}
Log '  [469] atualizadores e indexador com prioridade baixa de CPU e disco'
foreach ($e in 'CompatTelRunner.exe','DeviceCensus.exe') {
  if (-not (Test-Path "$ifeo\$e")) { $bk.chaves += "$ifeo\$e" }
  Set-Reg "$ifeo\$e" 'Debugger' "$env:windir\System32\systray.exe" 'String'
}
Log '  [470] executaveis de telemetria bloqueados (CompatTelRunner, DeviceCensus)'
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'EnergyEstimationEnabled' 0
Log '  [471] estimativa de energia por app off'
}
Salvar

# ---------- Grupo 35: disco ----------
if (-not (Pular 'rodada5.35')) {
Log 'Grupo 35 - disco'
$q = { param($n) ((fsutil behavior query $n) -join ' ') -replace '.*=\s*(\d+).*', '$1' }
$bk.extra.fsutil = [ordered]@{ memoryusage = (& $q memoryusage); mftzone = (& $q mftzone); dot3 = ((fsutil 8dot3name query C:) -join ' ') }
fsutil 8dot3name set C: 1 | Out-Null
fsutil behavior set memoryusage 2 | Out-Null
fsutil behavior set mftzone 2 | Out-Null
Log "  [473] NTFS: sem nomes 8.3 novos em C:, cache de metadados maior, zona MFT 2 (antes: $($bk.extra.fsutil.memoryusage)/$($bk.extra.fsutil.mftzone))"
if ($ssd) { Optimize-Volume -DriveLetter C -ReTrim -ErrorAction SilentlyContinue; Log '  [477] ReTrim no SSD' }
$mm = Get-MMAgent; $bk.extra.pageCombining = $mm.PageCombining
if ($mm.PageCombining) { Disable-MMAgent -PageCombining -ErrorAction SilentlyContinue; Log '  [480] page combining off (menos CPU parado)' }
Log "  [479] compressao de memoria mantida ($($mm.MemoryCompression)) - 8 GB"
Remove-Item 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue\*','C:\ProgramData\Microsoft\Windows\WER\ReportArchive\*' -Recurse -Force -ErrorAction SilentlyContinue
Log '  [448][481] fila de relatorios de erro apagada'
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' 'Max Cached Icons' '4096' 'String'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'NoNetCrawling' 1
Log '  [482][483] cache de icones maior + Explorer sem varrer rede'
}
Salvar

# ---------- Grupo 36: resposta da interface ----------
if (-not (Pular 'rodada5.36')) {
Log 'Grupo 36 - interface'
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'DelayedDesktopSwitchTimeout' 0
$bl = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'
foreach ($c in '{e2bf9676-5f8f-435c-97eb-11607a5bedf7}','{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}','{3dad6c5d-2167-4cae-9914-f99e41c12cfa}','{596AB062-B4D2-4215-9F74-E9109B0A8153}','{7AD84985-87B4-4a16-BE58-8B72A5B390F7}') { Set-Reg $bl $c '' 'String' }
Log '  [486] menu de contexto sem Compartilhar, Conceder acesso, Incluir na biblioteca, Versoes anteriores, Transmitir'
Set-Reg $adv 'ShowTaskViewButton' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-310093Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-338389Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested' 'Enabled' 0
Set-Reg $adv 'Start_TrackProgs' 0
Set-Reg $adv 'Start_TrackDocs' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideRecommendedSection' 1
Set-Reg 'HKCU:\Software\Microsoft\TabletTip\1.7' 'EnableAutocorrection' 0
Set-Reg 'HKCU:\Software\Microsoft\TabletTip\1.7' 'EnableSpellchecking' 0
Set-Reg 'HKCU:\Software\Microsoft\TabletTip\1.7' 'EnableKeyAudioFeedback' 0
Set-Reg 'HKCU:\Software\Microsoft\Input\Settings' 'EnableHwkbTextPrediction' 0
Set-Reg $adv 'MultiTaskingAltTabFilter' 3
Set-Reg $adv 'EnableSnapBar' 0
Log '  [485]-[492] logon sem espera, sem Visao de Tarefas, sem dicas/boas-vindas, Iniciar sem recentes/recomendados, Alt+Tab so janelas'
}
Salvar

# ---------- Grupo 37: apps que sobraram ----------
if (-not (Pular 'rodada5.37')) {
Log 'Grupo 37 - apps'
$cop = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object DisplayName -eq 'Copilot'
foreach ($c in $cop) {
  $u = $c.UninstallString; $bk.extra.copilot = $u
  if ($u -match '^"([^"]+)"\s*(.*)$') { $exe = $Matches[1]; $arg = $Matches[2] } else { $exe = ($u -split ' ')[0]; $arg = ($u -split ' ', 2)[1] }
  Start-Process $exe -ArgumentList ($arg + ' --force-uninstall') -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue
  Log "  [493] Copilot (programa) desinstalado: $exe"
}
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'CopilotCDPPageContext' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'AllowCopilotRuntime' 0
foreach ($c in (Get-WindowsCapability -Online | Where-Object { $_.State -eq 'Installed' -and $_.Name -match '^(Microsoft\.Windows\.PowerShell\.ISE|Media\.WindowsMediaPlayer|App\.StepsRecorder|Hello\.Face|MathRecognizer|Microsoft\.Windows\.WordPad|Print\.Fax\.Scan|XPS\.Viewer|App\.Support\.QuickAssist)' })) {
  Remove-WindowsCapability -Online -Name $c.Name -ErrorAction SilentlyContinue | Out-Null
  $bk.capacidades += $c.Name; Log "  [494] capacidade removida: $($c.Name)"
}
$manter = 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp','Microsoft.DesktopAppInstaller','Microsoft.SecHealthUI','Microsoft.MicrosoftEdge.Stable',
  'Microsoft.AV1VideoExtension','Microsoft.AVCEncoderVideoExtension','Microsoft.HEIFImageExtension','Microsoft.HEVCVideoExtension','Microsoft.MPEG2VideoExtension',
  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'
$manter += Extras-Manter
$sobra = Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -ne 'System' -and $manter -notcontains $_.Name -and $_.Name -notlike 'Microsoft.LanguageExperiencePack*' }
foreach ($n in ($sobra | ForEach-Object Name | Sort-Object -Unique)) {
  foreach ($x in (Get-AppxPackage -AllUsers -Name $n)) { Remove-AppxPackage -Package $x.PackageFullName -AllUsers -ErrorAction SilentlyContinue }
  foreach ($x in (Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $n)) { Remove-AppxProvisionedPackage -Online -PackageName $x.PackageName -ErrorAction SilentlyContinue | Out-Null }
  $ok = -not (Get-AppxPackage -AllUsers -Name $n -ErrorAction SilentlyContinue); $bk.apps += $n
  Log ("  [499] app {0} -> {1}" -f $n, $(if ($ok) { 'removido' } else { 'FALHOU (preso ao sistema)' }))
}
if (-not $sobra) { Log '  [499] nenhum app removivel sobrando' }
}
Salvar

# ---------- Grupo 38: drivers e boot ----------
if (-not (Pular 'rodada5.38')) {
Log 'Grupo 38 - drivers e boot'
Set-Svc 'Beep' 'Disabled' '[505] driver Beep'
if (-not $temVpn) { foreach ($s in 'Rasl2tp','RasPppoe','RasSstp','RasAgileVpn','PptpMiniport') { Set-Svc $s 'Manual' '[505] miniportas de VPN sem VPN' } }
$fant = @(Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.Present -eq $false -and $_.Class -notin 'SoftwareDevice','Volume','VolumeSnapshot','DiskDrive','Printer','Monitor' })
$bk.extra.fantasmas = @($fant | ForEach-Object { "$($_.FriendlyName) | $($_.InstanceId)" })
foreach ($f in $fant) { pnputil /remove-device "$($f.InstanceId)" | Out-Null }
Log "  [506] $($fant.Count) dispositivos fantasma (nao conectados) removidos da lista"
bcdedit /set '{current}' quietboot on | Out-Null
$bk.extra.quietboot = $true
Log '  [507] boot silencioso (quietboot)'
# [510] degradadores do boot (ultimos 30 dias)
$deg = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 101..110 } -MaxEvents 40 -ErrorAction SilentlyContinue |
  ForEach-Object { $x = [xml]$_.ToXml(); $d = @{}; $x.Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }; "{0} {1} +{2} ms" -f $_.Id, ($d.FriendlyName, $d.Name, $d.FileName | Where-Object { $_ } | Select-Object -First 1), $d.DegradationTime } | Sort-Object -Unique
Log ('  [510] degradadores do boot: ' + $(if ($deg) { $deg -join ' | ' } else { 'nenhum registrado' }))
}
Salvar

Medir 'DEPOIS (sem reiniciar)'
$pend = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
Log "Reinicio pendente do Windows Update: $pend"
Log '=== RODADA 5 - fim (reiniciar para valer) ==='
