# Desfaz a Rodada 3 a partir de %ProgramData%\XPC Booster OS\backup-rodada3.json
$ErrorActionPreference = 'Continue'
$bkArq = (Join-Path $env:ProgramData 'XPC Booster OS\backup-rodada3.json')
if (-not (Test-Path $bkArq)) { 'Sem backup da rodada 3.'; exit 1 }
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
  Set-ItemProperty $k Start $s.start
  if ($null -ne $s.delayed) { Set-ItemProperty $k DelayedAutostart $s.delayed }
  if ($s.rodando) { Start-Service $s.nome -ErrorAction SilentlyContinue }
}
"Servicos restaurados ($(@($bk.svc).Count))"

foreach ($t in $bk.tarefas) {
  $pt = (Split-Path $t -Parent).TrimEnd('\') + '\'; $nm = Split-Path $t -Leaf
  Get-ScheduledTask -TaskPath $pt -TaskName $nm -ErrorAction SilentlyContinue | Enable-ScheduledTask -ErrorAction SilentlyContinue | Out-Null
  if ($t -like '*Compatibility Appraiser') { schtasks /Change /TN $t /Enable 2>$null | Out-Null }
}
"Tarefas reativadas ($(@($bk.tarefas).Count))"

if ($x.planoAnterior) { powercfg /setactive $x.planoAnterior; "Plano de energia: $($x.planoAnterior)" }
if ($x.planoCriado) { powercfg -delete $x.planoCriado 2>$null; 'Plano XPC Supremo removido' }

if ($x.paginacao) {
  $cs = Get-CimInstance Win32_ComputerSystem
  if ($x.paginacao.auto) { Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $true } | Out-Null; 'Paginacao automatica' }
  else { foreach ($a in $x.paginacao.arquivos) { $pf = Get-CimInstance Win32_PageFileSetting | Where-Object Name -eq $a.nome; if ($pf) { Set-CimInstance -InputObject $pf -Property @{ InitialSize = [uint32]$a.ini; MaximumSize = [uint32]$a.max } | Out-Null } } }
}
if ($x.prelaunch) { Enable-MMAgent -ApplicationPreLaunch; 'Pre-lancamento religado' }
if ($x.reservado -match 'Enabled|Habilitad') { Dism.exe /Online /Set-ReservedStorageState /State:Enabled /Quiet | Out-Null; 'Armazenamento reservado religado' }
if ($null -ne $x.n83sistema) { fsutil 8dot3name set $x.n83sistema | Out-Null; "8dot3 = $($x.n83sistema)" }
if ($x.indexC) { $v = Get-CimInstance Win32_Volume -Filter "DriveLetter='C:'"; Set-CimInstance -InputObject $v -Property @{ IndexingEnabled = $true } | Out-Null; 'Indexacao do C: religada' }
foreach ($n in $x.netbios) { if ($null -ne $n.valor) { Set-ItemProperty $n.path NetbiosOptions $n.valor } }
if ($x.smb1 -eq 'Enabled') { Enable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart | Out-Null }
foreach ($n in $x.nicPower) { Enable-NetAdapterPowerManagement -Name $n -NoRestart -ErrorAction SilentlyContinue; "Economia de energia religada: $n" }
if ($x.bcdTimeout) { bcdedit /timeout $x.bcdTimeout | Out-Null; "Boot timeout = $($x.bcdTimeout)" }
if ($x.compactos -and -not (($x.compactos -match 'estado compacto|Compact state') -and ($x.compactos -notmatch 'n.o est|not in'))) { 'Descompactando o Windows (demora)...'; compact /compactos:never | Out-Null }

Rename-Item $bkArq ($bkArq + '.desfeito-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
'Desfeito. Reinicie o PC.'
