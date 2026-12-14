const { spawn } = require('child_process');
const fs = require('fs'), os = require('os'), path = require('path');

const SRC = String.raw`$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -Namespace W -Name I -MemberDefinition @'
[DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, int d, IntPtr e);
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte sc, uint f, IntPtr e);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t);
'@
[void][W.I]::SetProcessDPIAware()

$M = @{ MOVE=0x0001; ABS=0x8000; LD=0x0002; LU=0x0004; RD=0x0008; RU=0x0010; MD=0x0020; MU=0x0040; WH=0x0800; HW=0x1000 }

function Esc([string]$s) {
  $o = New-Object System.Text.StringBuilder
  foreach ($c in $s.ToCharArray()) {
    $ch = [string]$c
    if ('+^%~(){}[]'.Contains($ch)) { [void]$o.Append('{' + $ch + '}') } else { [void]$o.Append($ch) }
  }
  $o.ToString()
}

$sr = New-Object IO.StreamReader([Console]::OpenStandardInput())
while ($true) {
  $line = $sr.ReadLine()
  if ($null -eq $line) { break }
  if ($line.Length -lt 1) { continue }
  $p = $line.Split(' ')
  try {
    switch ($p[0]) {
      'M' { [W.I]::mouse_event(($M.MOVE -bor $M.ABS), [int]$p[1], [int]$p[2], 0, [IntPtr]::Zero) }
      'D' {
        $f = switch ($p[1]) { '1' { $M.LD } '2' { $M.RD } '3' { $M.MD } }
        if ($f) { [W.I]::mouse_event($f, 0, 0, 0, [IntPtr]::Zero) }
      }
      'U' {
        $f = switch ($p[1]) { '1' { $M.LU } '2' { $M.RU } '3' { $M.MU } }
        if ($f) { [W.I]::mouse_event($f, 0, 0, 0, [IntPtr]::Zero) }
      }
      'W' { [W.I]::mouse_event($M.WH, 0, 0, ([int]$p[1] * 120), [IntPtr]::Zero) }
      'H' { [W.I]::mouse_event($M.HW, 0, 0, ([int]$p[1] * 120), [IntPtr]::Zero) }
      'K' {
        $vk = [byte][int]$p[1]
        $sc = [byte][W.I]::MapVirtualKey([uint32]$vk, 0)
        if ($p[2] -eq '1') { [W.I]::keybd_event($vk, $sc, 0, [IntPtr]::Zero) }
        else { [W.I]::keybd_event($vk, $sc, 2, [IntPtr]::Zero) }
      }
      'T' {
        $txt = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($p[1]))
        [System.Windows.Forms.SendKeys]::SendWait((Esc $txt))
      }
    }
  } catch { }
}`;

let ps = null, queue = [], script = '', send = () => {};

function materialise() {
  const f = path.join(os.tmpdir(), 'i_' + process.pid + '.ps1');
  fs.writeFileSync(f, SRC, 'utf8');
  return f;
}

function ensure() {
  if (ps) return;
  if (!script) { try { script = materialise(); } catch (e) { send({ t: 'out', d: { txt: '[input] ' + e.message + '\n' } }); return; } }
  ps = spawn('powershell.exe',
    ['-NoP', '-NoLogo', '-NonInteractive', '-W', 'Hidden', '-Ep', 'Bypass', '-File', script],
    { windowsHide: true, stdio: ['pipe', 'pipe', 'pipe'] });
  ps.stdout.on('data', () => {});
  ps.stderr.on('data', (c) => send({ t: 'out', d: { txt: '[input] ' + c.toString().trim() + '\n' } }));
  ps.stdin.on('error', () => {});
  ps.on('exit', (c) => { ps = null; if (c) send({ t: 'out', d: { txt: '[input] exit ' + c + '\n' } }); });
  ps.on('error', (e) => { ps = null; send({ t: 'out', d: { txt: '[input] ' + e.message + '\n' } }); });
  for (const l of queue) { try { ps.stdin.write(l + '\n'); } catch {} }
  queue = [];
}

function w(line) {
  if (!ps) { if (queue.length > 300) queue.shift(); queue.push(line); ensure(); return; }
  try { ps.stdin.write(line + '\n'); } catch { ps = null; ensure(); }
}

const N = (v) => Math.max(0, Math.min(65535, Math.round(v * 65535)));
const move = (x, y) => w('M ' + N(x) + ' ' + N(y));
const btn = (b, down) => w((down ? 'D ' : 'U ') + (b | 0));
const wheel = (d) => w('W ' + (d | 0));
const hwheel = (d) => w('H ' + (d | 0));
const key = (vk, down) => w('K ' + (vk | 0) + ' ' + (down ? 1 : 0));
const text = (t) => { if (t) w('T ' + Buffer.from(t, 'utf8').toString('base64')); };

function bind(s) { send = s; }

function stop() {
  if (ps) { try { ps.kill(); } catch {} ps = null; }
  queue = [];
}

module.exports = { bind, move, btn, wheel, hwheel, key, text, stop };