// XPC Booster OS - assistente (renderer). Fala com o main só por window.api.
'use strict';
const $ = (s) => document.querySelector(s);
const ORDEM = ['aviso', 'pc', 'opcoes', 'programas', 'revisao', 'aplicando', 'pronto'];
const estado = { cat: null, info: null, compat: null, op: null, ocupado: false, erros: 0, total: 0, modo: 'aplicar' };

function esc(s) { return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.remove('oculto'); clearTimeout(toast.t); toast.t = setTimeout(() => t.classList.add('oculto'), 6000); }

function ir(passo) {
  if (estado.ocupado && passo !== 'pronto') return;
  const idx = ORDEM.indexOf(passo);
  for (const s of document.querySelectorAll('.tela')) s.classList.add('oculto');
  $(`#tela-${passo}`).classList.remove('oculto');
  document.querySelectorAll('#passos li').forEach((li) => {
    const i = ORDEM.indexOf(li.dataset.passo);
    li.classList.toggle('atual', i === idx);
    li.classList.toggle('feito', i < idx);
  });
  $('main').scrollTop = 0;
  if (passo === 'pc') carregarInfo();
  if (passo === 'revisao') montarRevisao();
}

// ---------- Seu PC ----------
async function carregarInfo() {
  const r = await window.api.info();
  if (!r.ok) { $('#compat').textContent = 'Não consegui ler o PC: ' + (r.erro || ''); $('#compat').className = 'compat bloqueado'; return; }
  estado.info = r.info; estado.compat = r.compat;
  const i = r.info;
  $('#compat').textContent = r.compat.texto;
  $('#compat').className = 'compat ' + r.compat.nivel;
  const linhas = [
    ['Windows', `${i.windows}`], ['Versão', `${i.versao || '-'} (build ${i.build}.${i.ubr})`],
    ['Processador', `${i.cpu} (${i.nucleos} núcleos / ${i.threads} threads)`], ['Memória', `${i.ramGB} GB (${i.ramLivreGB} GB livres)`],
    ['Disco do Windows', `${i.disco || '-'} · ${i.cLivreGB} GB livres`], ['Bateria', i.bateria ? 'Sim (notebook)' : 'Não (desktop)'],
    ['Processos agora', i.processos], ['Serviços rodando', i.servicos],
    ['Defender', !i.defenderPresente ? 'Não presente' : (i.tempoReal ? 'Ligado' : 'Tempo real desligado')],
    ['winget', i.winget ? 'Disponível' : 'Não encontrado (será ativado)'],
  ];
  $('#info').innerHTML = linhas.map(([r2, v]) => `<div class="info"><div class="r">${esc(r2)}</div><div class="v">${esc(v)}</div></div>`).join('');
  $('#btn-pc-ok').disabled = r.compat.nivel === 'bloqueado';
  marcarAplicado();
}

function marcarAplicado() {
  const i = estado.info;
  if (i && i.aplicadas && i.aplicadas.length) {
    $('#ja-aplicado').classList.remove('oculto');
    $('#ja-aplicado-data').textContent = i.aplicadoEm ? `(em ${i.aplicadoEm})` : '';
  } else $('#ja-aplicado').classList.add('oculto');
}

