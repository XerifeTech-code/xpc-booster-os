// XPC Booster OS - assistente (renderer). Fala com o main só por window.api.
'use strict';
const $ = (s) => document.querySelector(s);
const ORDEM = ['aviso', 'pc', 'opcoes', 'programas', 'revisao', 'aplicando', 'pronto'];
const estado = { cat: null, info: null, compat: null, op: null, ocupado: false, erros: 0, total: 0, modo: 'aplicar', tela: 'aviso', fim: null, res: null, anuncio: null, previa: null };

function esc(s) { return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.remove('oculto'); clearTimeout(toast.t); toast.t = setTimeout(() => t.classList.add('oculto'), 6000); }
const num = (v, dec) => Number(v).toLocaleString(idioma === 'en' ? 'en-US' : (idioma === 'es' ? 'es-ES' : 'pt-BR'), { minimumFractionDigits: dec || 0, maximumFractionDigits: dec || 0 });

function ir(passo) {
  if (estado.ocupado && passo !== 'pronto' && passo !== 'aplicando') return;
  const idx = ORDEM.indexOf(passo);
  estado.tela = passo;
  for (const s of document.querySelectorAll('.tela')) s.classList.add('oculto');
  $(`#tela-${passo}`).classList.remove('oculto');
  document.querySelectorAll('#passos li').forEach((li) => {
    const i = ORDEM.indexOf(li.dataset.passo);
    li.classList.toggle('atual', i === idx);
    li.classList.toggle('feito', idx >= 0 && i < idx);
  });
  $('main').scrollTop = 0;
  if (passo === 'pc') { if (estado.info && estado.compat) mostrarInfo(); carregarInfo(); }
  if (passo === 'revisao') montarRevisao();
  mostrarAnuncios();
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
    [t('info.disco'), `${i.disco || '-'} · ${t('info.livres', { n: i.cLivreGB })}`], [t('info.bateria'), i.bateria ? t('info.notebook') + (i.bateriaPct != null ? ` (${i.bateriaPct}%${i.naTomada ? ', ' + t('info.naTomada') : ''})` : '') : t('info.desktop')],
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
  const etapas = i && i.aplicadas ? i.aplicadas.filter((e) => e !== 'vigia') : [];
  if (etapas.length) {
    $('#ja-aplicado').classList.remove('oculto');
    $('#ja-aplicado-data').textContent = i.aplicadoEm ? t('ja.em', { d: i.aplicadoEm }) : '';
    $('#btn-ver-resultado').classList.toggle('oculto', !i.temAntes);
    $('#vigia-linha').textContent = i.vigia ? t('vigia.ligado') : '';
  } else $('#ja-aplicado').classList.add('oculto');
}

