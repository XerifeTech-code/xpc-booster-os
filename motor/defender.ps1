# Etapa opcional: desligar o Microsoft Defender (so se o usuario escolheu).
# Exige a Protecao contra Adulteracao DESLIGADA pelo proprio usuario (o Windows nao deixa programa nenhum desligar).
. "$PSScriptRoot\comum.ps1" 'defender'
if (Test-Path $bkArq) { Log 'Defender ja configurado por esta etapa.'; exit 1 }
$st = Get-MpComputerStatus -ErrorAction SilentlyContinue
if (-not $st) { Log 'Defender nao esta presente (outro antivirus?). Nada a fazer.'; exit 0 }
if ($st.IsTamperProtected) { Log 'ERRO: a Protecao contra Adulteracao esta LIGADA. Desligue em Seguranca do Windows > Protecao contra virus e ameacas > Gerenciar configuracoes e rode de novo.'; exit 3 }
$bk.extra.rtAntes = -not $st.RealTimeProtectionEnabled
Salvar
$p = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'
Set-Reg $p 'DisableAntiSpyware' 1
Set-Reg $p 'DisableRoutinelyTakingAction' 1
Set-Reg "$p\Real-Time Protection" 'DisableRealtimeMonitoring' 1
Set-Reg "$p\Real-Time Protection" 'DisableBehaviorMonitoring' 1
Set-Reg "$p\Real-Time Protection" 'DisableOnAccessProtection' 1
Set-Reg "$p\Real-Time Protection" 'DisableScanOnRealtimeEnable' 1
Set-Reg "$p\Real-Time Protection" 'DisableIOAVProtection' 1
Set-Reg "$p\Spynet" 'SpynetReporting' 0
Set-Reg "$p\Spynet" 'SubmitSamplesConsent' 2
Set-Reg "$p\Scan" 'DisableScanningNetworkFiles' 1
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications' 'DisableNotifications' 1
Set-MpPreference -DisableRealtimeMonitoring $true -DisableBehaviorMonitoring $true -DisableIOAVProtection $true -DisableScriptScanning $true -MAPSReporting 0 -SubmitSamplesConsent 2 -ErrorAction SilentlyContinue
foreach ($t in Get-ScheduledTask -TaskPath '\Microsoft\Windows\Windows Defender\' -ErrorAction SilentlyContinue) {
  if ($t.State -ne 'Disabled') { Disable-ScheduledTask -InputObject $t -ErrorAction SilentlyContinue | Out-Null; if ($?) { $bk.tarefas += $t.TaskPath + $t.TaskName } }
}
Salvar
Log 'Defender: protecao em tempo real, comportamento, nuvem, envio de amostras e verificacoes agendadas desligados.'
if ($op.smartAppControlOff) {
  $ci = 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy'
  if (Test-Path $ci) { Set-Reg $ci 'VerifiedAndReputablePolicyState' 0; Salvar; Log 'Smart App Control desligado (o Windows so deixa religar reinstalando).' }
}
Log 'Firewall do Windows continua ligado.'
