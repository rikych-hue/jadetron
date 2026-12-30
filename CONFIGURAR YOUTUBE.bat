@echo off
set "E=%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
if not exist "%E%" set "E=%ProgramFiles%\Google\Chrome\Application\chrome.exe"
start "" "%E%" "--user-data-dir=%~dp0voz\nav" --no-first-run --new-window "https://microsoftedge.microsoft.com/addons/search/ublock%%20origin%%20lite" "https://www.youtube.com"
