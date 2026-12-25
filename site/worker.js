export { Room, List } from "./room.js";
// ringtails.jaybulb.com is static files. This only runs for the game's engine, the videos and online parties.
export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const room = /^\/room\/([A-Z]{4})$/.exec(url.pathname);
    if (room) {
      const from = req.headers.get("Origin"); // the apps don't send one
      if (req.headers.get("Upgrade") !== "websocket") return new Response("Rooms are for the game.", { status: 426 });
      if (from && from !== url.origin && new URL(from).host !== url.host) return new Response("Not from here.", { status: 403 });
      return env.ROOMS.getByName(room[1]).fetch(req);
    }
    if (url.pathname === "/find") { // an open party to join, if there is one
      const v = url.searchParams.get("v") || "";
      if (!/^play\d{1,6}$/.test(v)) return new Response("Which version?", { status: 400 });
      return Response.json({ code: await env.LISTS.getByName(v).find() }, { headers: { "Cache-Control": "no-store" } });
    }
    if (url.pathname === "/play/index.wasm") { // 39 MB is over Cloudflare's limit for one file, so it is stored and sent zipped
      const r = await env.ASSETS.fetch(new Request(new URL("/play/index.wasm.gz", url), req));
      if (r.status !== 200) return r;
      const h = new Headers(r.headers);
      h.set("Content-Type", "application/wasm");
      h.set("Content-Encoding", "gzip");
      return new Response(r.body, { headers: h, encodeBody: "manual" });
    }
    const r = await env.ASSETS.fetch(req);
    const want = /^bytes=(\d*)-(\d*)$/.exec((req.headers.get("Range") || "").trim());
    if (r.status !== 200 || req.method !== "GET" || !want || (!want[1] && !want[2])) return r;
    const all = await r.arrayBuffer(), size = all.byteLength; // Safari only plays video from servers that can send a part
    const start = want[1] ? +want[1] : Math.max(0, size - +want[2]);
    const end = want[1] && want[2] ? Math.min(+want[2], size - 1) : size - 1;
    if (start > end) return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
    const h = new Headers(r.headers);
    h.set("Accept-Ranges", "bytes");
    h.set("Content-Range", `bytes ${start}-${end}/${size}`);
    h.set("Content-Length", String(end - start + 1));
    return new Response(all.slice(start, end + 1), { status: 206, headers: h });
  },
};
