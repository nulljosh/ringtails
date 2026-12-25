import { DurableObject } from "cloudflare:workers";
// One room is one party. The host's game sends everybody's button presses to the guests, and the guests send theirs to the host.
// Nothing is stored, and the messages are only passed on, never read.
const MOST = 8, BIG = 8192, FAST = 150; // people, bytes in a message, messages a second
const FRESH = 60e3, STALE = 150e3; // an open party says it's still going this often, and is forgotten after this long
export class Room extends DurableObject {
  rate = new WeakMap();
  told = 0;
  people(tag) { return this.ctx.getWebSockets(tag).filter(w => w.readyState === 1); }
  async list(boss, leaving) { // put an open party on the list, or take it off
    const { v, c, open } = boss.deserializeAttachment();
    if (!open) return;
    this.told = Date.now();
    await this.env.LISTS.getByName(v).put(c, leaving ? 0 : this.people().length);
  }
  async fetch(req) {
    const url = new URL(req.url), q = url.searchParams, host = q.get("host") === "1", v = (q.get("v") || "").slice(0, 64);
    const [boss] = this.people("host"), all = this.people();
    const no = host ? (boss && [4002, "That code is taken"])
      : !boss ? [4004, "No party with that code"]
      : all.length >= MOST ? [4003, "That party is full"]
      : boss.deserializeAttachment().v !== v && [4009, "One of you has an older version. Update, then try again"];
    const [theirs, ours] = Object.values(new WebSocketPair());
    if (no) { ours.accept(); ours.close(...no); return new Response(null, { status: 101, webSocket: theirs }); }
    const taken = all.map(w => w.deserializeAttachment().id);
    const id = host ? 1 : [2, 3, 4, 5, 6, 7, 8].find(i => !taken.includes(i));
    this.ctx.acceptWebSocket(ours, [host ? "host" : "guest"]);
    ours.serializeAttachment({ id, v, c: url.pathname.slice(-4), open: host && q.get("open") === "1" });
    ours.send(JSON.stringify({ you: id }));
    if (!host) boss.send(JSON.stringify({ in: id }));
    await this.list(host ? ours : boss);
    return new Response(null, { status: 101, webSocket: theirs });
  }
  async webSocketMessage(ws, m) {
    const now = Date.now(), r = this.rate.get(ws) || { from: now, n: 0 };
    if (now - r.from > 1000) { r.from = now; r.n = 0; }
    this.rate.set(ws, r);
    if (++r.n > FAST || typeof m === "string" || m.byteLength > BIG) return this.drop(ws, 4008, "Too much at once");
    const { id } = ws.deserializeAttachment();
    if (id === 1) {
      for (const g of this.people("guest")) g.send(m);
      if (now - this.told > FRESH) await this.list(ws);
      return;
    }
    const out = new Uint8Array(m.byteLength + 1); // the first byte says who it's from
    out[0] = id;
    out.set(new Uint8Array(m), 1);
    this.people("host")[0]?.send(out);
  }
  async drop(ws, code, why) { const said = this.gone(ws); try { ws.close(code, why); } catch {} await said; }
  webSocketClose(ws) { return this.drop(ws, 1000, ""); }
  webSocketError(ws) { return this.drop(ws, 1011, ""); }
  async gone(ws) {
    const { id } = ws.deserializeAttachment(), [boss] = this.people("host");
    if (id === 1) {
      for (const g of this.people("guest")) g.close(4001, "The host has gone");
      await this.list(ws, true);
    } else if (boss) {
      boss.send(JSON.stringify({ out: id }));
      await this.list(boss);
    }
  }
}
// The open parties for one version of the game: a code and how many are in it. Nothing about anybody.
export class List extends DurableObject {
  async put(code, n) { n ? await this.ctx.storage.put(code, { n, at: Date.now() }) : await this.ctx.storage.delete(code); }
  async find() { // the fullest one with room left, so people end up together
    let best = null;
    for (const [code, x] of await this.ctx.storage.list()) {
      if (Date.now() - x.at > STALE) await this.ctx.storage.delete(code);
      else if (x.n < MOST && (!best || x.n > best.n)) best = { code, n: x.n };
    }
    return best?.code || null;
  }
}
