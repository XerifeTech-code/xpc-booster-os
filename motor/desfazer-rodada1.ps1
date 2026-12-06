# Desfaz a Rodada 1 a partir de %ProgramData%\XPC Booster OS\backup-rodada1.json
$ErrorActionPreference = 'Continue'
$bkArq = (Join-Path $env:ProgramData 'XPC Booster OS\backup-rodada1.json')
if (-not (Test-Path $bkArq)) { 'Sem backup da rodada 1.'; exit 1 }
$bk = Get-Content $bkArq -Raw -Encoding UTF8 | ConvertFrom-Json

if ($bk.plano) { powercfg /setactive $bk.plano; "Plano de energia: $($bk.plano)" }

# registro na ordem inversa (o primeiro backup de cada valor e o original)
$regs = @($bk.reg); [array]::Reverse($regs)
foreach ($r in $regs) {
  if ($r.existe) {
    $v = $r.valor
    if ($r.tipo -eq 'Binary') { $v = [byte[]]@($r.valor) }
    New-ItemProperty -Path $r.path -Name $r.name -Value $v -PropertyType $r.tipo -Force | Out-Null
  } else { Remove-ItemProperty -Path $r.path -Name $r.name -ErrorAction SilentlyContinue }
}
"Registro restaurado ($($regs.Count) valores)"

foreach ($s in $bk.svc) {
  Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.nome)" Start $s.start
  if ($s.rodando) { Start-Service $s.nome -ErrorAction SilentlyContinue }
  "Servico $($s.nome) start=$($s.start)"
}

foreach ($x in $bk.run) {
  if ($x.tarefa) { Get-ScheduledTask -TaskName $x.tarefa -ErrorAction SilentlyContinue | Enable-ScheduledTask | Out-Null; "Tarefa reativada: $($x.tarefa)" }
  else { New-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name $x.nome -Value $x.valor -PropertyType String -Force | Out-Null; "Inicializacao restaurada: $($x.nome)" }
}

if ($bk.defender) { Set-MpPreference -ScanAvgCPULoadFactor $bk.defender.ScanAvgCPULoadFactor -EnableLowCpuPriority $bk.defender.EnableLowCpuPriority; 'Defender restaurado' }

if ($bk.apps.Count) { 'Apps removidos (reinstalar pela Microsoft Store se quiser): ' + ($bk.apps -join ', ') }

Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
'Desfeito. Reinicie o PC.'
