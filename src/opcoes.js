// Catálogo de opções e programas do XPC Booster OS (lógica pura, testável sem Electron).

const OPCOES = [
  { id: 'seguranca', grupo: 'Segurança', itens: [
    { id: 'pontoRestauracao', tipo: 'liga', titulo: 'Criar ponto de restauração antes', desc: 'Liga a Restauração do Sistema no disco do Windows e cria um ponto "XPC Booster OS - antes de otimizar".', padrao: true },
    { id: 'defender', tipo: 'escolha', titulo: 'Microsoft Defender (antivírus)', padrao: 'manter', escolhas: [
      { valor: 'manter', rotulo: 'Manter ligado (versão leve)', desc: 'Varredura só com o PC ocioso, 20% de CPU no máximo, sem escanear .zip na varredura. A proteção continua.' },
      { valor: 'desligar', rotulo: 'Desligar', desc: 'Máximo desempenho (economiza ~300 MB e o pico do boot). Seu PC fica SEM antivírus. Você precisa desligar a Proteção contra Adulteração antes.' },
    ] },
    { id: 'smartAppControlOff', tipo: 'liga', titulo: 'Desligar o Smart App Control', desc: 'Para de consultar a internet a cada programa aberto. Atenção: o Windows só deixa religar reinstalando.', padrao: false, so: { defender: 'desligar' } },
    { id: 'backupRegistro', tipo: 'liga', titulo: 'Cópia extra do registro', desc: 'Além do ponto de restauração, guarda uma cópia (.reg) das partes do registro que a otimização muda, em C:\\ProgramData\\XPC Booster OS\\registro-original.zip.', padrao: true },
  ] },
  { id: 'update', grupo: 'Windows Update', itens: [
    { id: 'windowsUpdate', tipo: 'escolha', titulo: 'Atualizações', padrao: 'seguranca', escolhas: [
      { valor: 'seguranca', rotulo: 'Só segurança', desc: 'Recebe a atualização mensal de segurança e o antivírus. Sem atualização de versão (fica na versão atual), sem drivers, sem prévias e sem conteúdo opcional.' },
      { valor: 'normal', rotulo: 'Normal do Windows', desc: 'Só adia as atualizações de versão por 1 ano e não reinicia com você usando o PC.' },
    ] },
  ] },
  { id: 'aparencia', grupo: 'Aparência', itens: [
    { id: 'papelParede', tipo: 'liga', titulo: 'Papéis de parede XPC Booster OS', desc: '6 papéis de parede 4K (um aplicado, os outros no seletor do Windows) e a mesma imagem na tela de bloqueio.', padrao: true },
    { id: 'identidade', tipo: 'liga', titulo: 'Cor ciano e "XPC Booster OS" em Sobre', desc: 'Cor de destaque ciano e o nome XPC Booster OS em Configurações > Sistema > Sobre.', padrao: true },
    { id: 'temaEscuro', tipo: 'liga', titulo: 'Tema escuro', desc: 'Windows e apps no modo escuro.', padrao: true },
    { id: 'menuClassico', tipo: 'liga', titulo: 'Menu do clique direito clássico', desc: 'Menu completo e instantâneo, sem o "Mostrar mais opções" (só Windows 11).', padrao: true },
  ] },
  { id: 'apps', grupo: 'Aplicativos', itens: [
    { id: 'manterLoja', tipo: 'liga', titulo: 'Manter a Microsoft Store', desc: 'Desligado = a Loja é removida. O winget continua funcionando para instalar programas.', padrao: true },
    { id: 'manterBasicos', tipo: 'liga', titulo: 'Manter apps básicos', desc: 'Calculadora, Bloco de Notas, Paint, Captura de Tela, Fotos e Terminal. Desligado = sai tudo (fica só a Loja).', padrao: true },
    { id: 'edge', tipo: 'escolha', titulo: 'Microsoft Edge', padrao: 'debloat', escolhas: [
      { valor: 'debloat', rotulo: 'Manter com debloat', desc: 'Sem inicializar com o Windows, sem segundo plano, sem barra lateral, compras, Rewards, Copilot e notícias. Modo eficiência e abas dormindo.' },
      { valor: 'remover', rotulo: 'Remover', desc: 'Desinstala o Edge (o WebView2 fica, o Windows precisa dele). Escolha outro navegador na lista de programas.' },
    ] },
    { id: 'manterOneDrive', tipo: 'liga', titulo: 'Manter o OneDrive', desc: 'Desligado = o OneDrive é desinstalado e sai da inicialização. Ligue se você guarda arquivos na nuvem da Microsoft.', padrao: false },
    { id: 'manterXbox', tipo: 'liga', titulo: 'Manter Xbox e Game Bar', desc: 'App Xbox, Game Bar (Win+G), gravação de jogos e os serviços do Xbox (Game Pass, conquistas, controle).', padrao: false },
    { id: 'manterOutlookTeams', tipo: 'liga', titulo: 'Manter o Outlook e o Teams novos', desc: 'Os apps Outlook (novo), Teams e To Do que vêm com o Windows.', padrao: false },
  ] },
  { id: 'sistema', grupo: 'Sistema', itens: [
    { id: 'hibernacaoOff', tipo: 'liga', titulo: 'Desligar hibernação e inicialização rápida', desc: 'Boot limpo todo dia e alguns GB de volta no disco. Só em PC sem bateria (notebook fica como está).', padrao: true },
    { id: 'limpezaProfunda', tipo: 'liga', titulo: 'Limpeza profunda do Windows (ResetBase)', desc: 'Libera espaço das atualizações antigas. Demora vários minutos e as atualizações antigas não podem mais ser desinstaladas.', padrao: true },
    { id: 'manterRede', tipo: 'liga', titulo: 'Manter compartilhamento de rede', desc: 'Pastas e impressoras compartilhadas entre PCs, descoberta de rede e NetBIOS continuam como estão (bom para escritório).', padrao: false },
  ] },
  { id: 'manutencao', grupo: 'Depois de otimizar', itens: [
    { id: 'vigia', tipo: 'liga', titulo: 'Vigia pós-atualização', desc: 'Quando o Windows Update instalar algo e desfizer ajustes (religar serviços, trazer apps de propaganda de volta), o vigia aplica só aquilo de novo. Sem atualização, ele não mexe em nada.', padrao: true },
    { id: 'manutencao', tipo: 'liga', titulo: 'Manutenção semanal leve', desc: 'Uma vez por semana apaga temporários com mais de 24 horas e o cache velho do Windows Update. O resultado aparece no programa.', padrao: true, so: { vigia: true } },
  ] },
  { id: 'pos', grupo: 'Pós-formatação', itens: [
    { id: 'iconesDesktop', tipo: 'liga', titulo: 'Ícones na área de trabalho', desc: 'Este Computador, sua pasta e a Lixeira na área de trabalho.', padrao: false },
    { id: 'mostrarOcultos', tipo: 'liga', titulo: 'Mostrar arquivos ocultos', desc: 'Mostra pastas e arquivos ocultos no Explorador (as extensões de arquivo já ficam visíveis sempre).', padrao: false },
    { id: 'numLock', tipo: 'liga', titulo: 'Num Lock ligado ao iniciar', desc: 'O teclado numérico já começa ligado, inclusive na tela de senha.', padrao: false },
    { id: 'mouseSemAceleracao', tipo: 'liga', titulo: 'Mouse sem aceleração', desc: 'Desliga "Aumentar a precisão do ponteiro": o mouse anda sempre igual (mira melhor em jogos).', padrao: false },
    { id: 'netfx3', tipo: 'liga', titulo: '.NET Framework 3.5', desc: 'Ativa o .NET 3.5, que jogos e programas antigos pedem. Baixa do Windows Update (precisa de internet).', padrao: false },
  ] },
];

