const { spawn, spawnSync } = require('child_process');

let p = null, active = false;

function devices() {
  try {
    const r = spawnSync('ffmpeg.exe',
      ['-hide_banner', '-list_devices', 'true', '-f', 'dshow', '-i', 'dummy'],
      { encoding: 'utf8', windowsHide: true, timeout: 10000 });
    const txt = (r.stderr || '') + (r.stdout || '');
    const out = [];
    for (const line of txt.split(/\r?\n/)) {
      const m = line.match(/"([^"]+)"\s*\(audio\)/);
      if (m && !out.includes(m[1])) out.push(m[1]);
    }
    return out;
  } catch { return []; }
}

function start(send, dev, rate) {
  if (active) return;
  active = true;
  rate = rate || 48000;

  const pick = dev || (devices()[0] || 'virtual-audio-capturer');
  const args = ['-hide_banner', '-loglevel', 'error', '-fflags', 'nobuffer', '-flags', 'low_delay',
    '-f', 'dshow', '-i', 'audio=' + pick,
    '-ac', '1', '-ar', String(rate), '-f', 's16le', '-'];

  send({ t: 'out', d: { txt: '[audio] start ' + pick + '\n' } });

  try { p = spawn('ffmpeg.exe', args, { windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'] }); }
  catch (e) { active = false; return send({ t: 'out', d: { txt: '[audio] ' + e.message + '\n' } }); }

  p.stdout.on('data', (b) => {
    if (!active) return;
    if (b.length % 2) b = b.subarray(0, b.length - 1);
    if (!b.length) return;
    send({ t: 'audio', d: { pcm: b.toString('base64'), rate } });
  });

  p.stderr.on('data', (b) => {
    const s = b.toString().trim();
    if (s) send({ t: 'out', d: { txt: '[audio] ' + s + '\n' } });
  });

  p.on('exit', (code) => {
    p = null;
    if (active) { active = false; send({ t: 'out', d: { txt: '[audio] ffmpeg exited ' + code + '\n' } }); }
  });
  p.on('error', (e) => { p = null; active = false; send({ t: 'out', d: { txt: '[audio] ' + e.message + '\n' } }); });
}

function stop() {
  active = false;
  if (!p) return;
  const pid = p.pid;
  try { spawn('taskkill', ['/PID', String(pid), '/T', '/F'], { windowsHide: true }); } catch {}
  try { p.kill(); } catch {}
  p = null;
}

module.exports = { start, stop, devices };