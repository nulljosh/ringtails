// The back fence at the bottom of the page. Everybody sneaks home with the snacks, and freezes when the light upstairs comes on.
(() => {
  const box = document.querySelector(".yard"), c = box.querySelector("canvas"), g = c.getContext("2d");
  const still = matchMedia("(prefers-reduced-motion: reduce)"), TAU = Math.PI * 2, INK = "#1a1122", CREAM = "#fff6e6";
  const GANG = [["raccoon", "#8d8795", "#ff5a4d"], ["penguin", "#2f3a56", "#3d9bff"], ["duck", "#ffd84a", "#ffc52e"], ["bear", "#9a6440", "#4fd16b"], ["cat", "#5b5668", "#c56bff"], ["fox", "#f07a2c", "#ff8f2e"], ["frog", "#6cc24a", "#2ed6c8"], ["rabbit", "#f6efe9", "#ff86c0"]].map(([kind, fur, tint], i) => ({ kind, fur, tint, i, hop: 0 }));
  const LOOT = ["doughnut", "", "soda", "pie", "", "doughnut", "", "soda"];
  let W = 0, H = 0, t = 0, walk = 0, glow = 0, last = 0, seen = false, mouse = null;

  const dot = (x, y, r, f) => { g.fillStyle = f; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); };
  const shape = (f, ...p) => { g.fillStyle = f; g.beginPath(); p.forEach(([x, y]) => g.lineTo(x, y)); g.closePath(); g.fill(); };
  const line = (f, w, ...p) => { g.strokeStyle = f; g.lineWidth = w; g.lineCap = "round"; g.beginPath(); p.forEach(([x, y]) => g.lineTo(x, y)); g.stroke(); };
  const slab = (x, y, w, h, r, f) => { g.fillStyle = f; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
  const mix = (a, b, k) => "rgb(" + [1, 3, 5].map(i => Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - k) + parseInt(b.slice(i, i + 2), 16) * k)) + ")";

  function head(p, wide) { // the same heads as the score cards in the game
    const { kind, fur, tint } = p, both = f => [-1, 1].forEach(f), frog = kind === "frog", ex = frog ? 11 : 8, ey = frog ? -15 : -2;
    both(m => {
      if (kind === "raccoon" || kind === "bear") { dot(15 * m, -14, 8.5, INK); dot(15 * m, -14, 5.5, fur); }
      if (kind === "cat" || kind === "fox") [0, 1].forEach(h => shape(h ? fur : INK, [(22 - h * 3) * m, -4], [(19 - h) * m, h * 6 - 27], [(4 + h * 3) * m, -16]));
      if (kind === "rabbit") { line(INK, 12, [8 * m, -12], [11 * m, -33]); line(fur, 7, [8 * m, -12], [11 * m, -32]); }
      if (frog) { dot(11 * m, -15, 9.5, INK); dot(11 * m, -15, 7.5, fur); }
    });
    dot(0, 0, 22, INK); dot(0, 0, 20, tint); dot(0, 0, 16.5, fur);
    if (kind === "penguin") both(m => dot(6 * m, 0, 8.5, CREAM));
    both(m => {
      if (kind === "raccoon") dot(ex * m, ey, 7, INK);
      dot(ex * m, ey, wide ? 5.5 : 4, CREAM); dot(ex * m + (wide ? 0 : 1.2), ey, 2.2, INK);
    });
    if (kind === "duck" || kind === "penguin") shape("#ff9d2e", [-8, 5], [8, 5], [0, 13]);
    else if (frog) line(INK, 2.2, [-8, 7], [8, 7]);
    else dot(0, 7, 3.4, kind === "rabbit" || kind === "cat" ? "#ff9db4" : INK);
  }
  function loot(what) { // held up high, over the head
    if (what === "doughnut") { dot(0, -8, 15, INK); dot(0, -8, 12.5, "#ffc52e"); dot(0, -10, 10, "#ff86c0"); dot(0, -8, 4, INK); }
    if (what === "soda") { slab(-10, -30, 20, 32, 5, INK); slab(-7.5, -27.5, 15, 27, 3, "#ff5a4d"); slab(-7.5, -19, 15, 8, 0, CREAM); }
    if (what === "pie") { shape(INK, [-24, -13], [24, -13], [16, 3], [-16, 3]); shape("#c98a4b", [-20, -10], [20, -10], [14, 0], [-14, 0]); g.fillStyle = CREAM; g.beginPath(); g.ellipse(0, -12, 19, 8, 0, Math.PI, TAU); g.fill(); }
  }
  function animal(p, x, y, k) {
    const s = walk * 9 + p.i * 1.7, froze = glow > .4, up = Math.abs(Math.sin(s)) * 4 + Math.sin(Math.min(1, p.hop) * Math.PI) * 46, has = LOOT[p.i];
    g.save(); g.translate(x, y); g.scale(k, k);
    for (const m of [-1, 1]) { const f = Math.sin(s + (m > 0 ? Math.PI : 0)); slab(m * 9 - 7 + f * 5, -8 - Math.max(0, f) * 5 - (p.hop ? up - 4 : 0), 15, 9, 4.5, INK); }
    g.translate(0, -up); g.rotate(froze ? 0 : Math.sin(s) * .05);
    if (p.kind === "raccoon") { line(INK, 17, [-14, -16], [-32, -24], [-40, -40]); line(p.fur, 12, [-14, -16], [-32, -24], [-40, -40]); line(INK, 12, [-31, -23.5], [-32, -24]); line(INK, 12, [-39.5, -39], [-40, -40]); }
    if (p.kind === "fox") { line(INK, 19, [-14, -14], [-34, -24]); line(p.fur, 14, [-14, -14], [-34, -24]); dot(-36, -25, 6, CREAM); }
    if (p.kind === "cat") { line(INK, 10, [-14, -14], [-30, -20], [-32, -42]); line(p.fur, 5.5, [-14, -14], [-30, -20], [-32, -42]); }
    slab(-19, -42, 38, 38, 17, INK); slab(-16.5, -39.5, 33, 33, 14.5, p.tint);
    const top = p.kind === "rabbit" ? -100 : -82;
    if (has) for (const m of [-1, 1]) { line(INK, 11, [17 * m, -30], [25 * m, -52], [15 * m, top + 1]); line(p.fur, 6, [17 * m, -30], [25 * m, -52], [15 * m, top + 1]); }
    g.save(); g.translate(0, -54); head(p, froze); g.restore();
    if (has) { g.translate(0, top); loot(has); }
    g.restore();
  }
  function house(x, y, w, h, wall, roof, k) { // k is how lit its top window is, below zero for nobody home
    slab(x, y - h, w, h + 9, 0, wall); shape(roof, [x - w * .1, y - h], [x + w / 2, y - h - w * .42], [x + w * 1.1, y - h]);
    if (k < 0) return;
    const ww = w * .34, wx = x + w / 2 - ww / 2, wy = y - h + w * .1, wh = ww * 1.1;
    slab(wx - 5, wy - 5, ww + 10, wh + 10, 6, INK); slab(wx, wy, ww, wh, 3, mix("#34245f", "#ffdf7a", k));
    if (k > .3) { g.save(); g.globalAlpha = k; g.beginPath(); g.rect(wx, wy, ww, wh); g.clip(); dot(wx + ww / 2, wy + wh * .5, ww * .2, "#5a3a78"); slab(wx + ww * .2, wy + wh * .7, ww * .6, wh, ww * .2, "#5a3a78"); g.restore(); }
    line(INK, 4, [wx + ww / 2, wy], [wx + ww / 2, wy + wh]); line(INK, 4, [wx, wy + wh * .42], [wx + ww, wy + wh * .42]);
    return [wx + ww / 2, wy + wh / 2];
  }
  function draw() {
    const fence = H * .8, k = Math.min(1.35, Math.max(.72, W / 1050)), sky = g.createLinearGradient(0, 0, 0, H);
    sky.addColorStop(0, "#1a1122"); sky.addColorStop(.45, "#43298c"); sky.addColorStop(1, "#ff5a86"); g.fillStyle = sky; g.fillRect(0, 0, W, H);
    for (let i = 0; i < 46; i++) { g.globalAlpha = .35 + .5 * Math.abs(Math.sin(t * .7 + i * 2.1)); dot(Math.abs(Math.sin(i * 12.9898) * 43758.5) % 1 * W, Math.abs(Math.sin(i * 78.233) * 12543.7) % 1 * H * .5, i % 7 ? 1.3 : 2.3, CREAM); }
    g.globalAlpha = 1;
    const mx = W * .8, my = H * .27, R = Math.min(56, W * .085); g.globalAlpha = .1; dot(mx, my, R * 2.1, CREAM); dot(mx, my, R * 1.5, CREAM); g.globalAlpha = 1; dot(mx, my, R, "#ffe9ae"); dot(mx - R * .3, my - R * .2, R * .2, "#f3d48c"); dot(mx + R * .28, my + R * .32, R * .27, "#f3d48c"); dot(mx + R * .3, my - R * .42, R * .12, "#f3d48c");
    for (let i = -1; i * 150 < W + 150; i++) { const n = Math.abs(i * 7 % 5); house(i * 150 + 14, fence, 104 + n * 8, 74 + n * 15, "#4c2f93", "#40277f", -1); }
    for (let x = 70; x < W; x += 260) { dot(x, fence - 48, 42, "#38216f"); dot(x + 40, fence - 30, 34, "#38216f"); }
    const hw = Math.min(290, W * .46), hx = W * .27 - hw / 2, eye = house(hx, fence, hw, H * .4, "#2f1d5e", "#231547", glow);
    if (glow > 0) { // the light falls across the whole fence
      const beam = g.createLinearGradient(0, eye[1], 0, fence); beam.addColorStop(0, `rgba(255,223,122,${.5 * glow})`); beam.addColorStop(1, `rgba(255,223,122,${.1 * glow})`);
      shape(beam, [eye[0] - hw * .17, eye[1]], [eye[0] + hw * .17, eye[1]], [eye[0] + W * .52, fence], [eye[0] - W * .3, fence]);
    }
    const gap = Math.max(74, Math.min(128, W / 9)) * (W < 600 ? 1.05 : 1), loop = Math.max(W + 160, gap * 9);
    for (const p of GANG) {
      const x = ((walk * 62 + (still.matches ? W / 2 + gap * 3.5 + 80 : gap * 7.6) - p.i * gap) % loop + loop) % loop - 80;
      if (mouse && !p.hop && Math.abs(mouse[0] - x) < 34 && mouse[1] > fence - 130 * k) p.hop = .01;
      animal(p, x, fence + 3, k);
    }
    for (let x = -10; x < W; x += 46) { slab(x, fence + 6, 40, H, 5, "#1a1122"); slab(x + 3, fence + 9, 34, H, 3, mix("#2a1950", "#5b3f63", glow * .5)); }
    slab(-10, fence, W + 20, 13, 0, INK); slab(-10, fence + 2.5, W + 20, 7, 0, mix("#5a3bb0", "#ffd97a", glow * .6));
  }
  function size() { const d = Math.min(2, devicePixelRatio || 1); W = box.clientWidth; H = box.clientHeight; c.width = W * d; c.height = H * d; g.setTransform(d, 0, 0, d, 0, 0); draw(); }
  function frame(now) {
    if (!seen || still.matches) return last = 0;
    const dt = last ? Math.min(.05, (now - last) / 1000) : 0; last = now; t += dt;
    const on = t % 9 > 6.4; glow = Math.max(0, Math.min(1, glow + (on ? dt * 9 : -dt * 5)));
    if (glow < .4) walk += dt;
    for (const p of GANG) if (p.hop) { p.hop += dt * 2; if (p.hop >= 1) p.hop = 0; }
    draw(); requestAnimationFrame(frame);
  }
  new ResizeObserver(size).observe(box);
  new IntersectionObserver(e => { const was = seen; seen = e[e.length - 1].isIntersecting; if (seen && !was) requestAnimationFrame(frame); }).observe(box);
  box.addEventListener("pointermove", e => { const r = box.getBoundingClientRect(); mouse = [e.clientX - r.left, e.clientY - r.top]; });
  box.addEventListener("pointerleave", () => mouse = null);
})();
