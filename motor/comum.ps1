# Base das etapas novas do XPC Booster OS (dot-source: . "$PSScriptRoot\comum.ps1" 'nome')
param([string]$Nome)
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
New-Item -ItemType Directory -Force $pasta | Out-Null
$op = $null
if ($env:XPCOS_OPCOES -and (Test-Path -LiteralPath $env:XPCOS_OPCOES)) { $op = Get-Content -LiteralPath $env:XPCOS_OPCOES -Raw -Encoding UTF8 | ConvertFrom-Json }
$logArq = Join-Path $pasta "$Nome.log"
$bkArq = Join-Path $pasta "backup-$Nome.json"
function Log($m) { $l = "[{0}] {1}" -f (Get-Date -f 'HH:mm:ss'), $m; $l; $l | Out-File $logArq -Append -Encoding utf8 }
$bk = [ordered]@{ data = (Get-Date).ToString('s'); reg = @(); svc = @(); tarefas = @(); chaves = @(); extra = [ordered]@{} }
function Salvar { $script:bk | ConvertTo-Json -Depth 6 | Out-File $bkArq -Encoding utf8 }
function Set-Reg($path, $name, $value, $type = 'DWord') {
  $existe = $false; $antigo = $null; $tipoAntigo = $null
  if (Test-Path $path) {
    $p = Get-ItemProperty $path -Name $name -ErrorAction SilentlyContinue
    if ($null -ne $p) { $existe = $true; $antigo = $p.$name; $tipoAntigo = (Get-Item $path).GetValueKind($name).ToString() }
  } else { New-Item -Path $path -Force | Out-Null }
  $script:bk.reg += [ordered]@{ path = $path; name = $name; existe = $existe; valor = $antigo; tipo = $tipoAntigo }
  New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force -ErrorAction SilentlyContinue | Out-Null
  if (-not $?) { Log "  AVISO: nao gravou $path\$name" }
}
function Restaurar-Backup($arq) {
  # desfaz registro/chaves de um backup no formato acima
  $b = Get-Content $arq -Raw -Encoding UTF8 | ConvertFrom-Json
  $regs = @($b.reg); [array]::Reverse($regs)
  foreach ($r in $regs) {
    if ($r.existe) { if (-not (Test-Path $r.path)) { New-Item $r.path -Force | Out-Null }
      $v = $r.valor; if ($r.tipo -eq 'Binary') { $v = [byte[]]@($r.valor) }
      New-ItemProperty -Path $r.path -Name $r.name -Value $v -PropertyType $r.tipo -Force | Out-Null }
    else { Remove-ItemProperty -Path $r.path -Name $r.name -ErrorAction SilentlyContinue }
  }
  foreach ($k in $b.chaves) { Remove-Item $k -Recurse -Force -ErrorAction SilentlyContinue }
  Write-Host "Registro restaurado ($($regs.Count) valores)"
  return $b
}
