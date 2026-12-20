# Rodada 4 - XPC Booster OS. Grupos 14 a 28 do CATALOGO-2.md + menu de contexto classico [28].
# Sem acentos de proposito (PowerShell 5.1 le .ps1 sem BOM como ANSI).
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
$logArq = Join-Path $pasta 'rodada4.log'
$bkArq  = Join-Path $pasta 'backup-rodada4.json'
if (Test-Path $bkArq) { 'Backup ja existe - rodada4 ja foi aplicada.' | Out-File $logArq -Append; exit 1 }
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
function Salvar { $script:bk | ConvertTo-Json -Depth 6 | Out-File $bkArq -Encoding utf8 }

$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); tarefas = @(); chaves = @(); capacidades = @(); recursos = @(); extra = [ordered]@{} }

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
  Log ("MEDIDA {0}: RAM livre {1:N2} GB | processos {2} | svchost {3} | servicos rodando {4} | C: livre {5:N1} GB" -f $rotulo, ($os.FreePhysicalMemory/1MB), (Get-Process).Count, (Get-Process svchost).Count, (Get-Service | Where-Object Status -eq Running).Count, ((Get-PSDrive C).Free/1GB))
}

$build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
$win11 = $build -ge 22000
$pnp = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue
$ssd = [bool](Get-PhysicalDisk | Where-Object { $_.MediaType -eq 'SSD' -and $_.DeviceId -eq ((Get-Partition -DriveLetter C | Get-Disk).Number) })
$temImpressora = [bool](Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.PortName -notmatch '^(PORTPROMPT:|nul:|FILE:|XPS|SHRFAX:|ONENOTE|PDF)' })
Log "=== RODADA 4 - inicio === build $build | SSD=$ssd | impressora fisica=$temImpressora"
Medir 'ANTES'

# ================= MENU DE CONTEXTO CLASSICO (pedido do usuario) =================
if (-not (Pular 'rodada4.menu')) {
if ($win11 -and $op.menuClassico) {
  $cm = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
  if (-not (Test-Path $cm)) { $bk.chaves += $cm; New-Item "$cm\InprocServer32" -Force | Out-Null; Set-Item "$cm\InprocServer32" -Value ''; Log '[28] menu do clique direito classico (completo e instantaneo)' }
}
}

# ================= 14. IA DO WINDOWS =================
if (-not (Pular 'rodada4.14')) {
Log '14. IA do Windows:'
$ai = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'
Set-Reg $ai 'AllowRecallEnablement' 0
Set-Reg $ai 'DisableAIDataAnalysis' 1
Set-Reg $ai 'TurnOffSavingSnapshots' 1
Set-Reg $ai 'DisableSettingsAgent' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideAIActionsMenu' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'HideAIActionsMenu' 1
Log '  [147][148][149] Recall, agente das Configuracoes e acoes de IA do Explorador bloqueados'
foreach ($n in (Get-AppxPackage -AllUsers | Where-Object { $_.Name -match 'Copilot' -and -not $_.NonRemovable } | ForEach-Object Name | Sort-Object -Unique)) {
  Get-AppxPackage -AllUsers -Name $n | ForEach-Object { Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction SilentlyContinue }
  Log "  [152] pacote removido: $n" }
$pp = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint'
Set-Reg $pp 'DisableCocreator' 1; Set-Reg $pp 'DisableGenerativeFill' 1; Set-Reg $pp 'DisableImageCreator' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1
Log '  [155][156] IA no Paint e no Bloco de Notas bloqueada'
Set-Svc 'WSAIFabricSvc' 'Disabled' '[159] sem NPU'
}
Salvar

