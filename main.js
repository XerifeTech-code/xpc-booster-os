// XPC Booster OS - janela, IPC, execução do motor PowerShell e modo silencioso (linha de comando).
const { app, BrowserWindow, ipcMain, shell, dialog, net } = require('electron');
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const opc = require('./src/opcoes');
const { TITULOS } = require('./src/secoes');
const atualizador = require('./src/atualizador');
const apoio = require('./src/apoio');
const anuncio = require('./src/anuncio');

const PASTA_DADOS = path.join(process.env.ProgramData || 'C:\\ProgramData', 'XPC Booster OS');
const PASTA_MOTOR = app.isPackaged ? path.join(process.resourcesPath, 'motor') : path.join(__dirname, 'motor');
const PASTA_PAPEIS = app.isPackaged ? path.join(process.resourcesPath, 'papeis') : path.join(__dirname, 'papeis');
const CANAL = 'https://www.youtube.com/@xerifetech';
const ARGS = opc.lerArgs(process.argv.slice(1));
const SILENCIOSO = !!ARGS.acao;
let janela = null;
let rodando = null;
let anuncioClicadoEm = 0;

function arqConfig() { return path.join(app.getPath('userData'), 'config.json'); }
function lerConfig() { try { return JSON.parse(fs.readFileSync(arqConfig(), 'utf8')); } catch (_) { return {}; } }
function gravarConfig(c) { try { fs.mkdirSync(path.dirname(arqConfig()), { recursive: true }); fs.writeFileSync(arqConfig(), JSON.stringify(c, null, 2)); } catch (_) {} }
function lerJson(arq) { try { return JSON.parse(fs.readFileSync(arq, 'utf8').replace(/^\uFEFF/, '')); } catch (_) { return null; } }
// .exe que a pessoa abriu (na versão portátil o Electron roda de uma cópia dentro do %TEMP%)
function exeReal() { return process.env.PORTABLE_EXECUTABLE_FILE || process.execPath; }

function secoes() {
  const lista = lerJson(path.join(PASTA_MOTOR, 'secoes.json')) || [];
  return lista.map((s) => ({ id: s.id, etapa: s.etapa, titulo: s.titulo, itens: s.itens || [], ajustes: s.ajustes || 0, nomes: TITULOS[s.id] || [s.titulo, s.titulo, s.titulo] }));
}
const idsSecoes = () => secoes().map((s) => s.id);

function criarJanela() {
  janela = new BrowserWindow({
    width: 1180, height: 800, minWidth: 900, minHeight: 620,
    backgroundColor: '#070b12', title: 'XPC Booster OS', autoHideMenuBar: true,
    icon: path.join(__dirname, 'assets', 'icon.ico'),
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, nodeIntegration: false, sandbox: true },
  });
  janela.loadFile(path.join(__dirname, 'renderer', 'index.html'), ARGS.resultado ? { query: { resultado: '1' } } : undefined);
  // anúncios: o que eles quiserem abrir só abre no navegador logo depois de um clique de verdade neles
  janela.webContents.setWindowOpenHandler(({ url }) => {
    if (/^https?:\/\//.test(url) && Date.now() - anuncioClicadoEm < 4000) { anuncioClicadoEm = 0; shell.openExternal(url); }
    return { action: 'deny' };
  });
  janela.webContents.on('will-navigate', (e) => e.preventDefault());
  janela.on('close', (e) => {
    if (rodando) { e.preventDefault(); janela.webContents.send('aviso', 'toast.fechar'); return; }
    // canal do YouTube no máximo 1x por semana, ao fechar
    const c = lerConfig();
    const semana = 7 * 24 * 3600 * 1000;
    if (!c.canalEm || Date.now() - c.canalEm > semana) { c.canalEm = Date.now(); gravarConfig(c); shell.openExternal(CANAL); }
  });
}

// A versão portátil roda de dentro do %TEMP%, que a otimização limpa. Por isso aplicar/desfazer
// rodam de uma cópia do motor em C:\ProgramData\XPC Booster OS\motor (o vigia semanal também usa essa cópia).
function motorSeguro() {
  const destino = path.join(PASTA_DADOS, 'motor');
  try {
    fs.mkdirSync(destino, { recursive: true });
    for (const f of fs.readdirSync(PASTA_MOTOR)) if (f.endsWith('.ps1') || f.endsWith('.json')) fs.copyFileSync(path.join(PASTA_MOTOR, f), path.join(destino, f));
    const papeis = path.join(PASTA_DADOS, 'papeis');
    fs.mkdirSync(papeis, { recursive: true });
    for (const f of fs.readdirSync(PASTA_PAPEIS)) if (f.endsWith('.png')) fs.copyFileSync(path.join(PASTA_PAPEIS, f), path.join(papeis, f));
    return destino;
  } catch (_) { return PASTA_MOTOR; }
}

