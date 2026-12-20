// Anúncios dos patrocinadores (Adsterra), servidos num endereço local separado da tela do programa
// (http://localhost:<porta>/ad/<LxA>). A tela do programa nunca roda o código do anúncio.
const http = require('http');

const CHAVES = {
  '728x90': 'b49762c04222fa5109e9c277a0524468',
  '468x60': 'f6338a90219643b710d72a2b7379518e',
  '300x250': '243d8f21f0172bc4a01a154405f8991d',
};

function pagina(formato) {
  const k = CHAVES[formato];
  const [l, a] = formato.split('x').map(Number);
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="referrer" content="no-referrer-when-downgrade"><style>html,body{margin:0;padding:0;background:transparent;overflow:hidden}body{width:${l}px;height:${a}px}</style></head><body>`
    + `<script>atOptions = { 'key' : '${k}', 'format' : 'iframe', 'height' : ${a}, 'width' : ${l}, 'params' : {} };</script><script data-cfasync="false" src="https://bauval.org/22/${k}"></script></body></html>`;
}

let porta = 0;
async function base() {
  if (porta) return `http://localhost:${porta}`;
  const srv = http.createServer((req, res) => {
    const m = /^\/ad\/(\d+x\d+)$/.exec(req.url || '');
    if (!/^localhost(:\d+)?$/i.test(String(req.headers.host || '')) || !m || !CHAVES[m[1]]) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff',
      'content-security-policy': "default-src 'none'; script-src 'unsafe-inline' https:; frame-src https:; img-src https: data:; style-src 'unsafe-inline' https:; connect-src https:; media-src https:; base-uri 'none'; form-action 'none'" });
    res.end(pagina(m[1]));
  });
  await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
  srv.unref();
  porta = srv.address().port;
  return `http://localhost:${porta}`;
}

module.exports = { base, CHAVES };
