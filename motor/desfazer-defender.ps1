. "$PSScriptRoot\comum.ps1" 'defender'
if (-not (Test-Path $bkArq)) { 'Sem backup do Defender.'; exit 1 }
$b = Restaurar-Backup $bkArq
foreach ($t in $b.tarefas) { $pt = (Split-Path $t -Parent).TrimEnd('\') + '\'; Get-ScheduledTask -TaskPath $pt -TaskName (Split-Path $t -Leaf) -ErrorAction SilentlyContinue | Enable-ScheduledTask | Out-Null }
if (-not $b.extra.rtAntes) { Set-MpPreference -DisableRealtimeMonitoring $false -DisableBehaviorMonitoring $false -DisableIOAVProtection $false -DisableScriptScanning $false -MAPSReporting 2 -SubmitSamplesConsent 1 -ErrorAction SilentlyContinue }
'Defender religado. Religue tambem a Protecao contra Adulteracao em Seguranca do Windows.'
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
