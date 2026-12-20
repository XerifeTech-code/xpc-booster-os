## XPC Booster OS {versao}

### Novidades da 1.3.0
- **Antes × Depois automático:** o programa mede o PC antes de otimizar (processos, svchost, serviços, tarefas, programas na inicialização, apps, memória em uso, espaço livre e **tempo de boot**) e, **depois de reiniciar, abre sozinho uma vez** mostrando a comparação. Dá para **salvar a imagem** para compartilhar e gerar um **relatório** (abre no navegador, dá para imprimir ou salvar em PDF).
- **Perfis de 1 clique:** Máximo, Equilibrado, Notebook (cuida da bateria), Gamer (mantém Xbox, Game Bar e controles) e Escritório (mantém impressora e rede, OneDrive, Outlook e Teams).
- **Modo avançado:** 51 grupos de ajustes com caixa para desmarcar o que você não quer que seja mexido, com a lista dos ajustes de cada grupo.
- **Prévia neste PC:** antes de aplicar, mostra quantos serviços mudam (e quais estão rodando agora), quais apps saem, quais programas são desinstalados e quanto espaço volta. Não muda nada.
- **Vigia pós-atualização:** quando o Windows Update desfaz ajustes (liga serviços de novo, traz de volta apps de propaganda), o vigia aplica de novo só o que voltou. Sem atualização do Windows ele não mexe em nada, para respeitar o que você mudou de propósito.
- **Manutenção semanal leve:** apaga temporários com mais de 24 horas e o cache antigo do Windows Update. O resultado aparece no programa.
- **Desfazer por etapa:** volte só o que quiser (por exemplo, só o Windows Update), o resto continua otimizado.
- **Opções novas:** manter OneDrive, manter Xbox e Game Bar, manter o Outlook (novo) e o Teams, manter o compartilhamento de rede, cópia extra do registro (.reg) além do ponto de restauração.
- **Pós-formatação:** ícones na área de trabalho, mostrar arquivos ocultos, Num Lock ligado, mouse sem aceleração e .NET Framework 3.5.
- **Programas:** pacotes prontos (**Gamer**, **Escritório**, **Estudante**), Epic Games, Google Drive, Zoom, GeoGebra, Anki e as **ferramentas grátis da Xerife Tech** (XPC Booster, Assistente Zeus, Enhancer WinOS), baixadas do GitHub oficial e conferidas antes de instalar. O Firefox vem no idioma escolhido no programa.
- **Salvar e carregar configuração** (.json) para usar a mesma escolha em vários PCs, e **linha de comando** para técnicos: `--aplicar --aceito-risco [--perfil gamer] [--config arquivo.json] [--sem-programas] [--reiniciar]` e `--desfazer [--etapas rodada4,update]`.
- **Conferências antes de começar:** não começa com menos de 2 GB livres no C: e avisa se o notebook está na bateria.
- **Atualização automática:** o programa avisa quando sai versão nova e se atualiza sozinho.
- **Continua grátis e completo.** Agora há anúncios discretos dos **patrocinadores** nas telas de progresso e de resultado. Quem quiser tirá-los pode apoiar com um Pix de R$ 10 e recebe uma chave que vale em qualquer computador. Nenhuma função fica bloqueada.

*English: Before × After screen after restart, one-click profiles, advanced mode, preview, post-update watcher, undo by step, new keep options, post-install tweaks, program bundles, settings import/export, command line and auto-update.*
*Español: pantalla Antes × Después tras reiniciar, perfiles de 1 clic, modo avanzado, vista previa, vigilante post-actualización, deshacer por etapa, nuevas opciones, ajustes post-instalación, paquetes de programas, importar/exportar configuración, línea de comandos y actualización automática.*

### Downloads
- **XPC-Booster-OS-Instalador.exe** — instala com atalho na área de trabalho e no menu Iniciar.
- **XPC-Booster-OS-Portatil.exe** — roda sem instalar (bom para pendrive).
- Arquivos `.sha256` para conferir o download.

Os dois abrem já pedindo **administrador** (é só clicar em Sim). Windows 10 22H2 e Windows 11, 64 bits.

> ⚠️ **Use por sua conta e risco.** Testado no **Windows 11 26H2 (build 26300)**. Cria ponto de restauração, cópia do registro e backup de cada etapa, mas não há garantia.

### O que o programa faz
- 15 etapas com **centenas de ajustes** (energia, efeitos visuais, apps de fábrica, svchost, serviços, registro, privacidade, memória, disco, rede, IA do Windows, tarefas, recursos opcionais, telemetria, processos do boot).
- Opcionais: ponto de restauração, cópia do registro, **Defender** (manter leve ou desligar), Smart App Control, **Windows Update só segurança**, **papéis de parede** 4K, tema escuro, menu de contexto clássico, **manter a Loja**, OneDrive, Xbox, Outlook/Teams e rede, **Edge com debloat ou removido**, hibernação, limpeza profunda, vigia e manutenção.
- **30 programas** (winget e ferramentas Xerife Tech).
- **Desfazer tudo** ou **por etapa** usando os backups em `C:\ProgramData\XPC Booster OS\`.

### Resultado no PC de teste (A10-8780P, 8 GB, Windows 11 26H2)
Processos 159 → **74** · svchost 82 → **~30** · serviços rodando 102 → **59** · tarefas agendadas 214 → **115** · CPU em repouso **2,7 %**.

Se o Windows mostrar "O Windows protegeu o computador", clique em **Mais informações › Executar assim mesmo** (o programa não tem assinatura digital paga).

Criado por **Xerife Tech** · https://www.youtube.com/@xerifetech
