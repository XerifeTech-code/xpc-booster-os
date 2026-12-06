. "$PSScriptRoot\comum.ps1" 'update'
if (-not (Test-Path $bkArq)) { 'Sem backup do Windows Update.'; exit 1 }
$b = Restaurar-Backup $bkArq
'Windows Update volta ao normal.'
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
