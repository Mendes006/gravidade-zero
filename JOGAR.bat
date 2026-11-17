@echo off
rem Abre o Gravidade Zero usando a Godot 4.7.
setlocal
set "GODOT=%~dp0..\ferramentas\godot\Godot_v4.7-stable_win64.exe"
if exist "%GODOT%" (
  start "" "%GODOT%" --path "%~dp0."
) else (
  echo Godot 4.7 nao encontrada em ..\ferramentas\godot
  echo Baixe em https://godotengine.org/download e importe o arquivo project.godot.
  pause
)
