// node site/test-room.mjs [ws://127.0.0.1:8787]: does the relay let the right people in and pass things on?
const base = process.argv[2] || "ws://127.0.0.1:8787", code = "TEST".replace(/T/g, () => "BCDFGH"[Math.random() * 6 | 0]);
const nap = ms => new Promise(r => setTimeout(r, ms)); let bad = 0;
const ok = (c, what) => { console.log(c ? "PASS" : "FAIL", what); bad += !c; };
const find = async v => (await (await fetch(`${base.replace(/^ws/, "http")}/find?v=${v}`)).json()).code;
const go = (host, v = "1", c = code, open = false) => new Promise(r => { const w = new WebSocket(`${base}/room/${c}?v=${v}${host ? "&host=1" : ""}${open ? "&open=1" : ""}`); w.binaryType = "arraybuffer"; w.got = []; w.onmessage = e => w.got.push(typeof e.data === "string" ? e.data : [...new Uint8Array(e.data)].join()); w.onclose = e => { w.why = `${e.code} ${e.reason}`; r(w); }; w.onopen = () => setTimeout(() => r(w), 900); });
ok((await go(false)).why === "4004 No party with that code", "no host, no party");
const h = await go(true); ok(h.got[0] === '{"you":1}', "the host is number 1");
ok((await go(true)).why?.startsWith("4002"), "a code can't be taken twice");
ok((await go(false, "2")).why?.startsWith("4009"), "a different version is turned away");
const g = []; for (let i = 0; i < 7; i++) g.push(await go(false));
ok(g[6].got[0] === '{"you":8}' && h.got.at(-1) === '{"in":8}', "seven guests get in");
ok((await go(false)).why?.startsWith("4003"), "an eighth guest doesn't fit");
h.send(new Uint8Array([5, 6])); g[0].send(new Uint8Array([9])); await nap(300);
ok(g.every(x => x.got.at(-1) === "5,6"), "the host reaches everybody"); ok(h.got.at(-1) === "2,9", "a guest reaches the host, with their number");
g[1].close(); await nap(300); ok(h.got.at(-1) === '{"out":3}', "the host hears who left");
const again = await go(false); ok(again.got[0] === '{"you":3}', "their place can be taken");
for (let i = 0; i < 200; i++) g[2].send(new Uint8Array([1])); await nap(500); ok(g[2].why?.startsWith("4008"), "a flood is cut off");
g[3].send(new Uint8Array(9000)); await nap(300); ok(g[3].why?.startsWith("4008"), "so is something huge");
h.close(); await nap(500); ok(g[0].why === "4001 The host has gone", "when the host goes, it's over");
const V = "play" + (900000 + Math.random() * 99999 | 0), D = code.slice(1) + "Z", E = code.slice(1) + "X"; // a version nobody else is on
ok(await find(V) === null, "nobody about, so no open party");
const shy = await go(true, V, E); ok(await find(V) === null, "a party with friends isn't on the list");
const o = await go(true, V, D, true); ok(await find(V) === D, "an open party is found"); ok(await find("play1") !== D, "but not by another version");
const crowd = []; for (let i = 0; i < 7; i++) crowd.push(await go(false, V, D));
ok(await find(V) === null, "a full one isn't offered"); crowd[0].close(); await nap(400); ok(await find(V) === D, "until somebody leaves");
o.close(); await nap(500); ok(await find(V) === null, "and it's gone when the host goes"); shy.close();
console.log(bad ? "ROOMS FAILED" : "ROOMS GOOD"); process.exit(bad);
