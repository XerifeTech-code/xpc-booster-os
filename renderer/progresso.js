// XPC Booster OS - cálculo do progresso em tempo real (usado na tela e nos testes do Node).
// O motor só avisa quando cada etapa começa e termina; dentro da etapa a barra anda pelo tempo
// esperado dela (sem nunca passar do fim da etapa), e na etapa de programas pelo "[i/N]" do log.
'use strict';

// Duração esperada de cada etapa em segundos (medida no PC de teste, arredondada para cima).
const PESOS = {
  ponto: 40, extras: 5, papel: 10, rodada1: 180, rodada2: 120, rodada3: 90, rodada4: 420,
  rodada5: 120, rodada5b: 40, update: 10, defender: 20, edge: 90, programa: 75, registro: 15, posformatacao: 10, vigia: 15,
};

// Mesma ordem e mesmos filtros do motor\executar.ps1.
function planoEtapas(op) {
  const p = [];
  if (op.pontoRestauracao) p.push('ponto');
  if (op.backupRegistro) p.push('registro');
  p.push('extras');
  if (op.papelParede) p.push('papel');
  p.push('rodada1', 'rodada2', 'rodada3', 'rodada4', 'rodada5', 'rodada5b');
  if (op.windowsUpdate === 'seguranca') p.push('update');
  if (op.defender === 'desligar') p.push('defender');
  if (op.edge === 'remover') p.push('edge');
  if (op.mostrarOcultos || op.iconesDesktop || op.numLock || op.mouseSemAceleracao || op.netfx3) p.push('posformatacao');
  if (op.programas && op.programas.length) p.push('programas');
  if (op.vigia) p.push('vigia');
  return p;
}

function pesoDe(chave, op) {
  if (chave === 'posformatacao' && op && op.netfx3) return 120;
  if (chave === 'programas') return PESOS.programa * Math.max(1, (op && op.programas ? op.programas.length : 1));
  if (op && chave === 'rodada4' && op.limpezaProfunda === false) return 150;
  return PESOS[chave] || 30;
}

function novoProgresso(op, agora) {
  return { op, plano: op ? planoEtapas(op) : null, inicio: agora, n: 0, total: 0, iniEtapa: agora, ultimo: agora,
    sub: null, iniSub: agora, feitos: 0, esperadoFeitos: 0, max: 0, acabou: false };
}

// Pesos das etapas na ordem em que o motor vai rodar (se o plano não bater, pesos iguais).
function pesos(pr) {
  if (pr.plano && pr.plano.length === pr.total) return pr.plano.map((k) => pesoDe(k, pr.op));
  return Array.from({ length: pr.total }, () => 1);
}

function aoEtapa(pr, d, agora) { pr.n = d.n; pr.total = d.total; pr.iniEtapa = agora; pr.ultimo = agora; pr.sub = null; }
function aoFim(pr, d, agora) {
  const w = pesos(pr)[d.n - 1] || 0;
  pr.feitos = d.n; pr.esperadoFeitos += w; pr.ultimo = agora;
  pr.tempoFeitos = (agora - pr.inicio) / 1000;
}
function aoLog(pr, texto, agora) {
  pr.ultimo = agora;
  const m = /\[(\d+)\/(\d+)\]/.exec(texto || '');
  if (m) { pr.sub = { i: +m[1], n: +m[2] }; pr.iniSub = agora; }
}

// Fração de 0 a 1 (nunca volta para trás) e segundos restantes estimados (null = calculando).
function calcular(pr, agora) {
  if (pr.acabou) return { frac: 1, restante: 0, decorrido: (agora - pr.inicio) / 1000 };
  const decorrido = (agora - pr.inicio) / 1000;
  if (!pr.total) return { frac: 0, restante: null, decorrido };
  const ws = pesos(pr);
  const soma = ws.reduce((a, b) => a + b, 0);
  const antes = ws.slice(0, pr.feitos).reduce((a, b) => a + b, 0);
  let atual = 0;
  if (pr.n > pr.feitos) {
    const w = ws[pr.n - 1];
    let f;
    if (pr.sub && pr.sub.n > 0) {
      const t = (agora - pr.iniSub) / 1000;
      f = (pr.sub.i - 1 + 0.95 * (1 - Math.exp(-t / PESOS.programa))) / pr.sub.n;
    } else {
      const t = (agora - pr.iniEtapa) / 1000;
      f = 0.95 * (1 - Math.exp(-t / w));
    }
    atual = w * Math.min(0.97, f);
  }
  const frac = Math.min(0.99, (antes + atual) / soma);
  pr.max = Math.max(pr.max, frac);
  let restante = null;
  if (pr.feitos > 0 && pr.esperadoFeitos > 0) {
    const ritmo = Math.min(3, Math.max(0.3, pr.tempoFeitos / pr.esperadoFeitos));
    restante = Math.max(0, (soma - antes - atual) * ritmo);
  }
  return { frac: pr.max, restante, decorrido };
}

function formatarTempo(seg) {
  seg = Math.max(0, Math.round(seg));
  const m = Math.floor(seg / 60), s = seg % 60;
  return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

if (typeof module !== 'undefined') module.exports = { PESOS, planoEtapas, pesoDe, novoProgresso, aoEtapa, aoFim, aoLog, calcular, formatarTempo };
