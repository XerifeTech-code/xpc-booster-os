## XPC Booster OS {versao}

**Novo: interface em português, inglês e espanhol.** O programa escolhe sozinho pelo idioma do Windows e você troca no seletor da barra lateral, sem perder as opções marcadas. O instalador também está nos 3 idiomas, com o termo de uso traduzido.

*New: English and Spanish interface (auto-detected from Windows, switchable in the sidebar). Installer and terms of use translated too.*
*Nuevo: interfaz en inglés y español (detecta el idioma de Windows y se cambia en la barra lateral). Instalador y términos de uso traducidos.*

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