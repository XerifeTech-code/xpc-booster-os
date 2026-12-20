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
  assert.deepStrictEqual(r.avisos, ['edgeFirefox']);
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
  assert.deepStrictEqual(o.lerLinha('##ETAPA|2|13|Tema escuro|extras'), { tipo: 'etapa', n: 2, total: 13, nome: 'Tema escuro', chave: 'extras' });
  assert.strictEqual(o.lerLinha('##ETAPA|1|3|Desfazendo edge|desfazer:edge').chave, 'desfazer:edge');
  assert.strictEqual(o.lerLinha('qualquer coisa').tipo, 'log');
});

t('todo programa tem id winget no formato Editor.Nome', () => {
  for (const g of o.PROGRAMAS) for (const p of g.itens) assert.ok(/^[\w.+-]+\.[\w.+-]+$/.test(p.id) || /^xerife:[\w-]+$/.test(p.id), p.id);
  const motor = require('fs').readFileSync(require('path').join(__dirname, '..', 'motor', 'programas.ps1'), 'utf8');
  for (const g of o.PROGRAMAS) for (const p of g.itens) if (p.id.startsWith('xerife:')) assert.ok(motor.includes("'" + p.id + "'"), 'programas.ps1 sem ' + p.id);
  for (const lista of Object.values(o.PACOTES)) for (const id of lista) assert.ok(o.PROGRAMAS.some((g) => g.itens.some((p) => p.id === id)), 'pacote com programa fora do catalogo: ' + id);
});

t('todas as opções do catálogo são lidas pelo motor', () => {
  const fs = require('fs'); const path = require('path');
  const pasta = path.join(__dirname, '..', 'motor');
  const motor = fs.readdirSync(pasta).filter((f) => f.endsWith('.ps1')).map((f) => fs.readFileSync(path.join(pasta, f), 'utf8')).join('\n');
  for (const g of o.OPCOES) for (const it of g.itens) assert.ok(motor.includes('$op.' + it.id), 'motor não usa $op.' + it.id);
});

