# Le o PC (somente leitura) e devolve JSON para a tela "Seu PC".
$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$disco = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq ((Get-Partition -DriveLetter C | Get-Disk).Number) } | Select-Object -First 1
$mp = Get-MpComputerStatus
$pasta = Join-Path $env:ProgramData 'XPC Booster OS'
$bks = @(Get-ChildItem $pasta -Filter 'backup-*.json' -ErrorAction SilentlyContinue | ForEach-Object { $_.BaseName -replace '^backup-', '' })
$ultimo = Get-ChildItem $pasta -Filter 'backup-*.json' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
[ordered]@{
  windows = $os.Caption
  build = [int]$cv.CurrentBuild
  ubr = [int]$cv.UBR
  versao = $cv.DisplayVersion
  edicao = $cv.EditionID
  cpu = ($cpu.Name -replace '\s+', ' ').Trim()
  nucleos = [int]$cpu.NumberOfCores
  threads = [int]$cpu.NumberOfLogicalProcessors
  ramGB = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
  ramLivreGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
  disco = if ($disco) { "$($disco.MediaType) $($disco.BusType) $([math]::Round($disco.Size/1GB)) GB" } else { '' }
  ssd = [bool]($disco.MediaType -eq 'SSD')
  cLivreGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
  bateria = [bool](Get-CimInstance Win32_Battery)
  processos = (Get-Process).Count
  servicos = (Get-Service | Where-Object Status -eq Running).Count
  defenderPresente = [bool]$mp
  tamper = [bool]$mp.IsTamperProtected
  tempoReal = [bool]$mp.RealTimeProtectionEnabled
  winget = [bool](Get-Command winget)
  lojaPresente = [bool](Get-AppxPackage -Name Microsoft.WindowsStore)
  edgePresente = (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")
  aplicadas = $bks
  aplicadoEm = if ($ultimo) { $ultimo.LastWriteTime.ToString('dd/MM/yyyy HH:mm') } else { '' }
} | ConvertTo-Json -Compress
