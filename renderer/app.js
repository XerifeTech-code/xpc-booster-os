// XPC Booster OS - assistente (renderer). Fala com o main só por window.api.
'use strict';
const $ = (s) => document.querySelector(s);
const ORDEM = ['aviso', 'pc', 'opcoes', 'programas', 'revisao', 'aplicando', 'pronto'];
const estado = { cat: null, info: null, compat: null, op: null, ocupado: false, erros: 0, total: 0, modo: 'aplicar', tela: 'aviso', fim: null };

function esc(s) { return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.remove('oculto'); clearTimeout(toast.t); toast.t = setTimeout(() => t.classList.add('oculto'), 6000); }

function ir(passo) {
  if (estado.ocupado && passo !== 'pronto' && passo !== 'aplicando') return;
  const idx = ORDEM.indexOf(passo);
  estado.tela = passo;
  for (const s of document.querySelectorAll('.tela')) s.classList.add('oculto');
  $(`#tela-${passo}`).classList.remove('oculto');
  document.querySelectorAll('#passos li').forEach((li) => {
    const i = ORDEM.indexOf(li.dataset.passo);
    li.classList.toggle('atual', i === idx);
    li.classList.toggle('feito', i < idx);
  });
  $('main').scrollTop = 0;
  if (passo === 'pc') { if (estado.info && estado.compat) mostrarInfo(); carregarInfo(); }
  if (passo === 'revisao') montarRevisao();
}

// ---------- Seu PC ----------
async function carregarInfo() {
  const r = await window.api.info();
  if (!r.ok) { $('#compat').textContent = t('pc.erro') + (r.erro || ''); $('#compat').className = 'compat bloqueado'; return; }
  estado.info = r.info; estado.compat = r.compat;
  mostrarInfo();
}

function mostrarInfo() {
  const i = estado.info, compat = estado.compat;
  $('#compat').textContent = compat.chave ? t('compat.' + compat.chave) : compat.texto;
  $('#compat').className = 'compat ' + compat.nivel;
  const linhas = [
    [t('info.windows'), `${i.windows}`], [t('info.versao'), `${i.versao || '-'} (build ${i.build}.${i.ubr})`],
    [t('info.cpu'), `${i.cpu} (${t('info.nucleos', { c: i.nucleos, t: i.threads })})`], [t('info.ram'), `${i.ramGB} GB (${t('info.livres', { n: i.ramLivreGB })})`],
    [t('info.disco'), `${i.disco || '-'} · ${t('info.livres', { n: i.cLivreGB })}`], [t('info.bateria'), i.bateria ? t('info.notebook') : t('info.desktop')],
    [t('info.processos'), i.processos], [t('info.servicos'), i.servicos],
    [t('info.defender'), !i.defenderPresente ? t('info.defAusente') : (i.tempoReal ? t('info.defLigado') : t('info.defTempoReal'))],
    [t('info.winget'), i.winget ? t('info.wingetOk') : t('info.wingetNao')],
  ];
  $('#info').innerHTML = linhas.map(([r2, v]) => `<div class="info"><div class="r">${esc(r2)}</div><div class="v">${esc(v)}</div></div>`).join('');
  $('#btn-pc-ok').disabled = compat.nivel === 'bloqueado';
  marcarAplicado();
}

function marcarAplicado() {
  const i = estado.info;
  if (i && i.aplicadas && i.aplicadas.length) {
    $('#ja-aplicado').classList.remove('oculto');
    $('#ja-aplicado-data').textContent = i.aplicadoEm ? t('ja.em', { d: i.aplicadoEm }) : '';
  } else $('#ja-aplicado').classList.add('oculto');
}