function ps(script, args, aoLinha, pasta) {
  return new Promise((resolve) => {
    const p = spawn('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', path.join(pasta || PASTA_MOTOR, script), ...args],
      { windowsHide: true, env: { ...process.env, XPCOS_PAPEIS: PASTA_PAPEIS, XPCOS_EXE: exeReal() } });
    let resto = '', tudo = '';
    p.stdout.setEncoding('utf8'); p.stderr.setEncoding('utf8');
    const tratar = (d) => {
      resto += d; tudo += d;
      const linhas = resto.split(/\r?\n/); resto = linhas.pop();
      for (const l of linhas) if (l.trim() && aoLinha) aoLinha(l);
    };
    p.stdout.on('data', tratar);
    p.stderr.on('data', tratar);
    p.on('close', (codigo) => { if (resto.trim() && aoLinha) aoLinha(resto); resolve({ codigo, saida: tudo }); });
    p.on('error', (e) => resolve({ codigo: -1, saida: String(e) }));
  });
}
const ultimoJson = (saida) => { try { return JSON.parse(String(saida).trim().split(/\r?\n/).pop()); } catch (_) { return null; } };

function gravarOpcoes(opcoes) {
  fs.mkdirSync(PASTA_DADOS, { recursive: true });
  const arq = path.join(PASTA_DADOS, 'opcoes.json');
  fs.writeFileSync(arq, JSON.stringify(opcoes, null, 2), 'utf8');
  return arq;
}

async function executar(script, args, aoLinha) {
  if (rodando) return { codigo: -2, saida: 'ocupado' };
  rodando = script;
  try { return await ps(script, args, aoLinha, motorSeguro()); } finally { rodando = null; }
}
const paraTela = (l) => { if (janela && !janela.isDestroyed()) janela.webContents.send('progresso', opc.lerLinha(l)); };

// ---------------- IPC ----------------
ipcMain.handle('catalogo', () => ({ opcoes: opc.OPCOES, programas: opc.PROGRAMAS, padrao: opc.padrao(), perfis: opc.PERFIS, pacotes: opc.PACOTES, secoes: secoes(), versao: app.getVersion(), resultado: !!ARGS.resultado }));

ipcMain.handle('info', async () => {
  const r = await ps('info.ps1', []);
  const info = ultimoJson(r.saida);
  return info ? { ok: true, info, compat: opc.compatibilidade(info) } : { ok: false, erro: r.saida.slice(0, 500) };
});

ipcMain.handle('validar', (_e, entrada) => opc.validar(entrada, idsSecoes()));
ipcMain.handle('perfil', (_e, id) => opc.aplicarPerfil(id));

ipcMain.handle('previa', async (_e, entrada) => {
  const { opcoes } = opc.validar(entrada, idsSecoes());
  const arq = path.join(PASTA_DADOS, 'previa-opcoes.json');
  fs.mkdirSync(PASTA_DADOS, { recursive: true });
  fs.writeFileSync(arq, JSON.stringify(opcoes), 'utf8');
  const r = await ps('previa.ps1', ['-Opcoes', arq], null, motorSeguro());
  const j = ultimoJson(r.saida);
  return j ? { ok: true, previa: j } : { ok: false, erro: r.saida.slice(-400) };
});

ipcMain.handle('aplicar', async (_e, entrada) => {
  const { opcoes, avisos } = opc.validar(entrada, idsSecoes());
  const r = await executar('executar.ps1', ['-Opcoes', gravarOpcoes(opcoes)], paraTela);
  return { ok: r.codigo === 0, codigo: r.codigo, avisos };
});

ipcMain.handle('desfazer', async (_e, etapas) => {
  const lista = Array.isArray(etapas) ? etapas.filter((x) => /^\w+$/.test(x)) : [];
  const r = await executar('desfazer-tudo.ps1', lista.length ? ['-Etapas', lista.join(',')] : [], paraTela);
  return { ok: r.codigo === 0, codigo: r.codigo };
});

// ---- Antes x Depois ----
ipcMain.handle('resultado', async (_e, medirAgora) => {
  const antes = lerJson(path.join(PASTA_DADOS, 'medida-antes.json'));
  const arqDepois = path.join(PASTA_DADOS, 'medida-depois.json');
  let depois = lerJson(arqDepois);
  if (antes && (medirAgora || !depois)) {
    const r = await ps('medir.ps1', ['-Salvar', arqDepois], null, motorSeguro());
    depois = ultimoJson(r.saida) || depois;
  }
  const vigia = lerJson(path.join(PASTA_DADOS, 'vigia.json'));
  const usadas = lerJson(path.join(PASTA_DADOS, 'opcoes-usadas.json'));
  return { antes, depois, vigia, usadas };
});
ipcMain.handle('resultado-visto', async () => {
  spawn('schtasks.exe', ['/Delete', '/TN', 'XPC Booster OS - resultado', '/F'], { windowsHide: true });
  return true;
});

