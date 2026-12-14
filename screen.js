const { spawn } = require('child_process');
const fs = require('fs'), path = require('path');

const SOI = Buffer.from([0xFF, 0xD8]), EOI = Buffer.from([0xFF, 0xD9]);
let ff = null, buf = Buffer.alloc(0), send = () => {};

function ffmpeg() {
  const c = [path.join(__dirname, 'ffmpeg.exe'), 'C:\\ffmpeg\\bin\\ffmpeg.exe'];
  for (const p of c) if (fs.existsSync(p)) return p;
  return 'ffmpeg.exe';
}

function slice() {
  let s, e;
  while ((s = buf.indexOf(SOI)) !== -1) {
    e = buf.indexOf(EOI, s + 2);
    if (e === -1) break;
    const jpg = buf.subarray(s, e + 2);
    buf = buf.subarray(e + 2);
    if (jpg.length > 800) send({ t: 'screen', d: { img: jpg.toString('base64') } });
  }
  if (buf.length > 8 * 1024 * 1024) buf = Buffer.alloc(0);
}

function start(s, fps = 4, width = 1280) {
  send = s;
  if (ff) return;
  buf = Buffer.alloc(0);
  ff = spawn(ffmpeg(), [
    '-hide_banner', '-loglevel', 'error',
    '-f', 'gdigrab', '-framerate', String(fps), '-draw_mouse', '1',
    '-i', 'desktop',
    '-vf', 'scale=' + width + ':-2', '-q:v', '7',
    '-f', 'mjpeg', '-'
  ], { windowsHide: true });

  ff.stdout.on('data', (c) => { buf = Buffer.concat([buf, c]); slice(); });
  ff.stderr.on('data', (c) => send({ t: 'out', d: { txt: '[screen] ' + c.toString().trim() + '\n' } }));
  ff.on('error', (e) => { send({ t: 'out', d: { txt: '[screen] ' + e.message + '\n' } }); ff = null; });
  ff.on('exit', (c) => { send({ t: 'out', d: { txt: '[screen] exit ' + c + '\n' } }); ff = null; });
}

function stop() {
  if (ff) { try { ff.kill('SIGKILL'); } catch {} ff = null; }
  buf = Buffer.alloc(0);
}

module.exports = { start, stop };