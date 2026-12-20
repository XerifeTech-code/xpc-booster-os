# Previa: diz o que a otimizacao vai mudar NESTE PC com as opcoes escolhidas, sem alterar nada.
param([Parameter(Mandatory)][string]$Opcoes)
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$op = Get-Content -LiteralPath $Opcoes -Raw -Encoding UTF8 | ConvertFrom-Json
$pular = @($op.pular)
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
function Feita($e) { Test-Path (Join-Path $pasta "backup-$e.json") }

# ---- servicos: le os scripts do motor, grupo por grupo (respeita os grupos desmarcados) ----
$alvo = @{}
foreach ($e in 'rodada1','rodada2','rodada3','rodada4','rodada5','rodada5b') {
  if (Feita $e) { continue }
  $grupo = $null
  foreach ($l in Get-Content (Join-Path $PSScriptRoot "$e.ps1")) {
    $m = [regex]::Match($l, "Pular '([^']+)'"); if ($m.Success -and $l -match '^if \(-not \(Pular') { $grupo = $m.Groups[1].Value; continue }
    if ($grupo -and $pular -contains $grupo) { continue }
    if ($l -match 'manterXbox' -and $op.manterXbox) { continue }
    foreach ($mm in [regex]::Matches($l, "(?:Set|Forca)-Svc '([\w.]+)' '(Manual|Disabled)'")) { $alvo[$mm.Groups[1].Value] = [math]::Max([int]$alvo[$mm.Groups[1].Value], @{ Manual = 3; Disabled = 4 }[$mm.Groups[2].Value]) }
    $f = [regex]::Match($l, "foreach \(\`$\w+ in \(?@?\(?((?:'[\w.]+',?\s*)+)\)?.*?(?:Set|Forca)-Svc \`$\w+ '(Manual|Disabled)'")
    if ($f.Success) { foreach ($n in [regex]::Matches($f.Groups[1].Value, "'([\w.]+)'")) { $alvo[$n.Groups[1].Value] = [math]::Max([int]$alvo[$n.Groups[1].Value], @{ Manual = 3; Disabled = 4 }[$f.Groups[2].Value]) } }
  }
}
$servicos = @()
foreach ($k in $alvo.Keys) {
  $st = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$k" -ErrorAction SilentlyContinue).Start
  if ($null -eq $st -or $st -lt 2 -or $st -ge $alvo[$k]) { continue }
  if ($op.manterRede -and $k -in 'LanmanServer','LanmanWorkstation','lmhosts','FDResPub','fdPHost','SSDPSRV','upnphost','NetBT','Browser') { continue }
  if ($op.manterXbox -and $k -match '^(Xbl|Xbox)') { continue }
  $s = Get-Service $k -ErrorAction SilentlyContinue
  $servicos += [ordered]@{ nome = $k; exibe = if ($s) { $s.DisplayName } else { $k }; para = @{ 3 = 'Manual'; 4 = 'Desativado' }[$alvo[$k]]; rodando = [bool]($s -and $s.Status -eq 'Running') }
}

# ---- apps: mesma regra da rodada 2 ----
$apps = @()
if (-not (Feita 'rodada2') -and $pular -notcontains 'rodada2.a') {
  $manter = 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp','Microsoft.DesktopAppInstaller','Microsoft.SecHealthUI','Microsoft.MicrosoftEdge.Stable',
    'Microsoft.AV1VideoExtension','Microsoft.AVCEncoderVideoExtension','Microsoft.HEIFImageExtension','Microsoft.HEVCVideoExtension','Microsoft.MPEG2VideoExtension',
    'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'
  if (-not $op.manterLoja) { $manter = @($manter | Where-Object { $_ -notin 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp' }) }
  if ($op.manterBasicos) { $manter += 'Microsoft.WindowsCalculator','Microsoft.WindowsNotepad','Microsoft.Paint','Microsoft.ScreenSketch','Microsoft.Windows.Photos','Microsoft.WindowsTerminal' }
  if ($op.manterXbox) { $manter += 'Microsoft.GamingApp','Microsoft.XboxGamingOverlay','Microsoft.XboxGameOverlay','Microsoft.XboxIdentityProvider','Microsoft.XboxSpeechToTextOverlay','Microsoft.Xbox.TCUI','Microsoft.XboxApp' }
  if ($op.manterOutlookTeams) { $manter += 'Microsoft.OutlookForWindows','MSTeams','MicrosoftTeams','Microsoft.Todos' }
  if ($op.manterOneDrive) { $manter += 'Microsoft.OneDriveSync' }
  $apps = @(Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -ne 'System' -and $manter -notcontains $_.Name -and $_.Name -notlike 'Microsoft.LanguageExperiencePack*' } | ForEach-Object Name | Sort-Object -Unique)
}
$programasSaem = @()
if (-not $op.manterOneDrive -and -not (Feita 'rodada2') -and ((Get-Process OneDrive -ErrorAction SilentlyContinue) -or (Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"))) { $programasSaem += 'OneDrive' }
if ($op.edge -eq 'remover' -and (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")) { $programasSaem += 'Microsoft Edge' }

# ---- espaco que deve voltar ----
function Tam($p, $filtro) { $s = (Get-ChildItem $p -Recurse -Force -File -ErrorAction SilentlyContinue | Where-Object $filtro | Measure-Object Length -Sum).Sum; if ($s) { $s } else { 0 } }
$velho = { $_.LastWriteTime -lt (Get-Date).AddHours(-24) }
$tudo = { $true }
$temp = (Tam $env:TEMP $velho) + (Tam "$env:SystemRoot\Temp" $velho)
$wu = Tam "$env:SystemRoot\SoftwareDistribution\Download" $tudo
$bat = [bool](Get-CimInstance Win32_Battery)
$hib = 0; if ($op.hibernacaoOff -and -not $bat) { $h = Get-Item "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction SilentlyContinue; if ($h) { $hib = $h.Length } }

[ordered]@{
  servicos = @($servicos | Sort-Object { -[int]$_.rodando }, exibe)
  servicosRodando = @($servicos | Where-Object rodando).Count
  apps = $apps
  programasSaem = $programasSaem
  tarefasAtivas = @(Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -like '\Microsoft\*' }).Count
  espacoGB = [ordered]@{ temporarios = [math]::Round($temp / 1GB, 2); cacheUpdate = [math]::Round($wu / 1GB, 2); hibernacao = [math]::Round($hib / 1GB, 2); limpezaProfunda = [bool]$op.limpezaProfunda }
  etapasJaFeitas = @('rodada1','rodada2','rodada3','rodada4','rodada5','rodada5b' | Where-Object { Feita $_ })
  gruposPulados = $pular.Count
} | ConvertTo-Json -Depth 4 -Compress
