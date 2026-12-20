. "$PSScriptRoot\comum.ps1" 'posformatacao'
if (-not (Test-Path $bkArq)) { 'Sem backup da pos-formatacao.'; exit 1 }
$b = Restaurar-Backup $bkArq
if ($b.extra.netfx3) { '.NET Framework 3.5 continua ativo (nao atrapalha; desative em Recursos do Windows se quiser).' }
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
'Pos-formatacao desfeita.'
