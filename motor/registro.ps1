# Etapa: copia extra das partes do registro que a otimizacao altera (alem do ponto de restauracao).
# Fica em %ProgramData%\XPC Booster OS\registro-original.zip. So a primeira copia e guardada (a original).
$ErrorActionPreference = 'Continue'
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$zip = Join-Path $pasta 'registro-original.zip'
if (Test-Path -LiteralPath $zip) { "Copia do registro original ja existe: $zip"; exit 1 }
$tmp = Join-Path $pasta ('registro-' + (Get-Date -f 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force $tmp | Out-Null
$chaves = 'HKLM\SYSTEM\CurrentControlSet\Services',
  'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager',
  'HKLM\SYSTEM\CurrentControlSet\Control\Power',
  'HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl',
  'HKLM\SOFTWARE\Policies',
  'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies',
  'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer',
  'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia',
  'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
  'HKLM\SOFTWARE\Microsoft\WindowsUpdate',
  'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP',
  'HKCU\Software\Policies',
  'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer',
  'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager',
  'HKCU\Software\Microsoft\Windows\CurrentVersion\Search',
  'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes',
  'HKCU\Software\Microsoft\Windows\CurrentVersion\Run',
  'HKCU\Software\Microsoft\GameBar',
  'HKCU\System\GameConfigStore',
  'HKCU\Control Panel'
$n = 0; $ok = 0
foreach ($c in $chaves) {
  $n++
  $arq = Join-Path $tmp (('{0:D2}-' -f $n) + ($c -replace '[\\ ]', '_') + '.reg')
  & reg.exe export $c $arq /y 2>&1 | Out-Null
  if ($LASTEXITCODE -eq 0) { $ok++ } else { "  (chave nao existe neste PC: $c)" }
}
@"
Copia do registro feita pelo XPC Booster OS em $(Get-Date -f 'dd/MM/yyyy HH:mm') antes de otimizar.
Para voltar uma parte: de dois cliques no arquivo .reg dela (ou: reg import arquivo.reg) e reinicie o PC.
O mais simples continua sendo o botao "Desfazer tudo" do programa ou o ponto de restauracao.
"@ | Out-File (Join-Path $tmp 'LEIA-ME.txt') -Encoding utf8
Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -Force
Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
"Copia do registro: $ok de $($chaves.Count) partes salvas em $zip ($([math]::Round((Get-Item $zip).Length / 1MB, 1)) MB)"
