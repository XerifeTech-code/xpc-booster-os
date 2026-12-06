# Desfaz a Rodada 2 a partir de %ProgramData%\XPC Booster OS\backup-rodada2.json
$ErrorActionPreference = 'Continue'
$bkArq = (Join-Path $env:ProgramData 'XPC Booster OS\backup-rodada2.json')
if (-not (Test-Path $bkArq)) { 'Sem backup da rodada 2.'; exit 1 }
$bk = Get-Content $bkArq -Raw -Encoding UTF8 | ConvertFrom-Json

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
  $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.nome)"
  Set-ItemProperty $k Start $s.start
  if ($null -ne $s.delayed) { Set-ItemProperty $k DelayedAutostart $s.delayed }
  if ($s.rodando) { Start-Service $s.nome -ErrorAction SilentlyContinue }
  "Servico $($s.nome) start=$($s.start)"
}

foreach ($t in $bk.tarefas) {
  $pt = (Split-Path $t -Parent).TrimEnd('\') + '\'; $nm = Split-Path $t -Leaf
  Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue | Enable-ScheduledTask | Out-Null
  "Tarefa reativada: $t"
}

if ($bk.fsutil.disablelastaccess -match '=\s*(\d+)') { fsutil behavior set disablelastaccess $Matches[1] | Out-Null; "disablelastaccess = $($Matches[1])" }

if ($bk.start2 -and (Test-Path $bk.start2)) {
  $sm = "$env:LOCALAPPDATA\Packages\Microsoft.Windows.StartMenuExperienceHost_cw5n1h2txyewy\LocalState"
  Stop-Process -Name StartMenuExperienceHost -Force -ErrorAction SilentlyContinue
  Copy-Item $bk.start2 "$sm\start2.bin" -Force
  'Fixados do Iniciar restaurados'
}

if ($bk.apps.Count) { 'Apps removidos (reinstalar pela Microsoft Store): ' + ($bk.apps -join ', ') }
if ($bk.onedrive) { 'OneDrive foi desinstalado: reinstalar com  winget install Microsoft.OneDrive' }

Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
'Desfeito. Reinicie o PC.'