const PROGRAMAS = [
  { id: 'navegadores', grupo: 'Navegadores', itens: [
    { id: 'Google.Chrome', nome: 'Google Chrome' },
    { id: 'Mozilla.Firefox.pt-BR', nome: 'Mozilla Firefox' },
    { id: 'Brave.Brave', nome: 'Brave' },
    { id: 'Opera.Opera', nome: 'Opera' },
  ] },
  { id: 'essenciais', grupo: 'Essenciais para jogos e programas', itens: [
    { id: 'Microsoft.DirectX', nome: 'DirectX (bibliotecas antigas)' },
    { id: 'Microsoft.VCRedist.2015+.x64', nome: 'Visual C++ 2015-2022 (64 bits)' },
    { id: 'Microsoft.VCRedist.2015+.x86', nome: 'Visual C++ 2015-2022 (32 bits)' },
    { id: 'Microsoft.DotNet.DesktopRuntime.8', nome: '.NET Desktop Runtime 8' },
    { id: 'Microsoft.XNARedist', nome: 'XNA Framework' },
    { id: 'Oracle.JavaRuntimeEnvironment', nome: 'Java' },
  ] },
  { id: 'escritorio', grupo: 'Escritório', itens: [
    { id: 'TheDocumentFoundation.LibreOffice', nome: 'LibreOffice' },
    { id: 'Apache.OpenOffice', nome: 'Apache OpenOffice' },
    { id: 'SumatraPDF.SumatraPDF', nome: 'Sumatra PDF (leitor leve)' },
    { id: 'Notepad++.Notepad++', nome: 'Notepad++' },
  ] },
  { id: 'midia', grupo: 'Mídia', itens: [
    { id: 'VideoLAN.VLC', nome: 'VLC' },
    { id: 'CodecGuide.K-LiteCodecPack.Standard', nome: 'K-Lite Codec Pack' },
  ] },
  { id: 'utilitarios', grupo: 'Utilitários', itens: [
    { id: '7zip.7zip', nome: '7-Zip' },
    { id: 'RARLab.WinRAR', nome: 'WinRAR' },
    { id: 'AnyDesk.AnyDesk', nome: 'AnyDesk' },
    { id: 'qBittorrent.qBittorrent', nome: 'qBittorrent' },
  ] },
  { id: 'jogos', grupo: 'Jogos e conversa', itens: [
    { id: 'Valve.Steam', nome: 'Steam' },
    { id: 'EpicGames.EpicGamesLauncher', nome: 'Epic Games' },
    { id: 'Discord.Discord', nome: 'Discord' },
  ] },
  { id: 'estudo', grupo: 'Estudo', itens: [
    { id: 'Google.GoogleDrive', nome: 'Google Drive' },
    { id: 'Zoom.Zoom', nome: 'Zoom' },
    { id: 'GeoGebra.Classic', nome: 'GeoGebra' },
    { id: 'Anki.Anki', nome: 'Anki (flashcards)' },
  ] },
  { id: 'xerife', grupo: 'Ferramentas grátis da Xerife Tech', itens: [
    { id: 'xerife:xpc-booster', nome: 'XPC Booster (limpeza, drivers e jogos)' },
    { id: 'xerife:zeus', nome: 'Assistente Zeus (assistente de voz)' },
    { id: 'xerife:enhancer', nome: 'Enhancer WinOS (visual estilo macOS)' },
  ] },
];

