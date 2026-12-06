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
  'aplicando' = "estado.ocupado=false; ir('aplicando'); const n=['Ponto de restaura\u00e7\u00e3o','Tema escuro e extras','Pap\u00e9is de parede XPC Booster OS','Energia, efeitos visuais, apps de f\u00e1brica','Apps, Iniciar, svchost, servi\u00e7os, registro','Hardware, privacidade, mem\u00f3ria, disco, rede','IA, tarefas, recursos, interface, telemetria']; n.forEach((x,i)=>{ document.querySelector('#lista-etapas').insertAdjacentHTML('beforeend','<li class=\'' + (i<6?'ok':'agora') + '\'>' + x + '</li>'); }); document.querySelector('#etapa-atual').textContent=n[6]; document.querySelector('#contagem').textContent='Etapa 7 de 13'; document.querySelector('#barra').style.width='46%'; document.querySelector('#log').textContent='[10:42:01] 16. Tarefas agendadas:\n[10:42:03]   tarefa desativada: \\Microsoft\\Windows\\Flighting\\FeatureConfig\\ReconcileFeatures\n[10:42:04]   tarefa desativada: \\Microsoft\\Windows\\PushToInstall\\Registration\n[10:42:06] 17. Recursos opcionais e capacidades (demora):\n[10:42:31]   capacidade removida: App.StepsRecorder';"
  'opcoes-en' = "trocarIdioma('en'); ir('opcoes');"
  'revisao-es' = "trocarIdioma('es'); estado.op.defender='manter'; ir('revisao');"
  'pronto'    = "estado.modo='aplicar'; terminar({ok:true}, 'Otimiza\u00e7\u00e3o conclu\u00edda', 'x');"
}
foreach ($k in $telas.Keys) {
  Remove-Item $perfil -Recurse -Force -ErrorAction SilentlyContinue   # idioma salvo no localStorage nao passa de uma tela para outra
  $js = "setTimeout(async()=>{ await new Promise(r=>setTimeout(r,300)); $($telas[$k]) },400);"
  $html = $base.Replace('</body>', "<script>$js</script></body>")
  $arq = Join-Path $PSScriptRoot "_cap-$k.html"
  [IO.File]::WriteAllText($arq, $html, [Text.UTF8Encoding]::new($false))
  $png = Join-Path $docs "tela-$k.png"
  Start-Process $edge -ArgumentList '--headless=new','--disable-gpu','--hide-scrollbars',"--window-size=$Largura,$Altura",'--virtual-time-budget=5000','--allow-file-access-from-files',"--user-data-dir=`"$perfil`"","--screenshot=`"$png`"",("file:///" + $arq.Replace('\','/').Replace(' ','%20')) -Wait -WindowStyle Hidden
  Remove-Item $arq
  "$k -> $(if (Test-Path $png) { 'ok' } else { 'FALHOU' })"
}
