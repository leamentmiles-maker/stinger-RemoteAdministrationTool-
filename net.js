'use strict';
const OS = require('os');

function all() {
  const out = [];
  for (const [name, arr] of Object.entries(OS.networkInterfaces()))
    for (const a of arr || [])
      if (a.family === 'IPv4' && !a.internal) out.push({ ip: a.address, iface: name });
  return out;
}

function primary() {
  const l = all();
  if (!l.length) return '127.0.0.1';
  const score = (o) => {
    let s = 0;
    if (/^192\.168\./.test(o.ip)) s += 40;
    else if (/^10\./.test(o.ip)) s += /^10\.0\.2\./.test(o.ip) ? 5 : 22;
    else if (/^172\.(1[6-9]|2\d|3[01])\./.test(o.ip)) s += 12;
    if (/^(eth|en|wlan|wl|wlp|eno|enp|ens)/i.test(o.iface)) s += 8;
    if (/^(docker|veth|br-|virbr|vmnet|vboxnet|tun|tap|lo|zt|wg)/i.test(o.iface)) s -= 30;
    return s;
  };
  l.sort((a, b) => score(b) - score(a));
  return l[0].ip;
}

function broadcastAddresses() {
  const out = new Set(['255.255.255.255']);
  for (const o of all()) {
    const p = o.ip.split('.');
    if (p.length === 4) out.add(p[0] + '.' + p[1] + '.' + p[2] + '.255');
  }
  return [...out];
}

module.exports = { all, primary, broadcastAddresses };
