# Etapa: papeis de parede XPC Booster OS (6 imagens 4K). Uma aplicada, as outras no seletor do Windows.
. "$PSScriptRoot\comum.ps1" 'papel'
if (Test-Path $bkArq) { Log 'Papel de parede ja aplicado.'; exit 1 }
$origem = Join-Path (Split-Path $PSScriptRoot -Parent) 'papeis'
$alvo = 'C:\Windows\Web\Wallpaper\XPC Booster'
$imgs = Get-ChildItem $origem -Filter 'xpc-*.png' -ErrorAction SilentlyContinue | Sort-Object Name
if (-not $imgs) { Log "ERRO: imagens nao encontradas em $origem"; exit 2 }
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
Log "Papel de parede: $($lista[0].Name) aplicado; $($lista.Count) imagens em $alvo (as outras em Configuracoes > Personalizacao > Plano de fundo)"
