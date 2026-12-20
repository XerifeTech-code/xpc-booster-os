# Rodada 2 - XPC Booster OS. Apps (so Loja), Iniciar limpo, svchost split, servicos em manual, registro de desempenho.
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
$logArq = Join-Path $pasta 'rodada2.log'
$bkArq  = Join-Path $pasta 'backup-rodada2.json'
if (Test-Path $bkArq) { 'Backup ja existe - rodada2 ja foi aplicada.' | Out-File $logArq -Append; exit 1 }
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }

$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); tarefas = @(); apps = @(); fsutil = @{}; start2 = $null; onedrive = $null }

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
  if ($antes -eq $novo -or ($antes -gt $novo -and $tipo -ne 'Automatic')) { return }
  $s = Get-Service $nome -ErrorAction SilentlyContinue
  $script:bk.svc += [ordered]@{ nome = $nome; start = $antes; rodando = ($s -and $s.Status -eq 'Running'); delayed = (Get-ItemProperty $k).DelayedAutostart }
  Set-ItemProperty $k Start $novo
  Log "  $nome -> $tipo ($motivo)"
}
function Desliga-Tarefa($caminho) {
  $pt = Split-Path $caminho -Parent; $nm = Split-Path $caminho -Leaf
  $t = Get-ScheduledTask -TaskPath ($pt.TrimEnd('\') + '\') -TaskName $nm -ErrorAction SilentlyContinue
  if (-not $t -or $t.State -eq 'Disabled') { return }
  Disable-ScheduledTask -InputObject $t -ErrorAction SilentlyContinue | Out-Null
  if ($?) { $script:bk.tarefas += $caminho; Log "  tarefa desativada: $caminho" } else { Log "  tarefa protegida (pulada): $caminho" }
}
function Medir($rotulo) {
  $os = Get-CimInstance Win32_OperatingSystem
  Log ("MEDIDA {0}: RAM livre {1:N2} GB | processos {2} | svchost {3} | servicos rodando {4}" -f $rotulo, ($os.FreePhysicalMemory/1MB), (Get-Process).Count, (Get-Process svchost).Count, (Get-Service | Where-Object Status -eq Running).Count)
}

Log '=== RODADA 2 - inicio ==='
Medir 'ANTES'

# ---------- A. APPS: fica so a Loja (+ pecas que a Loja/seguranca/codecs precisam) ----------
if (-not (Pular 'rodada2.a')) {
Log 'A. Apps:'
$manter = 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp','Microsoft.DesktopAppInstaller','Microsoft.SecHealthUI','Microsoft.MicrosoftEdge.Stable',
  'Microsoft.AV1VideoExtension','Microsoft.AVCEncoderVideoExtension','Microsoft.HEIFImageExtension','Microsoft.HEVCVideoExtension','Microsoft.MPEG2VideoExtension',
  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'
if (-not $op.manterLoja) { $manter = @($manter | Where-Object { $_ -notin 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp' }) }
if ($op.manterBasicos) { $manter += 'Microsoft.WindowsCalculator','Microsoft.WindowsNotepad','Microsoft.Paint','Microsoft.ScreenSketch','Microsoft.Windows.Photos','Microsoft.WindowsTerminal' }
$manter += Extras-Manter
$todos = Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -ne 'System' -and $manter -notcontains $_.Name -and $_.Name -notlike 'Microsoft.LanguageExperiencePack*' }
foreach ($n in ($todos | ForEach-Object Name | Sort-Object -Unique)) {
  $bk.apps += $n
  foreach ($x in (Get-AppxPackage -AllUsers -Name $n)) { Remove-AppxPackage -Package $x.PackageFullName -AllUsers -ErrorAction SilentlyContinue }
  foreach ($x in (Get-AppxProvisionedPackage -Online | Where-Object DisplayName -eq $n)) { Remove-AppxProvisionedPackage -Online -PackageName $x.PackageName -ErrorAction SilentlyContinue | Out-Null }
  $ok = -not (Get-AppxPackage -AllUsers -Name $n -ErrorAction SilentlyContinue)
  Log ("  {0} -> {1}" -f $n, $(if ($ok) { 'removido' } else { 'FALHOU' }))
}
# provisionados que sobraram (nao instalados mas viriam para novo usuario)
foreach ($x in (Get-AppxProvisionedPackage -Online | Where-Object { $manter -notcontains $_.DisplayName -and $_.DisplayName -notlike 'Microsoft.LanguageExperiencePack*' })) {
  Remove-AppxProvisionedPackage -Online -PackageName $x.PackageName -ErrorAction SilentlyContinue | Out-Null; Log "  provisionado removido: $($x.DisplayName)"
}
# Print Screen volta a copiar a tela (Ferramenta de Captura foi removida)
if (-not $op.manterBasicos) { Set-Reg 'HKCU:\Control Panel\Keyboard' 'PrintScreenKeyForSnippingEnabled' 0 }
# Visualizador de Fotos classico (leve) disponivel no "Abrir com"
$fa = 'HKLM:\SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities\FileAssociations'
foreach ($e in '.jpg','.jpeg','.png','.bmp','.gif','.jfif','.dib','.jpe') { Set-Reg $fa $e 'PhotoViewer.FileAssoc.Tiff' 'String' }
Log '  Visualizador de Fotos do Windows (classico) liberado para jpg/png/bmp/gif'

if (-not $op.manterOneDrive) {
# OneDrive (programa)
$od = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\OneDriveSetup.exe' -ErrorAction SilentlyContinue
if ($od) {
  $bk.onedrive = $od.DisplayVersion
  Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
  $exe = ($od.UninstallString -replace '^"([^"]+)".*$', '$1')
  if (Test-Path $exe) { Start-Process $exe -ArgumentList '/uninstall' -Wait; Log '  OneDrive desinstalado' }
} else {
  foreach ($exe in "$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") { if (Test-Path $exe) { Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue; Start-Process $exe -ArgumentList '/uninstall' -Wait; $bk.onedrive = 'sistema'; Log '  OneDrive desinstalado'; break } }
}
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1
} else { Log '  OneDrive mantido' }
}

# ---------- B. Iniciar sem propaganda (LinkedIn/WhatsApp/Adobe Express...) e sem reinstalacao silenciosa ----------
if (-not (Pular 'rodada2.b')) {
Log 'B. Iniciar e propaganda:'
$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
foreach ($v in 'ContentDeliveryAllowed','FeatureManagementEnabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled','PreInstalledAppsEverEnabled',
  'SilentInstalledAppsEnabled','SoftLandingEnabled','SystemPaneSuggestionsEnabled','RotatingLockScreenEnabled','RotatingLockScreenOverlayEnabled',
  'SubscribedContentEnabled','SubscribedContent-310093Enabled','SubscribedContent-338387Enabled','SubscribedContent-338388Enabled',
  'SubscribedContent-338389Enabled','SubscribedContent-338393Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SubscribedContent-353698Enabled') { Set-Reg $cdm $v 0 }
$cc = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
Set-Reg $cc 'DisableWindowsConsumerFeatures' 1
Set-Reg $cc 'DisableConsumerAccountStateContent' 1
Set-Reg $cc 'DisableCloudOptimizedContent' 1
Set-Reg $cc 'DisableSoftLanding' 1
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg $adv 'Start_IrisRecommendations' 0
Set-Reg $adv 'Start_AccountNotifications' 0
Set-Reg $adv 'ShowSyncProviderNotifications' 0
Set-Reg $adv 'ShowCopilotButton' 0
Set-Reg $adv 'TaskbarMn' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableClickToDo' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableClickToDo' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
Log '  sugestoes, apps silenciosos, Copilot, Recall, Acao com um clique e Bing na busca desligados'

# Fixados do Iniciar: aplica lista limpa uma vez (politica temporaria) e depois libera para o usuario editar
$smLocal = "$env:LOCALAPPDATA\Packages\Microsoft.Windows.StartMenuExperienceHost_cw5n1h2txyewy\LocalState"
if (Test-Path "$smLocal\start2.bin") {
  $bkStart = Join-Path $pasta 'start2.bin.bak'; Copy-Item "$smLocal\start2.bin" $bkStart -Force; $bk.start2 = $bkStart
  $pins = '{"pinnedList":[{"desktopAppLink":"%APPDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\File Explorer.lnk"},{"packagedAppId":"windows.immersivecontrolpanel_cw5n1h2txyewy!microsoft.windows.immersivecontrolpanel"},{"packagedAppId":"Microsoft.WindowsStore_8wekyb3d8bbwe!App"},{"desktopAppLink":"%ALLUSERSPROFILE%\\Microsoft\\Windows\\Start Menu\\Programs\\Microsoft Edge.lnk"}]}'
  $pm = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'
  New-Item $pm -Force | Out-Null
  New-ItemProperty $pm 'ConfigureStartPins' -Value $pins -PropertyType String -Force | Out-Null
  New-ItemProperty $pm 'ConfigureStartPins_ProviderSet' -Value 1 -PropertyType DWord -Force | Out-Null
  New-ItemProperty $pm 'ConfigureStartPins_WinningProvider' -Value 'B5292708-1619-419B-9923-E5D9F3925E71' -PropertyType String -Force | Out-Null
  Remove-Item "$smLocal\start2.bin","$smLocal\start.bin" -Force -ErrorAction SilentlyContinue
  Stop-Process -Name StartMenuExperienceHost -Force -ErrorAction SilentlyContinue
  Start-Sleep 8
  Remove-ItemProperty $pm -Name 'ConfigureStartPins','ConfigureStartPins_ProviderSet','ConfigureStartPins_WinningProvider' -ErrorAction SilentlyContinue
  Log '  Fixados do Iniciar: Explorador, Configuracoes, Loja, Edge (propagandas removidas; usuario pode editar)'
}
}

# ---------- C. SVCHOST: agrupar servicos (menos processos) ----------
if (-not (Pular 'rodada2.c')) {
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control' 'SvcHostSplitThresholdInKB' 0x04000000
Log 'C. SvcHostSplitThresholdInKB = 0x04000000 (vale apos reiniciar)'
}

# ---------- D. SERVICOS nao essenciais -> Manual (iniciam sozinhos se algo precisar) ----------
if (-not (Pular 'rodada2.d')) {
Log 'D. Servicos:'
Set-Svc 'AMD External Events Utility' 'Manual' 'eventos de teclas AMD'
Set-Svc 'CDPSvc' 'Manual' 'dispositivos conectados'
Set-Svc 'DPS' 'Manual' 'diagnostico'
Set-Svc 'WdiSystemHost' 'Manual' 'diagnostico'
Set-Svc 'InventorySvc' 'Manual' 'inventario de compatibilidade'
Set-Svc 'iphlpsvc' 'Manual' 'tuneis IPv6'
Set-Svc 'LanmanServer' 'Manual' 'compartilhar pastas na rede'
Set-Svc 'PcaSvc' 'Manual' 'assistente de compatibilidade'
Set-Svc 'SysMain' 'Manual' 'pre-carregamento (SSD + pouca RAM)'
Set-Svc 'TrkWks' 'Manual' 'rastreio de links'
Set-Svc 'whesvc' 'Manual' 'experiencias otimizadas'
Set-Svc 'WSAIFabricSvc' 'Manual' 'componentes de IA'
Set-Svc 'MapsBroker' 'Manual' 'mapas offline'
Set-Svc 'edgeupdate' 'Manual' 'atualizador do Edge (tarefa agendada cobre)'
Set-Svc 'wuqisvc' 'Manual' 'insights de uso'
Set-Svc 'WerSvc' 'Manual' 'relatorio de erros'
Set-Svc 'Fax' 'Manual' 'fax'
Set-Svc 'RetailDemo' 'Disabled' 'modo demonstracao de loja'
Set-Svc 'RemoteRegistry' 'Disabled' 'registro remoto'
Set-Svc 'diagnosticshub.standardcollector.service' 'Manual' 'coletor de diagnostico'
Set-Svc 'OneSyncSvc' 'Manual' 'sincronizacao de email/agenda'
Set-Svc 'CDPUserSvc' 'Manual' 'dispositivos conectados (usuario)'
Set-Svc 'PimIndexMaintenanceSvc' 'Manual' 'indice de contatos'
Set-Svc 'MessagingService' 'Manual' 'mensagens'
# Spooler so vai para manual se nao houver impressora fisica/rede
$fisicas = Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.PortName -notmatch '^(PORTPROMPT:|nul:|FILE:|XPS|SHRFAX:|ONENOTE|PDF)' }
if (-not $fisicas) { Set-Svc 'Spooler' 'Manual' 'sem impressora fisica' } else { Log '  Spooler mantido (ha impressora)' }
}

# ---------- E. TAREFAS de telemetria ----------
if (-not (Pular 'rodada2.e')) {
Log 'E. Tarefas agendadas de telemetria:'
'\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser','\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser Exp',
'\Microsoft\Windows\Application Experience\ProgramDataUpdater','\Microsoft\Windows\Application Experience\MareBackup','\Microsoft\Windows\Application Experience\PcaPatchDbTask',
'\Microsoft\Windows\Customer Experience Improvement Program\Consolidator','\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
'\Microsoft\Windows\Autochk\Proxy','\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
'\Microsoft\Windows\Feedback\Siuf\DmClient','\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload',
'\Microsoft\Windows\Windows Error Reporting\QueueReporting','\Microsoft\Windows\Maps\MapsUpdateTask','\Microsoft\Windows\Maps\MapsToastTask',
'\Microsoft\Windows\CloudExperienceHost\CreateObjectTask','\Microsoft\Windows\Flighting\FeatureConfig\UsageDataReporting',
'\Microsoft\Windows\Flighting\OneSettings\RefreshCache','\Microsoft\Windows\Device Information\Device','\Microsoft\Windows\Device Information\Device User' | ForEach-Object { Desliga-Tarefa $_ }
}

# ---------- F. REGISTRO: menos atraso, mais resposta, mais estabilidade ----------
if (-not (Pular 'rodada2.f')) {
Log 'F. Registro de desempenho:'
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' 0x26
$mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
Set-Reg $mm 'SystemResponsiveness' 10
Set-Reg $mm 'NetworkThrottlingIndex' -1
Set-Reg "$mm\Tasks\Games" 'GPU Priority' 8
Set-Reg "$mm\Tasks\Games" 'Priority' 6
Set-Reg "$mm\Tasks\Games" 'Scheduling Category' 'High' 'String'
Set-Reg "$mm\Tasks\Games" 'SFIO Priority' 'High' 'String'
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control' 'WaitToKillServiceTimeout' '2000' 'String'
$dk = 'HKCU:\Control Panel\Desktop'
Set-Reg $dk 'AutoEndTasks' '1' 'String'
Set-Reg $dk 'HungAppTimeout' '2000' 'String'
Set-Reg $dk 'WaitToKillAppTimeout' '2000' 'String'
Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseHoverTime' '10' 'String'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'WaitForIdleState' 0
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BackgroundAppGlobalToggle' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableActivityFeed' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'PublishUserActivities' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'UploadUserActivities' 0
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp' 0
Log '  prioridade do app em primeiro plano, multimidia/jogos, desligamento rapido, menus rapidos, sem atraso na inicializacao, sem limitar CPU, apps em segundo plano desligados'
$bk.fsutil.disablelastaccess = ((fsutil behavior query disablelastaccess) -join ' ')
fsutil behavior set disablelastaccess 1 | Out-Null
Log '  NTFS: sem gravar data de ultimo acesso'
}

$bk | ConvertTo-Json -Depth 6 | Out-File $bkArq -Encoding utf8
Log "Backup salvo em $bkArq"

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Medir 'DEPOIS'
Log '=== RODADA 2 - fim (reiniciar para valer svchost e servicos) ==='
