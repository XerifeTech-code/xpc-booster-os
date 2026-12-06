<p align="center"><img src="assets/icon.png" width="128" alt="XPC Booster OS"></p>

<h1 align="center">XPC Booster OS</h1>

<p align="center"><b>Deixa o Windows 10 e 11 leve como o Windows 7 — sem perder o visual do Windows 11.</b><br>
Otimização máxima em poucos cliques, com backup de cada ajuste e botão <b>Desfazer tudo</b>.<br>
Grátis, em <b>português, inglês e espanhol</b>. Criado por <a href="https://www.youtube.com/@xerifetech">Xerife Tech</a>.</p>

<p align="center">
<a href="https://github.com/XerifeTech-code/xpc-booster-os/releases/latest/download/XPC-Booster-OS-Instalador.exe"><b>⬇ Baixar o instalador</b></a> ·
<a href="https://github.com/XerifeTech-code/xpc-booster-os/releases/latest/download/XPC-Booster-OS-Portatil.exe"><b>⬇ Baixar a versão portátil</b></a> ·
<a href="https://github.com/XerifeTech-code/xpc-booster-os/releases/latest">Todas as versões</a>
</p>

![Tela inicial com o aviso e o termo de uso](docs/tela-aviso.png)

---

> [!WARNING]
> **Use por sua conta e risco.** O XPC Booster OS muda centenas de configurações do Windows (serviços, tarefas, registro, recursos e apps). Foi **testado no Windows 11 26H2 (build 26300)**; no Windows 10 22H2 e em outras versões do Windows 11 ele funciona, mas não foi testado em todos os PCs. Faça backup dos seus arquivos antes. O programa cria um ponto de restauração e guarda backup de cada etapa, mas não há garantia.

## O que é

O XPC Booster OS nasceu de um projeto real: um mini PC fraco (AMD A10-8780P, 8 GB de RAM em single channel, SSD de 128 GB) foi otimizado ajuste por ajuste, em 7 rodadas, medindo o resultado a cada reinício. Tudo o que funcionou virou este programa, que aplica **o mesmo pacote** em qualquer PC com Windows 10/11.

A ideia não é "deixar o Windows com cara de Windows 7". É ter a **leveza** dele: poucos processos, pouco uso de disco e CPU em repouso, boot rápido — mantendo o menu Iniciar, a barra e o visual do Windows 11.

### Resultado no PC de teste (Windows 11 26H2)

| Medida (em repouso, após reiniciar) | Antes | Depois |
|---|---:|---:|
| Processos | 159 | **74** |
| Processos svchost | 82 | **~30** |
| Serviços rodando | 102 | **59** |
| Tarefas agendadas | 214 | **115** |
| CPU em repouso | — | **2,7 %** |
| Espaço livre no C: | — | **+3,7 GB** (hibernação + limpeza de componentes) |

Os números variam de PC para PC (drivers, programas instalados, antivírus etc.).

## Como usar

1. Baixe o **instalador** (cria atalhos) ou a **versão portátil** (roda sem instalar, bom para pendrive).
2. Abra. O programa já pede **administrador** sozinho — é só clicar em **Sim**.
3. Siga as 7 telas:

| Tela | O que acontece |
|---|---|
| **1. Aviso** | Mostra o aviso de compatibilidade e o termo "por sua conta e risco". Só avança marcando o aceite. |
| **2. Seu PC** | Lê Windows, build, processador, RAM, disco (SSD/HD), bateria, Defender, Proteção contra Adulteração, Loja, Edge e winget. Bloqueia Windows mais antigo que o 10 22H2. |
| **3. Opções** | Já vem marcado na **otimização máxima**. Você só muda o que quiser (veja a lista abaixo). |
| **4. Programas** | Escolha programas básicos para instalar pelo **winget** (navegadores, DirectX, LibreOffice, VLC...). |
| **5. Revisão** | Resumo de tudo antes de aplicar, com alertas (ex.: Defender desligado, Edge removido). |
| **6. Aplicando** | Painel de progresso **em tempo real**: porcentagem que anda sozinha, barra animada, tempo decorrido e tempo restante, a ação que está sendo feita agora, aviso "Trabalhando agora" (e aviso amarelo se uma etapa longa ficar muito tempo sem mensagem), lista de etapas e log completo. O progresso aparece também no ícone da barra de tarefas. |
| **7. Pronto** | Botão para reiniciar (necessário para valer tudo), ver logs e backups. |

Abrindo o programa de novo depois de aplicar, aparece o botão **Desfazer tudo**.

## Idiomas / Languages / Idiomas

A interface está em **Português (Brasil)**, **English** e **Español**. O programa escolhe sozinho pelo idioma do Windows e você troca a qualquer momento no seletor **Idioma** da barra lateral (sem perder as opções já marcadas). O instalador também fala os três idiomas, com o termo de uso traduzido.

