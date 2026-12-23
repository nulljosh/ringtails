import { DurableObject } from "cloudflare:workers";
// One room is one party. The host's game sends everybody's button presses to the guests, and the guests send theirs to the host.
// Nothing is stored, and the messages are only passed on, never read.
const MOST = 8, BIG = 8192, FAST = 150; // people, bytes in a message, messages a second
export class Room extends DurableObject {
  rate = new WeakMap();
  people(tag) { return this.ctx.getWebSockets(tag).filter(w => w.readyState === 1); }
  async fetch(req) {
    const q = new URL(req.url).searchParams, host = q.get("host") === "1", v = (q.get("v") || "").slice(0, 64);
    const [boss] = this.people("host"), all = this.people();
    const no = host ? (boss && [4002, "That code is taken"])
      : !boss ? [4004, "No party with that code"]
      : all.length >= MOST ? [4003, "That party is full"]
      : boss.deserializeAttachment().v !== v && [4009, "They have a different version. Refresh the page and try again"];
    const [theirs, ours] = Object.values(new WebSocketPair());
    if (no) { ours.accept(); ours.close(...no); return new Response(null, { status: 101, webSocket: theirs }); }
    const taken = all.map(w => w.deserializeAttachment().id);
    const id = host ? 1 : [2, 3, 4, 5, 6, 7, 8].find(i => !taken.includes(i));
    this.ctx.acceptWebSocket(ours, [host ? "host" : "guest"]);
    ours.serializeAttachment({ id, v });
    ours.send(JSON.stringify({ you: id }));
    if (!host) boss.send(JSON.stringify({ in: id }));
    return new Response(null, { status: 101, webSocket: theirs });
  }
  webSocketMessage(ws, m) {
    const now = Date.now(), r = this.rate.get(ws) || { from: now, n: 0 };
    if (now - r.from > 1000) { r.from = now; r.n = 0; }
    this.rate.set(ws, r);
    if (++r.n > FAST || typeof m === "string" || m.byteLength > BIG) return this.drop(ws, 4008, "Too much at once");
    const { id } = ws.deserializeAttachment();
    if (id === 1) { for (const g of this.people("guest")) g.send(m); return; }
    const out = new Uint8Array(m.byteLength + 1); // the first byte says who it's from
    out[0] = id;
    out.set(new Uint8Array(m), 1);
    this.people("host")[0]?.send(out);
  }
  drop(ws, code, why) { this.gone(ws); try { ws.close(code, why); } catch {} }
  webSocketClose(ws) { this.drop(ws, 1000, ""); }
  webSocketError(ws) { this.drop(ws, 1011, ""); }
  gone(ws) {
    const { id } = ws.deserializeAttachment();
    if (id === 1) for (const g of this.people("guest")) g.close(4001, "The host has gone");
    else this.people("host")[0]?.send(JSON.stringify({ out: id }));
  }
}