const NAVEGADORES = PROGRAMAS[0].itens.map((p) => p.id);
const PROGRAMAS_PADRAO = ['Microsoft.DirectX', 'Microsoft.VCRedist.2015+.x64', 'Microsoft.VCRedist.2015+.x86', 'VideoLAN.VLC', '7zip.7zip'];

// Pacotes prontos da tela Programas
const PACOTES = {
  gamer: ['Valve.Steam', 'EpicGames.EpicGamesLauncher', 'Discord.Discord', 'Microsoft.DirectX', 'Microsoft.VCRedist.2015+.x64', 'Microsoft.VCRedist.2015+.x86', 'Microsoft.DotNet.DesktopRuntime.8', 'Microsoft.XNARedist', '7zip.7zip'],
  escritorio: ['TheDocumentFoundation.LibreOffice', 'SumatraPDF.SumatraPDF', '7zip.7zip', 'VideoLAN.VLC', 'AnyDesk.AnyDesk', 'Google.Chrome'],
  estudante: ['TheDocumentFoundation.LibreOffice', 'SumatraPDF.SumatraPDF', 'Google.GoogleDrive', 'Zoom.Zoom', 'GeoGebra.Classic', 'Anki.Anki', '7zip.7zip', 'VideoLAN.VLC'],
};

