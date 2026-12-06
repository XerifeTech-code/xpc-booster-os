const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('api', {
  catalogo: () => ipcRenderer.invoke('catalogo'),
  info: () => ipcRenderer.invoke('info'),
  validar: (o) => ipcRenderer.invoke('validar', o),
  aplicar: (o) => ipcRenderer.invoke('aplicar', o),
  desfazer: () => ipcRenderer.invoke('desfazer'),
  abrir: (alvo) => ipcRenderer.invoke('abrir', alvo),
  reiniciar: () => ipcRenderer.invoke('reiniciar'),
  barraTarefas: (f) => ipcRenderer.send('barra-tarefas', f),
  aoProgresso: (fn) => ipcRenderer.on('progresso', (_e, d) => fn(d)),
  aoAviso: (fn) => ipcRenderer.on('aviso', (_e, d) => fn(d)),
});
