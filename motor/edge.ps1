# Etapa opcional: remover o Microsoft Edge (o WebView2 fica: o Iniciar, a busca e varios apps dependem dele).
. "$PSScriptRoot\comum.ps1" 'edge'
if (Test-Path $bkArq) { Log 'Edge ja removido por esta etapa.'; exit 1 }
$setups = @(Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\*\Installer\setup.exe", "$env:ProgramFiles\Microsoft\Edge\Application\*\Installer\setup.exe" -ErrorAction SilentlyContinue)
if (-not $setups) { Log 'Edge nao encontrado (ja removido).'; exit 0 }
Salvar
Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
# o instalador so aceita desinstalar com estas marcas
Set-Reg 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdateDev' 'AllowUninstall' '' 'String'
$fake = "$env:SystemRoot\SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe\MicrosoftEdge.exe"
$criouFake = $false
if (-not (Test-Path $fake)) { New-Item -ItemType Directory -Force (Split-Path $fake) | Out-Null; New-Item -ItemType File $fake -Force | Out-Null; $criouFake = $true }
foreach ($s in $setups) {
  Start-Process $s.FullName -ArgumentList '--uninstall --system-level --force-uninstall --delete-profile' -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue
}
if ($criouFake) { Remove-Item $fake -Force -ErrorAction SilentlyContinue }
Set-Reg 'HKLM:\SOFTWARE\Microsoft\EdgeUpdate' 'DoNotUpdateToEdgeWithChromium' 1
foreach ($l in "$env:PUBLIC\Desktop\Microsoft Edge.lnk", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Microsoft Edge.lnk", "$env:USERPROFILE\Desktop\Microsoft Edge.lnk") { Remove-Item $l -Force -ErrorAction SilentlyContinue }
Salvar
if (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe") { Log 'AVISO: o Windows nao deixou remover o Edge nesta versao. Ele continua com o debloat aplicado.' }
else { Log 'Edge removido. WebView2 mantido. Para voltar: winget install Microsoft.Edge' }
