// Testes da lógica pura (sem Electron): node test/test-opcoes.js
const assert = require('assert');
const o = require('../src/opcoes');
let n = 0;
function t(nome, fn) { fn(); n++; console.log('ok -', nome); }

t('padrão = otimização máxima com Defender mantido', () => {
  const p = o.padrao();
  assert.strictEqual(p.defender, 'manter');
  assert.strictEqual(p.windowsUpdate, 'seguranca');
  assert.strictEqual(p.edge, 'debloat');
  assert.strictEqual(p.manterLoja, true);
  assert.strictEqual(p.papelParede, true);
  assert.strictEqual(p.smartAppControlOff, false);
  assert.ok(p.programas.includes('Microsoft.DirectX'));
});

t('validar ignora chaves e valores desconhecidos', () => {
  const { opcoes } = o.validar({ defender: 'explodir', hack: 1, papelParede: 'sim', programas: ['Evil.Pkg', 'VideoLAN.VLC', 'VideoLAN.VLC'] });
  assert.strictEqual(opcoes.defender, 'manter');
  assert.strictEqual(opcoes.hack, undefined);
  assert.strictEqual(opcoes.papelParede, false);
  assert.deepStrictEqual(opcoes.programas, ['VideoLAN.VLC']);
});

t('Smart App Control só desliga junto com o Defender', () => {
  assert.strictEqual(o.validar({ defender: 'manter', smartAppControlOff: true }).opcoes.smartAppControlOff, false);
  assert.strictEqual(o.validar({ defender: 'desligar', smartAppControlOff: true }).opcoes.smartAppControlOff, true);
});

t('remover Edge sem navegador inclui o Firefox', () => {
  const r = o.validar({ edge: 'remover', programas: ['VideoLAN.VLC'] });
  assert.ok(r.opcoes.programas.includes('Mozilla.Firefox.pt-BR'));
  assert.strictEqual(r.avisos.length, 1);
  const r2 = o.validar({ edge: 'remover', programas: ['Google.Chrome'] });
  assert.ok(!r2.opcoes.programas.includes('Mozilla.Firefox.pt-BR'));
  assert.strictEqual(r2.avisos.length, 0);
});

t('compatibilidade por build', () => {
  assert.strictEqual(o.compatibilidade({ build: 26300 }).nivel, 'testado');
  assert.strictEqual(o.compatibilidade({ build: 26100 }).nivel, 'ok');
  assert.strictEqual(o.compatibilidade({ build: 19045 }).nivel, 'ok');
  assert.strictEqual(o.compatibilidade({ build: 19044 }).nivel, 'bloqueado');
  assert.strictEqual(o.compatibilidade({}).nivel, 'bloqueado');
});

t('protocolo do motor', () => {
  assert.deepStrictEqual(o.lerLinha('##ETAPA|3|12|Rodada x'), { tipo: 'etapa', n: 3, total: 12, nome: 'Rodada x' });
  assert.deepStrictEqual(o.lerLinha('##FIM|3|0'), { tipo: 'fim', n: 3, codigo: 0 });
  assert.deepStrictEqual(o.lerLinha('##FIM|4|'), { tipo: 'fim', n: 4, codigo: 0 });
  assert.deepStrictEqual(o.lerLinha('##FIM|5|-1'), { tipo: 'fim', n: 5, codigo: -1 });
  assert.strictEqual(o.lerLinha('qualquer coisa').tipo, 'log');
});

t('todo programa tem id winget no formato Editor.Nome', () => {
  for (const g of o.PROGRAMAS) for (const p of g.itens) assert.ok(/^[\w.+-]+\.[\w.+-]+$/.test(p.id), p.id);
});

t('todas as opções do catálogo são lidas pelo motor', () => {
  const fs = require('fs'); const path = require('path');
  const pasta = path.join(__dirname, '..', 'motor');
  const motor = fs.readdirSync(pasta).filter((f) => f.endsWith('.ps1')).map((f) => fs.readFileSync(path.join(pasta, f), 'utf8')).join('\n');
  for (const g of o.OPCOES) for (const it of g.itens) assert.ok(motor.includes('$op.' + it.id), 'motor não usa $op.' + it.id);
});

console.log(`\n${n} testes ok`);
