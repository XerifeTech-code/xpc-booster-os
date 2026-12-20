// Chave de apoio (sem anúncios). O XPC Booster OS é e continua grátis e completo: os anúncios são dos
// patrocinadores e o Pix de apoio (R$ 10) só tira esses anúncios. Quem apoia recebe uma chave
// XRF-XXXX-XXXX-XXXX-XXXX que vale em qualquer computador. Servidor: plugin Xerife Vendas (rotas /apoio/*).
const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const { execFileSync } = require('child_process');

const SITE = process.env.XPCOS_APOIO_SITE || 'https://xerifetech.com';
const SIMULAR = process.env.XPCOS_APOIO_SIMULAR === '1';   // teste sem site: aprova em 8 s
const PROGRAMA = 'XPC Booster OS';
const REVER = 7 * 24 * 3600 * 1000;                       // confere a chave no site 1x por semana

const arquivo = () => path.join(process.env.ProgramData || 'C:\\ProgramData', 'XPC Booster OS', 'apoio.json');

let idCache = null;
function idAparelho() {
  if (idCache) return idCache;
  let base = '';
  try {
    const s = execFileSync('reg', ['query', 'HKLM\\SOFTWARE\\Microsoft\\Cryptography', '/v', 'MachineGuid', '/reg:64'], { encoding: 'utf8', windowsHide: true });
    const m = s.match(/MachineGuid\s+REG_SZ\s+([0-9a-f-]+)/i);
    if (m) base = m[1].toLowerCase();
  } catch (_) {}
  if (!base) base = os.hostname() + '|' + ((os.cpus()[0] || {}).model || '');
  idCache = crypto.createHash('sha256').update('xpc-booster-os|' + base).digest('hex').slice(0, 48);
  return idCache;
}

function normalizarChave(c) {
  const s = String(c || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  const m = /^XRF([A-Z0-9]{4})([A-Z0-9]{4})([A-Z0-9]{4})([A-Z0-9]{4})$/.exec(s);
  return m ? `XRF-${m[1]}-${m[2]}-${m[3]}-${m[4]}` : '';
}

function ler() {
  try { const d = JSON.parse(fs.readFileSync(arquivo(), 'utf8')); return d && d.token && d.aparelho === idAparelho() ? d : null; } catch (_) { return null; }
}
function gravar(d) { try { fs.mkdirSync(path.dirname(arquivo()), { recursive: true }); fs.writeFileSync(arquivo(), JSON.stringify(d, null, 2)); return true; } catch (_) { return false; } }
function apagar() { try { fs.unlinkSync(arquivo()); } catch (_) {} }

async function post(net, rota, corpo) {
  const r = await net.fetch(`${SITE}/?rest_route=/xerife-vendas/v1/apoio/${rota}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify(corpo), cache: 'no-store',
  });
  let j = null; try { j = await r.json(); } catch (_) {}
  if (!j) throw new Error(`site ${r.status}`);
  j.http = r.status;
  return j;
}

/** Sem anúncios neste PC? Confere a chave no site 1x por semana; sem internet continua valendo. */
async function semAnuncios(net) {
  const d = ler();
  if (!d) return false;
  if (SIMULAR || d.teste || Date.now() - (d.conferido || 0) < REVER) return true;
  try {
    const j = await post(net, 'chave', { chave: d.chave, aparelho: idAparelho(), nome: os.hostname().slice(0, 40), programa: PROGRAMA });
    if (j.ok) gravar({ ...d, conferido: Date.now() });
    else if (j.http === 403) { apagar(); return false; }   // chave desativada no painel
  } catch (_) {}
  return true;
}

let simulado = null;
async function criarPix(net) {
  if (SIMULAR) { simulado = { id: 'SIMULADO', desde: Date.now() }; return { ok: true, id: 'SIMULADO', valor: 10, teste: true, copia_cola: '00020126PIX-DE-TESTE-XPC-BOOSTER-OS', qr: '' }; }
  const j = await post(net, 'pix', { aparelho: idAparelho(), nome: os.hostname().slice(0, 40), tipo: 'chave', programa: PROGRAMA });
  if (!j.ok) return { ok: false, erro: j.message || j.erro || 'erro' };
  return j;
}

async function status(net, id) {
  if (SIMULAR) {
    const pago = !!simulado && simulado.id === id && Date.now() - simulado.desde > 8000;
    if (pago) gravar({ aparelho: idAparelho(), chave: 'XRF-TEST-TEST-TEST-TEST', token: 'simulado', desde: Date.now(), conferido: Date.now(), teste: true });
    return { ok: true, pago, chave: pago ? 'XRF-TEST-TEST-TEST-TEST' : undefined };
  }
  const j = await post(net, 'status', { aparelho: idAparelho(), id });
  if (j.pago && j.chave && j.token) gravar({ aparelho: idAparelho(), chave: j.chave, token: j.token, desde: Date.now(), conferido: Date.now() });
  return { ok: !!j.ok, pago: !!j.pago, chave: j.chave };
}

async function usarChave(net, texto) {
  const chave = normalizarChave(texto);
  if (!chave) return { ok: false, erro: 'formato' };
  if (SIMULAR) { gravar({ aparelho: idAparelho(), chave, token: 'simulado', desde: Date.now(), conferido: Date.now(), teste: true }); return { ok: true, chave }; }
  try {
    const j = await post(net, 'chave', { chave, aparelho: idAparelho(), nome: os.hostname().slice(0, 40), programa: PROGRAMA });
    if (j.ok && j.token) { gravar({ aparelho: idAparelho(), chave, token: j.token, desde: Date.now(), conferido: Date.now() }); return { ok: true, chave }; }
    return { ok: false, erro: j.http === 409 ? 'limite' : (j.http === 403 ? 'invalida' : 'site'), msg: j.message };
  } catch (e) { return { ok: false, erro: 'rede', msg: String(e.message || e) }; }
}

module.exports = { idAparelho, normalizarChave, semAnuncios, criarPix, status, usarChave, ler, PROGRAMA };
