const { spawn, spawnSync } = require('child_process');
const fs = require('fs'), path = require('path');

const SOI = Buffer.from([0xFF, 0xD8]), EOI = Buffer.from([0xFF, 0xD9]);
let ff = null, buf = Buffer.alloc(0), send = () => {};

function ffmpeg() {
  const c = [path.join(__dirname, 'ffmpeg.exe'), 'C:\\ffmpeg\\bin\\ffmpeg.exe'];
  for (const p of c) if (fs.existsSync(p)) return p;
  return 'ffmpeg.exe';
}

function devices() {
  const r = spawnSync(ffmpeg(), ['-hide_banner', '-list_devices', 'true', '-f', 'dshow', '-i', 'dummy'],
    { encoding: 'utf8', windowsHide: true, timeout: 15000 });
  const t = (r.stderr || '') + (r.stdout || '');
  return [...t.matchAll(/"([^"]+)"\s*\(video\)/g)].map((m) => m[1]);
}

function slice() {
  let s, e;
  while ((s = buf.indexOf(SOI)) !== -1) {
    e = buf.indexOf(EOI, s + 2);
    if (e === -1) break;
    const jpg = buf.subarray(s, e + 2);
    buf = buf.subarray(e + 2);
    if (jpg.length > 800) send({ t: 'cam', d: { img: jpg.toString('base64') } });
  }
  if (buf.length > 8 * 1024 * 1024) buf = Buffer.alloc(0);
}

function start(s, dev, fps = 15, width = 640) {
  send = s;
  if (ff) stop();
  const list = devices();
  if (!list.length) return send({ t: 'out', d: { txt: '[cam] no video device found\n' } });
  const name = dev && list.includes(dev) ? dev : list[0];

  buf = Buffer.alloc(0);
  ff = spawn(ffmpeg(), [
    '-hide_banner', '-loglevel', 'error',
    '-rtbufsize', '100M', '-f', 'dshow', '-framerate', String(fps),
    '-i', 'video="' + name + '"',
    '-vf', 'scale=' + width + ':-2', '-q:v', '6',
    '-f', 'mjpeg', '-'
  ], { windowsHide: true });

  send({ t: 'out', d: { txt: '[cam] start ' + name + '\n' } });
  ff.stdout.on('data', (c) => { buf = Buffer.concat([buf, c]); slice(); });
  ff.stderr.on('data', (c) => send({ t: 'out', d: { txt: '[cam] ' + c.toString().trim() + '\n' } }));
  ff.on('error', (e) => { send({ t: 'out', d: { txt: '[cam] ' + e.message + '\n' } }); ff = null; });
  ff.on('exit', (c) => { send({ t: 'out', d: { txt: '[cam] exit ' + c + '\n' } }); ff = null; });
}

function stop() {
  if (ff) { try { ff.kill('SIGKILL'); } catch {} ff = null; }
  buf = Buffer.alloc(0);
}

module.exports = { start, stop, devices };