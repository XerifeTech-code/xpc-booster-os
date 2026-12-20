# Gera programa\motor\ a partir dos scripts testados no PC Sonnet (pc-sonnet\rodada*.ps1).
# Rodar de novo sempre que uma rodada mudar. Cada troca precisa achar o trecho EXATAMENTE 1 vez.
$ErrorActionPreference = 'Stop'
$orig = Split-Path $PSScriptRoot -Parent
$dest = Join-Path $PSScriptRoot 'motor'
New-Item -ItemType Directory -Force $dest | Out-Null

$cabOp = @'
$op = Get-Content -LiteralPath $env:XPCOS_OPCOES -Raw -Encoding UTF8 | ConvertFrom-Json
# modo avancado: grupos desmarcados pela pessoa ficam em $op.pular
function Pular($s) { if ($op -and $op.pular -and (@($op.pular) -contains $s)) { Log "  (grupo $s pulado: desmarcado no modo avancado)"; return $true }; return $false }
# apps que a pessoa pediu para manter (Xbox, Outlook/Teams, OneDrive)
function Extras-Manter {
  $x = @()
  if ($op.manterXbox) { $x += 'Microsoft.GamingApp','Microsoft.XboxGamingOverlay','Microsoft.XboxGameOverlay','Microsoft.XboxIdentityProvider','Microsoft.XboxSpeechToTextOverlay','Microsoft.Xbox.TCUI','Microsoft.XboxApp' }
  if ($op.manterOutlookTeams) { $x += 'Microsoft.OutlookForWindows','MSTeams','MicrosoftTeams','Microsoft.Todos' }
  if ($op.manterOneDrive) { $x += 'Microsoft.OneDriveSync' }
  $x
}
# servicos que ficam como estao por causa das opcoes (rede de escritorio, Xbox)
function Protegido($nome) {
  if ($op.manterRede -and $nome -in 'LanmanServer','LanmanWorkstation','lmhosts','FDResPub','fdPHost','SSDPSRV','upnphost','NetBT','Browser') { Log "  $nome mantido (compartilhamento de rede)"; return $true }
  if ($op.manterXbox -and $nome -match '^(Xbl|Xbox)') { return $true }
  return $false
}
'@
# Cabecalho de cada grupo de ajustes (vira 1 caixa no modo avancado) e linhas que encerram um grupo
$cabecalhos = @{
  rodada1 = '^# (\d+)\. [A-Z]'
  rodada2 = '^# -{5,} ([A-Z])\. '
  rodada3 = '^# ={5,} (\d+|[A-Z]+)'
  rodada4 = '^# ={5,} (\d+|[A-Z]+)'
  rodada5 = '^# -{5,} Grupo (\d+)'
  rodada5b = '^# (Servicos que|Processos que|Tarefas com)'
}
$fimGrupo = '^(Salvar\b|\$bk \| ConvertTo-Json|Log "Backup salvo|Stop-Process -Name explorer|Medir |Log ''=== RODADA|# grava backup)'
$secoes = [Collections.ArrayList]@()
function Envolver([string]$t, [string]$e) {
  $linhas = $t -split "`r`n"
  $out = [Collections.Generic.List[string]]::new()
  $aberto = $false; $n5b = 0; $atual = $null
  $fechar = {
    # fecha antes das linhas em branco finais
    $brancas = 0; while ($out.Count -and $out[$out.Count - 1].Trim() -eq '') { $out.RemoveAt($out.Count - 1); $brancas++ }
    $out.Add('}'); for ($k = 0; $k -lt $brancas; $k++) { $out.Add('') }
  }
  foreach ($l in $linhas) {
    $m = [regex]::Match($l, $cabecalhos[$e])
    if ($m.Success) {
      if ($aberto) { & $fechar }
      if ($e -eq 'rodada5b') { $n5b++; $tok = "$n5b" } else { $tok = $m.Groups[1].Value.ToLower() }
      $id = "$e.$tok"
      $titulo = ($l -replace '^#\s*[-=]*\s*', '' -replace '\s*[-=]*\s*$', '').Trim()
      $atual = [ordered]@{ id = $id; etapa = $e; titulo = $titulo; itens = @(); ajustes = 0 }
      [void]$secoes.Add($atual)
      $out.Add($l); $out.Add("if (-not (Pular '$id')) {"); $aberto = $true; continue
    }
    if ($aberto -and $l -match $fimGrupo) { & $fechar; $aberto = $false; $atual = $null }
    if ($atual) {
      $mi = [regex]::Match($l, "Log [`"']\s*(.+?)[`"']\s*\}?\s*$")
      if ($mi.Success -and $mi.Groups[1].Value -match '\[') { $atual.itens += ($mi.Groups[1].Value -replace '^\d+\.\s*', '') }
      if ($l -match '\b(Set-Reg|Set-Svc|Forca-Svc|Desliga-Tarefa|Desliga-Pasta|Del-Reg|Remove-AppxPackage|powercfg|bcdedit|fsutil|Disable-WindowsOptionalFeature|Remove-WindowsCapability)\b') { $atual.ajustes++ }
    }
    $out.Add($l)
  }
  if ($aberto) { & $fechar }
  return ($out -join "`r`n")
}
function EnvolverLinha([string]$t, [string]$inicio, [string]$cond, [string]$arq) {
  $m = [regex]::Matches($t, '(?m)^' + [regex]::Escape($inicio) + '[^\r\n]*')
  if ($m.Count -ne 1) { throw "$arq : linha encontrada $($m.Count) vezes: $inicio" }
  return $t.Replace($m[0].Value, "if ($cond) { " + $m[0].Value + ' }')
}
$pastaNova = '$pasta = Join-Path $env:ProgramData ''XPC Booster OS'''