// ---------- Opções ----------
function montarOpcoes() {
  const box = $('#opcoes');
  box.innerHTML = '';
  for (const g of estado.cat.opcoes) {
    const sec = document.createElement('div');
    sec.className = 'grupo';
    sec.innerHTML = `<h3>${esc(tGrupo(g))}</h3>`;
    for (const it of g.itens) {
      const el = document.createElement('div');
      el.className = 'opcao'; el.dataset.id = it.id;
      if (it.tipo === 'liga') {
        el.innerHTML = `<div class="txt"><div class="t">${esc(tOp(it, 'titulo'))}</div><div class="d">${esc(tOp(it, 'desc'))}</div></div>
          <label class="chave"><input type="checkbox" ${estado.op[it.id] ? 'checked' : ''}><span></span></label>`;
        el.querySelector('input').addEventListener('change', (e) => { estado.op[it.id] = e.target.checked; atualizarDependencias(); });
      } else {
        el.innerHTML = `<div class="txt"><div class="t">${esc(tOp(it, 'titulo'))}</div><div class="escolhas">${it.escolhas.map((c) =>
          `<div class="escolha ${c.valor === 'desligar' || c.valor === 'remover' ? 'perigo' : ''} ${estado.op[it.id] === c.valor ? 'sel' : ''}" data-v="${esc(c.valor)}"><div class="t">${esc(tEscolha(it, c, 'rotulo'))}</div><div class="d">${esc(tEscolha(it, c, 'desc'))}</div></div>`).join('')}</div></div>`;
        el.querySelectorAll('.escolha').forEach((c) => c.addEventListener('click', () => {
          estado.op[it.id] = c.dataset.v;
          el.querySelectorAll('.escolha').forEach((x) => x.classList.toggle('sel', x === c));
          atualizarDependencias();
        }));
      }
      sec.appendChild(el);
    }
    box.appendChild(sec);
  }
  atualizarDependencias();
}

function atualizarDependencias() {
  for (const g of estado.cat.opcoes) for (const it of g.itens) {
    if (!it.so) continue;
    const ok = Object.entries(it.so).every(([k, v]) => estado.op[k] === v);
    const el = document.querySelector(`.opcao[data-id="${it.id}"]`);
    el.classList.toggle('desativada', !ok);
    const inp = el.querySelector('input');
    inp.disabled = !ok;
    if (!ok) { inp.checked = false; estado.op[it.id] = false; }
  }
}

// ---------- Programas ----------
function montarProgramas() {
  const box = $('#programas');
  box.innerHTML = '';
  for (const g of estado.cat.programas) {
    const sec = document.createElement('div');
    sec.className = 'grupo';
    sec.innerHTML = `<h3>${esc(tGrupo(g))}</h3><div class="progs"></div>`;
    for (const p of g.itens) {
      const lab = document.createElement('label');
      const sel = estado.op.programas.includes(p.id);
      lab.className = 'prog' + (sel ? ' sel' : '');
      lab.innerHTML = `<input type="checkbox" ${sel ? 'checked' : ''}><span>${esc(tProg(p))}</span>`;
      lab.querySelector('input').addEventListener('change', (e) => {
        const s = new Set(estado.op.programas);
        e.target.checked ? s.add(p.id) : s.delete(p.id);
        estado.op.programas = [...s];
        lab.classList.toggle('sel', e.target.checked);
      });
      sec.querySelector('.progs').appendChild(lab);
    }
    box.appendChild(sec);
  }
}

// ---------- Revisão ----------
function rotulo(it, v) {
  if (it.tipo === 'liga') return v ? t('rev.sim') : t('rev.nao');
  const c = it.escolhas.find((x) => x.valor === v);
  return c ? tEscolha(it, c, 'rotulo') : v;
}
async function montarRevisao() {
  const { opcoes, avisos } = await window.api.validar(estado.op);
  estado.op = opcoes;
  const nomes = Object.fromEntries(estado.cat.programas.flatMap((g) => g.itens.map((p) => [p.id, tProg(p)])));
  let html = avisos.length ? `<p class="avisos">${avisos.map((a) => esc(t('aviso.' + a))).join('<br>')}</p>` : '';
  html += '<div class="rev">';
  for (const g of estado.cat.opcoes) for (const it of g.itens) {
    if (it.so && !Object.entries(it.so).every(([k, v]) => opcoes[k] === v)) continue;
    const v = opcoes[it.id];
    const perigo = v === 'desligar' || v === 'remover' || (it.id === 'smartAppControlOff' && v);
    html += `<div class="r">${esc(tOp(it, 'titulo'))}</div><div class="v ${perigo ? 'perigo' : ''}">${esc(rotulo(it, v))}</div>`;
  }
  html += `<div class="r">${t('rev.programas')}</div><div class="v">${opcoes.programas.length ? esc(opcoes.programas.map((p) => nomes[p] || p).join(', ')) : t('rev.nenhum')}</div></div>`;
  $('#revisao').innerHTML = html;
  verificarAdulteracao();
}

function verificarAdulteracao() {
  const precisa = estado.op.defender === 'desligar' && estado.info && estado.info.defenderPresente && estado.info.tamper;
  $('#adulteracao').classList.toggle('oculto', !precisa);
  $('#btn-aplicar').disabled = !!precisa;
}

