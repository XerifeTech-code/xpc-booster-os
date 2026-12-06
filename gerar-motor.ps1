# Gera programa\motor\ a partir dos scripts testados no PC Sonnet (pc-sonnet\rodada*.ps1).
# Rodar de novo sempre que uma rodada mudar. Cada troca precisa achar o trecho EXATAMENTE 1 vez.
$ErrorActionPreference = 'Stop'
$orig = Split-Path $PSScriptRoot -Parent
$dest = Join-Path $PSScriptRoot 'motor'
New-Item -ItemType Directory -Force $dest | Out-Null

$cabOp = @'
$op = Get-Content -LiteralPath $env:XPCOS_OPCOES -Raw -Encoding UTF8 | ConvertFrom-Json
'@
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
    'rodada2' {
      # Loja e apps basicos conforme as opcoes; pacote de idioma nunca sai
      $t = Troca $t "  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'" ("  'Microsoft.RawImageExtension','Microsoft.VP9VideoExtensions','Microsoft.WebMediaExtensions','Microsoft.WebpImageExtension'`r`n" +
        "if (-not `$op.manterLoja) { `$manter = @(`$manter | Where-Object { `$_ -notin 'Microsoft.WindowsStore','Microsoft.StorePurchaseApp' }) }`r`n" +
        "if (`$op.manterBasicos) { `$manter += 'Microsoft.WindowsCalculator','Microsoft.WindowsNotepad','Microsoft.Paint','Microsoft.ScreenSketch','Microsoft.Windows.Photos','Microsoft.WindowsTerminal' }") $e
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
    }
  }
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
