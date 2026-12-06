# Desfaz a Rodada 5b a partir de %ProgramData%\XPC Booster OS\backup-rodada5b.json (rodar como administrador)
$ErrorActionPreference = 'Continue'
$bkArq = (Join-Path $env:ProgramData 'XPC Booster OS\backup-rodada5b.json')
if (-not (Test-Path $bkArq)) { 'Sem backup da rodada 5b.'; exit 1 }
$bk = Get-Content $bkArq -Raw -Encoding UTF8 | ConvertFrom-Json
$x = $bk.extra

$regs = @($bk.reg); [array]::Reverse($regs)
foreach ($r in $regs) {
  if ($r.existe) { $v = $r.valor; if ($r.tipo -eq 'Binary') { $v = [byte[]]@($r.valor) }
    if (-not (Test-Path $r.path)) { New-Item -Path $r.path -Force | Out-Null }
    New-ItemProperty -Path $r.path -Name $r.name -Value $v -PropertyType $r.tipo -Force | Out-Null }
  else { Remove-ItemProperty -Path $r.path -Name $r.name -ErrorAction SilentlyContinue }
}
"Registro restaurado ($($regs.Count) valores)"
foreach ($k in $bk.chaves) { Remove-Item $k -Recurse -Force -ErrorAction SilentlyContinue; "Chave removida: $k" }

foreach ($s in $bk.svc) {
  $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.nome)"
  Set-ItemProperty $k Start $s.start -ErrorAction SilentlyContinue
  if ($null -ne $s.delayed) { Set-ItemProperty $k DelayedAutostart $s.delayed -ErrorAction SilentlyContinue }
  if ($s.rodando) { Start-Service $s.nome -ErrorAction SilentlyContinue }
}
"Servicos restaurados ($(@($bk.svc).Count))"

foreach ($t in $bk.tarefas) {
  $pt = (Split-Path $t -Parent).TrimEnd('\') + '\'; $nm = Split-Path $t -Leaf
  Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue | Enable-ScheduledTask -ErrorAction SilentlyContinue | Out-Null
}
"Tarefas reativadas ($(@($bk.tarefas).Count))"

foreach ($c in $bk.capacidades) { Add-WindowsCapability -Online -Name $c -ErrorAction SilentlyContinue | Out-Null; "Capacidade reinstalada (precisa de internet): $c" }
if ($x.plano) {
  $pow = (Join-Path $env:ProgramData 'XPC Booster OS\plano-antes-r5.pow')
  if (Test-Path $pow) { powercfg /setactive SCHEME_MIN | Out-Null; powercfg /delete $x.plano | Out-Null; powercfg /import $pow $x.plano | Out-Null; powercfg /setactive $x.plano | Out-Null; 'Plano de energia restaurado' }
}
if ($x.hiberfil) { powercfg /h on | Out-Null; 'Hibernacao religada' }
if ($x.fsutil) { fsutil behavior set memoryusage $x.fsutil.memoryusage | Out-Null; fsutil behavior set mftzone $x.fsutil.mftzone | Out-Null; fsutil 8dot3name set C: 0 | Out-Null; 'NTFS restaurado' }
if ($x.pageCombining) { Enable-MMAgent -PageCombining -ErrorAction SilentlyContinue; 'Page combining religado' }
if ($x.quietboot) { bcdedit /deletevalue '{current}' quietboot | Out-Null; 'quietboot removido' }
if ($bk.apps) { 'Apps removidos (reinstalar pela Loja se quiser): ' + ($bk.apps -join ', ') }
if ($x.copilot) { 'Copilot desinstalado (reinstalar pela Loja se quiser)' }
'Dispositivos fantasma removidos voltam sozinhos quando conectados de novo.'

Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
'Desfeito. Reinicie o PC.'

