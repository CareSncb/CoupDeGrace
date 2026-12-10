// Duel relay on Cloudflare (same protocol as server/relay.mjs): one Durable Object per room code
// pairs the two players and forwards their messages. Nothing is stored.
// Deploy: npx wrangler deploy (see server/wrangler.toml); clients connect to
// wss://<worker>.workers.dev/room/ABCD
export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const m = /^\/room\/([A-Z0-9]{4,8})$/.exec(url.pathname);
    if (!m) return new Response('Coup de Grace duel relay\n');
    if (req.headers.get('Upgrade') !== 'websocket') return new Response('websocket expected', { status: 426 });
    return env.ROOMS.get(env.ROOMS.idFromName(m[1])).fetch(req);
  },
};

export class Room {
  constructor(state) { this.state = state; }

  async fetch() {
    const socks = this.state.getWebSockets();
    const [client, server] = Object.values(new WebSocketPair());
    if (socks.length >= 2) {
      server.accept();
      server.send(JSON.stringify({ t: 'full' }));
      server.close(1000, 'full'); // the reason also travels in the close frame
      return new Response(null, { status: 101, webSocket: client });
    }
    this.state.acceptWebSocket(server);
    const all = this.state.getWebSockets();
    if (all.length === 2) all.forEach((s, i) => s.send(JSON.stringify({ t: 'start', you: i })));
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws, msg) {
    for (const s of this.state.getWebSockets()) if (s !== ws) s.send(msg);
  }

  webSocketClose(ws) { this.leave(ws); }

  webSocketError(ws) { this.leave(ws); }

  leave(ws) {
    for (const s of this.state.getWebSockets()) {
      if (s === ws) continue;
      try { s.send(JSON.stringify({ t: 'left' })); s.close(1000, 'left'); } catch { /* already gone */ }
    }
  }
}
