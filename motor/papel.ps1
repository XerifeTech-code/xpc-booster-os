# Etapa: papeis de parede XPC Booster OS (6 imagens 4K). Uma aplicada, as outras no seletor do Windows.
. "$PSScriptRoot\comum.ps1" 'papel'
if (Test-Path $bkArq) { Log 'Papel de parede ja aplicado.'; exit 1 }
# as imagens podem estar em varios lugares: o programa informa a pasta dele (XPCOS_PAPEIS),
# e o motor roda de uma copia em ProgramData (a pasta papeis vai junto)
$alvo = 'C:\Windows\Web\Wallpaper\XPC Booster'
$lugares = @($env:XPCOS_PAPEIS, (Join-Path (Split-Path $PSScriptRoot -Parent) 'papeis'), (Join-Path $pasta 'papeis')) | Where-Object { $_ }
$imgs = $null; $origem = $null
foreach ($l in $lugares) {
  $imgs = Get-ChildItem -LiteralPath $l -Filter 'xpc-*.png' -ErrorAction SilentlyContinue | Sort-Object Name
  if ($imgs) { $origem = $l; break }
}
if (-not $imgs) { Log ("ERRO: imagens nao encontradas em: " + ($lugares -join ' ; ')); exit 2 }
Log "Imagens encontradas em $origem"
$k = 'HKCU:\Control Panel\Desktop'
$bk.extra.papel = [ordered]@{ Wallpaper = (Get-ItemProperty $k).Wallpaper; WallpaperStyle = (Get-ItemProperty $k).WallpaperStyle; TileWallpaper = (Get-ItemProperty $k).TileWallpaper }
$bk.extra.pastaCriada = -not (Test-Path $alvo)
New-Item -ItemType Directory -Force $alvo | Out-Null
$imgs | Copy-Item -Destination $alvo -Force
$lista = Get-ChildItem $alvo -Filter 'xpc-*.png' | Sort-Object Name
$hist = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers'
for ($i = 0; $i -lt [Math]::Min(5, $lista.Count); $i++) { Set-Reg $hist "BackgroundHistoryPath$i" $lista[$i].FullName 'String' }
Set-Reg $hist 'BackgroundType' 0
Set-Reg $k 'WallpaperStyle' '10' 'String'
Set-Reg $k 'TileWallpaper' '0' 'String'
Salvar
Add-Type -Namespace W -Name P -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int SystemParametersInfo(int a, int b, string c, int d);'
[void][W.P]::SystemParametersInfo(0x14, 0, $lista[0].FullName, 3)
# mesma imagem na tela de bloqueio (sem Spotlight)
$csp = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'
Set-Reg $csp 'LockScreenImagePath' $lista[0].FullName 'String'; Set-Reg $csp 'LockScreenImageUrl' $lista[0].FullName 'String'; Set-Reg $csp 'LockScreenImageStatus' 1
Salvar
Log "Papel de parede: $($lista[0].Name) aplicado; $($lista.Count) imagens em $alvo (as outras em Configuracoes > Personalizacao > Plano de fundo)"