*The interface is available in English and Spanish too: it follows the Windows language and can be changed anytime in the sidebar. The installer and the terms of use are translated as well.*

<table>
<tr><td><img src="docs/tela-opcoes-en.png" alt="Options screen in English"></td><td><img src="docs/tela-revisao-es.png" alt="Pantalla de revisión en español"></td></tr>
</table>

<table>
<tr><td><img src="docs/tela-pc.png" alt="Tela Seu PC"></td><td><img src="docs/tela-opcoes.png" alt="Tela de opções"></td></tr>
<tr><td><img src="docs/tela-programas.png" alt="Tela de programas"></td><td><img src="docs/tela-revisao.png" alt="Tela de revisão"></td></tr>
<tr><td><img src="docs/tela-aplicando.png" alt="Aplicando as otimizações"></td><td><img src="docs/tela-pronto.png" alt="Otimização concluída"></td></tr>
</table>

## Opções (tudo opcional)

| Grupo | Opção | Padrão |
|---|---|---|
| Segurança | **Ponto de restauração** antes de otimizar (liga a Restauração do Sistema se estiver desligada) | Ligado |
| Segurança | **Microsoft Defender**: *manter ligado na versão leve* (varredura só com o PC ocioso, máx. 20 % de CPU, sem escanear .zip) **ou** *desligar* | Manter |
| Segurança | **Desligar o Smart App Control** (só se o Defender for desligado; o Windows só deixa religar reinstalando) | Desligado |
| Windows Update | **Só segurança**: recebe a atualização mensal de segurança e o antivírus, mas trava a versão atual, sem drivers, sem prévias e sem conteúdo opcional. **Ou normal**: só adia a troca de versão por 1 ano | Só segurança |
| Aparência | **Papéis de parede XPC Booster OS** (6 em 4K, também na tela de bloqueio) | Ligado |
| Aparência | **Cor ciano** de destaque e "XPC Booster OS" na tela Sobre | Ligado |
| Aparência | **Tema escuro** | Ligado |
| Aparência | **Menu de contexto clássico** (botão direito completo, sem "Mostrar mais opções") | Ligado |
| Apps | **Manter a Microsoft Store** | Ligado |
| Apps | **Manter os apps básicos** (Calculadora, Bloco de Notas, Paint, Captura, Fotos, Terminal) | Ligado |
| Apps | **Microsoft Edge**: *debloat* (sem inicialização rápida, sem segundo plano, sem telemetria e propagandas) **ou** *remover* | Debloat |
| Sistema | **Desligar hibernação e inicialização rápida** (libera GBs no disco; o desligar fica "limpo") | Ligado |
| Sistema | **Limpeza profunda** (DISM ResetBase: apaga versões antigas de atualizações; elas não poderão mais ser desinstaladas) | Ligado |

> **Defender desligado:** antes, desligue a **Proteção contra Adulteração** em *Segurança do Windows › Proteção contra vírus e ameaças › Gerenciar configurações*. O programa tem um botão que abre essa tela e confere se você desligou.
>
> **Edge removido sem outro navegador:** o programa marca o Firefox automaticamente para você não ficar sem navegador.

## Programas pelo winget

22 programas, instalados em silêncio com IDs oficiais do winget (se o winget não existir, o programa registra o App Installer):

- **Navegadores:** Google Chrome, Firefox (pt-BR), Brave, Opera
- **Base para jogos e programas:** DirectX, Visual C++ 2015+ (x64 e x86), .NET Desktop Runtime 8, XNA, Java (JRE)
- **Escritório e PDF:** LibreOffice, Apache OpenOffice, SumatraPDF, Notepad++
- **Mídia:** VLC, K-Lite Codec Pack
- **Utilitários:** 7-Zip, WinRAR, AnyDesk, qBittorrent
- **Jogos e conversa:** Steam, Discord

Já vêm marcados: DirectX, Visual C++ x64/x86, VLC e 7-Zip.

## O que é otimizado (sempre aplicado)

São 13 etapas. As etapas de 4 a 9 são o pacote testado no PC de teste e somam **centenas de ajustes** (cerca de 250 chaves de registro, ~95 serviços e dezenas de tarefas agendadas), sempre conferindo o hardware antes:

