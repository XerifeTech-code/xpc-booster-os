// API falsa só para ver a interface no navegador (test/preview.html). Não aplica nada.
(function () {
  const OPCOES = window.__CAT.OPCOES, PROGRAMAS = window.__CAT.PROGRAMAS;
  const padrao = window.__CAT.padrao();
  let fnProg = null;
  window.api = {
    catalogo: async () => ({ opcoes: OPCOES, programas: PROGRAMAS, padrao, versao: window.__VERSAO || '1.2.0' }),
    info: async () => ({ ok: true, compat: { nivel: 'testado', chave: 'testado', texto: 'Testado nesta versão (Windows 11 26H2).' }, info: { windows: 'Microsoft Windows 11 Pro', build: 26300, ubr: 9974, versao: '26H2', cpu: 'AMD A10-8780P Radeon R8', nucleos: 2, threads: 4, ramGB: 7.7, ramLivreGB: 5.3, disco: 'SSD SATA 119 GB', cLivreGB: 87.9, bateria: false, processos: 159, servicos: 102, defenderPresente: true, tamper: true, tempoReal: true, winget: true, aplicadas: [], aplicadoEm: '' } }),
    validar: async (o) => window.__CAT.validar(o),
    // simula o motor: etapas do plano real, com mensagens espaçadas (window.__RAPIDO acelera)
    aplicar: async (op) => {
      const plano = planoEtapas(op), passo = window.__PASSO_MS || 700;
      const espera = (ms) => new Promise((r) => setTimeout(r, ms));
      for (let i = 0; i < plano.length; i++) {
        fnProg({ tipo: 'etapa', n: i + 1, total: plano.length, nome: plano[i], chave: plano[i] });
        const msgs = plano[i] === 'programas' ? op.programas.map((p, k) => `[${k + 1}/${op.programas.length}] Instalando ${p} ...`) : ['servico ajustado: DiagTrack', 'tarefa desativada: \\Microsoft\\Windows\\Feedback\\Siuf\\DmClient', 'registro: HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection'];
        for (const m of msgs) { await espera(passo); fnProg({ tipo: 'log', texto: `[12:00:${String(i).padStart(2, '0')}] ${m}` }); }
        await espera(passo);
        fnProg({ tipo: 'fim', n: i + 1, codigo: 0 });
      }
      return { ok: true, codigo: 0, avisos: [] };
    },    desfazer: async () => ({ ok: true, codigo: 0 }),
    abrir: async () => {}, reiniciar: async () => true, barraTarefas: () => {},
    aoProgresso: (fn) => { fnProg = fn; }, aoAviso: () => {},
  };
})();
