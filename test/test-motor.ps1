# Testes estaticos do motor (nao aplica nada no PC).
$ErrorActionPreference = 'Stop'
$m = Join-Path (Split-Path $PSScriptRoot -Parent) 'motor'
$falhas = 0
function Falha($t) { "FALHA: $t"; $script:falhas++ }

foreach ($f in Get-ChildItem "$m\*.ps1") {
  $e = $null; [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$e)
  if ($e.Count) { Falha "$($f.Name) sintaxe: $($e[0].Message) linha $($e[0].Extent.StartLineNumber)" }
  if (([IO.File]::ReadAllBytes($f.FullName) | Where-Object { $_ -gt 127 }).Count) { Falha "$($f.Name) tem caractere nao-ASCII (PowerShell 5.1 le errado)" }
  $t = Get-Content $f.FullName -Raw
  if ($t -match 'XerifeOtimizacao|Xerife Ponte|PC Sonnet') { Falha "$($f.Name) ainda cita o PC de teste" }
  # trava: a versao portatil roda de dentro do TEMP; limpar o TEMP so com filtro de idade
  foreach ($l in ($t -split "`n") | Where-Object { $_ -match 'env:TEMP|Windows\\Temp' -and $_ -match 'Remove-Item\s' }) { if ($l -notmatch 'AddHours') { Falha "$($f.Name) limpa o TEMP sem filtro de idade: $($l.Trim())" } }
}
$exec = Get-Content "$m\executar.ps1" -Raw
$etapas = [regex]::Matches($exec, "n = '(\w+)'") | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -ne 'ponto' }
$semDesfazer = 'programas','registro'   # registro e so uma copia (nao muda nada no PC)
foreach ($e in $etapas) {
  if (-not (Test-Path "$m\$e.ps1")) { Falha "etapa $e sem script" }
  if ($e -notin $semDesfazer -and -not (Test-Path "$m\desfazer-$e.ps1")) { Falha "etapa $e sem desfazer" }
}
$desf = Get-Content "$m\desfazer-tudo.ps1" -Raw
foreach ($e in $etapas | Where-Object { $_ -notin $semDesfazer }) { if ($desf -notmatch "'$e'") { Falha "desfazer-tudo nao inclui $e" } }
# trava de seguranca: o filtro de apps nunca pode tirar o pacote de idioma nem o Instalador de Aplicativos (winget)
$r2 = Get-Content "$m\rodada2.ps1" -Raw
if ($r2 -notmatch 'LanguageExperiencePack') { Falha 'rodada2 pode remover o pacote de idioma' }
if ($r2 -notmatch "'Microsoft.DesktopAppInstaller'") { Falha 'rodada2 pode remover o winget' }
$r5 = Get-Content "$m\rodada5.ps1" -Raw
if ($r5 -notmatch 'LanguageExperiencePack') { Falha 'rodada5 pode remover o pacote de idioma' }
if ($r5 -match 'Browser\\\.InternetExplorer') { Falha 'rodada5 remove o modo IE' }
# trava: o motor roda de uma copia em ProgramData, entao o papel de parede precisa achar as imagens fora de ..\papeis
$papel = Get-Content "$m\papel.ps1" -Raw
$main = Get-Content (Join-Path (Split-Path $PSScriptRoot -Parent) 'main.js') -Raw
if ($papel -notmatch 'XPCOS_PAPEIS') { Falha 'papel.ps1 nao usa XPCOS_PAPEIS' }
if ($main -notmatch 'XPCOS_PAPEIS: PASTA_PAPEIS') { Falha 'main.js nao informa a pasta dos papeis ao motor' }
if ($main -notmatch "path.join\(PASTA_DADOS, 'papeis'\)") { Falha 'main.js nao copia os papeis junto com o motor' }
# modo avancado: todo grupo do secoes.json tem o seu Pular no motor, e as opcoes de manter estao ligadas aos scripts
$sec = Get-Content "$m\secoes.json" -Raw | ConvertFrom-Json
$rod = (Get-ChildItem "$m\rodada*.ps1" | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"
foreach ($s in $sec) { if ($rod -notmatch [regex]::Escape("if (-not (Pular '$($s.id)')) {")) { Falha "grupo $($s.id) sem Pular" } }
foreach ($k in 'manterXbox','manterOneDrive','manterOutlookTeams','manterRede') { if ($rod -notmatch ('\$op\.' + $k)) { Falha "rodadas nao usam $k" } }
if (([regex]::Matches($rod, 'if \(Protegido \$nome\) \{ return \}')).Count -ne 6) { Falha 'Set-Svc sem a protecao de servicos em alguma rodada' }
# vigia e previa (somente leitura) rodam
$o = Join-Path $env:TEMP 'xpcos-teste-op.json'; '{"manterLoja":true,"pular":["rodada3.8"]}' | Set-Content $o
$p = & powershell -NoProfile -ExecutionPolicy Bypass -File "$m\previa.ps1" -Opcoes $o | Select-Object -Last 1 | ConvertFrom-Json
if ($null -eq $p.servicos -or $null -eq $p.espacoGB) { Falha 'previa.ps1 nao devolveu JSON' }
$md = & powershell -NoProfile -ExecutionPolicy Bypass -File "$m\medir.ps1" | Select-Object -Last 1 | ConvertFrom-Json
if (-not $md.processos -or -not $md.ramTotalGB) { Falha 'medir.ps1 nao devolveu medidas' }
# info.ps1 devolve JSON valido (somente leitura)
$j = & powershell -NoProfile -ExecutionPolicy Bypass -File "$m\info.ps1" | Select-Object -Last 1 | ConvertFrom-Json
if (-not $j.build) { Falha 'info.ps1 nao devolveu build' }
if ($falhas) { "$falhas falha(s)"; exit 1 } else { "motor ok: $((Get-ChildItem "$m\*.ps1").Count) scripts, etapas: $($etapas -join ', ')" }
