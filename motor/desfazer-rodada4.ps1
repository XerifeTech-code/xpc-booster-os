# Desfaz a Rodada 4 a partir de %ProgramData%\XPC Booster OS\backup-rodada4.json
$ErrorActionPreference = 'Continue'
$bkArq = (Join-Path $env:ProgramData 'XPC Booster OS\backup-rodada4.json')
if (-not (Test-Path $bkArq)) { 'Sem backup da rodada 4.'; exit 1 }
$bk = Get-Content $bkArq -Raw -Encoding UTF8 | ConvertFrom-Json
$x = $bk.extra

$regs = @($bk.reg); [array]::Reverse($regs)
foreach ($r in $regs) {
  if ($r.existe) { $v = $r.valor; if ($r.tipo -eq 'Binary') { $v = [byte[]]@($r.valor) }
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
foreach ($f in $bk.recursos) { Enable-WindowsOptionalFeature -Online -FeatureName $f -NoRestart -ErrorAction SilentlyContinue | Out-Null; "Recurso religado: $f" }

if ($x.bootux -eq $false) { bcdedit /set '{current}' bootuxdisabled off | Out-Null; 'Animacao de boot restaurada' }
if ($x.animacoesCliente) {
  Add-Type -Namespace X -Name S -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint b, IntPtr c, uint d);'
  [X.S]::SystemParametersInfo(0x1043, 0, [IntPtr]1, 3) | Out-Null; 'Animacoes do Windows religadas'
}
if ($x.defender) { $d = $x.defender; Set-MpPreference -ScanScheduleDay $d.ScanScheduleDay -ScanParameters $d.ScanParameters -ScanOnlyIfIdleEnabled $d.ScanOnlyIfIdleEnabled -DisableArchiveScanning $d.DisableArchiveScanning; 'Defender restaurado' }
foreach ($n in $x.nic) {
  if ($n.magic) { Set-NetAdapterPowerManagement -Name $n.nome -WakeOnMagicPacket $n.magic -WakeOnPattern $n.pattern -NoRestart -ErrorAction SilentlyContinue }
  foreach ($p in $n.props) { Set-NetAdapterAdvancedProperty -Name $n.nome -DisplayName $p.prop -DisplayValue $p.valor -NoRestart -ErrorAction SilentlyContinue }
  "Placa $($n.nome) restaurada"
}
if ($x.impressoras) { 'Impressoras virtuais removidas (readicionar em Configuracoes > Impressoras): ' + ($x.impressoras -join ', ') }
if ($x.driversApagados) { 'Drivers antigos apagados (nao voltam; o Windows Update reinstala se precisar): ' + ($x.driversApagados -join '; ') }
'ResetBase, limpezas e caches nao tem desfazer.'

Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
'Desfeito. Reinicie o PC.'
