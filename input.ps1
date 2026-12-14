$ErrorActionPreference = 'SilentlyContinue'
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

while ($true) {
  $line = [Console]::In.ReadLine()
  if ($null -eq $line) { break }
  if ($line.Length -lt 1) { continue }
  $p = $line.Split(' ')
  switch ($p[0]) {
    'M' { [W.I]::mouse_event($M.MOVE -bor $M.ABS, [int]$p[1], [int]$p[2], 0, [IntPtr]::Zero) }
    'D' {
      $f = switch ($p[1]) { '1' { $M.LD } '2' { $M.RD } '3' { $M.MD } }
      if ($f) { [W.I]::mouse_event($f, 0, 0, 0, [IntPtr]::Zero) }
    }
    'U' {
      $f = switch ($p[1]) { '1' { $M.LU } '2' { $M.RU } '3' { $M.MU } }
      if ($f) { [W.I]::mouse_event($f, 0, 0, 0, [IntPtr]::Zero) }
    }
    'W' { [W.I]::mouse_event($M.WH, 0, 0, [int]$p[1] * 120, [IntPtr]::Zero) }
    'H' { [W.I]::mouse_event($M.HW, 0, 0, [int]$p[1] * 120, [IntPtr]::Zero) }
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
}