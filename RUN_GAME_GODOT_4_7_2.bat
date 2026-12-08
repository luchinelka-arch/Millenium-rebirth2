@echo off
setlocal
set "ROOT=%~dp0"
set "ENGINE=%ROOT%Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" (
  echo Godot 4.7.2 Win64 not found. Make sure Git LFS has downloaded the engine.
  exit /b 1
)
"%ENGINE%" --path "%ROOT%game" %*
