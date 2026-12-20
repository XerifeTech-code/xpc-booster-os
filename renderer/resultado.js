// Antes x Depois: compara duas medidas do motor/medir.ps1 (lógica pura, testada em Node).
// menor = true quando diminuir é bom (processos, RAM usada...).
const MEDIDAS = [
  { k: 'processos', menor: true },
  { k: 'svchost', menor: true },
  { k: 'servicos', menor: true },
  { k: 'tarefas', menor: true },
  { k: 'inicializacao', menor: true },
  { k: 'apps', menor: true },
  { k: 'ramUsadaGB', menor: true, dec: 1, un: 'GB' },
  { k: 'bootSeg', menor: true, dec: 0, un: 's' },
  { k: 'cLivreGB', menor: false, dec: 1, un: 'GB' },
];

function compararMedidas(antes, depois) {
  const a = antes || {}, d = depois || {};
  const linhas = [];
  for (const m of MEDIDAS) {
    const va = Number(a[m.k]), vd = Number(d[m.k]);
    if (a[m.k] == null || d[m.k] == null || !Number.isFinite(va) || !Number.isFinite(vd)) continue;
    const dif = vd - va;
    const pct = va ? Math.round((dif / va) * 100) : 0;
    const melhorou = m.menor ? dif < 0 : dif > 0;
    linhas.push({ k: m.k, antes: va, depois: vd, dif, pct, melhorou, igual: Math.abs(dif) < (m.dec ? 0.05 : 0.5), dec: m.dec || 0, un: m.un || '' });
  }
  return linhas;
}

// Frase de destaque: maior queda percentual entre processos, serviços e RAM
function destaque(linhas) {
  const c = linhas.filter((l) => ['processos', 'servicos', 'ramUsadaGB', 'svchost'].includes(l.k) && l.melhorou && !l.igual);
  c.sort((x, y) => Math.abs(y.pct) - Math.abs(x.pct));
  return c[0] || null;
}

function fmt(v, dec) { return dec ? Number(v).toFixed(dec).replace('.', ',') : String(Math.round(v)); }

if (typeof module !== 'undefined') module.exports = { MEDIDAS, compararMedidas, destaque, fmt };
