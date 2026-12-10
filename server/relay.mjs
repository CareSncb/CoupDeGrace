// Duel relay: pairs two players in a room named by a short code and forwards their messages.
// It never looks inside the messages and stores nothing. No dependencies (plain Node WebSocket
// handshake and framing), for local tests and any small server. The same protocol runs on
// Cloudflare in server/worker.js.
//
//   node server/relay.mjs [port]          then connect to ws://host:port/room/ABCD
//
// Protocol (JSON text frames): when the second player joins, each gets {t:"start", you:0|1}.
// Every other frame is passed to the other player as is. When one leaves, the other gets
// {t:"left"}. A third player gets {t:"full"} and is closed.
import http from 'node:http';
import crypto from 'node:crypto';

const PORT = Number(process.argv[2] || process.env.PORT || 8787);
const CODE = /^\/room\/([A-Z0-9]{4,8})$/;
const rooms = new Map(); // code -> [socket, socket?]

/** Wraps a text payload in one unmasked WebSocket frame (server to client). */
function frame(text, op = 1) {
  const data = Buffer.from(text);
  const n = data.length;
  const head = n < 126 ? Buffer.from([0x80 | op, n]) : n < 65536 ? Buffer.from([0x80 | op, 126, n >> 8, n & 255]) : null;
  if (!head) throw new Error('message too long');
  return Buffer.concat([head, data]);
}

function send(sock, obj) { if (sock && !sock.destroyed) sock.write(frame(typeof obj === 'string' ? obj : JSON.stringify(obj))); }

/** Sends a last message, then a proper close frame, so the client reads both before the end. */
function bye(sock, obj) {
  if (!sock || sock.destroyed) return;
  send(sock, obj);
  const why = Buffer.from(obj.t); // the reason travels in the close frame too
  sock.write(Buffer.concat([Buffer.from([0x88, 2 + why.length, 0x03, 0xe8]), why])); // close, code 1000
  setTimeout(() => sock.end(), 250);
}

function leave(code, sock) {
  const r = rooms.get(code);
  if (!r) return;
  const other = r.find((s) => s !== sock);
  rooms.delete(code);
  if (other) bye(other, { t: 'left' });
}

const server = http.createServer((req, res) => { res.writeHead(200, { 'content-type': 'text/plain' }); res.end('Coup de Grace duel relay\n'); });

server.on('upgrade', (req, sock) => {
  const m = CODE.exec(req.url || '');
  const key = req.headers['sec-websocket-key'];
  if (!m || !key) { sock.end('HTTP/1.1 400 Bad Request\r\n\r\n'); return; }
  const accept = crypto.createHash('sha1').update(key + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64');
  sock.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`);
  sock.setNoDelay(true);
  const code = m[1];
  const room = rooms.get(code) || [];
  if (room.length >= 2) { bye(sock, { t: 'full' }); return; }
  room.push(sock); rooms.set(code, room);
  if (room.length === 2) room.forEach((s, i) => send(s, { t: 'start', you: i }));

  let buf = Buffer.alloc(0);
  sock.on('data', (chunk) => {
    buf = Buffer.concat([buf, chunk]);
    // parse every complete (masked) client frame in the buffer
    for (;;) {
      if (buf.length < 2) return;
      const op = buf[0] & 15, masked = buf[1] & 128;
      let n = buf[1] & 127, at = 2;
      if (n === 126) { if (buf.length < 4) return; n = buf.readUInt16BE(2); at = 4; }
      else if (n === 127) { sock.destroy(); return; }
      const need = at + (masked ? 4 : 0) + n;
      if (buf.length < need) return;
      const mask = masked ? buf.subarray(at, at + 4) : null;
      const data = Buffer.from(buf.subarray(need - n, need));
      if (mask) for (let i = 0; i < n; i++) data[i] ^= mask[i & 3];
      buf = buf.subarray(need);
      if (op === 8) { leave(code, sock); sock.end(frame('', 8)); return; }
      if (op === 9) { sock.write(frame(data.toString(), 10)); continue; }
      if (op !== 1) continue;
      const other = (rooms.get(code) || []).find((s) => s !== sock);
      if (other) send(other, data.toString());
    }
  });
  sock.on('close', () => leave(code, sock));
  sock.on('error', () => leave(code, sock));
});

server.listen(PORT, () => console.log(`duel relay on ws://localhost:${PORT}/room/<CODE>`));
