// Gera test/preview.html: a interface real (renderer/index.html) com a API falsa do test/mock-api.js.
// Uso: node test/gerar-preview.js   (rodar de novo sempre que mudar o index.html ou o src/opcoes.js)
const fs = require('fs');
const path = require('path');
const raiz = path.join(__dirname, '..');
let html = fs.readFileSync(path.join(raiz, 'renderer', 'index.html'), 'utf8');
const opcoes = fs.readFileSync(path.join(raiz, 'src', 'opcoes.js'), 'utf8').replace(/module\.exports[^\n]*/, '');
html = html
  .replace("script-src 'self'", "script-src 'self' 'unsafe-inline'")
  .replace('href="style.css"', 'href="../renderer/style.css"')
  .replace(/src="img\//g, 'src="../renderer/img/')
  .replace(/<script src="i18n\.js"><\/script>\s*<script src="progresso\.js"><\/script>\s*<script src="app\.js"><\/script>/,
    `<script>\n${opcoes}\nwindow.__CAT = { OPCOES, PROGRAMAS, NAVEGADORES, PROGRAMAS_PADRAO, padrao, validar, compatibilidade, lerLinha };\n</script>` +
    '<script src="mock-api.js"></script><script src="../renderer/i18n.js"></script><script src="../renderer/progresso.js"></script><script src="../renderer/app.js"></script>');
if (!html.includes('mock-api.js')) throw new Error('não achei os <script> do index.html');
fs.writeFileSync(path.join(__dirname, 'preview.html'), html);
console.log('test/preview.html gerado');
