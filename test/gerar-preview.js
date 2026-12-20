// Gera test/preview.html: a interface real (renderer/index.html) com a API falsa do test/mock-api.js.
// Uso: node test/gerar-preview.js   (rodar de novo sempre que mudar o index.html, o src/opcoes.js ou o motor/secoes.json)
const fs = require('fs');
const path = require('path');
const raiz = path.join(__dirname, '..');
let html = fs.readFileSync(path.join(raiz, 'renderer', 'index.html'), 'utf8');
const opcoes = fs.readFileSync(path.join(raiz, 'src', 'opcoes.js'), 'utf8').replace(/module\.exports[^\n]*/, '');
const { TITULOS } = require('../src/secoes');
const secoes = JSON.parse(fs.readFileSync(path.join(raiz, 'motor', 'secoes.json'), 'utf8')).map((s) => ({ ...s, nomes: TITULOS[s.id] }));
html = html
  .replace("script-src 'self'", "script-src 'self' 'unsafe-inline'")
  .replace('href="style.css"', 'href="../renderer/style.css"')
  .replace(/src="img\//g, 'src="../renderer/img/')
  .replace(/<script src="i18n\.js"><\/script>\s*<script src="progresso\.js"><\/script>\s*<script src="resultado\.js"><\/script>\s*<script src="app\.js"><\/script>/,
    `<script>\n${opcoes}\nwindow.__CAT = { OPCOES, PROGRAMAS, NAVEGADORES, PROGRAMAS_PADRAO, PACOTES, PERFIS, padrao, aplicarPerfil, validar, exportarConfig, importarConfig, compatibilidade, lerLinha, SECOES: ${JSON.stringify(secoes)} };\n</script>` +
    '<script src="mock-api.js"></script><script src="../renderer/i18n.js"></script><script src="../renderer/progresso.js"></script><script src="../renderer/resultado.js"></script><script src="../renderer/app.js"></script>');
if (!html.includes('mock-api.js')) throw new Error('não achei os <script> do index.html');
fs.writeFileSync(path.join(__dirname, 'preview.html'), html);
console.log('test/preview.html gerado');