// ---------- Aplicar / desfazer ----------
function iniciarProgresso(chaveTitulo, op) {
  estado.ocupado = true; estado.erros = 0; estado.total = 0; estado.etapa = null;
  $('#aplicando-titulo').dataset.i18n = chaveTitulo;
  $('#aplicando-titulo').textContent = t(chaveTitulo);
  $('#log').textContent = ''; $('#lista-etapas').innerHTML = ''; $('#acao-atual').textContent = '';
  $('#etapa-atual').textContent = t('apl.preparando'); $('#contagem').textContent = '';
  $('#barra').classList.remove('fim'); $('#giro').classList.remove('parado');
  estado.prog = novoProgresso(op, Date.now());
  clearInterval(estado.relogio);
  estado.relogio = setInterval(atualizarProgresso, 500);
  atualizarProgresso();
  ir('aplicando');
}

// Roda a cada meio segundo: barra, %, tempo, tempo restante e sinal de "ainda trabalhando".
function atualizarProgresso() {
  const pr = estado.prog;
  if (!pr) return;
  const agora = Date.now();
  const c = calcular(pr, agora);
  const pct = Math.floor(c.frac * 100);
  $('#barra').style.width = (c.frac * 100).toFixed(1) + '%';
  $('#pct').textContent = pct + '%';
  $('#tempo').innerHTML = t('apl.tempo', { t: '<b>' + formatarTempo(c.decorrido) + '</b>' });
  $('#restante').innerHTML = pr.acabou ? '' : (c.restante == null ? esc(t('apl.calculando'))
    : (c.restante < 60 ? esc(t('apl.quaseLa')) : t('apl.restante', { t: '<b>~' + Math.ceil(c.restante / 60) + ' min</b>' })));
  const parado = Math.round((agora - pr.ultimo) / 1000);
  const vivo = $('#vivo');
  if (pr.acabou) { vivo.textContent = ''; }
  else if (parado >= 45) { vivo.className = 'vivo lento'; vivo.textContent = t('apl.demorado', { s: parado }); }
  else { vivo.className = 'vivo'; vivo.textContent = parado < 3 ? t('apl.ativo') : t('apl.vivo', { s: parado }); }
  window.api.barraTarefas && window.api.barraTarefas(pr.acabou ? -1 : c.frac);
}

window.api.aoProgresso((d) => {
  const agora = Date.now();
  if (d.tipo === 'etapa') {
    estado.total = d.total;
    estado.etapa = d;
    if (estado.prog) aoEtapa(estado.prog, d, agora);
    $('#etapa-atual').textContent = tEtapa(d.chave, d.nome);
    $('#contagem').textContent = t('apl.contagem', { n: d.n, t: d.total });
    const li = document.createElement('li');
    li.id = `et-${d.n}`; li.className = 'agora'; li.dataset.chave = d.chave || ''; li.dataset.nome = d.nome; li.textContent = tEtapa(d.chave, d.nome);
    $('#lista-etapas').appendChild(li);
  } else if (d.tipo === 'fim') {
    if (estado.prog) aoFim(estado.prog, d, agora);
    const li = $(`#et-${d.n}`);
    if (li) li.className = d.codigo === 0 ? 'ok' : (d.codigo === 1 ? 'pulou' : 'erro');
    if (li && d.codigo === 1) li.title = t('apl.jaAplicado');
    if (d.codigo > 1 || d.codigo < 0) estado.erros++;
  } else {
    if (estado.prog) aoLog(estado.prog, d.texto, agora);
    const linha = String(d.texto).replace(/^\[\d\d:\d\d:\d\d\]\s*/, '').trim();
    if (linha) $('#acao-atual').textContent = '› ' + linha;
    const pre = $('#log');
    const fim = pre.scrollTop + pre.clientHeight >= pre.scrollHeight - 30;
    pre.textContent += d.texto + '\n';
    if (fim) pre.scrollTop = pre.scrollHeight;
  }
  atualizarProgresso();
});

async function aplicar() {
  iniciarProgresso('apl.otimizando', estado.op);
  estado.modo = 'aplicar';
  const r = await window.api.aplicar(estado.op);
  estado.ocupado = false;
  terminar(r, 'pronto.ok', 'pronto.okAvisos');
}

async function desfazer() {
  if (!confirm(t('apl.confirmaDesfazer'))) return;
  iniciarProgresso('apl.desfazendo', null);
  estado.modo = 'desfazer';
  const r = await window.api.desfazer();
  estado.ocupado = false;
  terminar(r, 'pronto.desfeito', 'pronto.desfeitoAvisos');
}

