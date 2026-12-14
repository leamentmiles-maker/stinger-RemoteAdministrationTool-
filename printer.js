const { execFileSync } = require('child_process');
const fs = require('fs'), os = require('os'), path = require('path');

function ps(script, env) {
  return execFileSync('powershell', ['-NoP', '-W', 'Hidden', '-Ep', 'Bypass', '-c', script],
    { windowsHide: true, timeout: 90000, encoding: 'utf8', env: { ...process.env, ...(env || {}) } });
}

function list() {
  try {
    return ps('Get-Printer | Select-Object -ExpandProperty Name')
      .split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
  } catch { return []; }
}

function def() {
  try { return ps('(Get-CimInstance Win32_Printer | Where-Object Default | Select-Object -First 1).Name').trim(); }
  catch { return ''; }
}

function printText(txt, name) {
  const f = path.join(os.tmpdir(), 'pr_' + Date.now() + '.txt');
  fs.writeFileSync(f, txt, 'utf8');
  try {
    if (name) ps('Get-Content -LiteralPath $env:PF -Raw | Out-Printer -Name $env:PN', { PF: f, PN: name });
    else ps('Get-Content -LiteralPath $env:PF -Raw | Out-Printer', { PF: f });
    return true;
  } finally { setTimeout(() => { try { fs.unlinkSync(f); } catch {} }, 60000); }
}

function printFile(p, name) {
  if (name) {
    try { ps("Start-Process -FilePath $env:PF -Verb PrintTo -ArgumentList ('\"' + $env:PN + '\"')", { PF: p, PN: name }); return true; }
    catch {}
  }
  ps('Start-Process -FilePath $env:PF -Verb Print', { PF: p });
  return true;
}

module.exports = { list, def, printText, printFile };