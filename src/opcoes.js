// Catálogo de opções e programas do XPC Booster OS (lógica pura, testável sem Electron).

const OPCOES = [
  { id: 'seguranca', grupo: 'Segurança', itens: [
    { id: 'pontoRestauracao', tipo: 'liga', titulo: 'Criar ponto de restauração antes', desc: 'Liga a Restauração do Sistema no disco do Windows e cria um ponto "XPC Booster OS - antes de otimizar".', padrao: true },
    { id: 'defender', tipo: 'escolha', titulo: 'Microsoft Defender (antivírus)', padrao: 'manter', escolhas: [
      { valor: 'manter', rotulo: 'Manter ligado (versão leve)', desc: 'Varredura só com o PC ocioso, 20% de CPU no máximo, sem escanear .zip na varredura. A proteção continua.' },
      { valor: 'desligar', rotulo: 'Desligar', desc: 'Máximo desempenho (economiza ~300 MB e o pico do boot). Seu PC fica SEM antivírus. Você precisa desligar a Proteção contra Adulteração antes.' },
    ] },
    { id: 'smartAppControlOff', tipo: 'liga', titulo: 'Desligar o Smart App Control', desc: 'Para de consultar a internet a cada programa aberto. Atenção: o Windows só deixa religar reinstalando.', padrao: false, so: { defender: 'desligar' } },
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
  ] },
  { id: 'sistema', grupo: 'Sistema', itens: [
    { id: 'hibernacaoOff', tipo: 'liga', titulo: 'Desligar hibernação e inicialização rápida', desc: 'Boot limpo todo dia e alguns GB de volta no disco. Só em PC sem bateria (notebook fica como está).', padrao: true },
    { id: 'limpezaProfunda', tipo: 'liga', titulo: 'Limpeza profunda do Windows (ResetBase)', desc: 'Libera espaço das atualizações antigas. Demora vários minutos e as atualizações antigas não podem mais ser desinstaladas.', padrao: true },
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
    { id: 'Discord.Discord', nome: 'Discord' },
  ] },
];

const NAVEGADORES = PROGRAMAS[0].itens.map((p) => p.id);
const PROGRAMAS_PADRAO = ['Microsoft.DirectX', 'Microsoft.VCRedist.2015+.x64', 'Microsoft.VCRedist.2015+.x86', 'VideoLAN.VLC', '7zip.7zip'];

function todosItens() { return OPCOES.flatMap((g) => g.itens); }
function idsProgramas() { return PROGRAMAS.flatMap((g) => g.itens.map((p) => p.id)); }

function padrao() {
  const o = {};
  for (const it of todosItens()) o[it.id] = it.padrao;
  o.programas = [...PROGRAMAS_PADRAO];
  return o;
}

// Normaliza o que veio da tela: só chaves conhecidas, valores válidos, regras entre opções.
function validar(entrada) {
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
  for (const it of todosItens()) {
    if (it.so) for (const [k, v] of Object.entries(it.so)) if (o[k] !== v && o[it.id] === true) o[it.id] = false;
  }
  if (o.edge === 'remover' && !o.programas.some((p) => NAVEGADORES.includes(p))) {
    o.programas.unshift('Mozilla.Firefox.pt-BR');
    avisos.push('edgeFirefox'); // código; o texto traduzido fica em renderer/i18n.js
  }
  return { opcoes: o, avisos };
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

module.exports = { OPCOES, PROGRAMAS, NAVEGADORES, PROGRAMAS_PADRAO, padrao, validar, compatibilidade, lerLinha };
