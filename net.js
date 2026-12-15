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
  const score = (o) => {
    let s = 0;
    if (/^(192\.168\.|10\.)/.test(o.ip)) s += 20;
    if (/^172\.(1[6-9]|2\d|3[01])\./.test(o.ip)) s += 15;
    if (/^(eth|en|wlan|wl|wlp|eno|enp|ens)/i.test(o.iface)) s += 5;
    if (/^(docker|veth|br-|virbr|vmnet|tun|tap|lo)/i.test(o.iface)) s -= 8;
    return s;
  };
  l.sort((a, b) => score(b) - score(a));
  return l.length ? l[0].ip : '127.0.0.1';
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