ipcMain.handle('vigia-agora', async (_e, forcar) => {
  const r = await executar('vigia.ps1', ['-Verificar', ...(forcar ? ['-Forcar'] : [])], null);
  return { ok: r.codigo === 0, vigia: lerJson(path.join(PASTA_DADOS, 'vigia.json')), saida: r.saida.slice(-600) };
});

// Relatório: o HTML é montado na tela (no idioma escolhido); aqui só grava e abre
ipcMain.handle('salvar-relatorio', async (_e, html) => {
  if (typeof html !== 'string' || html.length > 2_000_000) return { ok: false };
  const arq = path.join(PASTA_DADOS, `relatorio-${new Date().toISOString().slice(0, 16).replace(/[:T]/g, '-')}.html`);
  fs.mkdirSync(PASTA_DADOS, { recursive: true });
  fs.writeFileSync(arq, html, 'utf8');
  shell.openPath(arq);
  return { ok: true, arq };
});

// Imagem do Antes x Depois para compartilhar (recorte da janela)
ipcMain.handle('salvar-imagem', async (_e, r) => {
  if (!janela || !r) return { ok: false };
  const img = await janela.webContents.capturePage({ x: Math.max(0, Math.round(r.x)), y: Math.max(0, Math.round(r.y)), width: Math.round(r.width), height: Math.round(r.height) });
  const pasta = app.getPath('pictures');
  const arq = path.join(pasta, `XPC-Booster-OS-antes-depois-${Date.now()}.png`);
  fs.writeFileSync(arq, img.toPNG());
  shell.showItemInFolder(arq);
  return { ok: true, arq };
});

// ---- Salvar / carregar configuração ----
ipcMain.handle('config-salvar', async (_e, entrada) => {
  const { opcoes } = opc.validar(entrada, idsSecoes());
  const r = await dialog.showSaveDialog(janela, { title: 'XPC Booster OS', defaultPath: path.join(app.getPath('documents'), 'xpc-booster-os-config.json'), filters: [{ name: 'XPC Booster OS', extensions: ['json'] }] });
  if (r.canceled || !r.filePath) return { ok: false, cancelado: true };
  fs.writeFileSync(r.filePath, JSON.stringify(opc.exportarConfig(opcoes, app.getVersion()), null, 2), 'utf8');
  return { ok: true, arq: r.filePath };
});
ipcMain.handle('config-carregar', async () => {
  const r = await dialog.showOpenDialog(janela, { title: 'XPC Booster OS', properties: ['openFile'], filters: [{ name: 'XPC Booster OS', extensions: ['json'] }] });
  if (r.canceled || !r.filePaths[0]) return { ok: false, cancelado: true };
  let texto = '';
  try { texto = fs.readFileSync(r.filePaths[0], 'utf8'); } catch (_) { return { ok: false, erro: 'ler' }; }
  return opc.importarConfig(texto, idsSecoes());
});

// ---- Atualização automática ----
let infoAtualizacao = null;
ipcMain.handle('atualizacao-verificar', async () => {
  try { infoAtualizacao = await atualizador.verificar(net, app.getVersion()); return { ok: true, ...infoAtualizacao }; }
  catch (e) { return { ok: false, erro: String(e.message || e) }; }
});
ipcMain.handle('atualizacao-instalar', async () => {
  if (rodando) return { ok: false, erro: 'ocupado' };
  try {
    const trocar = await atualizador.preparar(net, infoAtualizacao, (m) => janela && janela.webContents.send('atualizacao-progresso', m));
    trocar();
    setTimeout(() => app.exit(0), 800);
    return { ok: true };
  } catch (e) { return { ok: false, erro: String(e.message || e) }; }
});

// ---- Anúncios e chave de apoio ----
ipcMain.handle('anuncio-estado', async () => {
  let sem = false;
  try { sem = await apoio.semAnuncios(net); } catch (_) {}
  const d = apoio.ler();
  return { semAnuncios: sem, chave: d ? d.chave : null, base: sem ? null : await anuncio.base() };
});
ipcMain.on('anuncio-clique', () => { anuncioClicadoEm = Date.now(); });
ipcMain.handle('apoio-pix', async () => { try { return await apoio.criarPix(net); } catch (e) { return { ok: false, erro: String(e.message || e) }; } });
ipcMain.handle('apoio-status', async (_e, id) => { try { return await apoio.status(net, String(id || '')); } catch (_) { return { ok: false, pago: false }; } });
ipcMain.handle('apoio-chave', async (_e, chave) => apoio.usarChave(net, chave));

