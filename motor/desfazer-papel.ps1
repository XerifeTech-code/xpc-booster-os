. "$PSScriptRoot\comum.ps1" 'papel'
if (-not (Test-Path $bkArq)) { 'Sem backup do papel de parede.'; exit 1 }
$b = Restaurar-Backup $bkArq
$p = $b.extra.papel
if ($p.Wallpaper -and (Test-Path $p.Wallpaper)) {
  Add-Type -Namespace W -Name P -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int SystemParametersInfo(int a, int b, string c, int d);'
  [void][W.P]::SystemParametersInfo(0x14, 0, $p.Wallpaper, 3); 'Papel de parede anterior restaurado'
}
if ($b.extra.pastaCriada) { Remove-Item 'C:\Windows\Web\Wallpaper\XPC Booster' -Recurse -Force -ErrorAction SilentlyContinue }
Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
