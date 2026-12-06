// XPC Booster OS - textos da interface em vários idiomas.
// pt-BR é o idioma base: o que faltar em outro idioma cai no pt-BR (e as opções caem no texto do src/opcoes.js).
'use strict';

const I18N = {
  'pt-BR': {
    nome: 'Português (Brasil)',
    ui: {
      sub: 'Windows leve de verdade',
      'passo.aviso': 'Aviso', 'passo.pc': 'Seu PC', 'passo.opcoes': 'Opções', 'passo.programas': 'Programas',
      'passo.revisao': 'Revisão', 'passo.aplicando': 'Aplicando', 'passo.pronto': 'Pronto',
      credito: 'Criado por <b>Xerife Tech</b>', idioma: 'Idioma', versao: 'versão {v}',
      'hero.p': 'Deixa o Windows 10 e 11 tão leve quanto o Windows 7, sem perder o visual do Windows 11. Centenas de ajustes testados em um PC fraco de verdade.',
      'antes.h': 'Antes de começar',
      'antes.l1': '<b>Testado no Windows 11 26H2</b> (build 26300). Também roda no Windows 10 22H2 e em outras versões do Windows 11, mas só a 26H2 foi testada de ponta a ponta.',
      'antes.l2': 'Esta é uma <b>otimização máxima</b>: remove aplicativos, desliga serviços, tarefas agendadas, telemetria e recursos que a maioria das pessoas não usa.',
      'antes.l3': 'Tudo tem <b>backup</b> e pode ser desfeito pelo botão "Desfazer tudo". Apps removidos voltam pela Loja ou pelo winget.',
      'antes.l4': 'Algumas coisas não têm volta: limpeza profunda do Windows, arquivos temporários apagados e o Smart App Control, se você desligar.',
      'termo.h': 'Termo de uso',
      'termo.p': 'O XPC Booster OS mexe em configurações profundas do Windows. <b>Use por sua conta e risco.</b> A Xerife Tech não se responsabiliza por perda de dados, falhas, programas que deixem de funcionar ou qualquer outro problema causado pelo uso deste programa. Faça backup dos seus arquivos importantes antes de continuar.',
      'termo.aceite': 'Li o aviso e aceito usar por minha conta e risco',
      'ja.t': 'O XPC Booster OS já foi aplicado neste PC', 'ja.d': 'Você pode aplicar de novo (só as etapas que faltam) ou desfazer tudo.', 'ja.em': '(em {d})',
      'btn.desfazer': 'Desfazer tudo', 'btn.comecar': 'Começar', 'btn.voltar': 'Voltar', 'btn.escolher': 'Escolher opções',
      'btn.programas': 'Programas', 'btn.revisar': 'Revisar', 'btn.aplicar': 'Aplicar otimização', 'btn.reiniciar': 'Reiniciar agora',
      'btn.logs': 'Ver logs e backups', 'btn.inicio': 'Início',
      'pc.titulo': 'Seu PC', 'pc.lendo': 'Lendo o seu PC...', 'pc.erro': 'Não consegui ler o PC: ',
      'info.windows': 'Windows', 'info.versao': 'Versão', 'info.cpu': 'Processador', 'info.ram': 'Memória', 'info.disco': 'Disco do Windows',
      'info.bateria': 'Bateria', 'info.processos': 'Processos agora', 'info.servicos': 'Serviços rodando', 'info.defender': 'Defender', 'info.winget': 'winget',
      'info.nucleos': '{c} núcleos / {t} threads', 'info.livres': '{n} GB livres', 'info.notebook': 'Sim (notebook)', 'info.desktop': 'Não (desktop)',
      'info.defAusente': 'Não presente', 'info.defLigado': 'Ligado', 'info.defTempoReal': 'Tempo real desligado',
      'info.wingetOk': 'Disponível', 'info.wingetNao': 'Não encontrado (será ativado)',
      'compat.testado': 'Testado nesta versão (Windows 11 26H2).',
      'compat.win11': 'Windows 11 anterior ao 26H2: deve funcionar, mas só o 26H2 foi testado.',
      'compat.win10': 'Windows 10 22H2: compatível, alguns itens do Windows 11 são pulados. Só o Windows 11 26H2 foi testado.',
      'compat.antigo': 'Windows muito antigo. É preciso Windows 10 22H2 (build 19045) ou Windows 11.',
      'op.titulo': 'Opções',
      'op.explica': 'Já vem marcado na <b>otimização máxima</b>. Mude só o que quiser. O resto (centenas de ajustes de serviços, tarefas, registro, energia, memória, disco, rede e privacidade) é aplicado sempre.',
      'prog.titulo': 'Programas para instalar',
      'prog.explica': 'Opcional. Instalados pelo winget, direto dos sites oficiais, no fim da otimização. Precisa de internet.',
      'prog.nenhum': 'Desmarcar todos', 'prog.sugestao': 'Sugestão',
      'rev.titulo': 'Revisão', 'rev.sim': 'Sim', 'rev.nao': 'Não', 'rev.programas': 'Programas', 'rev.nenhum': 'Nenhum',
      'rev.tempo': 'Vai levar de <b>10 a 40 minutos</b> (a limpeza profunda e os programas são as partes mais demoradas). O PC pode piscar a tela e a barra de tarefas pode sumir por alguns segundos. <b>Não desligue o PC</b> durante o processo.',
      'aviso.edgeFirefox': 'Edge será removido: o Firefox foi incluído para o PC não ficar sem navegador.',
      'adult.h': 'Falta 1 passo para desligar o Defender',
      'adult.p': 'O Windows não deixa nenhum programa desligar o antivírus enquanto a <b>Proteção contra Adulteração</b> estiver ligada. Abra a tela abaixo, desligue essa opção e volte aqui.',
      'adult.abrir': 'Abrir Segurança do Windows', 'adult.verificar': 'Já desliguei, verificar',
      'adult.verificando': 'Verificando...', 'adult.ligada': 'Ainda está ligada.', 'adult.desligada': 'Desligada. Pode aplicar.',
      'apl.otimizando': 'Otimizando o Windows', 'apl.desfazendo': 'Desfazendo a otimização', 'apl.preparando': 'Preparando...',
      'apl.contagem': 'Etapa {n} de {t}', 'apl.detalhes': 'Detalhes', 'apl.jaAplicado': 'Já aplicado antes',
      'apl.confirmaDesfazer': 'Desfazer tudo o que o XPC Booster OS aplicou neste PC?\n\nAs configurações voltam ao que eram antes. Apps removidos não voltam sozinhos (reinstale pela Loja ou winget).',
      'pronto.titulo': 'Pronto!', 'pronto.ok': 'Otimização concluída', 'pronto.okAvisos': 'Otimização concluída com avisos',
      'pronto.desfeito': 'Tudo desfeito', 'pronto.desfeitoAvisos': 'Desfeito com avisos',
      'pronto.erros': '{n} etapa(s) terminaram com aviso. O resto foi aplicado normalmente. Veja os detalhes no log (botão "Ver logs e backups").',
      'pronto.resumoAplicar': 'Todas as etapas foram aplicadas, cada uma com backup. Se algo não ficar do seu gosto, abra o programa de novo e use "Desfazer tudo".',
      'pronto.resumoDesfazer': 'As configurações voltaram ao que eram antes da otimização.',
      'pronto.reinicie': '<b>Reinicie o PC</b> para valer tudo (serviços, svchost, boot e hibernação só mudam depois de reiniciar).',
      'toast.reiniciando': 'O PC vai reiniciar em 10 segundos.',
      'toast.fechar': 'Espere terminar antes de fechar: interromper no meio pode deixar o Windows pela metade.',
      'etapa.desfazendo': 'Desfazendo: {e}',
      'apl.tempo': 'Tempo: {t}', 'apl.restante': 'Faltam {t}', 'apl.calculando': 'Calculando o tempo restante...', 'apl.quaseLa': 'Falta menos de 1 minuto',
      'apl.ativo': 'Trabalhando agora', 'apl.vivo': 'Trabalhando · última mensagem há {s} s',
      'apl.demorado': 'Etapa longa: o Windows está trabalhando há {s} s sem mensagem. Isso é normal aqui, não desligue o PC.',
      'pronto.duracao': 'Tempo total: {t}',
    },
    etapas: {
      ponto: 'Ponto de restauração', extras: 'Tema escuro e extras', papel: 'Papéis de parede XPC Booster OS',
      rodada1: 'Energia, efeitos visuais, apps de fábrica', rodada2: 'Apps, Iniciar, svchost, serviços, registro',
      rodada3: 'Hardware, privacidade, memória, disco, rede', rodada4: 'IA, tarefas, recursos, interface, telemetria',
      rodada5: 'Processos, CPU, disco e tempo de resposta', rodada5b: 'Últimos processos que sobem no boot',
      update: 'Windows Update só segurança', defender: 'Desligar o Microsoft Defender', edge: 'Remover o Microsoft Edge',
      programas: 'Instalar programas escolhidos',
    },
  },

  en: {
    nome: 'English',
    ui: {
      sub: 'Truly lightweight Windows',
      'passo.aviso': 'Notice', 'passo.pc': 'Your PC', 'passo.opcoes': 'Options', 'passo.programas': 'Programs',
      'passo.revisao': 'Review', 'passo.aplicando': 'Applying', 'passo.pronto': 'Done',
      credito: 'Created by <b>Xerife Tech</b>', idioma: 'Language', versao: 'version {v}',
      'hero.p': 'Makes Windows 10 and 11 as light as Windows 7, without losing the Windows 11 look. Hundreds of tweaks tested on a genuinely weak PC.',
      'antes.h': 'Before you start',
      'antes.l1': '<b>Tested on Windows 11 26H2</b> (build 26300). It also runs on Windows 10 22H2 and other Windows 11 versions, but only 26H2 was tested end to end.',
      'antes.l2': 'This is a <b>maximum optimization</b>: it removes apps and turns off services, scheduled tasks, telemetry and features most people never use.',
      'antes.l3': 'Everything is <b>backed up</b> and can be reverted with the "Undo everything" button. Removed apps can be reinstalled from the Store or winget.',
      'antes.l4': 'A few things cannot be undone: the deep Windows cleanup, deleted temporary files and Smart App Control, if you turn it off.',
      'termo.h': 'Terms of use',
      'termo.p': 'XPC Booster OS changes deep Windows settings. <b>Use it at your own risk.</b> Xerife Tech is not responsible for data loss, failures, programs that stop working or any other problem caused by using this program. Back up your important files before continuing.',
      'termo.aceite': 'I have read the notice and accept to use it at my own risk',
      'ja.t': 'XPC Booster OS has already been applied on this PC', 'ja.d': 'You can apply it again (only the missing steps) or undo everything.', 'ja.em': '(on {d})',
      'btn.desfazer': 'Undo everything', 'btn.comecar': 'Start', 'btn.voltar': 'Back', 'btn.escolher': 'Choose options',
      'btn.programas': 'Programs', 'btn.revisar': 'Review', 'btn.aplicar': 'Apply optimization', 'btn.reiniciar': 'Restart now',
      'btn.logs': 'View logs and backups', 'btn.inicio': 'Home',
      'pc.titulo': 'Your PC', 'pc.lendo': 'Reading your PC...', 'pc.erro': 'Could not read the PC: ',
      'info.windows': 'Windows', 'info.versao': 'Version', 'info.cpu': 'Processor', 'info.ram': 'Memory', 'info.disco': 'Windows drive',
      'info.bateria': 'Battery', 'info.processos': 'Processes now', 'info.servicos': 'Running services', 'info.defender': 'Defender', 'info.winget': 'winget',
      'info.nucleos': '{c} cores / {t} threads', 'info.livres': '{n} GB free', 'info.notebook': 'Yes (laptop)', 'info.desktop': 'No (desktop)',
      'info.defAusente': 'Not present', 'info.defLigado': 'On', 'info.defTempoReal': 'Real-time protection off',
      'info.wingetOk': 'Available', 'info.wingetNao': 'Not found (will be enabled)',
      'compat.testado': 'Tested on this version (Windows 11 26H2).',
      'compat.win11': 'Windows 11 older than 26H2: it should work, but only 26H2 was tested.',
      'compat.win10': 'Windows 10 22H2: compatible, some Windows 11 items are skipped. Only Windows 11 26H2 was tested.',
      'compat.antigo': 'Windows is too old. Windows 10 22H2 (build 19045) or Windows 11 is required.',
      'op.titulo': 'Options',
      'op.explica': 'Everything starts on <b>maximum optimization</b>. Change only what you want. The rest (hundreds of service, task, registry, power, memory, disk, network and privacy tweaks) is always applied.',
      'prog.titulo': 'Programs to install',
      'prog.explica': 'Optional. Installed with winget, straight from the official sites, at the end of the optimization. Requires internet.',
      'prog.nenhum': 'Uncheck all', 'prog.sugestao': 'Suggested',
      'rev.titulo': 'Review', 'rev.sim': 'Yes', 'rev.nao': 'No', 'rev.programas': 'Programs', 'rev.nenhum': 'None',
      'rev.tempo': 'It takes <b>10 to 40 minutes</b> (the deep cleanup and the programs take the longest). The screen may flicker and the taskbar may disappear for a few seconds. <b>Do not turn off the PC</b> during the process.',
      'aviso.edgeFirefox': 'Edge will be removed: Firefox was added so the PC is not left without a browser.',
      'adult.h': 'One more step to turn off Defender',
      'adult.p': 'Windows does not let any program turn off the antivirus while <b>Tamper Protection</b> is on. Open the screen below, turn that option off and come back here.',
      'adult.abrir': 'Open Windows Security', 'adult.verificar': 'I turned it off, check again',
      'adult.verificando': 'Checking...', 'adult.ligada': 'It is still on.', 'adult.desligada': 'Off. You can apply now.',
      'apl.otimizando': 'Optimizing Windows', 'apl.desfazendo': 'Undoing the optimization', 'apl.preparando': 'Preparing...',
      'apl.contagem': 'Step {n} of {t}', 'apl.detalhes': 'Details', 'apl.jaAplicado': 'Already applied before',
      'apl.confirmaDesfazer': 'Undo everything XPC Booster OS applied on this PC?\n\nSettings go back to what they were before. Removed apps do not come back by themselves (reinstall them from the Store or winget).',
      'pronto.titulo': 'Done!', 'pronto.ok': 'Optimization complete', 'pronto.okAvisos': 'Optimization complete with warnings',
      'pronto.desfeito': 'Everything undone', 'pronto.desfeitoAvisos': 'Undone with warnings',
      'pronto.erros': '{n} step(s) finished with a warning. Everything else was applied normally. See the details in the log ("View logs and backups" button).',
      'pronto.resumoAplicar': 'All steps were applied, each one with a backup. If you do not like something, open the program again and use "Undo everything".',
      'pronto.resumoDesfazer': 'Settings are back to what they were before the optimization.',
      'pronto.reinicie': '<b>Restart the PC</b> for everything to take effect (services, svchost, boot and hibernation only change after a restart).',
      'toast.reiniciando': 'The PC will restart in 10 seconds.',
      'toast.fechar': 'Wait until it finishes before closing: stopping halfway may leave Windows half done.',
      'etapa.desfazendo': 'Undoing: {e}',
      'apl.tempo': 'Elapsed: {t}', 'apl.restante': '{t} left', 'apl.calculando': 'Estimating time left...', 'apl.quaseLa': 'Less than 1 minute left',
      'apl.ativo': 'Working now', 'apl.vivo': 'Working · last message {s} s ago',
      'apl.demorado': 'Long step: Windows has been working for {s} s without a message. This is normal here, do not turn off the PC.',
      'pronto.duracao': 'Total time: {t}',
    },
    etapas: {
      ponto: 'Restore point', extras: 'Dark theme and extras', papel: 'XPC Booster OS wallpapers',
      rodada1: 'Power, visual effects, OEM apps', rodada2: 'Apps, Start, svchost, services, registry',
      rodada3: 'Hardware, privacy, memory, disk, network', rodada4: 'AI, tasks, features, interface, telemetry',
      rodada5: 'Processes, CPU, disk and responsiveness', rodada5b: 'Last processes that start at boot',
      update: 'Windows Update security only', defender: 'Turn off Microsoft Defender', edge: 'Remove Microsoft Edge',
      programas: 'Install selected programs',
    },
    grupos: {
      seguranca: 'Security', update: 'Windows Update', aparencia: 'Appearance', apps: 'Apps', sistema: 'System',
      navegadores: 'Browsers', essenciais: 'Essentials for games and programs', escritorio: 'Office', midia: 'Media', utilitarios: 'Utilities', jogos: 'Games and chat',
    },
    op: {
      pontoRestauracao: { t: 'Create a restore point first', d: 'Turns on System Restore on the Windows drive and creates a point "XPC Booster OS - antes de otimizar".' },
      defender: { t: 'Microsoft Defender (antivirus)', e: {
        manter: { r: 'Keep on (light version)', d: 'Scans only when the PC is idle, 20% CPU at most, no .zip scanning. Protection stays on.' },
        desligar: { r: 'Turn off', d: 'Maximum performance (saves ~300 MB and the boot peak). Your PC is left WITHOUT antivirus. You must turn off Tamper Protection first.' } } },
      smartAppControlOff: { t: 'Turn off Smart App Control', d: 'Stops checking the internet every time a program opens. Warning: Windows only lets you turn it back on by reinstalling.' },
      windowsUpdate: { t: 'Updates', e: {
        seguranca: { r: 'Security only', d: 'Gets the monthly security update and antivirus. No version upgrades (stays on the current version), no drivers, no previews and no optional content.' },
        normal: { r: 'Windows default', d: 'Only delays version upgrades by 1 year and does not restart while you are using the PC.' } } },
      papelParede: { t: 'XPC Booster OS wallpapers', d: '6 4K wallpapers (one applied, the others in the Windows picker) and the same image on the lock screen.' },
      identidade: { t: 'Cyan color and "XPC Booster OS" in About', d: 'Cyan accent color and the XPC Booster OS name in Settings > System > About.' },
      temaEscuro: { t: 'Dark theme', d: 'Windows and apps in dark mode.' },
      menuClassico: { t: 'Classic right-click menu', d: 'Full, instant menu without "Show more options" (Windows 11 only).' },
      manterLoja: { t: 'Keep the Microsoft Store', d: 'Off = the Store is removed. winget keeps working to install programs.' },
      manterBasicos: { t: 'Keep basic apps', d: 'Calculator, Notepad, Paint, Snipping Tool, Photos and Terminal. Off = everything goes (only the Store stays).' },
      edge: { t: 'Microsoft Edge', e: {
        debloat: { r: 'Keep with debloat', d: 'No startup with Windows, no background running, no sidebar, shopping, Rewards, Copilot or news. Efficiency mode and sleeping tabs.' },
        remover: { r: 'Remove', d: 'Uninstalls Edge (WebView2 stays, Windows needs it). Pick another browser in the program list.' } } },
      hibernacaoOff: { t: 'Turn off hibernation and fast startup', d: 'Clean boot every day and a few GB back on the drive. Only on PCs without a battery (laptops are left as they are).' },
      limpezaProfunda: { t: 'Deep Windows cleanup (ResetBase)', d: 'Frees space from old updates. Takes several minutes and old updates can no longer be uninstalled.' },
    },
    prog: {
      'Microsoft.DirectX': 'DirectX (legacy libraries)', 'Microsoft.VCRedist.2015+.x64': 'Visual C++ 2015-2022 (64-bit)',
      'Microsoft.VCRedist.2015+.x86': 'Visual C++ 2015-2022 (32-bit)', 'SumatraPDF.SumatraPDF': 'Sumatra PDF (light reader)',
    },
  },

  es: {
    nome: 'Español',
    ui: {
      sub: 'Windows ligero de verdad',
      'passo.aviso': 'Aviso', 'passo.pc': 'Tu PC', 'passo.opcoes': 'Opciones', 'passo.programas': 'Programas',
      'passo.revisao': 'Revisión', 'passo.aplicando': 'Aplicando', 'passo.pronto': 'Listo',
      credito: 'Creado por <b>Xerife Tech</b>', idioma: 'Idioma', versao: 'versión {v}',
      'hero.p': 'Deja Windows 10 y 11 tan ligero como Windows 7, sin perder el aspecto de Windows 11. Cientos de ajustes probados en un PC realmente modesto.',
      'antes.h': 'Antes de empezar',
      'antes.l1': '<b>Probado en Windows 11 26H2</b> (build 26300). También funciona en Windows 10 22H2 y en otras versiones de Windows 11, pero solo la 26H2 se probó de principio a fin.',
      'antes.l2': 'Esta es una <b>optimización máxima</b>: elimina aplicaciones y desactiva servicios, tareas programadas, telemetría y funciones que la mayoría de la gente no usa.',
      'antes.l3': 'Todo tiene <b>copia de seguridad</b> y se puede revertir con el botón "Deshacer todo". Las apps eliminadas se reinstalan desde la Tienda o winget.',
      'antes.l4': 'Algunas cosas no tienen vuelta atrás: la limpieza profunda de Windows, los archivos temporales borrados y Smart App Control, si lo desactivas.',
      'termo.h': 'Términos de uso',
      'termo.p': 'XPC Booster OS cambia configuraciones profundas de Windows. <b>Úsalo bajo tu propio riesgo.</b> Xerife Tech no se hace responsable de pérdida de datos, fallos, programas que dejen de funcionar ni de ningún otro problema causado por el uso de este programa. Haz una copia de tus archivos importantes antes de continuar.',
      'termo.aceite': 'He leído el aviso y acepto usarlo bajo mi propio riesgo',
      'ja.t': 'XPC Booster OS ya se aplicó en este PC', 'ja.d': 'Puedes aplicarlo de nuevo (solo los pasos que faltan) o deshacer todo.', 'ja.em': '(el {d})',
      'btn.desfazer': 'Deshacer todo', 'btn.comecar': 'Empezar', 'btn.voltar': 'Volver', 'btn.escolher': 'Elegir opciones',
      'btn.programas': 'Programas', 'btn.revisar': 'Revisar', 'btn.aplicar': 'Aplicar optimización', 'btn.reiniciar': 'Reiniciar ahora',
      'btn.logs': 'Ver registros y copias', 'btn.inicio': 'Inicio',
      'pc.titulo': 'Tu PC', 'pc.lendo': 'Leyendo tu PC...', 'pc.erro': 'No se pudo leer el PC: ',
      'info.windows': 'Windows', 'info.versao': 'Versión', 'info.cpu': 'Procesador', 'info.ram': 'Memoria', 'info.disco': 'Disco de Windows',
      'info.bateria': 'Batería', 'info.processos': 'Procesos ahora', 'info.servicos': 'Servicios en ejecución', 'info.defender': 'Defender', 'info.winget': 'winget',
      'info.nucleos': '{c} núcleos / {t} hilos', 'info.livres': '{n} GB libres', 'info.notebook': 'Sí (portátil)', 'info.desktop': 'No (sobremesa)',
      'info.defAusente': 'No presente', 'info.defLigado': 'Activado', 'info.defTempoReal': 'Tiempo real desactivado',
      'info.wingetOk': 'Disponible', 'info.wingetNao': 'No encontrado (se activará)',
      'compat.testado': 'Probado en esta versión (Windows 11 26H2).',
      'compat.win11': 'Windows 11 anterior a 26H2: debería funcionar, pero solo se probó la 26H2.',
      'compat.win10': 'Windows 10 22H2: compatible, algunos elementos de Windows 11 se omiten. Solo se probó Windows 11 26H2.',
      'compat.antigo': 'Windows demasiado antiguo. Se necesita Windows 10 22H2 (build 19045) o Windows 11.',
      'op.titulo': 'Opciones',
      'op.explica': 'Todo viene marcado en <b>optimización máxima</b>. Cambia solo lo que quieras. El resto (cientos de ajustes de servicios, tareas, registro, energía, memoria, disco, red y privacidad) se aplica siempre.',
      'prog.titulo': 'Programas para instalar',
      'prog.explica': 'Opcional. Se instalan con winget, directo de los sitios oficiales, al final de la optimización. Necesita internet.',
      'prog.nenhum': 'Desmarcar todos', 'prog.sugestao': 'Sugerencia',
      'rev.titulo': 'Revisión', 'rev.sim': 'Sí', 'rev.nao': 'No', 'rev.programas': 'Programas', 'rev.nenhum': 'Ninguno',
      'rev.tempo': 'Tardará de <b>10 a 40 minutos</b> (la limpieza profunda y los programas son lo más lento). La pantalla puede parpadear y la barra de tareas puede desaparecer unos segundos. <b>No apagues el PC</b> durante el proceso.',
      'aviso.edgeFirefox': 'Edge se eliminará: se añadió Firefox para que el PC no se quede sin navegador.',
      'adult.h': 'Falta 1 paso para desactivar Defender',
      'adult.p': 'Windows no deja que ningún programa desactive el antivirus mientras la <b>Protección contra alteraciones</b> esté activada. Abre la pantalla de abajo, desactiva esa opción y vuelve aquí.',
      'adult.abrir': 'Abrir Seguridad de Windows', 'adult.verificar': 'Ya la desactivé, comprobar',
      'adult.verificando': 'Comprobando...', 'adult.ligada': 'Sigue activada.', 'adult.desligada': 'Desactivada. Ya puedes aplicar.',
      'apl.otimizando': 'Optimizando Windows', 'apl.desfazendo': 'Deshaciendo la optimización', 'apl.preparando': 'Preparando...',
      'apl.contagem': 'Paso {n} de {t}', 'apl.detalhes': 'Detalles', 'apl.jaAplicado': 'Ya aplicado antes',
      'apl.confirmaDesfazer': '¿Deshacer todo lo que XPC Booster OS aplicó en este PC?\n\nLa configuración vuelve a como estaba. Las apps eliminadas no vuelven solas (reinstálalas desde la Tienda o winget).',
      'pronto.titulo': '¡Listo!', 'pronto.ok': 'Optimización completada', 'pronto.okAvisos': 'Optimización completada con avisos',
      'pronto.desfeito': 'Todo deshecho', 'pronto.desfeitoAvisos': 'Deshecho con avisos',
      'pronto.erros': '{n} paso(s) terminaron con aviso. El resto se aplicó normalmente. Mira los detalles en el registro (botón "Ver registros y copias").',
      'pronto.resumoAplicar': 'Se aplicaron todos los pasos, cada uno con copia de seguridad. Si algo no te gusta, abre el programa otra vez y usa "Deshacer todo".',
      'pronto.resumoDesfazer': 'La configuración volvió a como estaba antes de la optimización.',
      'pronto.reinicie': '<b>Reinicia el PC</b> para que todo surta efecto (servicios, svchost, arranque e hibernación solo cambian después de reiniciar).',
      'toast.reiniciando': 'El PC se reiniciará en 10 segundos.',
      'toast.fechar': 'Espera a que termine antes de cerrar: interrumpir a mitad puede dejar Windows a medias.',
      'etapa.desfazendo': 'Deshaciendo: {e}',
      'apl.tempo': 'Tiempo: {t}', 'apl.restante': 'Faltan {t}', 'apl.calculando': 'Calculando el tiempo restante...', 'apl.quaseLa': 'Falta menos de 1 minuto',
      'apl.ativo': 'Trabajando ahora', 'apl.vivo': 'Trabajando · último mensaje hace {s} s',
      'apl.demorado': 'Paso largo: Windows lleva {s} s trabajando sin mensajes. Es normal aquí, no apagues el PC.',
      'pronto.duracao': 'Tiempo total: {t}',
    },
    etapas: {
      ponto: 'Punto de restauración', extras: 'Tema oscuro y extras', papel: 'Fondos de pantalla XPC Booster OS',
      rodada1: 'Energía, efectos visuales, apps de fábrica', rodada2: 'Apps, Inicio, svchost, servicios, registro',
      rodada3: 'Hardware, privacidad, memoria, disco, red', rodada4: 'IA, tareas, características, interfaz, telemetría',
      rodada5: 'Procesos, CPU, disco y tiempo de respuesta', rodada5b: 'Últimos procesos que arrancan con el sistema',
      update: 'Windows Update solo seguridad', defender: 'Desactivar Microsoft Defender', edge: 'Eliminar Microsoft Edge',
      programas: 'Instalar programas elegidos',
    },
    grupos: {
      seguranca: 'Seguridad', update: 'Windows Update', aparencia: 'Apariencia', apps: 'Aplicaciones', sistema: 'Sistema',
      navegadores: 'Navegadores', essenciais: 'Esenciales para juegos y programas', escritorio: 'Oficina', midia: 'Multimedia', utilitarios: 'Utilidades', jogos: 'Juegos y chat',
    },
    op: {
      pontoRestauracao: { t: 'Crear un punto de restauración antes', d: 'Activa Restaurar sistema en el disco de Windows y crea un punto "XPC Booster OS - antes de otimizar".' },
      defender: { t: 'Microsoft Defender (antivirus)', e: {
        manter: { r: 'Mantener activado (versión ligera)', d: 'Análisis solo con el PC inactivo, 20% de CPU como máximo, sin analizar .zip. La protección sigue.' },
        desligar: { r: 'Desactivar', d: 'Máximo rendimiento (ahorra ~300 MB y el pico del arranque). Tu PC queda SIN antivirus. Antes debes desactivar la Protección contra alteraciones.' } } },
      smartAppControlOff: { t: 'Desactivar Smart App Control', d: 'Deja de consultar internet cada vez que se abre un programa. Atención: Windows solo deja reactivarlo reinstalando.' },
      windowsUpdate: { t: 'Actualizaciones', e: {
        seguranca: { r: 'Solo seguridad', d: 'Recibe la actualización mensual de seguridad y el antivirus. Sin cambios de versión (se queda en la actual), sin drivers, sin versiones preliminares y sin contenido opcional.' },
        normal: { r: 'Normal de Windows', d: 'Solo retrasa las actualizaciones de versión 1 año y no reinicia mientras usas el PC.' } } },
      papelParede: { t: 'Fondos de pantalla XPC Booster OS', d: '6 fondos 4K (uno aplicado, los demás en el selector de Windows) y la misma imagen en la pantalla de bloqueo.' },
      identidade: { t: 'Color cian y "XPC Booster OS" en Acerca de', d: 'Color de énfasis cian y el nombre XPC Booster OS en Configuración > Sistema > Acerca de.' },
      temaEscuro: { t: 'Tema oscuro', d: 'Windows y aplicaciones en modo oscuro.' },
      menuClassico: { t: 'Menú clásico del clic derecho', d: 'Menú completo e instantáneo, sin "Mostrar más opciones" (solo Windows 11).' },
      manterLoja: { t: 'Mantener Microsoft Store', d: 'Desactivado = se elimina la Tienda. winget sigue funcionando para instalar programas.' },
      manterBasicos: { t: 'Mantener apps básicas', d: 'Calculadora, Bloc de notas, Paint, Recortes, Fotos y Terminal. Desactivado = se elimina todo (solo queda la Tienda).' },
      edge: { t: 'Microsoft Edge', e: {
        debloat: { r: 'Mantener con debloat', d: 'Sin iniciar con Windows, sin segundo plano, sin barra lateral, compras, Rewards, Copilot ni noticias. Modo eficiencia y pestañas suspendidas.' },
        remover: { r: 'Eliminar', d: 'Desinstala Edge (WebView2 se queda, Windows lo necesita). Elige otro navegador en la lista de programas.' } } },
      hibernacaoOff: { t: 'Desactivar hibernación e inicio rápido', d: 'Arranque limpio cada día y algunos GB de vuelta en el disco. Solo en PC sin batería (los portátiles se quedan como están).' },
      limpezaProfunda: { t: 'Limpieza profunda de Windows (ResetBase)', d: 'Libera espacio de actualizaciones antiguas. Tarda varios minutos y las actualizaciones antiguas ya no se podrán desinstalar.' },
    },
    prog: {
      'Microsoft.DirectX': 'DirectX (bibliotecas antiguas)', 'Microsoft.VCRedist.2015+.x64': 'Visual C++ 2015-2022 (64 bits)',
      'Microsoft.VCRedist.2015+.x86': 'Visual C++ 2015-2022 (32 bits)', 'SumatraPDF.SumatraPDF': 'Sumatra PDF (lector ligero)',
    },
  },
};