function Troca([string]$t, [string]$velho, [string]$novo, [string]$arq) {
  $n = ([regex]::Matches($t, [regex]::Escape($velho))).Count
  if ($n -ne 1) { throw "$arq : trecho encontrado $n vezes: $($velho.Substring(0, [Math]::Min(70, $velho.Length)))" }
  return $t.Replace($velho, $novo)
}
function TrocaRegex([string]$t, [string]$padrao, [string]$novo, [string]$arq) {
  $m = [regex]::Matches($t, $padrao, 'Singleline')
  if ($m.Count -ne 1) { throw "$arq : padrao encontrado $($m.Count) vezes: $padrao" }
  return [regex]::Replace($t, $padrao, $novo.Replace('$', '$$'), 'Singleline')
}

$etapas = 'rodada1','rodada2','rodada3','rodada4','rodada5','rodada5b'
foreach ($e in $etapas) {
  $t = [IO.File]::ReadAllText((Join-Path $orig "$e.ps1"))
  $t = Troca $t '$pasta = ''C:\XerifeOtimizacao''' ($pastaNova + "`r`n" + $cabOp.Trim()) $e
  $t = $t -replace "\r?\n", "`r`n"
  switch ($e) {
    'rodada1' {
      $t = Troca $t "if (`$p.Name -eq 'OneDrive' -or" "if ((`$p.Name -eq 'OneDrive' -and -not `$op.manterOneDrive) -or" $e
      $t = EnvolverLinha $t "Get-ScheduledTask -TaskName 'OneDrive Startup Task*'" '-not $op.manterOneDrive' $e
      $t = Troca $t "Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0" "if (-not `$op.manterXbox) {`r`nSet-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0" $e
      $t = Troca $t "Log '5. Game DVR desligado'" "Log '5. Game DVR desligado'`r`n} else { Log '5. Game DVR e Game Bar mantidos (Xbox)' }" $e
      $t = Troca $t "Log '6. Apps de fabrica:'" "`$remover = @(`$remover | Where-Object { `$_ -notin (Extras-Manter) })`r`nLog '6. Apps de fabrica:'" $e
    }
    'rodada2' {
      $t = Troca $t '# OneDrive (programa)' "if (-not `$op.manterOneDrive) {`r`n# OneDrive (programa)" $e
      $t = Troca $t "Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1" "Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1`r`n} else { Log '  OneDrive mantido' }" $e
      # Loja e apps basicos conforme as opcoes; pacote de idioma nunca sai
      $t = Troca $t "  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'" ("  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'`r`n" +
        "if (-not `$op.manterLoja) { `$manter = @(`$manter | Where-Object { `$_ -notin 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp' }) }`r`n" +
        "if (`$op.manterBasicos) { `$manter += 'Microsoft.WindowsCalculator','Microsoft.WindowsNotepad','Microsoft.Paint','Microsoft.ScreenSketch','Microsoft.Windows.Photos','Microsoft.WindowsTerminal' }`r`n" +
        "`$manter += Extras-Manter") $e
      $t = Troca $t '-and $manter -notcontains $_.Name }' '-and $manter -notcontains $_.Name -and $_.Name -notlike ''Microsoft.LanguageExperiencePack*'' }' $e
      $t = Troca $t 'Where-Object { $manter -notcontains $_.DisplayName }' 'Where-Object { $manter -notcontains $_.DisplayName -and $_.DisplayName -notlike ''Microsoft.LanguageExperiencePack*'' }' $e
      $t = Troca $t "Set-Reg 'HKCU:\Control Panel\Keyboard' 'PrintScreenKeyForSnippingEnabled' 0" "if (-not `$op.manterBasicos) { Set-Reg 'HKCU:\Control Panel\Keyboard' 'PrintScreenKeyForSnippingEnabled' 0 }" $e
    }
    'rodada3' {
      # identidade so com as opcoes; CompactOS foi descartado
      $t = TrocaRegex $t '# ================= 10\. IDENTIDADE XPC BOOSTER OS =================(.*?)Log ''  \[19\]\[141\] tela de bloqueio com o papel XPC Booster \(sem Spotlight\)''\r\n\}' (
        "# ================= 10. IDENTIDADE XPC BOOSTER OS =================`r`nLog '10. Identidade:'`r`n`$papel = Get-ChildItem 'C:\Windows\Web\Wallpaper\XPC Booster' -Filter 'xpc-1-*.png' -ErrorAction SilentlyContinue | Select-Object -First 1`r`nif (`$papel -and `$op.papelParede) {`r`n  `$csp = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\PersonalizationCSP'`r`n  Set-Reg `$csp 'LockScreenImagePath' `$papel.FullName 'String'; Set-Reg `$csp 'LockScreenImageUrl' `$papel.FullName 'String'; Set-Reg `$csp 'LockScreenImageStatus' 1`r`n  Log '  [19][141] tela de bloqueio com o papel XPC Booster (sem Spotlight)'`r`n}`r`nif (`$op.identidade) {") $e
      $t = Troca $t "Log '  [144] cor de destaque ciano'`r`nSalvar" "Log '  [144] cor de destaque ciano'`r`n}`r`nSalvar" $e
      $t = TrocaRegex $t '# ================= 11\. COMPACTOS.*?Log ''  \[99\] CompactOS nao necessario/ja ativo'' \}\r\n' '' $e
      $t = EnvolverLinha $t "foreach (`$v in 'XblAuthManager','XblGameSave','XboxNetApiSvc','XboxGipSvc')" '-not $op.manterXbox' $e
      $t = EnvolverLinha $t "Set-Reg 'HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}'" '-not $op.manterOneDrive' $e
    }
    'rodada4' {
      $t = TrocaRegex $t '# \[390\] ponto de restauracao.*?\r\n\r\n' '' $e
      $t = Troca $t 'if ($win11) {' 'if ($win11 -and $op.menuClassico) {' $e
      $t = Troca $t "Log '21. Limpeza de componentes com ResetBase" "if (`$op.limpezaProfunda) {`r`nLog '21. Limpeza de componentes com ResetBase" $e
      $t = Troca $t "GB liberados`" -f (((Get-PSDrive C).Free - `$antes)/1GB))" "GB liberados`" -f (((Get-PSDrive C).Free - `$antes)/1GB))`r`n}" $e
    }
    'rodada5' {
      $t = TrocaRegex $t '# ---------- \[395\] Ponte.*?\r\nSalvar\r\n' '' $e
      $t = Troca $t 'if (-not $temBateria) {' 'if (-not $temBateria -and $op.hibernacaoOff) {' $e
      $t = Troca $t "foreach (`$s in 'MapsBroker'," "foreach (`$s in (@('MapsBroker'," $e
      $t = Troca $t "'Fax','CscService') { Set-Svc" "'Fax','CscService') | Where-Object { -not (`$op.manterXbox -and `$_ -match '^Xb') })) { Set-Svc" $e
      $t = Troca $t '$sobra = Get-AppxPackage -AllUsers' "`$manter += Extras-Manter`r`n`$sobra = Get-AppxPackage -AllUsers" $e
    }
  }
  $t = [regex]::Replace($t, '(?m)^(function Set-Svc\([^)]*\) \{)\r?$', '$1' + "`r`n  if (Protegido `$`$nome) { return }")
  if ($e -eq 'rodada3') {
    $t = Troca $t "Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces' -ErrorAction SilentlyContinue | ForEach-Object {" "if (-not `$op.manterRede) { Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces' -ErrorAction SilentlyContinue | ForEach-Object {" $e
    $t = Troca $t "  Set-ItemProperty `$_.PSPath NetbiosOptions 2 }" "  Set-ItemProperty `$_.PSPath NetbiosOptions 2 } }" $e
  }
  $t = Envolver $t $e
  $t = $t.Replace('PC Sonnet', 'XPC Booster OS')
  $e2 = $null; [void][Management.Automation.Language.Parser]::ParseInput($t, [ref]$null, [ref]$e2)
  if ($e2.Count) { throw "$e : erro de sintaxe depois das trocas: $($e2[0].Message) linha $($e2[0].Extent.StartLineNumber)" }
  [IO.File]::WriteAllText((Join-Path $dest "$e.ps1"), $t, [Text.Encoding]::ASCII)

  $d = [IO.File]::ReadAllText((Join-Path $orig "desfazer-$e.ps1"))
  $d = [regex]::Replace($d, "'C:\\XerifeOtimizacao\\([^']*)'", '(Join-Path $env:ProgramData ''XPC Booster OS\$1'')')
  $d = $d.Replace('C:\XerifeOtimizacao', '%ProgramData%\XPC Booster OS')
  $d = [regex]::Replace($d, '(?m)^.*Xerife Ponte.*\r?\n', '')   # tarefa da Ponte so existia no PC de teste
  $e2 = $null; [void][Management.Automation.Language.Parser]::ParseInput($d, [ref]$null, [ref]$e2)
  if ($e2.Count) { throw "desfazer-$e : erro de sintaxe: $($e2[0].Message)" }
  [IO.File]::WriteAllText((Join-Path $dest "desfazer-$e.ps1"), $d, [Text.Encoding]::ASCII)
  "ok $e"
}

# catalogo dos grupos para o modo avancado do programa
[IO.File]::WriteAllText((Join-Path $dest 'secoes.json'), (ConvertTo-Json @($secoes) -Depth 5), (New-Object Text.UTF8Encoding $false))
"secoes: $($secoes.Count)"