t('traduções completas (pt-BR, en, es)', () => {
  const fs = require('fs'); const path = require('path'); const vm = require('vm');
  const ctx = { localStorage: { getItem: () => null, setItem() {} }, navigator: { language: 'en-US' }, document: { querySelectorAll: () => [], documentElement: {} } };
  vm.createContext(ctx);
  vm.runInContext(fs.readFileSync(path.join(__dirname, '..', 'renderer', 'i18n.js'), 'utf8') + ';this.I18N = I18N; this.idioma = idioma;', ctx);
  const I = ctx.I18N;
  assert.deepStrictEqual(Object.keys(I), ['pt-BR', 'en', 'es']);
  assert.strictEqual(ctx.idioma, 'en');
  const html = fs.readFileSync(path.join(__dirname, '..', 'renderer', 'index.html'), 'utf8') + fs.readFileSync(path.join(__dirname, '..', 'renderer', 'app.js'), 'utf8');
  const usadas = new Set([...html.matchAll(/data-i18n(?:-html)?="([^"]+)"|\bt\('([\w.]+)'/g)].map((m) => m[1] || m[2]));
  for (const k of usadas) assert.ok(k in I['pt-BR'].ui || k.endsWith('.'), 'chave sem texto: ' + k);
  for (const m of require('../renderer/resultado').MEDIDAS) assert.ok('med.' + m.k in I['pt-BR'].ui, 'medida sem texto: ' + m.k);
  for (const k of ['formato', 'limite', 'invalida', 'site', 'rede']) assert.ok('apoio.chaveErro.' + k in I['pt-BR'].ui, k);
  for (const k of ['ok', 'pulou', 'erro', 'agora']) assert.ok('rel.st.' + k in I['pt-BR'].ui, k);
  for (const k of ['compat.testado', 'compat.win11', 'compat.win10', 'compat.antigo', 'aviso.edgeFirefox']) assert.ok(k in I['pt-BR'].ui, k);
  const etapas = Object.keys(I['pt-BR'].etapas);
  const motor = fs.readFileSync(path.join(__dirname, '..', 'motor', 'executar.ps1'), 'utf8');
  for (const m of motor.matchAll(/n = '(\w+)'/g)) assert.ok(etapas.includes(m[1]), 'etapa sem texto: ' + m[1]);
  for (const lang of ['en', 'es']) {
    const L = I[lang];
    for (const k of Object.keys(I['pt-BR'].ui)) assert.ok(L.ui[k], lang + ' sem ui.' + k);
    for (const k of etapas) assert.ok(L.etapas[k], lang + ' sem etapa ' + k);
    for (const g of [...o.OPCOES, ...o.PROGRAMAS]) assert.ok(g.id && L.grupos[g.id], lang + ' sem grupo ' + g.id);
    for (const g of o.OPCOES) for (const it of g.itens) {
      const x = L.op[it.id];
      assert.ok(x && x.t, lang + ' sem op ' + it.id);
      if (it.tipo === 'liga') assert.ok(x.d, lang + ' sem desc ' + it.id);
      else for (const e of it.escolhas) assert.ok(x.e && x.e[e.valor] && x.e[e.valor].r && x.e[e.valor].d, lang + ' sem escolha ' + it.id + '.' + e.valor);
    }
  }
});

t('progresso em tempo real', () => {
  const P = require('../renderer/progresso');
  const fs = require('fs'); const path = require('path');
  // o plano da tela tem que bater com a ordem e os filtros do motor
  const motor = fs.readFileSync(path.join(__dirname, '..', 'motor', 'executar.ps1'), 'utf8');
  const ordemMotor = [...motor.matchAll(/n = '(\w+)'/g)].map((m) => m[1]);
  const tudo = { ...o.padrao(), defender: 'desligar', edge: 'remover', numLock: true };
  assert.deepStrictEqual(P.planoEtapas(tudo), ordemMotor);
  const pouco = { ...o.padrao(), pontoRestauracao: false, backupRegistro: false, vigia: false, papelParede: false, windowsUpdate: 'normal', programas: [] };
  assert.deepStrictEqual(P.planoEtapas(pouco), ['extras', 'rodada1', 'rodada2', 'rodada3', 'rodada4', 'rodada5', 'rodada5b']);
  // anda sozinho dentro da etapa, nunca volta, nunca chega a 100% antes do fim
  const op = o.padrao(); const plano = P.planoEtapas(op);
  let agora = 0; const pr = P.novoProgresso(op, agora);
  let ultimo = 0;
  plano.forEach((k, i) => {
    P.aoEtapa(pr, { n: i + 1, total: plano.length }, agora);
    for (let s = 0; s < 10; s++) { agora += 30000; const c = P.calcular(pr, agora); assert.ok(c.frac >= ultimo && c.frac < 1, k + ' ' + c.frac); ultimo = c.frac; }
    P.aoFim(pr, { n: i + 1 }, agora);
  });
  const final = P.calcular(pr, agora).frac;
  assert.ok(final >= ultimo && final > 0.95 && final < 1, 'perto do fim: ' + final);
  assert.ok(P.calcular(pr, agora).restante !== null);
  pr.acabou = true; assert.strictEqual(P.calcular(pr, agora).frac, 1);
  // programas: avança pelo [i/N] do log
  const op2 = { ...o.padrao(), programas: ['A.A', 'B.B', 'C.C', 'D.D'] };
  const pr2 = P.novoProgresso(op2, 0); const pl2 = P.planoEtapas(op2);
  for (let i = 1; i < pl2.length; i++) { P.aoEtapa(pr2, { n: i, total: pl2.length }, 0); P.aoFim(pr2, { n: i }, 0); }
  P.aoEtapa(pr2, { n: pl2.length, total: pl2.length }, 0);
  P.aoLog(pr2, '[10:00:00] [3/4] Instalando C.C ...', 1000);
  const a = P.calcular(pr2, 1000).frac; assert.ok(a > 0.5 && a < 1, 'programas ' + a);
  assert.strictEqual(P.formatarTempo(125), '02:05');
});

t('perfis de 1 clique', () => {
  const secoes = require('../motor/secoes.json').map((s) => s.id);
  assert.ok(secoes.length > 40, 'secoes.json com ' + secoes.length);
  for (const p of o.PERFIS) {
    for (const s of p.pular) assert.ok(secoes.includes(s), p.id + ' pula grupo que não existe: ' + s);
    for (const k of Object.keys(p.op)) assert.ok(k in o.padrao(), p.id + ' mexe em opção que não existe: ' + k);
    const v = o.validar(o.aplicarPerfil(p.id), secoes).opcoes;
    assert.strictEqual(v.perfil, p.id);
    assert.deepStrictEqual(v.pular, p.pular);
  }
  const g = o.aplicarPerfil('gamer');
  assert.strictEqual(g.manterXbox, true);
  assert.ok(g.programas.includes('Valve.Steam'));
  assert.strictEqual(o.aplicarPerfil('notebook').hibernacaoOff, false);
  assert.strictEqual(o.aplicarPerfil('escritorio').manterRede, true);
  assert.deepStrictEqual(o.aplicarPerfil('xyz').pular, []);
});

t('modo avançado: só grupos que existem', () => {
  const secoes = require('../motor/secoes.json').map((s) => s.id);
  const { opcoes, avisos } = o.validar({ pular: ['rodada3.8', 'rodada9.1', '../x', 'rodada3.8', 5] }, secoes);
  assert.deepStrictEqual(opcoes.pular, ['rodada3.8']);
  assert.ok(avisos.includes('pulados'));
  // cada grupo tem nome nos 3 idiomas e o motor tem o Pular de cada um
  const { TITULOS } = require('../src/secoes');
  const fs = require('fs'); const path = require('path');
  const motor = fs.readdirSync(path.join(__dirname, '..', 'motor')).filter((f) => /^rodada.*\.ps1$/.test(f)).map((f) => fs.readFileSync(path.join(__dirname, '..', 'motor', f), 'utf8')).join('\n');
  for (const s of secoes) {
    assert.ok(TITULOS[s] && TITULOS[s].length === 3 && TITULOS[s].every(Boolean), 'grupo sem nome: ' + s);
    assert.ok(motor.includes(`if (-not (Pular '${s}')) {`), 'motor sem Pular ' + s);
  }
});

t('Firefox no idioma do programa', () => {
  const r = (lang) => o.validar({ edge: 'remover', programas: [], idioma: lang }).opcoes;
  assert.ok(r('pt-BR').instalar.includes('Mozilla.Firefox.pt-BR'));
  assert.ok(r('en').instalar.includes('Mozilla.Firefox'));
  assert.ok(r('es').instalar.includes('Mozilla.Firefox.es-ES'));
  assert.strictEqual(r('es').idioma, 'es');
  assert.ok(r('es').programas.includes('Mozilla.Firefox.pt-BR'), 'o id do catálogo não muda');
});

t('salvar e carregar configuração', () => {
  const secoes = require('../motor/secoes.json').map((s) => s.id);
  const op = { ...o.aplicarPerfil('gamer'), temaEscuro: false, pular: ['rodada4.17'] };
  const arq = JSON.stringify(o.exportarConfig(op, '1.3.0'));
  const c = o.importarConfig(arq, secoes);
  assert.ok(c.ok);
  assert.strictEqual(c.opcoes.temaEscuro, false);
  assert.strictEqual(c.opcoes.manterXbox, true);
  assert.deepStrictEqual(c.opcoes.pular, ['rodada4.17']);
  assert.strictEqual(o.importarConfig('{"a":1}').ok, false);
  assert.strictEqual(o.importarConfig('não é json').erro, 'json');
  assert.ok(o.importarConfig('\uFEFF' + arq, secoes).ok, 'aceita arquivo com BOM');
});

t('linha de comando (modo silencioso)', () => {
  let a = o.lerArgs(['--aplicar', '--aceito-risco', '--perfil', 'Gamer', '--reiniciar']);
  assert.strictEqual(a.acao, 'aplicar'); assert.strictEqual(a.perfil, 'gamer'); assert.ok(a.reiniciar); assert.strictEqual(a.erro, null);
  assert.ok(o.lerArgs(['--aplicar']).erro, 'sem aceitar o risco não aplica');
  assert.ok(o.lerArgs(['--aplicar', '--aceito-risco', '--perfil', 'turbo']).erro);
  assert.ok(o.lerArgs(['--desfazer', '--etapas', 'rodada4;rm']).erro);
  a = o.lerArgs(['--desfazer', '--etapas', 'rodada4,papel']);
  assert.strictEqual(a.acao, 'desfazer'); assert.strictEqual(a.etapas, 'rodada4,papel');
  a = o.lerArgs(['--config', 'C:\\x.json', '--aplicar', '--aceito-risco', '--sem-programas']);
  assert.strictEqual(a.config, 'C:\\x.json'); assert.ok(a.semProgramas);
  assert.strictEqual(o.lerArgs(['--resultado']).acao, null);
  assert.strictEqual(o.lerArgs([]).acao, null);
});

t('Antes x Depois', () => {
  const R = require('../renderer/resultado');
  const l = R.compararMedidas({ processos: 159, servicos: 110, ramUsadaGB: 3.2, cLivreGB: 40, bootSeg: null }, { processos: 74, servicos: 60, ramUsadaGB: 1.9, cLivreGB: 46 });
  const p = l.find((x) => x.k === 'processos');
  assert.strictEqual(p.dif, -85); assert.strictEqual(p.pct, -53); assert.ok(p.melhorou);
  assert.ok(l.find((x) => x.k === 'cLivreGB').melhorou, 'mais espaço livre é melhor');
  assert.ok(!l.some((x) => x.k === 'bootSeg'), 'sem medida não aparece');
  assert.strictEqual(R.destaque(l).k, 'processos');
  assert.strictEqual(R.destaque([]), null);
});

t('chave de apoio', () => {
  const a = require('../src/apoio');
  assert.strictEqual(a.normalizarChave(' xrf-ab12 cd34-EF56-gh78 '), 'XRF-AB12-CD34-EF56-GH78');
  assert.strictEqual(a.normalizarChave('XRF-123'), '');
  assert.strictEqual(a.PROGRAMA, 'XPC Booster OS');
});

console.log(`\n${n} testes ok`);