1. **Ponto de restauração** *(opcional)*
2. **Tema escuro e extras**
3. **Papéis de parede** *(opcional)*
4. **Energia, efeitos visuais e apps de fábrica** — plano de energia de desempenho máximo, efeitos visuais leves (fonte suave e miniaturas mantidas), sem transparência e animações, Game DVR desligado, bloatware de fábrica removido, temporários e cache do Windows Update limpos.
5. **Apps, Iniciar, svchost, serviços e registro** — remove apps inúteis (respeitando Loja, apps básicos e pacote de idioma), Iniciar sem propagandas e sugestões, agrupamento de svchost (menos processos), serviços que não são essenciais em modo Manual, registro com menos atrasos de menus e desligamento.
6. **Hardware, privacidade, memória, disco e rede** — serviços conforme o hardware detectado (biometria, sensores, leitor de cartão, toque, Bluetooth e Wi-Fi só são mexidos se não existirem), privacidade e telemetria, paginação fixa, prefetch/prelaunch, TRIM, ajustes de rede.
7. **IA, tarefas, recursos, interface e telemetria** — Copilot/Recall/IA do Windows desligados, tarefas agendadas inúteis, recursos opcionais e capacidades que ninguém usa, login e inicialização mais rápidos, Edge sem tarefas em segundo plano.
8. **Processos, CPU, disco e tempo de resposta** — corta o que ainda sobe em segundo plano (Cross Device, avisos, SmartScreen da Loja, histórico de digitação, Xbox, Wallet, Mapas, compartilhamento etc.), mantendo o que é necessário (controles de Xbox, Bluetooth, impressora real).
9. **Últimos processos que sobem no boot** — o ajuste fino final (SysMain, rastreamento de links e o que o Windows Update religa).
10. **Windows Update só segurança** *(opcional)*
11. **Desligar o Defender** *(opcional)*
12. **Remover o Edge** *(opcional)*
13. **Instalar os programas escolhidos** *(opcional)*

### O que NÃO é mexido

- A busca do menu Iniciar (o SearchHost faz parte do Iniciar do Windows 11; tirar quebra a busca).
- O pacote de idioma português (pt-BR).
- O visual do Windows 11 (barra, Iniciar, janelas). Nada de "tema Windows 7".
- Compactar o Windows (CompactOS): foi testado e descartado — economiza pouco e deixa o PC mais lento.

## Segurança: backup e Desfazer tudo

- Cada etapa grava um **backup** do estado anterior (valores do registro, tipo de inicialização dos serviços, tarefas) em `C:\ProgramData\XPC Booster OS\`.
- **Desfazer tudo** volta as etapas na ordem inversa usando esses backups. Apps removidos e recursos opcionais podem ser reinstalados pela Loja e em *Configurações › Sistema › Recursos opcionais*.
- O **ponto de restauração** é a segunda rede de segurança: *Painel de Controle › Recuperação › Abrir Restauração do Sistema*.
- Logs completos de cada execução ficam na mesma pasta (botão **Ver logs e backups**).

## Requisitos

- Windows 10 22H2 ou Windows 11 (64 bits). **Testado no Windows 11 26H2 (build 26300).**
- Conta de administrador.
- Internet só para os programas do winget.

### "O Windows protegeu o computador"

O programa não tem assinatura digital paga, então o SmartScreen pode avisar. Clique em **Mais informações › Executar assim mesmo**. Cada download tem o arquivo `.sha256` ao lado na Release para você conferir:

```powershell
Get-FileHash .\XPC-Booster-OS-Instalador.exe -Algorithm SHA256
```

## Para desenvolvedores

Electron + um motor em PowerShell.

```
main.js / preload.js        janela, IPC, execução do motor como administrador
renderer/                   interface (assistente em 7 telas); renderer/i18n.js = textos em pt-BR, en e es
src/opcoes.js               catálogo de opções e programas + validação (testável em Node)
motor/executar.ps1          orquestrador: protocolo "##ETAPA|n|total|nome" e "##FIM|n|codigo"
motor/rodada1..5b.ps1       pacote de otimização (gerado pelo gerar-motor.ps1 a partir das rodadas testadas)
motor/desfazer-*.ps1        desfazer de cada etapa
motor/papel, defender, update, edge, extras, programas.ps1   etapas opcionais
papeis/                     papéis de parede 4K
test/                       testes da lógica, checagem estática do motor e prévia da interface
```

Compilar: `build.bat` (instala as dependências, roda os testes e gera `dist\XPC-Booster-OS-<versão>-instalador.exe` e `-portatil.exe`).
Testes: `npm test` — 9 testes das opções e das traduções (toda chave existe nos 3 idiomas) + checagem de todos os scripts do motor (sintaxe, só ASCII, toda etapa tem desfazer, pacote de idioma e winget protegidos).

## Licença e créditos

Uso gratuito. Sem garantia — veja o [termo de uso](LICENCA.txt).

**Criado por Xerife Tech** · [youtube.com/@xerifetech](https://www.youtube.com/@xerifetech) · [xerifetech.com](https://xerifetech.com)
