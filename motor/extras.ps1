# Etapa: ajustes extras escolhidos no programa (tema escuro).
. "$PSScriptRoot\comum.ps1" 'extras'
if (Test-Path $bkArq) { Log 'Extras ja aplicados.'; exit 1 }
if ($op.temaEscuro) {
  $p = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
  Set-Reg $p 'AppsUseLightTheme' 0
  Set-Reg $p 'SystemUsesLightTheme' 0
  # avisa o Windows para trocar o tema agora (sem esperar reiniciar)
  Add-Type -Namespace XpcOs -Name Msg -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint m, System.UIntPtr w, string l, uint f, uint t, out System.UIntPtr r);' -ErrorAction SilentlyContinue
  $r = [UIntPtr]::Zero
  [void][XpcOs.Msg]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'ImmersiveColorSet', 2, 3000, [ref]$r)
  Log 'Tema escuro no Windows e nos apps'
}
Salvar