// ---------- Perfis ----------
function montarPerfis() {
  const box = $('#perfis');
  box.innerHTML = estado.cat.perfis.map((p) => `<div class="perfil ${estado.op.perfil === p.id ? 'sel' : ''}" data-p="${esc(p.id)}"><div class="t">${esc(tPerfil(p, 'nome'))}</div><div class="d">${esc(tPerfil(p, 'desc'))}</div></div>`).join('')
    + `<div class="perfil personalizado ${estado.op.perfil === 'personalizado' ? 'sel' : ''}" data-p="personalizado"><div class="t">${esc(t('perfil.personalizado'))}</div><div class="d">${esc(t('perfil.personalizadoD'))}</div></div>`;
  box.querySelectorAll('.perfil').forEach((el) => el.addEventListener('click', async () => {
    if (el.dataset.p === 'personalizado') return;
    const idio = estado.op.idioma;
    estado.op = await window.api.perfil(el.dataset.p);
    estado.op.idioma = idio;
    montarOpcoes(); montarProgramas(); montarAvancado(); montarPerfis();
    toast(t('perfil.aplicado', { p: tPerfil(estado.cat.perfis.find((x) => x.id === el.dataset.p), 'nome') }));
  }));
}
function virouPersonalizado() {
  if (estado.op.perfil !== 'personalizado') { estado.op.perfil = 'personalizado'; document.querySelectorAll('.perfil').forEach((p) => p.classList.toggle('sel', p.dataset.p === 'personalizado')); }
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
        el.querySelector('input').addEventListener('change', (e) => { estado.op[it.id] = e.target.checked; virouPersonalizado(); atualizarDependencias(); });
      } else {
        el.innerHTML = `<div class="txt"><div class="t">${esc(tOp(it, 'titulo'))}</div><div class="escolhas">${it.escolhas.map((c) =>
          `<div class="escolha ${c.valor === 'desligar' || c.valor === 'remover' ? 'perigo' : ''} ${estado.op[it.id] === c.valor ? 'sel' : ''}" data-v="${esc(c.valor)}"><div class="t">${esc(tEscolha(it, c, 'rotulo'))}</div><div class="d">${esc(tEscolha(it, c, 'desc'))}</div></div>`).join('')}</div></div>`;
        el.querySelectorAll('.escolha').forEach((c) => c.addEventListener('click', () => {
          estado.op[it.id] = c.dataset.v;
          el.querySelectorAll('.escolha').forEach((x) => x.classList.toggle('sel', x === c));
          virouPersonalizado(); atualizarDependencias();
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

// ---------- Modo avançado ----------
const ETAPA_NOME = { rodada1: 'R1', rodada2: 'R2', rodada3: 'R3', rodada4: 'R4', rodada5: 'R5', rodada5b: 'R5b' };
function nomeSecao(s) { return s.nomes[{ pt: 0, en: 1, es: 2 }[idioma] ?? 0] || s.titulo; }
function montarAvancado() {
  const pular = new Set(estado.op.pular || []);
  const box = $('#av-lista');
  const porEtapa = {};
  for (const s of estado.cat.secoes) (porEtapa[s.etapa] = porEtapa[s.etapa] || []).push(s);
  box.innerHTML = Object.entries(porEtapa).map(([e, lista]) => `<div class="av-etapa"><h3>${esc(tEtapa(e, e))} <span class="pequeno">${ETAPA_NOME[e] || ''}</span></h3>`
    + lista.map((s) => `<label class="av-item ${pular.has(s.id) ? 'off' : ''}"><input type="checkbox" data-s="${esc(s.id)}" ${pular.has(s.id) ? '' : 'checked'}>
      <div><div class="t">${esc(nomeSecao(s))} <span class="pequeno">${s.ajustes ? '· ' + esc(t('av.ajustes', { n: s.ajustes })) : ''}</span></div>
      ${s.itens.length ? `<ul class="av-det">${s.itens.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}</div></label>`).join('') + '</div>').join('');
  box.querySelectorAll('input[data-s]').forEach((inp) => inp.addEventListener('change', () => {
    const p = new Set(estado.op.pular || []);
    inp.checked ? p.delete(inp.dataset.s) : p.add(inp.dataset.s);
    estado.op.pular = [...p];
    inp.closest('.av-item').classList.toggle('off', !inp.checked);
    virouPersonalizado(); resumoAvancado();
  }));
  resumoAvancado();
}
function resumoAvancado() {
  const n = (estado.op.pular || []).length, tot = estado.cat.secoes.length;
  $('#av-resumo').textContent = n ? t('av.resumoPulados', { n, t: tot }) : t('av.resumoTodos', { t: tot });
}

// ---------- Programas ----------
function montarProgramas() {
  const box = $('#programas');
  box.innerHTML = '';
  for (const g of estado.cat.programas) {
    const sec = document.createElement('div');
    sec.className = 'grupo' + (g.id === 'xerife' ? ' grupo-xerife' : '');
    sec.innerHTML = `<h3>${esc(tGrupo(g))}</h3>${g.id === 'xerife' ? `<p class="pequeno">${esc(t('prog.xerifeD'))}</p>` : ''}<div class="progs"></div>`;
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
  estado.op.idioma = idioma;
  const { opcoes, avisos } = await window.api.validar(estado.op);
  estado.op = opcoes;
  const nomes = Object.fromEntries(estado.cat.programas.flatMap((g) => g.itens.map((p) => [p.id, tProg(p)])));
  let html = avisos.length ? `<p class="avisos">${avisos.map((a) => esc(t('aviso.' + a, { n: opcoes.pular.length }))).join('<br>')}</p>` : '';
  html += '<div class="rev">';
  const perfil = estado.cat.perfis.find((p) => p.id === opcoes.perfil);
  html += `<div class="r">${esc(t('perfil.h'))}</div><div class="v">${esc(perfil ? tPerfil(perfil, 'nome') : t('perfil.personalizado'))}</div>`;
  for (const g of estado.cat.opcoes) for (const it of g.itens) {
    if (it.so && !Object.entries(it.so).every(([k, v]) => opcoes[k] === v)) continue;
    const v = opcoes[it.id];
    if (g.id === 'pos' && !v) continue;
    const perigo = v === 'desligar' || v === 'remover' || (it.id === 'smartAppControlOff' && v);
    html += `<div class="r">${esc(tOp(it, 'titulo'))}</div><div class="v ${perigo ? 'perigo' : ''}">${esc(rotulo(it, v))}</div>`;
  }
  html += `<div class="r">${t('av.titulo')}</div><div class="v">${opcoes.pular.length ? esc(opcoes.pular.map((id) => { const s = estado.cat.secoes.find((x) => x.id === id); return s ? nomeSecao(s) : id; }).join(', ')) : esc(t('av.nenhumPulado'))}</div>`;
  html += `<div class="r">${t('rev.programas')}</div><div class="v">${opcoes.programas.length ? esc(opcoes.programas.map((p) => nomes[p] || p).join(', ')) : t('rev.nenhum')}</div></div>`;
  $('#revisao').innerHTML = html;
  montarConferencias();
  if (estado.previa) mostrarPrevia(estado.previa);
  verificarAdulteracao();
}

// espaço livre e bateria antes de começar
function montarConferencias() {
  const i = estado.info;
  let html = '';
  let bloqueia = false;
  if (i) {
    if (i.cLivreGB < 2) { html += `<div class="cartao erro-c">${esc(t('conf.semEspaco', { n: i.cLivreGB }))}</div>`; bloqueia = true; }
    else if (i.cLivreGB < 8) html += `<div class="cartao alerta">${esc(t('conf.poucoEspaco', { n: i.cLivreGB }))}</div>`;
    if (i.bateria && !i.naTomada) html += `<div class="cartao alerta">${esc(t('conf.bateria', { n: i.bateriaPct ?? '?' }))}</div>`;
  }
  $('#conferencias').innerHTML = html;
  estado.semEspaco = bloqueia;
}

function verificarAdulteracao() {
  const precisa = estado.op.defender === 'desligar' && estado.info && estado.info.defenderPresente && estado.info.tamper;
  $('#adulteracao').classList.toggle('oculto', !precisa);
  $('#btn-aplicar').disabled = !!precisa || !!estado.semEspaco;
}

// ---------- Prévia ----------
async function verPrevia() {
  const b = $('#btn-previa');
  b.disabled = true; $('#previa').innerHTML = `<p class="pequeno">${esc(t('prev.lendo'))}</p>`;
  estado.op.idioma = idioma;
  const r = await window.api.previa(estado.op);
  b.disabled = false;
  if (!r.ok) { $('#previa').innerHTML = `<p class="avisos">${esc(t('prev.erro'))}</p>`; return; }
  estado.previa = r.previa;
  mostrarPrevia(r.previa);
}
function mostrarPrevia(p) {
  const e = p.espacoGB || {};
  const gb = (v) => num(v, 1) + ' GB';
  const svc = p.servicos || [];
  const lista = (arr, f) => arr.length ? `<ul class="prev-lista">${arr.slice(0, 80).map(f).join('')}</ul>${arr.length > 80 ? `<p class="pequeno">+${arr.length - 80}</p>` : ''}` : `<p class="pequeno">${esc(t('prev.nada'))}</p>`;
  $('#previa').innerHTML = `<div class="prev-num">
      <div><b>${svc.length}</b><span>${esc(t('prev.servicos'))}</span><small>${esc(t('prev.rodandoAgora', { n: p.servicosRodando || 0 }))}</small></div>
      <div><b>${(p.apps || []).length}</b><span>${esc(t('prev.apps'))}</span></div>
      <div><b>${p.tarefasAtivas}</b><span>${esc(t('prev.tarefas'))}</span></div>
      <div><b>${gb((e.temporarios || 0) + (e.cacheUpdate || 0) + (e.hibernacao || 0))}</b><span>${esc(t('prev.espaco'))}</span><small>${esc(e.limpezaProfunda ? t('prev.maisResetBase') : '')}</small></div>
    </div>
    ${p.etapasJaFeitas && p.etapasJaFeitas.length ? `<p class="pequeno">${esc(t('prev.jaFeitas', { n: p.etapasJaFeitas.length }))}</p>` : ''}
    ${(p.programasSaem || []).length ? `<p>${esc(t('prev.programasSaem'))} <b>${esc(p.programasSaem.join(', '))}</b></p>` : ''}
    <details><summary>${esc(t('prev.verServicos'))} (${svc.length})</summary>${lista(svc, (s) => `<li>${esc(s.exibe)} <span class="pequeno">→ ${esc(s.para === 'Manual' ? t('prev.manual') : t('prev.desativado'))}${s.rodando ? ' · ' + esc(t('prev.rodando')) : ''}</span></li>`)}</details>
    <details><summary>${esc(t('prev.verApps'))} (${(p.apps || []).length})</summary>${lista(p.apps || [], (a) => `<li>${esc(a)}</li>`)}</details>
    <details><summary>${esc(t('prev.verEspaco'))}</summary><ul class="prev-lista"><li>${esc(t('prev.temp'))}: ${gb(e.temporarios || 0)}</li><li>${esc(t('prev.cacheWu'))}: ${gb(e.cacheUpdate || 0)}</li><li>${esc(t('prev.hiber'))}: ${gb(e.hibernacao || 0)}</li></ul></details>`;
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
  estado.op.idioma = idioma;
  iniciarProgresso('apl.otimizando', estado.op);
  estado.modo = 'aplicar';
  const r = await window.api.aplicar(estado.op);
  estado.ocupado = false;
  terminar(r, 'pronto.ok', 'pronto.okAvisos');
}

async function desfazer(etapas) {
  if (!etapas && !confirm(t('apl.confirmaDesfazer'))) return;
  iniciarProgresso('apl.desfazendo', null);
  estado.modo = 'desfazer';
  const r = await window.api.desfazer(etapas || []);
  estado.ocupado = false;
  terminar(r, 'pronto.desfeito', 'pronto.desfeitoAvisos');
}

function abrirDesfazerEtapas() {
  const feitas = (estado.info && estado.info.aplicadas) || [];
  const ordem = ['vigia', 'posformatacao', 'edge', 'defender', 'update', 'rodada5b', 'rodada5', 'rodada4', 'rodada3', 'rodada2', 'rodada1', 'papel', 'extras'];
  const lista = ordem.filter((e) => feitas.includes(e));
  $('#desf-lista').innerHTML = lista.map((e) => `<label class="prog"><input type="checkbox" value="${esc(e)}"><span>${esc(tEtapa(e, e))}</span></label>`).join('') || `<p>${esc(t('desf.nada'))}</p>`;
  $('#modal-desfazer').classList.remove('oculto');
}

function terminar(r, okTitulo, avisoTitulo) {
  const comErro = estado.erros > 0 || !r.ok;
  let duracao = 0;
  if (estado.prog) { estado.prog.acabou = true; duracao = (Date.now() - estado.prog.inicio) / 1000; atualizarProgresso(); }
  clearInterval(estado.relogio);
  $('#barra').style.width = '100%'; $('#barra').classList.add('fim'); $('#giro').classList.add('parado');
  $('#pct').textContent = '100%';
  estado.fim = { comErro, okTitulo, avisoTitulo, erros: estado.erros, duracao, codigo: r.codigo };
  estado.ultimaLista = [...document.querySelectorAll('#lista-etapas li')].map((li) => ({ nome: li.textContent, cls: li.className }));
  mostrarFim();
  estado.info = null;
  estado.previa = null;
  ir('pronto');
  window.api.info().then((x) => { if (x.ok) { estado.info = x.info; estado.compat = x.compat; marcarAplicado(); } });
}
function mostrarFim() {
  const f = estado.fim;
  if (!f) return;
  $('#pronto-titulo').textContent = t(f.comErro ? f.avisoTitulo : f.okTitulo);
  let msg = f.comErro ? t('pronto.erros', { n: f.erros }) : (estado.modo === 'aplicar' ? t('pronto.resumoAplicar') : t('pronto.resumoDesfazer'));
  if (f.codigo === 3) msg = t('conf.semEspacoFim');
  $('#pronto-resumo').innerHTML = '<p>' + esc(msg) + '</p>'
    + (f.duracao ? '<p class="pequeno">' + esc(t('pronto.duracao', { t: formatarTempo(f.duracao) })) + '</p>' : '');
  $('#pronto-depois').classList.toggle('oculto', estado.modo !== 'aplicar');
  $('#btn-relatorio-pronto').classList.toggle('oculto', estado.modo !== 'aplicar');
}

// ---------- Antes x Depois ----------
const ROTULO_MEDIDA = (k) => t('med.' + k);
async function abrirResultado(medirAgora) {
  for (const s of document.querySelectorAll('.tela')) s.classList.add('oculto');
  $('#tela-resultado').classList.remove('oculto');
  estado.tela = 'resultado';
  document.querySelectorAll('#passos li').forEach((li) => li.classList.remove('atual'));
  $('#res-carregando').classList.remove('oculto'); $('#res-quadro').classList.add('oculto');
  const r = await window.api.resultado(!!medirAgora);
  estado.res = r;
  mostrarResultado();
  mostrarAnuncios();
}
function mostrarResultado() {
  const r = estado.res;
  if (!r) return;
  $('#res-carregando').classList.add('oculto');
  if (!r.antes || !r.depois) { $('#res-carregando').classList.remove('oculto'); $('#res-carregando').textContent = t('res.semAntes'); return; }
  const linhas = compararMedidas(r.antes, r.depois);
  const d = destaque(linhas);
  $('#res-destaque').innerHTML = d ? `<b>${esc(Math.abs(d.pct) + '%')}</b><span>${esc(t('res.menos', { m: ROTULO_MEDIDA(d.k).toLowerCase() }))}</span>` : '';
  $('#res-pc').textContent = t('res.quando', { a: new Date(r.antes.data).toLocaleDateString(), d: new Date(r.depois.data).toLocaleDateString() });
  $('#res-grade').innerHTML = linhas.map((l) => `<div class="res-item ${l.igual ? '' : (l.melhorou ? 'bom' : 'ruim')}"><div class="r">${esc(ROTULO_MEDIDA(l.k))}</div>
    <div class="vs"><span class="a">${esc(num(l.antes, l.dec))}${l.un ? ' ' + l.un : ''}</span><span class="seta">→</span><span class="d">${esc(num(l.depois, l.dec))}${l.un ? ' ' + l.un : ''}</span></div>
    <div class="dif">${l.igual ? '=' : (l.dif > 0 ? '+' : '') + esc(num(l.dif, l.dec)) + (l.pct ? ` (${l.pct > 0 ? '+' : ''}${l.pct}%)` : '')}</div></div>`).join('');
  $('#res-quadro').classList.remove('oculto');
  $('#res-nota').textContent = r.depois.ligadoHaMin != null && r.depois.ligadoHaMin < 2 ? t('res.notaCedo') : (r.depois.ligadoHaMin > 60 * 24 * 7 ? '' : t('res.nota'));
  mostrarVigia(r.vigia, r.usadas);
}
function mostrarVigia(v, usadas) {
  const box = $('#res-vigia');
  if (!usadas || !usadas.vigia) { box.innerHTML = `<p class="pequeno">${esc(t('vigia.desligado'))}</p>`; return; }
  if (!v) { box.innerHTML = `<h2>${esc(t('vigia.h'))}</h2><p class="pequeno">${esc(t('vigia.aindaNao'))}</p>`; return; }
  const quando = new Date(v.data).toLocaleString();
  let html = `<h2>${esc(t('vigia.h'))}</h2><p>${esc(t('vigia.ultima', { d: quando }))} `;
  html += esc(v.reaplicados ? t('vigia.reaplicou', { n: v.reaplicados }) : (v.diferencas && !v.atualizou ? t('vigia.diferente', { n: v.diferencas }) : t('vigia.tudoOk'))) + '</p>';
  if (v.manutencao && v.manutencao.data) html += `<p class="pequeno">${esc(t('vigia.manut', { d: new Date(v.manutencao.data).toLocaleDateString(), mb: v.manutencao.mb }))}</p>`;
  if (v.detalhes && v.detalhes.length) html += `<details><summary>${esc(t('vigia.detalhes'))}</summary><ul class="prev-lista">${v.detalhes.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></details>`;
  box.innerHTML = html;
}
async function salvarImagem() {
  const el = $('#res-quadro');
  const b = el.getBoundingClientRect();
  const r = await window.api.salvarImagem({ x: b.left, y: b.top, width: b.width, height: b.height });
  toast(r.ok ? t('res.imagemSalva') : t('res.imagemErro'));
}

// Relatório HTML no idioma escolhido (abre no navegador; dá para imprimir em PDF)
async function relatorio() {
  const res = estado.res || await window.api.resultado(false);
  const usadas = res.usadas || estado.op;
  const linhas = res.antes && res.depois ? compararMedidas(res.antes, res.depois) : [];
  const nomesProg = Object.fromEntries(estado.cat.programas.flatMap((g) => g.itens.map((p) => [p.id, tProg(p)])));
  const opc = [];
  for (const g of estado.cat.opcoes) for (const it of g.itens) if (usadas[it.id] !== undefined) opc.push([tOp(it, 'titulo'), rotulo(it, usadas[it.id])]);
  const etapas = estado.ultimaLista || [];
  const css = 'body{font:14px/1.5 Segoe UI,sans-serif;background:#070b12;color:#e6eef8;max-width:900px;margin:30px auto;padding:0 20px}h1{font-family:Bahnschrift,sans-serif;letter-spacing:.05em}h1 b{color:#22e1ff}h2{color:#22e1ff;font-size:16px;margin-top:26px;text-transform:uppercase;letter-spacing:.08em}table{width:100%;border-collapse:collapse}td,th{border-bottom:1px solid #1c2a3f;padding:6px 8px;text-align:left}.bom{color:#3dff9a}.ruim{color:#ffd166}.p{color:#8da0b8;font-size:12px}@media print{body{background:#fff;color:#000}h2,h1 b{color:#06c}}';
  const html = `<!doctype html><html lang="${idioma}"><head><meta charset="utf-8"><title>XPC Booster OS - ${esc(t('rel.titulo'))}</title><style>${css}</style></head><body>
  <h1>XPC BOOSTER <b>OS</b> · ${esc(t('rel.titulo'))}</h1>
  <p class="p">${esc(t('rel.gerado', { d: new Date().toLocaleString(), v: estado.cat.versao }))}${estado.info ? ' · ' + esc(estado.info.windows + ' build ' + estado.info.build + '.' + estado.info.ubr + ' · ' + estado.info.cpu + ' · ' + estado.info.ramGB + ' GB') : ''}</p>
  <h2>${esc(t('res.titulo'))}</h2>${linhas.length ? `<table><tr><th></th><th>${esc(t('rel.antes'))}</th><th>${esc(t('rel.depois'))}</th><th></th></tr>${linhas.map((l) => `<tr><td>${esc(ROTULO_MEDIDA(l.k))}</td><td>${esc(num(l.antes, l.dec))} ${l.un}</td><td>${esc(num(l.depois, l.dec))} ${l.un}</td><td class="${l.igual ? '' : (l.melhorou ? 'bom' : 'ruim')}">${l.igual ? '=' : (l.dif > 0 ? '+' : '') + esc(num(l.dif, l.dec)) + ' (' + l.pct + '%)'}</td></tr>`).join('')}</table>` : `<p class="p">${esc(t('rel.semMedida'))}</p>`}
  <h2>${esc(t('rel.opcoes'))}</h2><table>${opc.map(([a, b]) => `<tr><td>${esc(a)}</td><td>${esc(b)}</td></tr>`).join('')}</table>
  <h2>${esc(t('av.titulo'))}</h2><p>${(usadas.pular || []).length ? esc(usadas.pular.map((id) => { const s = estado.cat.secoes.find((x) => x.id === id); return s ? nomeSecao(s) : id; }).join(', ')) : esc(t('av.nenhumPulado'))}</p>
  <h2>${esc(t('rev.programas'))}</h2><p>${(usadas.programas || []).length ? esc(usadas.programas.map((p) => nomesProg[p] || p).join(', ')) : esc(t('rev.nenhum'))}</p>
  ${etapas.length ? `<h2>${esc(t('rel.etapas'))}</h2><table>${etapas.map((e) => `<tr><td>${esc(e.nome)}</td><td class="${e.cls === 'ok' ? 'bom' : (e.cls === 'erro' ? 'ruim' : '')}">${esc(t('rel.st.' + (e.cls || 'pulou')))}</td></tr>`).join('')}</table>` : ''}
  <h2>${esc(t('rel.backups'))}</h2><p class="p">${esc(t('rel.backupsD'))}</p>
  <p class="p">${esc(t('rel.rodape'))}</p></body></html>`;
  const r = await window.api.salvarRelatorio(html);
  toast(r.ok ? t('rel.salvo') : t('rel.erro'));
}

// ---------- Anúncios dos patrocinadores + chave de apoio ----------
async function carregarAnuncio() {
  try { estado.anuncio = await window.api.anuncioEstado(); } catch (_) { estado.anuncio = { semAnuncios: true }; }
  $('#btn-tenho-chave').classList.toggle('oculto', !!(estado.anuncio && estado.anuncio.semAnuncios));
  mostrarAnuncios();
}
function mostrarAnuncios() {
  const a = estado.anuncio;
  document.querySelectorAll('.anuncio-caixa').forEach((box) => {
    const tela = box.closest('.tela');
    const visivel = a && !a.semAnuncios && a.base && tela && !tela.classList.contains('oculto');
    if (!visivel) { box.classList.add('oculto'); box.innerHTML = ''; return; }
    if (box.dataset.carregado === '1' && box.innerHTML) { box.classList.remove('oculto'); return; }
    const [l, h] = box.dataset.formato.split('x');
    box.innerHTML = `<div class="anuncio-topo"><span>${esc(t('anuncio.rotulo'))}</span><button class="link" data-fechar-anuncio>✕ ${esc(t('anuncio.fechar'))}</button></div>
      <iframe src="${a.base}/ad/${l}x${h}" width="${l}" height="${h}" scrolling="no" referrerpolicy="no-referrer-when-downgrade" sandbox="allow-scripts allow-same-origin allow-popups allow-popups-to-escape-sandbox"></iframe>`;
    box.dataset.carregado = '1';
    box.classList.remove('oculto');
    box.querySelector('[data-fechar-anuncio]').addEventListener('click', abrirApoio);
  });
}
// clique dentro do anúncio = a janela perde o foco para o iframe
window.addEventListener('blur', () => { setTimeout(() => { if (document.activeElement && document.activeElement.tagName === 'IFRAME') window.api.anuncioClique(); }, 0); });

let apoioTimer = null, apoioDados = null;
function abrirApoio() {
  $('#apoio').classList.remove('oculto');
  $('#apoio-pagar').classList.add('oculto'); $('#apoio-ok').classList.add('oculto');
  $('#apoio-quero').classList.remove('oculto');
  $('#apoio-chave-estado').textContent = '';
}
function fecharApoio() { $('#apoio').classList.add('oculto'); clearInterval(apoioTimer); }
async function queroApoiar() {
  $('#apoio-quero').classList.add('oculto');
  $('#apoio-pagar').classList.remove('oculto');
  $('#apoio-qr').innerHTML = '<div class="giro"></div>';
  $('#apoio-estado').textContent = t('apoio.gerando');
  apoioDados = await window.api.apoioPix();
  if (!apoioDados || !apoioDados.ok) { $('#apoio-estado').textContent = t('apoio.erroPix'); $('#apoio-qr').innerHTML = ''; return; }
  $('#apoio-qr').innerHTML = apoioDados.qr ? `<img src="data:image/png;base64,${esc(apoioDados.qr)}" alt="Pix">` : `<small>${esc(t('apoio.pixTeste'))}</small>`;
  $('#apoio-copiar').disabled = !apoioDados.copia_cola;
  $('#apoio-estado').textContent = t('apoio.aguardando');
  clearInterval(apoioTimer);
  apoioTimer = setInterval(async () => {
    const s = await window.api.apoioStatus(apoioDados.id);
    if (s && s.pago) { clearInterval(apoioTimer); semAnunciosAgora(s.chave); }
  }, 5000);
}
function semAnunciosAgora(chave) {
  $('#apoio-pagar').classList.add('oculto'); $('#apoio-quero').classList.add('oculto');
  $('#apoio-ok').classList.remove('oculto');
  $('#apoio-ok').innerHTML = `<p><b>${esc(t('apoio.obrigado'))}</b></p>${chave ? `<p>${esc(t('apoio.suaChave'))} <code>${esc(chave)}</code></p><p class="pequeno">${esc(t('apoio.guardeChave'))}</p>` : ''}`;
  estado.anuncio = { semAnuncios: true };
  $('#btn-tenho-chave').classList.add('oculto');
  mostrarAnuncios();
}
async function usarChave() {
  const r = await window.api.apoioChave($('#apoio-chave').value);
  if (r.ok) { semAnunciosAgora(r.chave); return; }
  $('#apoio-chave-estado').textContent = t('apoio.chaveErro.' + (r.erro || 'site'));
}

// ---------- Atualização automática ----------
async function verificarAtualizacao() {
  const r = await window.api.atualizacaoVerificar();
  if (!r || !r.ok || !r.temNova) return;
  $('#atu').classList.remove('oculto');
  $('#atu-t').textContent = t('atu.nova', { v: r.versao });
  estado.atu = r;
}
async function instalarAtualizacao() {
  if (estado.ocupado) { toast(t('atu.ocupado')); return; }
  $('#btn-atu').disabled = true;
  $('#atu-estado').textContent = t('atu.baixando');
  const r = await window.api.atualizacaoInstalar();
  if (!r.ok) { $('#btn-atu').disabled = false; $('#atu-estado').textContent = t('atu.erro') + ' ' + (r.erro || ''); }
  else $('#atu-estado').textContent = t('atu.reabrindo');
}
window.api.aoAtualizacao && window.api.aoAtualizacao((m) => { $('#atu-estado').textContent = /^\d+%$|MB$/.test(m) ? t('atu.baixando') + ' ' + m : m; });

// ---------- Configuração (salvar / carregar) ----------
async function salvarConfig() {
  estado.op.idioma = idioma;
  const r = await window.api.configSalvar(estado.op);
  if (r.ok) toast(t('cfg.salva', { a: r.arq }));
}
async function carregarConfig() {
  const r = await window.api.configCarregar();
  if (r.cancelado) return;
  if (!r.ok) { toast(t('cfg.invalida')); return; }
  estado.op = r.opcoes;
  montarPerfis(); montarOpcoes(); montarProgramas(); montarAvancado();
  toast(t('cfg.carregada'));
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
  estado.op.idioma = idioma;
  $('#versao').textContent = t('versao', { v: estado.cat.versao });
  montarPerfis(); montarOpcoes(); montarProgramas(); montarAvancado();
  if (estado.info && estado.compat) mostrarInfo();
  else $('#compat').textContent = estado.compat ? t('compat.' + estado.compat.chave) : t('pc.lendo');
  if (estado.tela === 'revisao') montarRevisao();
  if (estado.tela === 'resultado') mostrarResultado();
  document.querySelectorAll('#lista-etapas li').forEach((li) => { li.textContent = tEtapa(li.dataset.chave, li.dataset.nome); if (li.className === 'pulou') li.title = t('apl.jaAplicado'); });
  atualizarProgresso();
  if (estado.etapa) { $('#etapa-atual').textContent = tEtapa(estado.etapa.chave, estado.etapa.nome); $('#contagem').textContent = t('apl.contagem', { n: estado.etapa.n, t: estado.etapa.total }); }
  if (estado.atu) $('#atu-t').textContent = t('atu.nova', { v: estado.atu.versao });
  document.querySelectorAll('.anuncio-caixa').forEach((b) => { b.dataset.carregado = ''; });
  mostrarAnuncios();
  mostrarFim();
}

// ---------- Início ----------
async function iniciar() {
  estado.cat = await window.api.catalogo();
  estado.op = JSON.parse(JSON.stringify(estado.cat.padrao));
  montarSeletorIdioma();
  aplicarIdioma();
  estado.op.idioma = idioma;
  $('#compat').textContent = t('pc.lendo');
  $('#versao').textContent = t('versao', { v: estado.cat.versao });
  montarPerfis(); montarOpcoes(); montarProgramas(); montarAvancado();
  $('#aceito').addEventListener('change', (e) => { $('#btn-comecar').disabled = !e.target.checked; });
  $('#btn-comecar').addEventListener('click', () => ir('pc'));
  $('#btn-pc-ok').addEventListener('click', () => ir('opcoes'));
  $('#btn-aplicar').addEventListener('click', aplicar);
  $('#btn-desfazer').addEventListener('click', () => desfazer(null));
  $('#btn-desfazer-etapas').addEventListener('click', abrirDesfazerEtapas);
  $('#desf-cancelar').addEventListener('click', () => $('#modal-desfazer').classList.add('oculto'));
  $('#desf-ok').addEventListener('click', () => {
    const etapas = [...document.querySelectorAll('#desf-lista input:checked')].map((i) => i.value);
    if (!etapas.length) return;
    $('#modal-desfazer').classList.add('oculto');
    desfazer(etapas);
  });
  $('#btn-ver-resultado').addEventListener('click', () => abrirResultado(true));
  $('#btn-res-medir').addEventListener('click', () => abrirResultado(true));
  $('#btn-res-imagem').addEventListener('click', salvarImagem);
  $('#btn-res-relatorio').addEventListener('click', relatorio);
  $('#btn-relatorio-pronto').addEventListener('click', relatorio);
  $('#btn-res-vigia').addEventListener('click', async () => {
    $('#btn-res-vigia').disabled = true; toast(t('vigia.verificando'));
    const r = await window.api.vigiaAgora(false);
    $('#btn-res-vigia').disabled = false;
    if (estado.res) { estado.res.vigia = r.vigia; mostrarVigia(r.vigia, estado.res.usadas); }
    toast(r.vigia ? (r.vigia.reaplicados ? t('vigia.reaplicou', { n: r.vigia.reaplicados }) : t('vigia.tudoOk')) : t('vigia.erro'));
  });
  $('#btn-previa').addEventListener('click', verPrevia);
  $('#btn-cfg-salvar').addEventListener('click', salvarConfig);
  $('#btn-cfg-carregar').addEventListener('click', carregarConfig);
  $('#av-todos').addEventListener('click', () => { estado.op.pular = []; virouPersonalizado(); montarAvancado(); });
  $('#av-expandir').addEventListener('click', () => $('#av-lista').classList.toggle('detalhado'));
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
  document.querySelectorAll('[data-pacote]').forEach((b) => b.addEventListener('click', () => {
    estado.op.programas = [...new Set([...estado.op.programas, ...(estado.cat.pacotes[b.dataset.pacote] || [])])];
    montarProgramas(); toast(t('pac.adicionado', { p: b.textContent }));
  }));
  $('#btn-atu').addEventListener('click', instalarAtualizacao);
  $('#btn-tenho-chave').addEventListener('click', () => { abrirApoio(); $('.apoio-chave').open = true; });
  $('#apoio-fechar').addEventListener('click', fecharApoio);
  $('#apoio-quero').addEventListener('click', queroApoiar);
  $('#apoio-usar').addEventListener('click', usarChave);
  $('#apoio-copiar').addEventListener('click', () => { if (apoioDados && apoioDados.copia_cola) { navigator.clipboard.writeText(apoioDados.copia_cola); toast(t('apoio.copiado')); } });
  document.querySelectorAll('[data-ir]').forEach((b) => b.addEventListener('click', () => ir(b.dataset.ir)));
  document.querySelectorAll('[data-abrir]').forEach((b) => b.addEventListener('click', () => window.api.abrir(b.dataset.abrir)));
  window.api.aoAviso((m) => toast(t(m)));
  if (estado.cat.resultado) { abrirResultado(true).then(() => window.api.resultadoVisto()); }
  else ir('aviso');
  // lê o PC em segundo plano para já mostrar se foi aplicado antes
  window.api.info().then((r) => { if (r.ok) { estado.info = r.info; estado.compat = r.compat; marcarAplicado(); } });
  carregarAnuncio();
  setTimeout(verificarAtualizacao, 4000);
}
iniciar();
