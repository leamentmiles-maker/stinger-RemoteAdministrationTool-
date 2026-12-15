#!/usr/bin/env node
'use strict';
const fs = require('fs'), zlib = require('zlib'), crypto = require('crypto');

if (!fs.existsSync('build.json')) { console.error('no build.json - run ./build_exe.sh first'); process.exit(1); }
const b = JSON.parse(fs.readFileSync('build.json', 'utf8'));
const blob = fs.readFileSync('payload.bin');
const mk = Buffer.from(b.mk, 'hex');
const sub = (s) => crypto.createHmac('sha256', mk).update(s).digest();

const iv = blob.subarray(0, 16), mac = blob.subarray(16, 48), ct = blob.subarray(48);
if (Buffer.compare(crypto.createHmac('sha256', sub('m')).update(ct).digest(), mac) !== 0) {
  console.error('FAIL: mac mismatch - payload corrupt'); process.exit(1);
}
let raw;
try {
  const d = crypto.createDecipheriv('aes-256-cbc', sub('e'), iv);
  raw = zlib.inflateRawSync(Buffer.concat([d.update(ct), d.final()]));
} catch (e) { console.error('FAIL: decrypt/inflate: ' + e.message); process.exit(1); }

const need = ['agent.js', 'wsc.js', 'node.exe', 'input.js', 'creds.js'];
let o = 0, names = [];
while (o + 8 <= raw.length) {
  const nl = raw.readUInt32LE(o); o += 4;
  const name = raw.subarray(o, o + nl).toString('utf8'); o += nl;
  const dl = raw.readUInt32LE(o); o += 4;
  o += dl;
  names.push({ name, size: dl });
}
console.log('payload files (' + names.length + '):');
for (const n of names) console.log('  ' + String(n.size).padStart(9) + '  ' + n.name);
const missing = need.filter((n) => !names.some((x) => x.name === n || (n === 'node.exe' && /\.exe$/.test(x.name))));
console.log();
if (missing.length) { console.error('FAIL: missing ' + missing.join(', ')); process.exit(1); }
console.log('baked urls:');
for (const u of b.urls) console.log('  ' + u);
const lan = b.urls.filter((u) => !/127\.0\.0\.1|localhost/.test(u));
if (!lan.length) { console.error('FAIL: only loopback baked in'); process.exit(1); }
console.log('\nPASS: payload is well formed and carries ' + lan.length + ' reachable url(s)');