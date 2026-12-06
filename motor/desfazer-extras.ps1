. "$PSScriptRoot\comum.ps1" 'extras'
if (-not (Test-Path $bkArq)) { 'Sem backup dos extras.'; exit 1 }
$b = Restaurar-Backup $bkArq
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
