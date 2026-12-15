'use strict';
const net = require('net'), crypto = require('crypto');

class WS {
  constructor(url, onOpen, onMessage, onClose) {
    this.url = url; this.onMessage = onMessage; this.onClose = onClose;
    this.buf = Buffer.alloc(0); this.open = false; this.dead = false;
    let u; try { u = new URL(url); } catch { this.close(); return; }
    const key = crypto.randomBytes(16).toString('base64');
    const port = Number(u.port) || 80;

    this.sock = net.connect(port, u.hostname, () => {
      this.sock.write(
        'GET ' + (u.pathname || '/') + (u.search || '') + ' HTTP/1.1\r\n' +
        'Host: ' + u.hostname + ':' + port + '\r\n' +
        'Upgrade: websocket\r\nConnection: Upgrade\r\n' +
        'Sec-WebSocket-Key: ' + key + '\r\nSec-WebSocket-Version: 13\r\n\r\n');
    });
    this.sock.setNoDelay(true);
    this.sock.setTimeout(6000, () => this.close());
    this.sock.on('error', () => this.close());
    this.sock.on('close', () => this.close());
    this.sock.on('data', (d) => this._data(d, onOpen));
  }

  _data(d, onOpen) {
    if (this.dead) return;
    this.buf = Buffer.concat([this.buf, d]);
    if (!this.open) {
      const i = this.buf.indexOf('\r\n\r\n');
      if (i === -1) { if (this.buf.length > 65536) this.close(); return; }
      const head = this.buf.subarray(0, i).toString();
      this.buf = this.buf.subarray(i + 4);
      if (head.indexOf(' 101') === -1) return this.close();
      this.open = true;
      try { this.sock.setTimeout(0); } catch {}
      try { onOpen(); } catch {}
    }
    this._parse();
  }

  _parse() {
    while (this.buf.length >= 2) {
      const b0 = this.buf[0], b1 = this.buf[1];
      const op = b0 & 0x0f;
      let len = b1 & 0x7f, off = 2;
      if (len === 126) { if (this.buf.length < 4) return; len = this.buf.readUInt16BE(2); off = 4; }
      else if (len === 127) { if (this.buf.length < 10) return; len = Number(this.buf.readBigUInt64BE(2)); off = 10; }
      if (this.buf.length < off + len) return;
      const p = this.buf.subarray(off, off + len);
      this.buf = this.buf.subarray(off + len);
      if (op === 1) { try { this.onMessage(JSON.parse(p.toString())); } catch {} }
      else if (op === 8) return this.close();
      else if (op === 9) this._write(0x0a, p);
    }
  }

  _frame(op, payload) {
    const len = payload.length;
    let head;
    if (len < 126) { head = Buffer.alloc(2); head[1] = 0x80 | len; }
    else if (len < 65536) { head = Buffer.alloc(4); head[1] = 0x80 | 126; head.writeUInt16BE(len, 2); }
    else { head = Buffer.alloc(10); head[1] = 0x80 | 127; head.writeBigUInt64BE(BigInt(len), 2); }
    head[0] = 0x80 | op;
    const mask = crypto.randomBytes(4);
    const out = Buffer.alloc(head.length + 4 + len);
    head.copy(out, 0);
    mask.copy(out, head.length);
    for (let i = 0; i < len; i++) out[head.length + 4 + i] = payload[i] ^ mask[i & 3];
    return out;
  }

  _write(op, payload) {
    if (!this.open || this.dead || this.sock.destroyed) return;
    try { this.sock.write(this._frame(op, payload)); } catch { this.close(); }
  }

  send(obj) { this._write(1, Buffer.from(JSON.stringify(obj))); }

  close() {
    if (this.dead) return;
    this.dead = true; this.open = false;
    try { this.sock.destroy(); } catch {}
    try { this.onClose(); } catch {}
  }
}

module.exports = WS;