// Servidor estático mínimo para ver a interface (test/preview.html) no navegador.
const http = require('http'), fs = require('fs'), path = require('path');
const raiz = path.join(__dirname, '..');
const tipos = { '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.js': 'text/javascript; charset=utf-8', '.jpg': 'image/jpeg', '.png': 'image/png', '.woff2': 'font/woff2' };
http.createServer((req, res) => {
  if (req.url === '/') { res.writeHead(302, { Location: '/test/preview.html' }); return res.end(); }
  const p = path.normalize(path.join(raiz, decodeURIComponent(req.url.split('?')[0]) === '/' ? 'test/preview.html' : decodeURIComponent(req.url.split('?')[0])));
  if (!p.startsWith(raiz)) { res.writeHead(403); return res.end(); }
  fs.readFile(p, (e, d) => { if (e) { res.writeHead(404); return res.end(); } res.writeHead(200, { 'Content-Type': tipos[path.extname(p)] || 'application/octet-stream' }); res.end(d); });
}).listen(Number(process.env.PORT) || 5178, '127.0.0.1');
