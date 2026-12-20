# Etapa: ajustes de primeiro uso (pos-formatacao) escolhidos no programa.
. "$PSScriptRoot\comum.ps1" 'posformatacao'
if (Test-Path $bkArq) { Log 'Pos-formatacao ja aplicada.'; exit 1 }
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-Reg $adv 'HideFileExt' 0
Log 'Extensoes de arquivo visiveis'
if ($op.mostrarOcultos) { Set-Reg $adv 'Hidden' 1; Log 'Arquivos ocultos visiveis' }
if ($op.iconesDesktop) {
  $ic = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
  Set-Reg $ic '{20D04FE0-3AEA-1069-A2D8-08002B30309D}' 0   # Este Computador
  Set-Reg $ic '{59031a47-3f72-44a7-89c5-5595fe6b30ee}' 0   # pasta do usuario
  Set-Reg $ic '{645FF040-5081-101B-9F08-00AA002F954E}' 0   # Lixeira
  Log 'Icones Este Computador, pasta do usuario e Lixeira na area de trabalho'
}
if ($op.numLock) {
  Set-Reg 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' 'String'
  Set-Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2147483650' 'String'
  Log 'Num Lock ligado ao iniciar'
}
if ($op.mouseSemAceleracao) {
  $mo = 'HKCU:\Control Panel\Mouse'
  Set-Reg $mo 'MouseSpeed' '0' 'String'; Set-Reg $mo 'MouseThreshold1' '0' 'String'; Set-Reg $mo 'MouseThreshold2' '0' 'String'
  Log 'Mouse sem aceleracao (mira mais precisa em jogos)'
}
if ($op.netfx3) {
  $f = Get-WindowsOptionalFeature -Online -FeatureName NetFx3 -ErrorAction SilentlyContinue
  if ($f -and $f.State -ne 'Enabled') {
    Log '.NET Framework 3.5: ativando (baixa do Windows Update, pode demorar)...'
    & dism.exe /Online /Enable-Feature /FeatureName:NetFx3 /All /NoRestart /Quiet | Out-Null
    $cod = $LASTEXITCODE
    if ($cod -eq 0 -or $cod -eq 3010) { $script:bk.extra.netfx3 = $true; Log '.NET Framework 3.5 ativado (jogos e programas antigos)' }
    else { Log ".NET Framework 3.5 nao ativado (codigo $cod). Precisa de internet; tente de novo depois." }
  } else { Log '.NET Framework 3.5 ja estava ativo' }
}
Salvar
