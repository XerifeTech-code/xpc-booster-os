. "$PSScriptRoot\comum.ps1" 'edge'
if (-not (Test-Path $bkArq)) { 'Sem backup do Edge.'; exit 1 }
$b = Restaurar-Backup $bkArq
if (-not (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")) {
  'Reinstalando o Microsoft Edge (precisa de internet)...'
  winget install --id Microsoft.Edge -e --silent --accept-package-agreements --accept-source-agreements | Out-Null
}
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
