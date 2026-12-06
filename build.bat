@echo off
cd /d "%~dp0"
if exist "D:\IA\tools\node\node.exe" set "PATH=D:\IA\tools\node;%PATH%"
if exist "..\rodada1.ps1" powershell -NoProfile -ExecutionPolicy Bypass -File gerar-motor.ps1 || goto erro
call npm install || goto erro
call npm test || goto erro
call npm run dist || goto erro
echo.
echo Pronto: veja a pasta dist\
pause
exit /b 0
:erro
echo.
echo ERRO no build. Veja as mensagens acima.
pause
exit /b 1
