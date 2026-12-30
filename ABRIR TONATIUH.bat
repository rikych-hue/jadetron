@echo off
if not exist "%~dp0herramientas\Godot_v4.8-stable_win64.exe" (echo Primero corre INSTALAR.bat & pause & exit /b)
start "" "%~dp0herramientas\Godot_v4.8-stable_win64.exe" --path "%~dp0godot" -- --platica
