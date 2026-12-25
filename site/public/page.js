// The game at the top of the page, and the trailer.
const root = document.documentElement, hero = document.querySelector(".hero"), game = document.getElementById("game");
let used = false, near = true, held = [];
const go = () => { const fs = held; held = []; fs.forEach(f => game.contentWindow.requestAnimationFrame(f)); };

game.addEventListener("load", () => {
  const w = game.contentWindow;
  if (!w.location.pathname.startsWith("/play")) return;
  w.addEventListener("wheel", e => e.stopImmediatePropagation(), { capture: true, passive: true }); // the game has no use for it, so it scrolls the page
  for (const e of ["pointerdown", "keydown", "touchstart"]) w.addEventListener(e, () => { used = true; }, { capture: true, passive: true });
  const d = w.document, look = d.createElement("style");
  look.textContent = "#status-progress{appearance:none;-webkit-appearance:none;height:8px;border:0;border-radius:4px;overflow:hidden;background:rgb(255 255 255/.16)}#status-progress::-webkit-progress-bar{background:none}#status-progress::-webkit-progress-value{background:#ffc52e;border-radius:4px}#status-progress::-moz-progress-bar{background:#ffc52e}";
  d.head.append(look);
  const ready = () => { if (d.getElementById("status")) return false; root.classList.add("ready"); return true; }; // the engine takes its loading screen away when the game is up
  if (!ready()) new MutationObserver((_, o) => { if (ready()) o.disconnect(); }).observe(d.body, { childList: true });
  const next = w.requestAnimationFrame.bind(w); // until somebody plays, it rests while it is off the screen
  w.requestAnimationFrame = f => near || used ? next(f) : held.push(f);
});
new IntersectionObserver(e => { near = e[e.length - 1].isIntersecting; if (near) go(); }).observe(hero);
const start = () => { game.src = "/play/" + location.hash.replace(/^#(?![A-Z]{4}$).*/, ""); };
document.readyState === "complete" ? start() : addEventListener("load", start, { once: true });

const leave = () => { root.classList.remove("playing"); if (document.fullscreenElement) document.exitFullscreen(); };
hero.querySelector(".tap").onclick = async () => {
  root.classList.add("playing"); used = true; go(); game.focus();
  try { await root.requestFullscreen(); await screen.orientation.lock("landscape"); } catch {} // iPhones allow neither
};
hero.querySelector(".leave").onclick = leave;
document.addEventListener("fullscreenchange", () => { if (!document.fullscreenElement) root.classList.remove("playing"); });
document.querySelectorAll('a[href="#play"]').forEach(a => a.addEventListener("click", () => game.focus({ preventScroll: true })));

const cinema = document.getElementById("cinema"), trailer = document.getElementById("trailer");
document.getElementById("watch").onclick = () => { cinema.showModal(); trailer.currentTime = 0; trailer.play().catch(() => {}); };
cinema.addEventListener("close", () => trailer.pause());
cinema.addEventListener("click", e => { if (e.target === cinema) cinema.close(); });
