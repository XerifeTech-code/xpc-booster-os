// XPC Booster OS - janela, IPC e execução do motor PowerShell.
const { app, BrowserWindow, ipcMain, shell } = require('electron');
const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const opc = require('./src/opcoes');

const PASTA_DADOS = path.join(process.env.ProgramData || 'C:\\ProgramData', 'XPC Booster OS');
const PASTA_MOTOR = app.isPackaged ? path.join(process.resourcesPath, 'motor') : path.join(__dirname, 'motor');
const PASTA_PAPEIS = app.isPackaged ? path.join(process.resourcesPath, 'papeis') : path.join(__dirname, 'papeis');
const CANAL = 'https://www.youtube.com/@xerifetech';
let janela = null;
let rodando = null;

function arqConfig() { return path.join(app.getPath('userData'), 'config.json'); }
function lerConfig() { try { return JSON.parse(fs.readFileSync(arqConfig(), 'utf8')); } catch (_) { return {}; } }
function gravarConfig(c) { try { fs.mkdirSync(path.dirname(arqConfig()), { recursive: true }); fs.writeFileSync(arqConfig(), JSON.stringify(c, null, 2)); } catch (_) {} }

function criarJanela() {
  janela = new BrowserWindow({
    width: 1180, height: 780, minWidth: 900, minHeight: 620,
    backgroundColor: '#070b12', title: 'XPC Booster OS', autoHideMenuBar: true,
    icon: path.join(__dirname, 'assets', 'icon.ico'),
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, nodeIntegration: false, sandbox: true },
  });
  janela.loadFile(path.join(__dirname, 'renderer', 'index.html'));
  janela.webContents.setWindowOpenHandler(() => ({ action: 'deny' }));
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
// rodam de uma cópia do motor em C:\ProgramData\XPC Booster OS\motor.
function motorSeguro() {
  const destino = path.join(PASTA_DADOS, 'motor');
  try {
    fs.mkdirSync(destino, { recursive: true });
    for (const f of fs.readdirSync(PASTA_MOTOR)) if (f.endsWith('.ps1')) fs.copyFileSync(path.join(PASTA_MOTOR, f), path.join(destino, f));
    // os papéis de parede vão junto: o papel.ps1 procura em ..\papeis
    const papeis = path.join(PASTA_DADOS, 'papeis');
    fs.mkdirSync(papeis, { recursive: true });
    for (const f of fs.readdirSync(PASTA_PAPEIS)) if (f.endsWith('.png')) fs.copyFileSync(path.join(PASTA_PAPEIS, f), path.join(papeis, f));
    return destino;
  } catch (_) { return PASTA_MOTOR; }
}

function ps(script, args, aoLinha, pasta) {
  return new Promise((resolve) => {
    const p = spawn('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', path.join(pasta || PASTA_MOTOR, script), ...args], { windowsHide: true, env: { ...process.env, XPCOS_PAPEIS: PASTA_PAPEIS } });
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

ipcMain.handle('catalogo', () => ({ opcoes: opc.OPCOES, programas: opc.PROGRAMAS, padrao: opc.padrao(), versao: app.getVersion() }));

ipcMain.handle('info', async () => {
  const r = await ps('info.ps1', []);
  try {
    const info = JSON.parse(r.saida.trim().split(/\r?\n/).pop());
    return { ok: true, info, compat: opc.compatibilidade(info) };
  } catch (_) { return { ok: false, erro: r.saida.slice(0, 500) }; }
});

ipcMain.handle('validar', (_e, entrada) => opc.validar(entrada));

async function executar(script, args, canal) {
  if (rodando) return { ok: false, erro: 'Já existe uma tarefa rodando.' };
  rodando = script;
  const envia = (l) => { if (janela && !janela.isDestroyed()) janela.webContents.send(canal, opc.lerLinha(l)); };
  try { return await ps(script, args, envia, motorSeguro()); } finally { rodando = null; }
}

ipcMain.handle('aplicar', async (_e, entrada) => {
  const { opcoes, avisos } = opc.validar(entrada);
  fs.mkdirSync(PASTA_DADOS, { recursive: true });
  const arq = path.join(PASTA_DADOS, 'opcoes.json');
  fs.writeFileSync(arq, JSON.stringify(opcoes, null, 2), 'utf8');
  const r = await executar('executar.ps1', ['-Opcoes', arq], 'progresso');
  return { ok: r.codigo === 0, codigo: r.codigo, avisos };
});

ipcMain.handle('desfazer', async () => {
  const r = await executar('desfazer-tudo.ps1', [], 'progresso');
  return { ok: r.codigo === 0, codigo: r.codigo };
});

ipcMain.handle('abrir', (_e, alvo) => {
  const permitidos = {
    canal: CANAL,
    site: 'https://xerifetech.com',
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

ipcMain.handle('reiniciar', () => {
  spawn('shutdown.exe', ['/r', '/t', '10', '/c', 'XPC Booster OS: reiniciando para concluir a otimizacao.'], { detached: true, windowsHide: true }).unref();
  return true;
});

app.whenReady().then(criarJanela);
app.on('window-all-closed', () => app.quit());
