// API falsa só para ver a interface no navegador (test/preview.html). Não aplica nada.
(function () {
  const OPCOES = window.__CAT.OPCOES, PROGRAMAS = window.__CAT.PROGRAMAS;
  const padrao = window.__CAT.padrao();
  let fnProg = null;
  window.api = {
    catalogo: async () => ({ opcoes: OPCOES, programas: PROGRAMAS, padrao, versao: window.__VERSAO || '1.1.0' }),
    info: async () => ({ ok: true, compat: { nivel: 'testado', chave: 'testado', texto: 'Testado nesta versão (Windows 11 26H2).' }, info: { windows: 'Microsoft Windows 11 Pro', build: 26300, ubr: 9974, versao: '26H2', cpu: 'AMD A10-8780P Radeon R8', nucleos: 2, threads: 4, ramGB: 7.7, ramLivreGB: 5.3, disco: 'SSD SATA 119 GB', cLivreGB: 87.9, bateria: false, processos: 159, servicos: 102, defenderPresente: true, tamper: true, tempoReal: true, winget: true, aplicadas: [], aplicadoEm: '' } }),
    validar: async (o) => window.__CAT.validar(o),
    aplicar: async () => {
      const nomes = ['Ponto de restauracao', 'Tema escuro e extras', 'Papeis de parede XPC Booster OS', 'Energia, efeitos visuais, apps de fabrica', 'Apps, Iniciar, svchost, servicos, registro'];
      const chaves = ['ponto', 'extras', 'papel', 'rodada1', 'rodada2'];
      for (let i = 0; i < nomes.length; i++) {
        fnProg({ tipo: 'etapa', n: i + 1, total: nomes.length, nome: nomes[i], chave: chaves[i] });
        fnProg({ tipo: 'log', texto: `[12:0${i}:10] ${nomes[i]}: aplicado` });
        await new Promise((r) => setTimeout(r, 250));
        fnProg({ tipo: 'fim', n: i + 1, codigo: i === 2 ? 1 : 0 });
      }
      return { ok: true, codigo: 0, avisos: [] };
    },
    desfazer: async () => ({ ok: true, codigo: 0 }),
    abrir: async () => {}, reiniciar: async () => true,
    aoProgresso: (fn) => { fnProg = fn; }, aoAviso: () => {},
  };
})();
