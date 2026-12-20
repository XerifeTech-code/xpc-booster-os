# Tira prints das telas do programa (interface real + API falsa do test\mock-api.js) para README e artigo.
# Saida: docs\tela-*.png (1280x800).
param([int]$Largura = 1280, [int]$Altura = 800, [string]$Saida = '')
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$docs = if ($Saida) { $Saida } else { Join-Path $raiz 'docs' }; New-Item -ItemType Directory -Force $docs | Out-Null
$base = Get-Content (Join-Path $PSScriptRoot 'preview.html') -Raw -Encoding UTF8
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$perfil = Join-Path $env:TEMP 'xpcos-captura'
$telas = [ordered]@{
  'aviso'     = "document.querySelector('#aceito').click(); document.querySelector('#btn-comecar').disabled=false;"
  'pc'        = "ir('pc');"
  'opcoes'    = "ir('opcoes');"
  'programas' = "ir('programas');"
  'revisao'   = "estado.op.defender='manter'; ir('revisao');"
  'aplicando' = "window.__PASSO_MS=260; aplicar();"
  'opcoes-en' = "trocarIdioma('en'); ir('opcoes');"
  'revisao-es' = "trocarIdioma('es'); estado.op.defender='manter'; ir('revisao');"
  'pronto'    = "estado.modo='aplicar'; terminar({ok:true}, 'Otimiza\u00e7\u00e3o conclu\u00edda', 'x');"
  'avancado'  = "ir('opcoes'); const d=document.querySelector('#avancado'); d.open=true; document.querySelector('#av-lista').classList.add('detalhado'); setTimeout(()=>d.scrollIntoView(),200);"
  'previa'    = "estado.op.defender='manter'; ir('revisao'); document.querySelector('#btn-previa').click(); setTimeout(()=>document.querySelector('#previa').scrollIntoView({block:'center'}),900);"
  'resultado' = "abrirResultado();"
  'inicio-aplicado' = ""
  'apoio'     = "abrirApoio();"
  'desfazer'  = "abrirDesfazerEtapas();"
  'resultado-en' = "trocarIdioma('en'); abrirResultado();"
}
foreach ($k in $telas.Keys) {
  Remove-Item $perfil -Recurse -Force -ErrorAction SilentlyContinue   # idioma salvo no localStorage nao passa de uma tela para outra
  $js = "setTimeout(async()=>{ await new Promise(r=>setTimeout(r,300)); $($telas[$k]) },400);"
  $pre = if ($k -like 'resultado*' -or $k -eq 'inicio-aplicado' -or $k -eq 'desfazer') { 'window.__APLICADO=1;' } else { '' }
  $html = $base.Replace('<script src="mock-api.js">', "<script>$pre</script><script src=""mock-api.js"">").Replace('</body>', "<script>$js</script></body>")
  $arq = Join-Path $PSScriptRoot "_cap-$k.html"
  [IO.File]::WriteAllText($arq, $html, [Text.UTF8Encoding]::new($false))
  $png = Join-Path $docs "tela-$k.png"
  Start-Process $edge -ArgumentList '--headless=new','--disable-gpu','--hide-scrollbars',"--window-size=$Largura,$Altura",'--virtual-time-budget=6000','--allow-file-access-from-files',"--user-data-dir=`"$perfil`"","--screenshot=`"$png`"",("file:///" + $arq.Replace('\','/').Replace(' ','%20')) -Wait -WindowStyle Hidden
  Remove-Item $arq
  "$k -> $(if (Test-Path $png) { 'ok' } else { 'FALHOU' })"
}
