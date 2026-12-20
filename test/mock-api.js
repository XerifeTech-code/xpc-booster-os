// API falsa só para ver a interface no navegador (test/preview.html). Não aplica nada.
// Variáveis para os prints: window.__APLICADO, __RESULTADO, __BATERIA, __NOVA (versão), __ANUNCIO, __PASSO_MS
(function () {
  const C = window.__CAT;
  const padrao = C.padrao();
  const ids = C.SECOES.map((s) => s.id);
  let fnProg = null;
  const aplicado = () => !!window.__APLICADO;
  const antes = { data: '2026-12-18T10:00:00', processos: 159, svchost: 71, servicos: 110, tarefas: 168, inicializacao: 9, apps: 62, ramTotalGB: 7.7, ramUsadaGB: 3.4, cLivreGB: 61.2, bootSeg: 58 };
  const depois = { data: '2026-12-20T09:30:00', processos: 74, svchost: 29, servicos: 61, tarefas: 74, inicializacao: 2, apps: 14, ramTotalGB: 7.7, ramUsadaGB: 1.9, cLivreGB: 73.5, bootSeg: 31, ligadoHaMin: 12 };
  const espera = (ms) => new Promise((r) => setTimeout(r, ms));
  window.api = {
    catalogo: async () => ({ opcoes: C.OPCOES, programas: C.PROGRAMAS, padrao, perfis: C.PERFIS, pacotes: C.PACOTES, secoes: C.SECOES, versao: window.__VERSAO || '1.3.0', resultado: !!window.__RESULTADO }),
    info: async () => ({ ok: true, compat: { nivel: 'testado', chave: 'testado', texto: 'Testado nesta versão (Windows 11 26H2).' }, info: { windows: 'Microsoft Windows 11 Pro', build: 26300, ubr: 9974, versao: '26H2', cpu: 'AMD A10-8780P Radeon R8', nucleos: 2, threads: 4, ramGB: 7.7, ramLivreGB: 5.3, disco: 'SSD SATA 119 GB', cLivreGB: 87.9, bateria: !!window.__BATERIA, naTomada: !window.__BATERIA, bateriaPct: window.__BATERIA ? 64 : null, processos: 159, servicos: 102, defenderPresente: true, tamper: true, tempoReal: true, winget: true, aplicadas: aplicado() ? ['registro', 'extras', 'papel', 'rodada1', 'rodada2', 'rodada3', 'rodada4', 'rodada5', 'rodada5b', 'update', 'vigia'] : [], aplicadoEm: aplicado() ? '18/12/2026 10:42' : '', vigia: aplicado(), temAntes: aplicado() } }),
    validar: async (o) => C.validar(o, ids),
    perfil: async (id) => C.aplicarPerfil(id),
    previa: async () => { await espera(400); return { ok: true, previa: { servicos: [{ nome: 'DiagTrack', exibe: 'Experiências do Usuário Conectado e Telemetria', para: 'Desativado', rodando: true }, { nome: 'SysMain', exibe: 'SysMain', para: 'Desativado', rodando: true }, { nome: 'WSearch', exibe: 'Windows Search', para: 'Manual', rodando: true }, { nome: 'MapsBroker', exibe: 'Gerenciador de Mapas Baixados', para: 'Desativado', rodando: false }], servicosRodando: 3, apps: ['Clipchamp.Clipchamp', 'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.GetHelp', 'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.Todos', 'Microsoft.YourPhone', 'MSTeams'], programasSaem: ['OneDrive'], tarefasAtivas: 141, espacoGB: { temporarios: 1.4, cacheUpdate: 2.1, hibernacao: 3.1, limpezaProfunda: true }, etapasJaFeitas: [], gruposPulados: 0 } }; },
    resultado: async () => { await espera(300); return { antes, depois, usadas: { ...padrao }, vigia: { data: '2026-12-20T09:35:00', atualizou: true, diferencas: 7, reaplicados: 7, detalhes: ['servico: SysMain', 'servico: DiagTrack', 'app de propaganda: Microsoft.BingNews'], manutencao: { data: '2026-12-20T09:35:00', mb: 812 } } }; },
    resultadoVisto: async () => true,
    vigiaAgora: async () => ({ ok: true, vigia: { data: new Date().toISOString(), atualizou: false, diferencas: 0, reaplicados: 0 } }),
    salvarRelatorio: async () => ({ ok: true }), salvarImagem: async () => ({ ok: true }),
    configSalvar: async () => ({ ok: true, arq: 'C:\\Users\\voce\\Documents\\xpc-booster-os-config.json' }), configCarregar: async () => ({ ok: false, cancelado: true }),
    atualizacaoVerificar: async () => (window.__NOVA ? { ok: true, temNova: true, versao: window.__NOVA } : { ok: true, temNova: false }),
    atualizacaoInstalar: async () => ({ ok: true }),
    anuncioEstado: async () => ({ semAnuncios: !window.__ANUNCIO, base: null }),
    anuncioClique: () => {},
    apoioPix: async () => ({ ok: true, id: 'X', qr: '', copia_cola: '00020126PIXDETESTE', teste: true }), apoioStatus: async () => ({ pago: false }), apoioChave: async () => ({ ok: false, erro: 'invalida' }),
    // simula o motor: etapas do plano real, com mensagens espaçadas (window.__PASSO_MS acelera)
    aplicar: async (op) => {
      const plano = planoEtapas(op), passo = window.__PASSO_MS || 700;
      for (let i = 0; i < plano.length; i++) {
        fnProg({ tipo: 'etapa', n: i + 1, total: plano.length, nome: plano[i], chave: plano[i] });
        const msgs = plano[i] === 'programas' ? op.programas.map((p, k) => `[${k + 1}/${op.programas.length}] Instalando ${p} ...`) : ['servico ajustado: DiagTrack', 'tarefa desativada: \\Microsoft\\Windows\\Feedback\\Siuf\\DmClient', 'registro: HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection'];
        for (const m of msgs) { await espera(passo); fnProg({ tipo: 'log', texto: `[12:00:${String(i).padStart(2, '0')}] ${m}` }); }
        await espera(passo);
        fnProg({ tipo: 'fim', n: i + 1, codigo: 0 });
      }
      return { ok: true, codigo: 0, avisos: [] };
    },
    desfazer: async () => ({ ok: true, codigo: 0 }),
    abrir: async () => {}, reiniciar: async () => true, barraTarefas: () => {},
    aoProgresso: (fn) => { fnProg = fn; }, aoAviso: () => {}, aoAtualizacao: () => {},
  };
})();