// ---------- Opções ----------
function montarOpcoes() {
  const box = $('#opcoes');
  box.innerHTML = '';
  for (const g of estado.cat.opcoes) {
    const sec = document.createElement('div');
    sec.className = 'grupo';
    sec.innerHTML = `<h3>${esc(g.grupo)}</h3>`;
    for (const it of g.itens) {
      const el = document.createElement('div');
      el.className = 'opcao'; el.dataset.id = it.id;
      if (it.tipo === 'liga') {
        el.innerHTML = `<div class="txt"><div class="t">${esc(it.titulo)}</div><div class="d">${esc(it.desc)}</div></div>
          <label class="chave"><input type="checkbox" ${estado.op[it.id] ? 'checked' : ''}><span></span></label>`;
        el.querySelector('input').addEventListener('change', (e) => { estado.op[it.id] = e.target.checked; atualizarDependencias(); });
      } else {
        el.innerHTML = `<div class="txt"><div class="t">${esc(it.titulo)}</div><div class="escolhas">${it.escolhas.map((c) =>
          `<div class="escolha ${c.valor === 'desligar' || c.valor === 'remover' ? 'perigo' : ''} ${estado.op[it.id] === c.valor ? 'sel' : ''}" data-v="${esc(c.valor)}"><div class="t">${esc(c.rotulo)}</div><div class="d">${esc(c.desc)}</div></div>`).join('')}</div></div>`;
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
    sec.innerHTML = `<h3>${esc(g.grupo)}</h3><div class="progs"></div>`;
    for (const p of g.itens) {
      const lab = document.createElement('label');
      const sel = estado.op.programas.includes(p.id);
      lab.className = 'prog' + (sel ? ' sel' : '');
      lab.innerHTML = `<input type="checkbox" ${sel ? 'checked' : ''}><span>${esc(p.nome)}</span>`;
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
  if (it.tipo === 'liga') return v ? 'Sim' : 'Não';
  return (it.escolhas.find((c) => c.valor === v) || {}).rotulo || v;
}
async function montarRevisao() {
  const { opcoes, avisos } = await window.api.validar(estado.op);
  estado.op = opcoes;
  const nomes = Object.fromEntries(estado.cat.programas.flatMap((g) => g.itens.map((p) => [p.id, p.nome])));
  let html = avisos.length ? `<p class="avisos">${avisos.map(esc).join('<br>')}</p>` : '';
  html += '<div class="rev">';
  for (const g of estado.cat.opcoes) for (const it of g.itens) {
    if (it.so && !Object.entries(it.so).every(([k, v]) => opcoes[k] === v)) continue;
    const v = opcoes[it.id];
    const perigo = v === 'desligar' || v === 'remover' || (it.id === 'smartAppControlOff' && v);
    html += `<div class="r">${esc(it.titulo)}</div><div class="v ${perigo ? 'perigo' : ''}">${esc(rotulo(it, v))}</div>`;
  }
  html += `<div class="r">Programas</div><div class="v">${opcoes.programas.length ? esc(opcoes.programas.map((p) => nomes[p] || p).join(', ')) : 'Nenhum'}</div></div>`;
  $('#revisao').innerHTML = html;
  verificarAdulteracao();
}

function verificarAdulteracao() {
  const precisa = estado.op.defender === 'desligar' && estado.info && estado.info.defenderPresente && estado.info.tamper;
  $('#adulteracao').classList.toggle('oculto', !precisa);
  $('#btn-aplicar').disabled = !!precisa;
}

// ---------- Aplicar / desfazer ----------
function iniciarProgresso(titulo) {
  estado.ocupado = true; estado.erros = 0; estado.total = 0;
  $('#aplicando-titulo').textContent = titulo;
  $('#log').textContent = ''; $('#lista-etapas').innerHTML = ''; $('#barra').style.width = '0';
  $('#etapa-atual').textContent = 'Preparando...'; $('#contagem').textContent = '';
  ir('aplicando');
}

window.api.aoProgresso((d) => {
  if (d.tipo === 'etapa') {
    estado.total = d.total;
    $('#etapa-atual').textContent = d.nome;
    $('#contagem').textContent = `Etapa ${d.n} de ${d.total}`;
    $('#barra').style.width = `${((d.n - 1) / d.total) * 100}%`;
    const li = document.createElement('li');
    li.id = `et-${d.n}`; li.className = 'agora'; li.textContent = d.nome;
    $('#lista-etapas').appendChild(li);
  } else if (d.tipo === 'fim') {
    const li = $(`#et-${d.n}`);
    if (li) li.className = d.codigo === 0 ? 'ok' : (d.codigo === 1 ? 'pulou' : 'erro');
    if (li && d.codigo === 1) li.title = 'Já aplicado antes';
    if (d.codigo > 1 || d.codigo < 0) estado.erros++;
    $('#barra').style.width = `${(d.n / Math.max(1, estado.total)) * 100}%`;
  } else {
    const pre = $('#log');
    const fim = pre.scrollTop + pre.clientHeight >= pre.scrollHeight - 30;
    pre.textContent += d.texto + '\n';
    if (fim) pre.scrollTop = pre.scrollHeight;
  }
});

async function aplicar() {
  iniciarProgresso('Otimizando o Windows');
  estado.modo = 'aplicar';
  const r = await window.api.aplicar(estado.op);
  estado.ocupado = false;
  terminar(r, 'Otimização concluída', 'Otimização concluída com avisos');
}

async function desfazer() {
  if (!confirm('Desfazer tudo o que o XPC Booster OS aplicou neste PC?\n\nAs configurações voltam ao que eram antes. Apps removidos não voltam sozinhos (reinstale pela Loja ou winget).')) return;
  iniciarProgresso('Desfazendo a otimização');
  estado.modo = 'desfazer';
  const r = await window.api.desfazer();
  estado.ocupado = false;
  terminar(r, 'Tudo desfeito', 'Desfeito com avisos');
}

function terminar(r, okTitulo, avisoTitulo) {
  const comErro = estado.erros > 0 || !r.ok;
  $('#barra').style.width = '100%';
  $('#pronto-titulo').textContent = comErro ? avisoTitulo : okTitulo;
  $('#pronto-resumo').innerHTML = comErro
    ? `<p>${estado.erros} etapa(s) terminaram com aviso. O resto foi aplicado normalmente. Veja os detalhes no log (botão "Ver logs e backups").</p>`
    : (estado.modo === 'aplicar'
      ? '<p>Todas as etapas foram aplicadas, cada uma com backup. Se algo não ficar do seu gosto, abra o programa de novo e use "Desfazer tudo".</p>'
      : '<p>As configurações voltaram ao que eram antes da otimização.</p>');
  estado.info = null;
  ir('pronto');
}

// ---------- Início ----------
async function iniciar() {
  estado.cat = await window.api.catalogo();
  estado.op = JSON.parse(JSON.stringify(estado.cat.padrao));
  $('#versao').textContent = 'versão ' + estado.cat.versao;
  montarOpcoes(); montarProgramas();
  $('#aceito').addEventListener('change', (e) => { $('#btn-comecar').disabled = !e.target.checked; });
  $('#btn-comecar').addEventListener('click', () => ir('pc'));
  $('#btn-pc-ok').addEventListener('click', () => ir('opcoes'));
  $('#btn-aplicar').addEventListener('click', aplicar);
  $('#btn-desfazer').addEventListener('click', desfazer);
  $('#btn-reiniciar').addEventListener('click', async () => { await window.api.reiniciar(); toast('O PC vai reiniciar em 10 segundos.'); });
  $('#btn-reverificar').addEventListener('click', async () => {
    $('#adulteracao-estado').textContent = 'Verificando...';
    const r = await window.api.info();
    if (r.ok) { estado.info = r.info; }
    verificarAdulteracao();
    $('#adulteracao-estado').textContent = estado.info && estado.info.tamper ? 'Ainda está ligada.' : 'Desligada. Pode aplicar.';
  });
  $('#prog-nenhum').addEventListener('click', () => { estado.op.programas = []; montarProgramas(); });
  $('#prog-padrao').addEventListener('click', () => { estado.op.programas = [...estado.cat.padrao.programas]; montarProgramas(); });
  document.querySelectorAll('[data-ir]').forEach((b) => b.addEventListener('click', () => ir(b.dataset.ir)));
  document.querySelectorAll('[data-abrir]').forEach((b) => b.addEventListener('click', () => window.api.abrir(b.dataset.abrir)));
  window.api.aoAviso(toast);
  ir('aviso');
  // lê o PC em segundo plano para já mostrar se foi aplicado antes
  window.api.info().then((r) => { if (r.ok) { estado.info = r.info; estado.compat = r.compat; marcarAplicado(); } });
}
iniciar();