// Perfis de 1 clique: partem da otimização máxima e mudam só o que o perfil pede.
// pular = grupos do modo avançado que o perfil deixa como estão (ids de motor/secoes.json)
const PERFIS = [
  { id: 'maximo', nome: 'Máximo', desc: 'Tudo ligado: o Windows mais leve possível (o que foi testado no PC Sonnet).', op: {}, pular: [] },
  { id: 'equilibrado', nome: 'Equilibrado', desc: 'Bem leve, mas sem mexer em rede, recursos opcionais, drivers e no jeito da CPU. Atualizações normais e sem limpeza profunda.',
    op: { windowsUpdate: 'normal', limpezaProfunda: false }, pular: ['rodada3.8', 'rodada4.17', 'rodada4.22', 'rodada5.34', 'rodada5.38'] },
  { id: 'notebook', nome: 'Notebook', desc: 'Cuida da bateria: não troca o plano de energia nem acelera a CPU, mantém hibernação e suspensão.',
    op: { hibernacaoOff: false, limpezaProfunda: false }, pular: ['rodada1.1', 'rodada3.1', 'rodada5.34'] },
  { id: 'gamer', nome: 'Gamer', desc: 'Máximo + Xbox, Game Bar e controles mantidos, mouse sem aceleração, .NET 3.5 e o pacote de jogos.',
    op: { manterXbox: true, mouseSemAceleracao: true, netfx3: true }, pular: [], programas: PACOTES.gamer },
  { id: 'escritorio', nome: 'Escritório', desc: 'Mantém impressora e compartilhamento de rede, OneDrive, Outlook e Teams. Atualizações normais e o pacote de escritório.',
    op: { manterRede: true, manterOneDrive: true, manterOutlookTeams: true, iconesDesktop: true, numLock: true, windowsUpdate: 'normal' }, pular: ['rodada3.8', 'rodada4.22'], programas: PACOTES.escritorio },
];

function todosItens() { return OPCOES.flatMap((g) => g.itens); }
function idsProgramas() { return PROGRAMAS.flatMap((g) => g.itens.map((p) => p.id)); }

function padrao() {
  const o = {};
  for (const it of todosItens()) o[it.id] = it.padrao;
  o.programas = [...PROGRAMAS_PADRAO];
  o.pular = [];
  o.perfil = 'maximo';
  return o;
}

// Opções de um perfil (sempre a partir do padrão)
function aplicarPerfil(id) {
  const p = PERFIS.find((x) => x.id === id) || PERFIS[0];
  const o = { ...padrao(), ...p.op, pular: [...p.pular], perfil: p.id };
  if (p.programas) o.programas = [...p.programas];
  return o;
}

// O Firefox em português vira inglês ou espanhol quando o programa está nesse idioma
function idWinget(id, idioma) {
  if (id !== 'Mozilla.Firefox.pt-BR') return id;
  if (idioma === 'en') return 'Mozilla.Firefox';
  if (idioma === 'es') return 'Mozilla.Firefox.es-ES';
  return id;
}

// Normaliza o que veio da tela: só chaves conhecidas, valores válidos, regras entre opções.
// secoesValidas = ids de motor/secoes.json (grupos do modo avançado)
function validar(entrada, secoesValidas) {
  const o = padrao();
  const avisos = [];
  const e = entrada && typeof entrada === 'object' ? entrada : {};
  for (const it of todosItens()) {
    if (!(it.id in e)) continue;
    if (it.tipo === 'liga') o[it.id] = e[it.id] === true;
    else if (it.escolhas.some((c) => c.valor === e[it.id])) o[it.id] = e[it.id];
  }
  const validos = new Set(idsProgramas());
  if (Array.isArray(e.programas)) o.programas = [...new Set(e.programas.filter((p) => validos.has(p)))];
  if (Array.isArray(e.pular)) o.pular = [...new Set(e.pular.filter((s) => typeof s === 'string' && /^rodada\w+\.\w+$/.test(s) && (!secoesValidas || secoesValidas.includes(s))))];
  if (PERFIS.some((p) => p.id === e.perfil)) o.perfil = e.perfil;
  if (e.perfil === 'personalizado') o.perfil = 'personalizado';
  for (const it of todosItens()) {
    if (it.so) for (const [k, v] of Object.entries(it.so)) if (o[k] !== v && o[it.id] === true) o[it.id] = false;
  }
  if (o.edge === 'remover' && !o.programas.some((p) => NAVEGADORES.includes(p))) {
    o.programas.unshift('Mozilla.Firefox.pt-BR');
    avisos.push('edgeFirefox'); // código; o texto traduzido fica em renderer/i18n.js
  }
  if (o.pular.length) avisos.push('pulados');
  const lang = String(e.idioma || '').toLowerCase().slice(0, 2);
  o.idioma = ['pt', 'en', 'es'].includes(lang) ? lang : 'pt';
  o.instalar = o.programas.map((p) => idWinget(p, o.idioma));
  return { opcoes: o, avisos };
}

