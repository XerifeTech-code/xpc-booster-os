## XPC Booster OS {versao}

### Novidades
- **1.2.1 - correção do papel de parede:** na 1.2.0 o papel de parede (e a imagem da tela de bloqueio) não era aplicado, porque o motor passou a rodar de `C:\ProgramData` e não encontrava as imagens. Agora o programa informa onde estão as imagens e copia tudo junto. Se o papel de parede não mudou na 1.2.0, é só rodar a 1.2.1.
- **Progresso em tempo real** ao aplicar: porcentagem que anda sozinha, barra animada, tempo decorrido e restante, a ação que está sendo feita agora e o aviso "Trabalhando agora" (amarelo quando uma etapa longa fica sem mensagem, para você saber que não travou). O progresso aparece também no ícone da barra de tarefas.
- **Correção importante (versão portátil):** a limpeza de temporários apagava os próprios scripts do programa, que a versão portátil roda de dentro do `%TEMP%`. Resultado: só o papel de parede e o tema eram aplicados. Agora o motor roda de uma cópia em `C:\ProgramData\XPC Booster OS\motor` e a limpeza só apaga temporários com mais de 24 horas. Se você usou a 1.0/1.1 portátil, é só rodar a 1.2.0: as etapas que já foram aplicadas são puladas e o resto é aplicado.
- A tela "Aplicando" agora aparece assim que você clica em **Aplicar otimização** (antes ficava parada na Revisão).
- Tema escuro aplicado na hora e o Explorer é reaberto no fim, para o visual novo aparecer antes de reiniciar.
- Interface em português, inglês e espanhol (desde a 1.1.0).

*English: real-time progress panel; fixed the portable version deleting its own scripts during the temp cleanup.*
*Español: panel de progreso en tiempo real; corregida la versión portátil que borraba sus propios scripts al limpiar los temporales.*

### Downloads
- **XPC-Booster-OS-Instalador.exe** — instala com atalho na área de trabalho e no menu Iniciar.
- **XPC-Booster-OS-Portatil.exe** — roda sem instalar (bom para pendrive).
- Arquivos `.sha256` para conferir o download.

Os dois abrem já pedindo **administrador** (é só clicar em Sim). Windows 10 22H2 e Windows 11, 64 bits.

> ⚠️ **Use por sua conta e risco.** Testado no **Windows 11 26H2 (build 26300)**. Cria ponto de restauração e backup de cada etapa, mas não há garantia.

### O que o programa faz
- 13 etapas com **centenas de ajustes** (energia, efeitos visuais, apps de fábrica, svchost, serviços, registro, privacidade, memória, disco, rede, IA do Windows, tarefas, recursos opcionais, telemetria, processos do boot).
- Opcionais: ponto de restauração, **Defender** (manter leve ou desligar), Smart App Control, **Windows Update só segurança**, **papéis de parede** 4K, cor/identidade, tema escuro, menu de contexto clássico, **manter a Loja**, manter apps básicos, **Edge com debloat ou removido**, hibernação, limpeza profunda.
- **22 programas pelo winget** (navegadores, DirectX, Visual C++, .NET, Java, LibreOffice, OpenOffice, VLC, 7-Zip, Steam, Discord e mais).
- **Desfazer tudo** usando os backups em `C:\ProgramData\XPC Booster OS\`.

### Resultado no PC de teste (A10-8780P, 8 GB, Windows 11 26H2)
Processos 159 → **74** · svchost 82 → **~30** · serviços rodando 102 → **59** · tarefas agendadas 214 → **115** · CPU em repouso **2,7 %**.

Se o Windows mostrar "O Windows protegeu o computador", clique em **Mais informações › Executar assim mesmo** (o programa não tem assinatura digital paga).

Criado por **Xerife Tech** · https://www.youtube.com/@xerifetech