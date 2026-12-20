# Etapa: instala os programas escolhidos pelo winget (sem desfazer: ficam como programas normais do PC).
. "$PSScriptRoot\comum.ps1" 'programas'
$ids = @(if ($op.instalar) { $op.instalar } else { $op.programas })
if (-not $ids) { Log 'Nenhum programa escolhido.'; exit 0 }
# Ferramentas gratis da Xerife Tech: baixadas da pagina oficial (GitHub) e conferidas pelo SHA-256 quando publicado
$xerife = @{
  'xerife:xpc-booster' = @{ nome = 'XPC Booster'; url = 'https://github.com/XerifeTech-code/xpc-booster/releases/latest/download/XPC-Booster-Instalador.exe'; args = '/S' }
  'xerife:zeus' = @{ nome = 'Assistente Zeus'; url = 'https://github.com/XerifeTech-code/assistente-zeus/releases/latest/download/Assistente-Zeus-Instalador.exe'; args = '/S' }
  'xerife:enhancer' = @{ nome = 'Enhancer WinOS'; url = 'https://github.com/XerifeTech-code/enhancer-winos/releases/latest/download/Enhancer-WinOS-Instalador.exe'; args = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-' }
}
$daXerife = @($ids | Where-Object { $_ -like 'xerife:*' })
$ids = @($ids | Where-Object { $_ -notlike 'xerife:*' })
$n = 0
foreach ($x in $daXerife) {
  $n++; $p = $xerife[$x]; if (-not $p) { continue }
  Log "[x$n/$($daXerife.Count)] Baixando $($p.nome) (Xerife Tech) ..."
  $arq = Join-Path $env:ProgramData ('XPC Booster OS\' + ($x -replace ':', '-') + '.exe')
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $p.url -OutFile $arq -UseBasicParsing -ErrorAction Stop
    $hash = $null; try { $hash = ((Invoke-WebRequest -Uri ($p.url + '.sha256') -UseBasicParsing -ErrorAction Stop).Content.ToString().Trim() -split '\s+')[0] } catch {}
    if ($hash -and $hash -match '^[0-9a-fA-F]{64}$' -and (Get-FileHash $arq -Algorithm SHA256).Hash -ne $hash.ToUpper()) { Log "  $($p.nome) FALHOU: o arquivo baixado nao confere com o oficial"; continue }
    $pr = Start-Process -FilePath $arq -ArgumentList $p.args -Wait -PassThru
    Log ("  $($p.nome) " + $(if ($pr.ExitCode -eq 0) { 'instalado' } else { "terminou com codigo $($pr.ExitCode)" }))
  } catch { Log "  $($p.nome) FALHOU: $($_.Exception.Message)" }
  Remove-Item -LiteralPath $arq -Force -ErrorAction SilentlyContinue
}
if (-not $ids) { exit 0 }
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