const IDIOMAS = Object.keys(I18N);
let idioma = 'pt-BR';

function detectarIdioma() {
  let salvo = null;
  try { salvo = localStorage.getItem('idioma'); } catch (_) {}
  if (salvo && I18N[salvo]) return salvo;
  const n = String((navigator.languages && navigator.languages[0]) || navigator.language || '').toLowerCase();
  if (n.startsWith('pt')) return 'pt-BR';
  if (n.startsWith('es')) return 'es';
  return 'en';
}

// t('chave', {var: valor}) -> texto no idioma atual (cai no pt-BR)
function t(chave, vars) {
  let s = (I18N[idioma].ui[chave] ?? I18N['pt-BR'].ui[chave] ?? chave);
  if (vars) for (const [k, v] of Object.entries(vars)) s = s.split('{' + k + '}').join(String(v));
  return s;
}
function tGrupo(g) { return (I18N[idioma].grupos || {})[g.id] || g.grupo; }
function tOp(it, campo) { const o = (I18N[idioma].op || {})[it.id]; return (o && o[campo === 'titulo' ? 't' : 'd']) || it[campo]; }
function tEscolha(it, c, campo) { const o = (I18N[idioma].op || {})[it.id]; const e = o && o.e && o.e[c.valor]; return (e && e[campo === 'rotulo' ? 'r' : 'd']) || c[campo]; }
function tProg(p) { return (I18N[idioma].prog || {})[p.id] || p.nome; }
function tEtapa(chave, nome) {
  if (!chave) return nome;
  if (chave.startsWith('desfazer:')) {
    const e = chave.slice(9);
    return t('etapa.desfazendo', { e: (I18N[idioma].etapas || {})[e] || I18N['pt-BR'].etapas[e] || e });
  }
  return (I18N[idioma].etapas || {})[chave] || I18N['pt-BR'].etapas[chave] || nome;
}

// Troca os textos fixos do HTML: data-i18n (texto) e data-i18n-html (com <b>)
function aplicarIdioma(novo) {
  if (novo && I18N[novo]) { idioma = novo; try { localStorage.setItem('idioma', novo); } catch (_) {} }
  document.documentElement.lang = idioma;
  document.querySelectorAll('[data-i18n]').forEach((el) => { el.textContent = t(el.dataset.i18n); });
  document.querySelectorAll('[data-i18n-html]').forEach((el) => { el.innerHTML = t(el.dataset.i18nHtml); });
}

idioma = detectarIdioma();