# ================= 15. SERVICOS =================
if (-not (Pular 'rodada4.15')) {
Log '15. Servicos:'
Set-Svc 'DusmSvc' 'Manual' '[161] uso de dados'
$ndu = 'HKLM:\SYSTEM\CurrentControlSet\Services\Ndu'
if ((Get-ItemProperty $ndu -ErrorAction SilentlyContinue).Start -lt 4) { $bk.svc += [ordered]@{ nome = 'Ndu'; start = (Get-ItemProperty $ndu).Start; rodando = $false; delayed = $null }; Set-ItemProperty $ndu Start 4; Log '  Ndu -> Disabled ([162] monitor de rede que vaza memoria)' }
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\Wpad' 'WpadOverride' 1
Log '  [163] deteccao automatica de proxy (WPAD) desligada'
$lista = @(
  @('tzautoupdate','Manual','[164] fuso automatico'), @('lmhosts','Manual','[165] NetBIOS'), @('FDResPub','Manual','[166] publicacao de descoberta'),
  @('fdPHost','Manual','[167] provedor de descoberta'), @('NcdAutoSetup','Manual','[168] configuracao automatica de rede'),
  @('spectrum','Disabled','[170] percepcao/realidade mista'), @('MixedRealityOpenXRSvc','Disabled','[171] realidade mista'),
  @('AppMgmt','Manual','[172] gerenciamento de aplicativos'), @('vmcompute','Manual','[173] Hyper-V'), @('HvHost','Manual','[173] Hyper-V'),
  @('CmService','Manual','[174] containers/Sandbox'), @('DmEnrollmentSvc','Manual','[175] registro de dispositivo'),
  @('GraphicsPerfSvc','Manual','[178] desempenho grafico'), @('AppReadiness','Manual','[182] preparacao de apps'),
  @('wbengine','Manual','[183] backup em bloco'), @('PolicyAgent','Manual','[184] IPsec'), @('VSS','Manual','[186] copia de sombra'),
  @('defragsvc','Manual','[187] otimizacao de unidades'), @('TieringEngineService','Manual','[188] camadas de armazenamento'),
  @('SNMPTRAP','Disabled','[189] SNMP'), @('WorkFolderssvc','Disabled','[190] pastas de trabalho'), @('irmon','Disabled','[191] infravermelho'),
  @('GameInputSvc','Manual','[193] GameInput'), @('InventorySvc','Disabled','[196] inventario de compatibilidade'),
  @('whesvc','Disabled','[197] relatorio de integridade'), @('lltdsvc','Manual','[198] topologia de rede'),
  @('p2psvc','Manual','[199] ponto a ponto'), @('p2pimsvc','Manual','[199]'), @('PNRPsvc','Manual','[199]'), @('PNRPAutoReg','Manual','[199]'),
  @('WFDSConMgrSvc','Manual','[200] Wi-Fi Direct'), @('wwansvc','Manual','[201] modem celular'))
foreach ($s in $lista) { Set-Svc $s[0] $s[1] $s[2] }
if (-not ($pnp | Where-Object { $_.Class -eq 'HIDClass' -and $_.FriendlyName -match 'pen|caneta' })) { Set-Svc 'PenService' 'Manual' '[192] sem caneta' }
foreach ($t in 'BcastDVRUserService','CaptureService','ConsentUxUserSvc','DevicePickerUserSvc','MessagingService','P9RdrService','PenService') { Set-Svc $t 'Manual' '[195] servico por usuario' }
# [204][205] fabricantes e atualizadores (so se existirem)
foreach ($s in 'jhi_service','LMS','NvTelemetryContainer','AMD Crash Defender Service','AMD External Events Utility','LenovoVantageService','ImControllerService',
  'HPAppHelperCap','HPDiagsCap','HPNetworkCap','HPSysInfoCap','HpTouchpointAnalyticsService','SupportAssistAgent','ArmouryCrateService','AsusUpdateCheck',
  'gupdate','gupdatem','GoogleUpdaterService','AdobeARMservice','brave','bravem','edgeupdate','edgeupdatem','MicrosoftEdgeElevationService') { Set-Svc $s 'Manual' '[204][205] fabricante/atualizador' }
# [203] impressoras virtuais inuteis (Fax, OneNote, XPS) - mantem "Microsoft Print to PDF"
foreach ($p in (Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(Fax|OneNote|Microsoft XPS Document Writer)' })) {
  $bk.extra.impressoras += @($p.Name); Remove-Printer -Name $p.Name -ErrorAction SilentlyContinue; Log "  [203] impressora virtual removida: $($p.Name)" }
}
Salvar

# ================= 16. TAREFAS =================
if (-not (Pular 'rodada4.16')) {
Log '16. Tarefas agendadas:'
'\Microsoft\Windows\Application Experience\StartupAppTask','\Microsoft\Windows\Diagnosis\Scheduled','\Microsoft\Windows\Diagnosis\RecommendedTroubleshootingScanner',
'\Microsoft\Windows\DiskFootprint\Diagnostics','\Microsoft\Windows\InstallService\ScanForUpdates','\Microsoft\Windows\InstallService\ScanForUpdatesAsUser',
'\Microsoft\Windows\Location\Notifications','\Microsoft\Windows\Location\WindowsActionDialog','\Microsoft\Windows\Management\Provisioning\Cellular',
'\Microsoft\Windows\Maintenance\WinSAT','\Microsoft\Windows\MemoryDiagnostic\ProcessMemoryDiagnosticEvents','\Microsoft\Windows\MemoryDiagnostic\RunFullMemoryDiagnostic',
'\Microsoft\Windows\Mobile Broadband Accounts\MNO Metadata Parser','\Microsoft\Windows\NetTrace\GatherNetworkInfo','\Microsoft\Windows\PI\Sqm-Tasks',
'\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem','\Microsoft\Windows\Sysmain\ResPriStaticDbSync','\Microsoft\Windows\Sysmain\WsSwapAssessmentTask',
'\Microsoft\Windows\WDI\ResolutionHost','\Microsoft\Windows\Windows Media Sharing\UpdateLibrary','\Microsoft\Windows\HelloFace\FODCleanupTask',
'\Microsoft\Windows\International\Synchronize Language Settings' | ForEach-Object { Desliga-Tarefa $_ }
Desliga-Pasta '\Microsoft\Windows\Flighting\FeatureConfig\'
Desliga-Pasta '\Microsoft\Windows\Flighting\OneSettings\'
Desliga-Pasta '\Microsoft\Windows\PushToInstall\'
Desliga-Pasta '\Microsoft\Windows\SettingSync\'
Desliga-Pasta '\Microsoft\Windows\WindowsAI\'
Desliga-Pasta '\Microsoft\Windows\Input\'
if (-not $temImpressora) { Desliga-Tarefa '\Microsoft\Windows\Printing\EduPrintProv'; Desliga-Tarefa '\Microsoft\Windows\Printing\PrinterCleanupTask' }
# [233] tarefas de terceiros cujo programa nao existe mais
foreach ($t in (Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' -and $_.State -ne 'Disabled' })) {
  $exe = ($t.Actions | Select-Object -First 1).Execute
  if ($exe) { $exe = [Environment]::ExpandEnvironmentVariables($exe.Trim('"')) }
  if ($exe -and ($exe -match '^[A-Za-z]:\\') -and -not (Test-Path $exe)) { Desliga-Tarefa ($t.TaskPath + $t.TaskName); Log "  [233] orfa (programa nao existe): $exe" }
}
}
Salvar

# ================= 17. RECURSOS OPCIONAIS =================
if (-not (Pular 'rodada4.17')) {
Log '17. Recursos opcionais e capacidades (demora):'
$temIR = [bool]($pnp | Where-Object { $_.FriendlyName -match 'IR Camera|Infrared|Windows Hello' })
$caps = Get-WindowsCapability -Online -ErrorAction SilentlyContinue | Where-Object State -eq 'Installed'
$remover = @('Media.WindowsMediaPlayer','MathRecognizer','App.StepsRecorder','Print.Fax.Scan','Microsoft.Windows.PowerShell.ISE','WMIC','XPS.Viewer')   # [253] modo IE fica (alguns programas usam)
if (-not $temIR) { $remover += 'Hello.Face' }
foreach ($c in $caps) {
  $base = ($c.Name -split '~~~~')[0] -replace '~.*$', ''
  $idioma = if ($c.Name -match '~~~([a-z]{2}-[A-Z]{2})~') { $Matches[1] } else { '' }
  $tirar = ($remover | Where-Object { $base -eq $_ -or $base -like "$_*" }) -or ($base -match '^Language\.(Speech|Handwriting|OCR|TextToSpeech)$' -and $idioma -and $idioma -ne 'pt-BR')
  if ($tirar) {
    Remove-WindowsCapability -Online -Name $c.Name -ErrorAction SilentlyContinue | Out-Null
    if ($?) { $bk.capacidades += $c.Name; Log "  [234-246] capacidade removida: $($c.Name)" } else { Log "  nao removeu: $($c.Name)" }
    Salvar
  }
}
$feats = Get-WindowsOptionalFeature -Online -ErrorAction SilentlyContinue | Where-Object State -eq 'Enabled'
foreach ($f in 'Printing-XPSServices-Features','Printing-Foundation-InternetPrinting-Client','WorkFolders-Client','MSRDC-Infrastructure','Recall','SmbDirect',
  'TelnetClient','TFTP','SimpleTCP','Printing-Foundation-LPDPrintService','Printing-Foundation-LPRPortMonitor','WindowsMediaPlayer','MediaPlayback') {
  if ($f -eq 'MediaPlayback') { continue }   # recursos de midia ficam (codecs)
  if ($feats | Where-Object FeatureName -eq $f) {
    Disable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction SilentlyContinue | Out-Null
    if ($?) { $bk.recursos += $f; Log "  [238-252] recurso desligado: $f" }
    Salvar
  }
}
$virt = $feats | Where-Object { $_.FeatureName -match 'Hyper-V|VirtualMachinePlatform|Subsystem-Linux|Containers-DisposableClientVM|HypervisorPlatform' }
if ($virt) { Log ("  [248] virtualizacao ligada (mantida, pode estar em uso): " + (($virt | ForEach-Object FeatureName) -join ', ')) } else { Log '  [248] Hyper-V/WSL/Sandbox ja desligados' }
}

# ================= 18. INICIALIZACAO E LOGIN =================
if (-not (Pular 'rodada4.18')) {
Log '18. Inicializacao e login:'
$al = 'HKLM:\SYSTEM\CurrentControlSet\Control\WMI\Autologger'
$loggers = @('AutoLogger-Diagtrack-Listener','SQMLogger','DiagLog','Cellcore','CloudExperienceHostOobe','SpoolerLogger','WiFiSession','LwtNetLog')
if ($ssd) { $loggers += 'ReadyBoot' }
foreach ($l in $loggers) { if (Test-Path "$al\$l") { Set-Reg "$al\$l" 'Start' 0; Log "  [255] registrador de boot desligado: $l" } }
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization' 'NoLockScreen' 1
Log '  [257] tela de bloqueio pulada (vai direto para a senha)'
$bk.extra.bootux = ((bcdedit /enum '{current}') -join ' ') -match 'bootuxdisabled\s+Yes|bootuxdisabled\s+Sim'
bcdedit /set '{current}' bootuxdisabled on | Out-Null
Log '  [258] animacao de boot simplificada'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableMmx' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableCdp' 0
Log '  [268][269][347] Phone Link e Dispositivos Conectados desligados'
}
Salvar

# ================= 19. INTERFACE LEVE (visual do Windows 11 mantido) =================
if (-not (Pular 'rodada4.19')) {
Log '19. Interface:'
$dk = 'HKCU:\Control Panel\Desktop'
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg $dk 'SmoothScroll' 0
Set-Reg "$adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1
Set-Reg $adv 'Start_TrackProgs' 0
Set-Reg $adv 'DisallowShaking' 1
Set-Reg $adv 'SeparateProcess' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'HideRecentlyAddedApps' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' 'ShowOrHideMostUsedApps' 2
Set-Reg 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell' 'FolderType' 'NotSpecified' 'String'
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'DisableThumbnailsOnNetworkFolders' 1
Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'NoLowDiskSpaceChecks' 1
Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent' 'DisableSpotlightCollectionOnDesktop' 1
Set-Reg 'HKCU:\Control Panel\Keyboard' 'KeyboardDelay' '0' 'String'
Set-Reg 'HKCU:\Control Panel\Keyboard' 'KeyboardSpeed' '31' 'String'
$spv = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' -ErrorAction SilentlyContinue).SettingsPageVisibility
if (-not $spv) { Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' 'SettingsPageVisibility' 'hide:home' 'String' }
Add-Type -Namespace X -Name S -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, IntPtr c, uint d);'
$bk.extra.animacoesCliente = $true
[X.S]::SystemParametersInfo(0x1043, 0, [IntPtr]::Zero, 3) | Out-Null   # SPI_SETCLIENTAREAANIMATION = falso
Log '  [270][271][273][277][278][282][283][284][287][289][292][294][306] sem animacoes, sem rolagem suave, Finalizar tarefa na barra, Iniciar sem recentes/mais usados, pastas abrem rapido, teclado com resposta maxima, Configuracoes sem pagina de anuncios'
}
Salvar

# ================= 20. MEMORIA =================
if (-not (Pular 'rodada4.20')) {
Log '20. Memoria:'
$mmk = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
Set-Reg $mmk 'LargeSystemCache' 0
Set-Reg $mmk 'ClearPageFileAtShutdown' 0
Set-Reg "$mmk\PrefetchParameters" 'EnablePrefetcher' 3
if ($ssd) { Set-Reg "$mmk\PrefetchParameters" 'EnableSuperfetch' 0 }
Log '  [298][299][302][303] cache para programas, desligamento rapido, prefetch mantido, superfetch off em SSD'
}
Salvar

# ================= 21. DISCO =================
if (-not (Pular 'rodada4.21')) {
Log '21. Disco:'
$antes = (Get-PSDrive C).Free
foreach ($p in "$env:LOCALAPPDATA\D3DSCache","$env:LOCALAPPDATA\AMD\DxCache","$env:LOCALAPPDATA\AMD\DxcCache","$env:LOCALAPPDATA\AMD\GLCache","$env:LOCALAPPDATA\NVIDIA\DXCache","$env:LOCALAPPDATA\NVIDIA\GLCache") {
  Get-ChildItem $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue }
Log '  [309] caches de sombreadores limpos'
Stop-Service FontCache -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\ServiceProfiles\LocalService\AppData\Local\FontCache\*' -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\System32\FNTCACHE.DAT' -Force -ErrorAction SilentlyContinue
Start-Service FontCache -ErrorAction SilentlyContinue
Log '  [310] cache de fontes sera reconstruido no proximo boot'
Remove-Item 'C:\Windows\Installer\$PatchCache$\*' -Recurse -Force -ErrorAction SilentlyContinue
Log '  [311] cache de patches do Windows Installer limpo'
Get-ChildItem 'C:\Windows\Logs','C:\Windows\Panther','C:\Windows\SoftwareDistribution\DataStore\Logs' -Recurse -File -Force -ErrorAction SilentlyContinue |
  Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem 'C:\Windows\INF' -Filter 'setupapi*.log' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item -Force -ErrorAction SilentlyContinue
Log '  [312] logs do Windows com mais de 7 dias apagados'
if (Test-Path 'C:\Windows.old') { cmd /c 'takeown /f C:\Windows.old /r /d y >nul 2>&1 & icacls C:\Windows.old /grant administrators:F /t /q >nul 2>&1 & rd /s /q C:\Windows.old'; Log '  [308] Windows.old removido' }
$dop = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'
Set-Reg $dop 'DOMaxCacheAge' 604800; Set-Reg $dop 'DOAbsoluteMaxCacheSize' 5; Set-Reg $dop 'DOPercentageMaxUploadBandwidth' 5
Log '  [314][333] cache de entrega: 5 GB / 7 dias, upload 5%'
$vol = Get-CimInstance Win32_Volume -Filter "DriveLetter='C:'"
$bb = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\BitBucket\Volume\$($vol.DeviceID -replace '^\\\\\?\\Volume','' -replace '\\$','')"
if (Test-Path $bb) { Set-Reg $bb 'MaxCapacity' ([int]($vol.Capacity / 1MB * 0.05)); Log '  [315] lixeira limitada a 5% do disco' }
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl' 'CrashDumpEnabled' 3
Log '  [316] despejo de memoria so pequeno (minidump)'
$sr = (vssadmin list shadowstorage) -join ' '
if ($sr -match 'C:') { vssadmin resize shadowstorage /for=C: /on=C: /maxsize=3% | Out-Null; Log '  [317] pontos de restauracao limitados a 3%' } else { Log '  [317] restauracao do sistema sem armazenamento - nada a ajustar' }
# [319] drivers antigos duplicados (sem /force: driver em uso nao e apagado)
$drv = @(); $cur = @{}
foreach ($l in (pnputil /enum-drivers)) {
  if ($l -match '^\s*(Nome Publicado|Published Name)\s*:\s*(\S+)') { if ($cur.pub) { $drv += [pscustomobject]$cur }; $cur = @{ pub = $Matches[2] } }
  elseif ($l -match '^\s*(Nome Original|Original Name)\s*:\s*(\S+)') { $cur.orig = $Matches[2] }
  elseif ($l -match '^\s*(Vers.o do Driver|Driver Version)\s*:\s*(\S+)\s+(\S+)') { $cur.data = $Matches[2]; $cur.ver = $Matches[3] } }
if ($cur.pub) { $drv += [pscustomobject]$cur }
foreach ($grp in ($drv | Where-Object orig | Group-Object orig | Where-Object Count -gt 1)) {
  $ord = $grp.Group | Sort-Object { try { [version]$_.ver } catch { [version]'0.0' } } -Descending
  foreach ($velho in ($ord | Select-Object -Skip 1)) {
    $r = pnputil /delete-driver $velho.pub 2>&1
    if ($LASTEXITCODE -eq 0) { $bk.extra.driversApagados += @("$($velho.pub) $($velho.orig) $($velho.ver)"); Log "  [319] driver antigo apagado: $($velho.orig) $($velho.ver)" } } }
}
Salvar
Log ("  limpeza parcial: {0:N2} GB" -f (((Get-PSDrive C).Free - $antes)/1GB))

# ================= 23. TELEMETRIA =================
if (-not (Pular 'rodada4.23')) {
Log '23. Telemetria:'
$ac = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat'
Set-Reg $ac 'AITEnable' 0; Set-Reg $ac 'DisableInventory' 1; Set-Reg $ac 'DisableUAR' 1; Set-Reg $ac 'DisablePCA' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1
Set-Reg 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' 'HasAccepted' 0
$cs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore'
foreach ($c in 'appDiagnostics','userAccountInformation','contacts','appointments','phoneCallHistory','email','userDataTasks','chat','bluetoothSync','documentsLibrary','picturesLibrary','videosLibrary','broadFileSystemAccess') {
  if (Test-Path "$cs\$c") { Set-Reg "$cs\$c" 'Value' 'Deny' 'String' } }
Set-Reg 'HKCU:\Control Panel\International\User Profile' 'HttpAcceptLanguageOptOut' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\CurrentVersion\Software Protection Platform' 'NoGenTicket' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Messaging' 'AllowMessageSync' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'AllowCrossDeviceClipboard' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DisableDiagnosticDataViewer' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports' 'PreventHandwritingErrorReports' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\TabletPC' 'PreventHandwritingDataSharing' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Maps' 'AutoDownloadAndUpdateMapData' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Maps' 'AllowUntriggeredNetworkTrafficOnSettingsPage' 0
Log '  [337]-[349] inventario, compatibilidade, metadados, fala online, permissoes de apps negadas, KMS, mensagens, area de transferencia na nuvem, escrita a mao, mapas'
}
Salvar

# ================= 24. EDGE LEVE =================
if (-not (Pular 'rodada4.24')) {
Log '24. Microsoft Edge:'
$e = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
$edgeD = @{ EfficiencyModeEnabled = 1; SleepingTabsEnabled = 1; SleepingTabsTimeout = 300; HubsSidebarEnabled = 0; EdgeShoppingAssistantEnabled = 0; ShowMicrosoftRewards = 0
  EdgeEDropEnabled = 0; EdgeWalletCheckoutEnabled = 0; EdgeFollowEnabled = 0; NewTabPageContentEnabled = 0; NewTabPageHideDefaultTopSites = 1; HideFirstRunExperience = 1
  AutoImportAtFirstRun = 4; ShowRecommendationsEnabled = 0; SpotlightExperiencesAndRecommendationsEnabled = 0; WebWidgetAllowed = 0; PinBrowserEssentialsToolbarButton = 0
  NetworkPredictionOptions = 2; CopilotPageContext = 0; Microsoft365CopilotChatIconEnabled = 0; DiagnosticData = 0; PersonalizationReportingEnabled = 0; HardwareAccelerationModeEnabled = 1 }
foreach ($k in $edgeD.Keys) { Set-Reg $e $k $edgeD[$k] }
Log '  [154][296][350]-[361] Edge: modo eficiencia, abas dormindo 5 min, sem barra lateral/compras/Rewards/Copilot/noticias, sem pre-busca, diagnostico minimo'
}
Salvar

# ================= 25. JOGOS =================
if (-not (Pular 'rodada4.25')) {
Log '25. Jogos:'
$ug = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$atualDX = (Get-ItemProperty $ug -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
$novoDX = if ($atualDX) { if ($atualDX -match 'SwapEffectUpgradeEnable') { $atualDX -replace 'SwapEffectUpgradeEnable=\d', 'SwapEffectUpgradeEnable=1' } else { "$atualDX;SwapEffectUpgradeEnable=1;" -replace ';;', ';' } } else { 'SwapEffectUpgradeEnable=1;' }
Set-Reg $ug 'DirectXUserGlobalSettings' $novoDX 'String'
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'GlobalTimerResolutionRequests' 1
Log '  [362][363] otimizacao de jogos em janela e temporizador liberado'
}
Salvar

# ================= 26. SEGURANCA SEM PESO =================
if (-not (Pular 'rodada4.26')) {
Log '26. Defender:'
$mp = Get-MpPreference
$bk.extra.defender = [ordered]@{ ScanScheduleDay = [int]$mp.ScanScheduleDay; ScanParameters = [int]$mp.ScanParameters; ScanOnlyIfIdleEnabled = $mp.ScanOnlyIfIdleEnabled; DisableArchiveScanning = $mp.DisableArchiveScanning }
Set-MpPreference -ScanScheduleDay 1 -ScanParameters 1 -ScanOnlyIfIdleEnabled $true -DisableArchiveScanning $true -ErrorAction SilentlyContinue
Log '  [371][372] varredura rapida semanal so com PC ocioso; .zip/.rar verificados ao abrir (protecao em tempo real continua)'
}
Salvar

# ================= 27. WINDOWS UPDATE =================
if (-not (Pular 'rodada4.27')) {
Log '27. Windows Update:'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'AllowMUUpdateService' 0
Log '  [381] sem atualizacoes de outros produtos Microsoft (Windows e seguranca continuam)'
$rs = (Dism.exe /Online /Get-ReservedStorageState) -join ' '
if ($rs -match 'Enabled|Habilitad') { Dism.exe /Online /Set-ReservedStorageState /State:Disabled /Quiet | Out-Null; Log "  [380] armazenamento reservado: codigo $LASTEXITCODE (se falhar, repetir apos reiniciar)" }
}
Salvar

# ================= 22. REDE (por ultimo: pode reconectar o Wi-Fi) =================
if (-not (Pular 'rodada4.22')) {
Log '22. Rede:'
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' 'DoHPolicy' 2
Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' 'MaxNegativeCacheTtl' 5
netsh int tcp set global autotuninglevel=normal | Out-Null
netsh int tcp set global rss=enabled | Out-Null
Set-Reg 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\WiFi\AllowAutoConnectToWiFiSenseHotspots' 'value' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\WlanSvc\AnqpCache' 'OsuRegistrationStatus' 0
Log '  [324][325][326][328][334] DNS sobre HTTPS permitido, TCP normal, RSS, sem hotspots sugeridos, cache DNS negativo 5 s'
foreach ($i in (Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -ErrorAction SilentlyContinue)) {
  $ip = Get-ItemProperty $i.PSPath
  if ($ip.DhcpIPAddress -or $ip.IPAddress) { Set-Reg $i.PSPath.Replace('Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE', 'HKLM:') 'TcpAckFrequency' 1; Set-Reg $i.PSPath.Replace('Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE', 'HKLM:') 'TCPNoDelay' 1 } }
Log '  [332] Nagle desligado (menos atraso em jogos online)'
$bk.extra.nic = @()
foreach ($n in (Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
  $pm = Get-NetAdapterPowerManagement -Name $n.Name -ErrorAction SilentlyContinue
  $reg = [ordered]@{ nome = $n.Name; magic = [string]$pm.WakeOnMagicPacket; pattern = [string]$pm.WakeOnPattern; props = @() }
  if ($pm) { Set-NetAdapterPowerManagement -Name $n.Name -WakeOnMagicPacket Disabled -WakeOnPattern Disabled -NoRestart -ErrorAction SilentlyContinue }
  foreach ($ap in (Get-NetAdapterAdvancedProperty -Name $n.Name -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'Energy.Efficient|Green Ethernet|EEE|Economia de energia|Power Saving|Wake on|Ativar na|Roaming Aggressiveness|Agressividade' })) {
    $alvo = $null
    if ($ap.DisplayName -match 'Roaming|Agressividade') { $alvo = ($ap.ValidDisplayValues | Where-Object { $_ -match 'Lowest|Mais baixo|1\.' } | Select-Object -First 1) }
    else { $alvo = ($ap.ValidDisplayValues | Where-Object { $_ -match '^(Disabled|Desabilitado|Desativado|Off)$' } | Select-Object -First 1) }
    if ($alvo -and $ap.DisplayValue -ne $alvo) { $reg.props += [ordered]@{ prop = $ap.DisplayName; valor = $ap.DisplayValue }; Set-NetAdapterAdvancedProperty -Name $n.Name -DisplayName $ap.DisplayName -DisplayValue $alvo -NoRestart -ErrorAction SilentlyContinue; Log "  [329][330][331] $($n.Name): $($ap.DisplayName) -> $alvo" }
  }
  $bk.extra.nic += $reg
}
}
Salvar

# ================= LIMPEZA PESADA (por ultimo, demora) =================
if (-not (Pular 'rodada4.limpeza')) {
if ($op.limpezaProfunda) {
Log '21. Limpeza de componentes com ResetBase (demora, atualizacoes antigas nao poderao ser desinstaladas)...'
$antes = (Get-PSDrive C).Free
Dism.exe /Online /Cleanup-Image /StartComponentCleanup /ResetBase /Quiet | Out-Null
Log ("  [307] ResetBase: codigo $LASTEXITCODE, {0:N2} GB liberados" -f (((Get-PSDrive C).Free - $antes)/1GB))
}
}

Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep 4
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
Medir 'DEPOIS'
Log '=== RODADA 4 - fim (reiniciar para valer tudo) ==='