function terminar(r, okTitulo, avisoTitulo) {
  const comErro = estado.erros > 0 || !r.ok;
  let duracao = 0;
  if (estado.prog) { estado.prog.acabou = true; duracao = (Date.now() - estado.prog.inicio) / 1000; atualizarProgresso(); }
  clearInterval(estado.relogio);
  $('#barra').style.width = '100%'; $('#barra').classList.add('fim'); $('#giro').classList.add('parado');
  $('#pct').textContent = '100%';
  estado.fim = { comErro, okTitulo, avisoTitulo, erros: estado.erros, duracao };
  mostrarFim();
  estado.info = null;
  ir('pronto');
}
function mostrarFim() {
  const f = estado.fim;
  if (!f) return;
  $('#pronto-titulo').textContent = t(f.comErro ? f.avisoTitulo : f.okTitulo);
  $('#pronto-resumo').innerHTML = '<p>' + esc(f.comErro ? t('pronto.erros', { n: f.erros }) : (estado.modo === 'aplicar' ? t('pronto.resumoAplicar') : t('pronto.resumoDesfazer'))) + '</p>'
    + (f.duracao ? '<p class="pequeno">' + esc(t('pronto.duracao', { t: formatarTempo(f.duracao) })) + '</p>' : '');
}

// ---------- Idioma ----------
function montarSeletorIdioma() {
  const s = $('#idioma');
  s.innerHTML = IDIOMAS.map((k) => `<option value="${k}" ${k === idioma ? 'selected' : ''}>${esc(I18N[k].nome)}</option>`).join('');
  s.addEventListener('change', () => trocarIdioma(s.value));
}

// Troca o idioma na hora, sem perder o que já foi escolhido
function trocarIdioma(novo) {
  aplicarIdioma(novo);
  $('#idioma').value = idioma;
  $('#versao').textContent = t('versao', { v: estado.cat.versao });
  montarOpcoes(); montarProgramas();
  if (estado.info && estado.compat) mostrarInfo();
  else $('#compat').textContent = estado.compat ? t('compat.' + estado.compat.chave) : t('pc.lendo');
  if (estado.tela === 'revisao') montarRevisao();
  document.querySelectorAll('#lista-etapas li').forEach((li) => { li.textContent = tEtapa(li.dataset.chave, li.dataset.nome); if (li.className === 'pulou') li.title = t('apl.jaAplicado'); });
  atualizarProgresso();
  if (estado.etapa) { $('#etapa-atual').textContent = tEtapa(estado.etapa.chave, estado.etapa.nome); $('#contagem').textContent = t('apl.contagem', { n: estado.etapa.n, t: estado.etapa.total }); }
  mostrarFim();
}

// ---------- Início ----------
async function iniciar() {
  estado.cat = await window.api.catalogo();
  estado.op = JSON.parse(JSON.stringify(estado.cat.padrao));
  montarSeletorIdioma();
  aplicarIdioma();
  $('#compat').textContent = t('pc.lendo');
  $('#versao').textContent = t('versao', { v: estado.cat.versao });
  montarOpcoes(); montarProgramas();
  $('#aceito').addEventListener('change', (e) => { $('#btn-comecar').disabled = !e.target.checked; });
  $('#btn-comecar').addEventListener('click', () => ir('pc'));
  $('#btn-pc-ok').addEventListener('click', () => ir('opcoes'));
  $('#btn-aplicar').addEventListener('click', aplicar);
  $('#btn-desfazer').addEventListener('click', desfazer);
  $('#btn-reiniciar').addEventListener('click', async () => { await window.api.reiniciar(); toast(t('toast.reiniciando')); });
  $('#btn-reverificar').addEventListener('click', async () => {
    $('#adulteracao-estado').textContent = t('adult.verificando');
    const r = await window.api.info();
    if (r.ok) { estado.info = r.info; }
    verificarAdulteracao();
    $('#adulteracao-estado').textContent = estado.info && estado.info.tamper ? t('adult.ligada') : t('adult.desligada');
  });
  $('#prog-nenhum').addEventListener('click', () => { estado.op.programas = []; montarProgramas(); });
  $('#prog-padrao').addEventListener('click', () => { estado.op.programas = [...estado.cat.padrao.programas]; montarProgramas(); });
  document.querySelectorAll('[data-ir]').forEach((b) => b.addEventListener('click', () => ir(b.dataset.ir)));
  document.querySelectorAll('[data-abrir]').forEach((b) => b.addEventListener('click', () => window.api.abrir(b.dataset.abrir)));
  window.api.aoAviso((m) => toast(t(m)));
  ir('aviso');
  // lê o PC em segundo plano para já mostrar se foi aplicado antes
  window.api.info().then((r) => { if (r.ok) { estado.info = r.info; estado.compat = r.compat; marcarAplicado(); } });
}
iniciar();
