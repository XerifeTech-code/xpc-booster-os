@echo off
cd /d "%~dp0"
if exist "D:\IA\tools\node\node.exe" set "PATH=D:\IA\tools\node;%PATH%"
call npx electron .
