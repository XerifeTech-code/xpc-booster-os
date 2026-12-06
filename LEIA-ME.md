# XPC Booster OS

Programa da Xerife Tech que aplica no Windows 10 22H2 / Windows 11 todas as otimizações testadas no PC Sonnet (A10-8780P, 8 GB, Windows 11 26H2).
Criado por Xerife Tech — youtube.com/@xerifetech

## Como funciona
1. **Aviso + termo** ("testado no Windows 11 26H2", "use por sua conta e risco"). Só avança marcando o aceite.
2. **Seu PC**: lê Windows, build, CPU, RAM, disco, bateria, Defender e winget. Bloqueia Windows mais antigo que o 10 22H2.
3. **Opções** (já vem na otimização máxima):
   - Ponto de restauração antes (liga a Restauração do Sistema)
   - Defender: manter versão leve **ou** desligar (pede para o usuário desligar a Proteção contra Adulteração) + Smart App Control
   - Windows Update: só segurança (trava a versão, sem drivers/prévias/opcionais) ou normal
   - Papéis de parede XPC Booster OS (6 em 4K), cor ciano + "Sobre", tema escuro, menu clássico
   - Manter a Loja, manter apps básicos, Edge com debloat ou removido
   - Hibernação/inicialização rápida off, limpeza profunda (ResetBase)
4. **Programas** pelo winget (navegadores, DirectX, Visual C++, .NET, Java, LibreOffice, OpenOffice, VLC, 7-Zip...).
5. **Aplicar**: roda as etapas em ordem com barra de progresso e log. Cada etapa grava backup em `C:\ProgramData\XPC Booster OS\`.
6. **Pronto**: reiniciar agora. Abrindo o programa de novo aparece **Desfazer tudo**.

## Idiomas
Interface em pt-BR, en e es (`renderer\i18n.js`). Detecta pelo idioma do Windows; seletor na barra lateral (salvo no localStorage). Textos do HTML usam `data-i18n` / `data-i18n-html`; opções e programas são traduzidos pelo `id` (o texto pt fica no `src\opcoes.js`). O motor manda `##ETAPA|n|total|nome|chave` e a tela traduz pela chave; o log técnico continua em português. Instalador NSIS em 3 idiomas com `build\license_<idioma>.txt`. Prévia: `node test\gerar-preview.js`.

## Pastas
- `motor\` — scripts PowerShell. `rodada1..5b.ps1` e `desfazer-*.ps1` são **gerados** por `gerar-motor.ps1` a partir de `..\rodada*.ps1` (os scripts testados no Sonnet). Não edite os gerados: edite a rodada original e rode `npm run motor`.
- `motor\executar.ps1` — orquestrador (protocolo `##ETAPA|n|total|nome` e `##FIM|n|codigo`; código 1 = já aplicado).
- `motor\papel.ps1`, `defender.ps1`, `update.ps1`, `edge.ps1`, `extras.ps1`, `programas.ps1` — etapas novas (só no programa).
- `papeis\` — os 6 papéis de parede 4K (vão para `resources\papeis`).
- `src\opcoes.js` — catálogo de opções/programas e validação (testável sem Electron).

## Compilar
`build.bat` → gera o motor, `npm install`, `npm test`, `npm run dist` → `dist\XPC-Booster-OS-<versão>-instalador.exe` e `-portatil.exe` (pede administrador).

## Testes
`npm test`: lógica das opções (8 testes) + checagem estática do motor (sintaxe, só ASCII, toda etapa com desfazer, pacote de idioma e winget protegidos, info.ps1 devolve JSON).
Interface: `test\preview.html` com `test\mock-api.js` (API falsa) servido por `test\servidor.js`.
