# Etapa: ajustes extras escolhidos no programa (tema escuro).
. "$PSScriptRoot\comum.ps1" 'extras'
if (Test-Path $bkArq) { Log 'Extras ja aplicados.'; exit 1 }
if ($op.temaEscuro) {
  $p = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
  Set-Reg $p 'AppsUseLightTheme' 0
  Set-Reg $p 'SystemUsesLightTheme' 0
  Log 'Tema escuro no Windows e nos apps'
}
Salvar
