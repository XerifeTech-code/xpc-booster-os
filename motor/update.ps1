# Etapa opcional: Windows Update so com atualizacoes de seguranca (atualizacao mensal cumulativa e Defender).
# Trava a versao atual do Windows (sem atualizacao de recurso), sem drivers, sem opcionais/previas, sem outros produtos.
. "$PSScriptRoot\comum.ps1" 'update'
if (Test-Path $bkArq) { Log 'Windows Update ja configurado.'; exit 1 }
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build = [int]$cv.CurrentBuild
$produto = if ($build -ge 22000) { 'Windows 11' } else { 'Windows 10' }
$versao = $cv.DisplayVersion
$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
if ($versao) {
  Set-Reg $wu 'TargetReleaseVersion' 1
  Set-Reg $wu 'ProductVersion' $produto 'String'
  Set-Reg $wu 'TargetReleaseVersionInfo' $versao 'String'
  Log "Versao travada: $produto $versao (sem atualizacao de recurso)"
}
Set-Reg $wu 'DeferFeatureUpdates' 1
Set-Reg $wu 'DeferFeatureUpdatesPeriodInDays' 365
Set-Reg $wu 'ExcludeWUDriversInQualityUpdate' 1
Set-Reg $wu 'ManagePreviewBuildsPolicyValue' 1
Set-Reg $wu 'AllowOptionalContent' 0
Set-Reg $wu 'SetAllowOptionalContent' 0
Set-Reg $wu 'DisableWUfBSafeguards' 0
Set-Reg "$wu\AU" 'NoAutoRebootWithLoggedOnUsers' 1
Set-Reg 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'IsContinuousInnovationOptedIn' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'AllowMUUpdateService' 0
Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 0
Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DriverSearching' 'DontSearchWindowsUpdate' 1
Salvar
Log 'Windows Update: so seguranca (cumulativa mensal + Defender). Sem drivers, sem previas, sem conteudo opcional, sem outros produtos. Instala sozinho, sem reiniciar com voce usando o PC.'