ipcMain.handle('abrir', (_e, alvo) => {
  const permitidos = {
    canal: CANAL,
    site: 'https://xerifetech.com',
    github: 'https://github.com/XerifeTech-code/xpc-booster-os/releases/latest',
    adulteracao: 'windowsdefender://threatsettings',
    restauracao: 'ms-settings:recovery',
  };
  if (permitidos[alvo]) shell.openExternal(permitidos[alvo]);
  else if (alvo === 'logs') shell.openPath(PASTA_DADOS);
});

// progresso no ícone da barra de tarefas do Windows (-1 = some)
ipcMain.on('barra-tarefas', (_e, f) => {
  const v = Number(f);
  if (janela && !janela.isDestroyed() && Number.isFinite(v)) janela.setProgressBar(v < 0 ? -1 : Math.min(1, Math.max(0, v)));
});

function reiniciarPC() {
  spawn('shutdown.exe', ['/r', '/t', '10', '/c', 'XPC Booster OS: reiniciando para concluir a otimizacao.'], { detached: true, windowsHide: true }).unref();
}
ipcMain.handle('reiniciar', () => { reiniciarPC(); return true; });

// ---------------- Modo silencioso (técnicos / pendrive) ----------------
// Sem janela. Tudo vai para C:\ProgramData\XPC Booster OS\silencioso.log. Código de saída: 0 ok, 1 com avisos, 2 erro.
async function modoSilencioso() {
  fs.mkdirSync(PASTA_DADOS, { recursive: true });
  const logArq = path.join(PASTA_DADOS, 'silencioso.log');
  const log = (m) => { try { fs.appendFileSync(logArq, `[${new Date().toLocaleString('pt-BR')}] ${m}\r\n`); } catch (_) {} };
  log(`XPC Booster OS ${app.getVersion()} - modo silencioso: ${process.argv.slice(1).join(' ')}`);
  if (ARGS.erro) { log('ERRO: ' + ARGS.erro); return 2; }
  let erros = 0;
  const aoLinha = (l) => { const d = opc.lerLinha(l); if (d.tipo === 'etapa') log(`== ${d.n}/${d.total} ${d.nome}`); else if (d.tipo === 'fim') { if (d.codigo > 1 || d.codigo < 0) erros++; log(`   fim da etapa ${d.n}: codigo ${d.codigo}`); } else log('   ' + d.texto); };
  if (ARGS.acao === 'desfazer') {
    const etapas = ARGS.etapas ? ['-Etapas', ARGS.etapas] : [];
    const r = await executar('desfazer-tudo.ps1', etapas, aoLinha);
    log(`Desfazer terminado (codigo ${r.codigo}).`);
    if (ARGS.reiniciar) reiniciarPC();
    return r.codigo === 0 && !erros ? 0 : 1;
  }
  let entrada = ARGS.perfil ? opc.aplicarPerfil(ARGS.perfil) : opc.padrao();
  if (ARGS.config) {
    let texto = '';
    try { texto = fs.readFileSync(path.resolve(ARGS.config), 'utf8'); } catch (_) { log('ERRO: nao consegui ler ' + ARGS.config); return 2; }
    const c = opc.importarConfig(texto, idsSecoes());
    if (!c.ok) { log('ERRO: arquivo de configuracao invalido (' + c.erro + ')'); return 2; }
    entrada = c.opcoes;
    log('Configuracao carregada: ' + ARGS.config);
  }
  if (ARGS.semProgramas) entrada.programas = [];
  const { opcoes, avisos } = opc.validar(entrada, idsSecoes());
  if (opcoes.defender === 'desligar') log('Aviso: para desligar o Defender, a Protecao contra Adulteracao precisa estar desligada antes.');
  for (const a of avisos) log('Aviso: ' + a);
  log('Perfil: ' + (opcoes.perfil || 'personalizado') + ' | grupos pulados: ' + opcoes.pular.length + ' | programas: ' + opcoes.programas.length);
  const r = await executar('executar.ps1', ['-Opcoes', gravarOpcoes(opcoes)], aoLinha);
  log(`Otimizacao terminada (codigo ${r.codigo}, etapas com erro: ${erros}).`);
  if (ARGS.reiniciar) { log('Reiniciando em 10 s.'); reiniciarPC(); }
  return r.codigo === 0 && !erros ? 0 : (r.codigo === 3 ? 2 : 1);
}

if (SILENCIOSO) {
  app.whenReady().then(async () => { const c = await modoSilencioso(); app.exit(c); });
} else {
  if (!app.requestSingleInstanceLock()) app.quit();
  else {
    app.on('second-instance', () => { if (janela) { if (janela.isMinimized()) janela.restore(); janela.focus(); } });
    app.whenReady().then(criarJanela);
    app.on('window-all-closed', () => app.quit());
  }
}
