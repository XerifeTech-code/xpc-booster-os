# Etapa: instala os programas escolhidos pelo winget (sem desfazer: ficam como programas normais do PC).
. "$PSScriptRoot\comum.ps1" 'programas'
$ids = @($op.programas)
if (-not $ids) { Log 'Nenhum programa escolhido.'; exit 0 }
$wg = Get-Command winget -ErrorAction SilentlyContinue
if (-not $wg) {
  Log 'winget nao encontrado: registrando o Instalador de Aplicativos...'
  Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction SilentlyContinue
  $wg = Get-Command winget -ErrorAction SilentlyContinue
  if (-not $wg) { $c = Get-ChildItem "$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe" -ErrorAction SilentlyContinue | Select-Object -Last 1; if ($c) { $wg = $c } }
}
if (-not $wg) { Log 'ERRO: winget indisponivel neste Windows. Instale o "Instalador de Aplicativos" e tente de novo.'; exit 2 }
$exe = if ($wg.Source) { $wg.Source } else { $wg.FullName }
& $exe source update --disable-interactivity 2>&1 | Out-Null
$i = 0
foreach ($id in $ids) {
  $i++
  Log "[$i/$($ids.Count)] Instalando $id ..."
  $saida = & $exe install --id $id -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1
  $cod = $LASTEXITCODE
  if ($cod -eq 0) { Log "  $id instalado" }
  elseif ($cod -eq -1978335189 -or ($saida -join ' ') -match 'already installed|ja est. instalado|No available upgrade|Nenhuma atualiza') { Log "  $id ja estava instalado" }
  else { Log ("  $id FALHOU (codigo $cod): " + ((($saida | Select-Object -Last 2) -join ' ') -replace '\s+', ' ')) }
}