// Arquivo de configuração (salvar/carregar e modo silencioso)
function exportarConfig(op, versao) {
  const limpo = {};
  for (const it of todosItens()) limpo[it.id] = op[it.id];
  return { xpcBoosterOS: 1, versao, criado: new Date().toISOString(), perfil: op.perfil || 'personalizado', opcoes: { ...limpo, programas: op.programas || [], pular: op.pular || [] } };
}
function importarConfig(texto, secoesValidas) {
  let j;
  try { j = typeof texto === 'string' ? JSON.parse(texto.replace(/^\uFEFF/, '')) : texto; } catch (_) { return { ok: false, erro: 'json' }; }
  if (!j || j.xpcBoosterOS !== 1 || typeof j.opcoes !== 'object') return { ok: false, erro: 'formato' };
  const { opcoes } = validar({ ...j.opcoes, perfil: j.perfil }, secoesValidas);
  return { ok: true, opcoes };
}

// Compatibilidade: 'testado' (26H2), 'ok' (Win10 22H2 / Win11 mais antigo), 'bloqueado'
function compatibilidade(info) {
  const b = Number(info && info.build) || 0;
  if (b >= 26300) return { nivel: 'testado', chave: 'testado', texto: 'Testado nesta versão (Windows 11 26H2).' };
  if (b >= 22000) return { nivel: 'ok', chave: 'win11', texto: 'Windows 11 anterior ao 26H2: deve funcionar, mas só o 26H2 foi testado.' };
  if (b >= 19045) return { nivel: 'ok', chave: 'win10', texto: 'Windows 10 22H2: compatível, alguns itens do Windows 11 são pulados. Só o Windows 11 26H2 foi testado.' };
  return { nivel: 'bloqueado', chave: 'antigo', texto: 'Windows muito antigo. É preciso Windows 10 22H2 (build 19045) ou Windows 11.' };
}

// Interpreta uma linha do motor: etapa, fim de etapa ou log.
function lerLinha(l) {
  let m = /^##ETAPA\|(\d+)\|(\d+)\|([^|]*)(?:\|([\w:]+))?$/.exec(l);
  if (m) return m[4] ? { tipo: 'etapa', n: +m[1], total: +m[2], nome: m[3], chave: m[4] } : { tipo: 'etapa', n: +m[1], total: +m[2], nome: m[3] };
  m = /^##FIM\|(\d+)\|(-?\d*)$/.exec(l);
  if (m) return { tipo: 'fim', n: +m[1], codigo: m[2] === '' ? 0 : +m[2] };
  return { tipo: 'log', texto: l };
}

// Linha de comando (modo silencioso para técnicos):
//   "XPC Booster OS.exe" --aplicar --aceito-risco [--perfil gamer] [--config arquivo.json] [--sem-programas] [--reiniciar]
//   "XPC Booster OS.exe" --desfazer [--etapas rodada4,papel] [--reiniciar]
function lerArgs(argv) {
  const a = { acao: null, perfil: null, config: null, aceito: false, reiniciar: false, semProgramas: false, etapas: null, resultado: false, erro: null };
  const l = (argv || []).map(String);
  for (let i = 0; i < l.length; i++) {
    const x = l[i].toLowerCase();
    const valor = () => { const v = l[i + 1]; if (v === undefined || v.startsWith('--')) { a.erro = a.erro || ('faltou valor em ' + x); return null; } i++; return v; };
    if (x === '--aplicar') a.acao = 'aplicar';
    else if (x === '--desfazer') a.acao = 'desfazer';
    else if (x === '--resultado') a.resultado = true;
    else if (x === '--aceito-risco') a.aceito = true;
    else if (x === '--reiniciar') a.reiniciar = true;
    else if (x === '--sem-programas') a.semProgramas = true;
    else if (x === '--perfil') { const v = valor(); if (v) { if (PERFIS.some((p) => p.id === v.toLowerCase())) a.perfil = v.toLowerCase(); else a.erro = a.erro || ('perfil desconhecido: ' + v); } }
    else if (x === '--config') a.config = valor();
    else if (x === '--etapas') a.etapas = valor();
  }
  if (a.acao === 'aplicar' && !a.aceito) a.erro = a.erro || 'para aplicar sem janela use --aceito-risco (você aceita o termo de uso: por sua conta e risco)';
  if (a.etapas && !/^[\w,]+$/.test(a.etapas)) a.erro = a.erro || 'etapas inválidas';
  return a;
}

module.exports = { OPCOES, PROGRAMAS, NAVEGADORES, PROGRAMAS_PADRAO, PACOTES, PERFIS, padrao, aplicarPerfil, idWinget, validar, exportarConfig, importarConfig, lerArgs, compatibilidade, lerLinha };
