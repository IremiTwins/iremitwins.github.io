// Air Hockey: one paddle each, first to 5. Two players share a screen or a keyboard; alone, the computer keeps the far goal.
// On a narrow screen the table stands upright, with player 1 at the bottom.
import { $, bring, C, calm, modeSwitch, onTheme, store } from './kit.js';

const box = $('game'), cv = box.querySelector('canvas'), ctx = cv.getContext('2d'), msgEl = $('msg'), scoreEl = $('score');
const L = 1000, S = 560, GOAL = 190, RP = 40, RK = 22, WIN = 5, MAXV = 2.2, KEYV = 0.85, TAU = Math.PI * 2;   // table units, and units per ms
const COL = ['gio', 'nika'], SOFT = ['gioSoft', 'nikaSoft'];
let W = 0, H = 0, dpr = 1, vert = false, k = 1, ox = 0, oy = 0;
let solo = store.get('hockey-mode', 'solo') !== 'duel', st = 'idle', score = [0, 0], series = [0, 0], waitTill = 0, last = 0, raf = 0, onScreen = true, lastW = 0, flash = null, ac = null;
const puck = { l: L / 2, s: S / 2, vl: 0, vs: 0, trail: [] };
const home = (i) => (i ? L - 110 : 110);
const pads = [0, 1].map((i) => ({ l: home(i), s: S / 2, tl: home(i), ts: S / 2, vl: 0, vs: 0, ptr: null }));
const held = new Set();

function size() {
  // the board is exactly as big as the table: the page's width, or what fits the screen's height
  const room = Math.max(200, lastW - 8); vert = room < 640;
  H = vert ? Math.min(room * (L / S), innerHeight * 0.74) : Math.min(room * (S / L), Math.max(300, innerHeight - 170));
  W = vert ? H * (S / L) : H * (L / S); box.style.width = `${W + 4}px`; box.style.height = `${H + 4}px`; dpr = Math.min(2, devicePixelRatio || 1);
  cv.width = Math.round(W * dpr); cv.height = Math.round(H * dpr); cv.style.width = `${W}px`; cv.style.height = `${H}px`;
  k = vert ? Math.min(W / S, H / L) : Math.min(W / L, H / S);
  ox = (W - (vert ? S : L) * k) / 2; oy = (H - (vert ? L : S) * k) / 2;
  draw();
}
const toX = (l, s) => (vert ? ox + s * k : ox + l * k), toY = (l, s) => (vert ? oy + (L - l) * k : oy + s * k);
const fromXY = (x, y) => (vert ? { l: L - (y - oy) / k, s: (x - ox) / k } : { l: (x - ox) / k, s: (y - oy) / k });
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
function clampPad(p, i) { p.tl = clamp(p.tl, i ? L / 2 + RP : RP, i ? L - RP : L / 2 - RP); p.ts = clamp(p.ts, RP, S - RP); }
const say = (big, small) => { msgEl.innerHTML = big ? `<b>${big}</b><small>${small}</small>` : ''; msgEl.hidden = !big; };
const paintScore = () => { scoreEl.textContent = `${score[0]} – ${score[1]}`; };

function tick(v, wall) {   // a soft click on every hit
  try {
    ac = ac || new (window.AudioContext || window.webkitAudioContext)();
    const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime;
    o.type = 'triangle'; o.frequency.value = wall ? 300 : 520 + Math.min(400, v * 260);
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(Math.min(0.12, 0.03 + v * 0.05), t + 0.005); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.09);
    o.connect(g); g.connect(ac.destination); o.start(t); o.stop(t + 0.1);
  } catch { /* no sound here */ }
}

function serve(to, pause) { puck.l = L / 2 + (to ? 90 : -90); puck.s = S / 2; puck.vl = puck.vs = 0; puck.trail = []; waitTill = performance.now() + pause; }
function start() {
  bring(box);
  score = [0, 0]; paintScore(); st = 'play'; flash = null; say('');
  pads.forEach((p, i) => { p.l = p.tl = home(i); p.s = p.ts = S / 2; p.vl = p.vs = 0; });
  serve(Math.random() < 0.5 ? 0 : 1, 700); loop();
}
function goal(by) {
  score[by]++; paintScore(); flash = { by, at: performance.now() }; tick(1.4); setTimeout(() => tick(1.8), 110);
  if (score[by] < WIN) { serve(by ? 0 : 1, 1300); return; }   // whoever let it in gets the puck
  st = 'over'; series[by]++;
  const tally = series[0] + series[1] > 1 ? ` Matches: ${series[0]}–${series[1]}.` : '';
  say(solo ? (by ? 'The computer wins' : 'You win!') : `Player ${by + 1} wins!`, `${score[0]} – ${score[1]}.${tally} Tap for a rematch`);
}

// the computer: guard the goal, step up and strike when the puck is on its half
function think(dt) {
  const p = pads[1]; let tl = L - 120, ts = S / 2 + (puck.s - S / 2) * 0.55;
  if (puck.l > L / 2 - 30 && (puck.vl > -0.15 || puck.l > L * 0.72)) { tl = puck.l > p.l - 4 ? puck.l + RP + 30 : puck.l + RK + RP * 0.6; ts = puck.s; }
  const sp = 0.62 * dt, dl = tl - p.tl, ds = ts - p.ts, d = Math.hypot(dl, ds);
  if (d > sp) { p.tl += (dl / d) * sp; p.ts += (ds / d) * sp; } else { p.tl = tl; p.ts = ts; }
  clampPad(p, 1);
}
// keys: W A S D for player 1, the arrows for player 2 (alone, both move you)
const KEYS = { w: [0, 0, -1], a: [0, -1, 0], s: [0, 0, 1], d: [0, 1, 0], arrowup: [1, 0, -1], arrowleft: [1, -1, 0], arrowdown: [1, 0, 1], arrowright: [1, 1, 0] };
function steer(dt) {
  const go = [[0, 0], [0, 0]];
  held.forEach((key) => { const [who, x, y] = KEYS[key], i = solo ? 0 : who; go[i][0] += x; go[i][1] += y; });
  go.forEach(([x, y], i) => {
    if (!x && !y) return;
    const n = KEYV * dt / Math.hypot(x, y), p = pads[i];
    p.tl += (vert ? -y : x) * n; p.ts += (vert ? x : y) * n; clampPad(p, i);
  });
}

function step(dt) {
  steer(dt); if (solo) think(dt);
  pads.forEach((p) => { p.vl = (p.tl - p.l) / dt; p.vs = (p.ts - p.s) / dt; p.l = p.tl; p.s = p.ts; });
  if (performance.now() < waitTill) return;
  const N = 4, h = dt / N;
  for (let n = 0; n < N; n++) {
    puck.l += puck.vl * h; puck.s += puck.vs * h;
    if (puck.s < RK) { puck.s = RK; puck.vs = Math.abs(puck.vs) * 0.92; tick(puck.vs, true); } else if (puck.s > S - RK) { puck.s = S - RK; puck.vs = -Math.abs(puck.vs) * 0.92; tick(-puck.vs, true); }
    const mouth = Math.abs(puck.s - S / 2) < GOAL / 2 - RK * 0.4;
    if (puck.l < RK && !mouth) { puck.l = RK; puck.vl = Math.abs(puck.vl) * 0.92; tick(puck.vl, true); } else if (puck.l > L - RK && !mouth) { puck.l = L - RK; puck.vl = -Math.abs(puck.vl) * 0.92; tick(-puck.vl, true); }
    if (puck.l < -RK) { goal(1); return; }
    if (puck.l > L + RK) { goal(0); return; }
    pads.forEach((p) => {
      const dl = puck.l - p.l, ds = puck.s - p.s, d = Math.hypot(dl, ds), min = RP + RK;
      if (d >= min || d === 0) return;
      const nl = dl / d, ns = ds / d, rn = (puck.vl - p.vl) * nl + (puck.vs - p.vs) * ns;
      puck.l = p.l + nl * min; puck.s = p.s + ns * min;
      if (rn < 0) { puck.vl -= 1.9 * rn * nl; puck.vs -= 1.9 * rn * ns; tick(-rn); }
    });
    const v = Math.hypot(puck.vl, puck.vs);
    if (v > MAXV) { puck.vl *= MAXV / v; puck.vs *= MAXV / v; }
  }
  const f = 0.9985 ** dt; puck.vl *= f; puck.vs *= f;
  puck.trail.push([puck.l, puck.s]); if (puck.trail.length > 10) puck.trail.shift();
}

function disc(l, s, r, fill, w) { ctx.beginPath(); ctx.arc(toX(l, s), toY(l, s), r * k, 0, TAU); ctx.fillStyle = fill; ctx.fill(); if (w) { ctx.strokeStyle = C.ink; ctx.lineWidth = w; ctx.stroke(); } }
function line(l1, s1, l2, s2, col, w) { ctx.strokeStyle = col; ctx.lineWidth = w; ctx.beginPath(); ctx.moveTo(toX(l1, s1), toY(l1, s1)); ctx.lineTo(toX(l2, s2), toY(l2, s2)); ctx.stroke(); }
function draw() {
  const now = performance.now();
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0); ctx.clearRect(0, 0, W, H); ctx.lineCap = 'butt';
  [0, 1].forEach((i) => { const xa = toX(i * L / 2, 0), ya = toY(i * L / 2, 0), xb = toX((i + 1) * L / 2, S), yb = toY((i + 1) * L / 2, S); ctx.fillStyle = C[SOFT[i]]; ctx.fillRect(Math.min(xa, xb), Math.min(ya, yb), Math.abs(xb - xa), Math.abs(yb - ya)); });
  line(L / 2, 0, L / 2, S, C.ink, 2);
  ctx.beginPath(); ctx.arc(toX(L / 2, S / 2), toY(L / 2, S / 2), 80 * k, 0, TAU); ctx.fillStyle = C.card; ctx.fill(); ctx.stroke();
  ctx.strokeStyle = C.ink; ctx.lineWidth = 2; ctx.strokeRect(Math.min(toX(0, 0), toX(L, S)) + 1, Math.min(toY(0, 0), toY(L, S)) + 1, (vert ? S : L) * k - 2, (vert ? L : S) * k - 2);
  [0, 1].forEach((i) => {   // the goals
    const lit = flash && flash.by !== i && now - flash.at < 900, l = i ? L : 0;
    line(l, S / 2 - GOAL / 2, l, S / 2 + GOAL / 2, C.ink, 22); line(l, S / 2 - GOAL / 2 + 4, l, S / 2 + GOAL / 2 - 4, lit ? C.sun : C[COL[i]], 16);
  });
  // who's who
  ctx.fillStyle = C.ink2; ctx.font = `500 ${Math.max(12, 22 * k)}px 'IBM Plex Mono', monospace`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  (solo ? ['You', 'Computer'] : ['Player 1', 'Player 2']).forEach((nm, i) => { const s = vert ? S / 2 : S - 28, l = i ? L * 0.75 : L * 0.25; ctx.fillText(nm, toX(l, s), toY(l, s)); });
  if (!calm) puck.trail.forEach(([l, s], i) => { ctx.globalAlpha = (i / puck.trail.length) * 0.22; disc(l, s, RK * (0.5 + i / 20), C.ink); });
  ctx.globalAlpha = 1;
  if (st !== 'idle') { disc(puck.l, puck.s, RK, C.ink); disc(puck.l, puck.s, RK * 0.5, C.sun); }
  pads.forEach((p, i) => { disc(p.l, p.s, RP, C[COL[i]], 2.5); disc(p.l, p.s, RP * 0.48, C.card, 2); });
  const ga = flash ? now - flash.at : 1e9;
  if (ga < 1100 && st === 'play') {   // GOAL!, over the half that let it in
    const e = ga / 1100, sc = calm ? 1 : 0.7 + Math.min(1, ga / 160) * 0.5 - e * 0.15, l = flash.by ? L * 0.25 : L * 0.75;
    ctx.save(); ctx.translate(toX(l, S / 2), toY(l, S / 2)); ctx.scale(sc, sc); ctx.globalAlpha = e < 0.75 ? 1 : (1 - e) / 0.25;
    ctx.font = `800 ${Math.max(34, 92 * k)}px 'Fraunces Variable', Georgia, serif`; ctx.lineJoin = 'round'; ctx.lineWidth = 8; ctx.strokeStyle = C.card; ctx.strokeText('Goal!', 0, 0); ctx.fillStyle = C[COL[flash.by]]; ctx.fillText('Goal!', 0, 0); ctx.restore();
  }
  const wl = waitTill - now;
  if (st === 'play' && wl > 0 && ga >= 1100) { ctx.strokeStyle = C.ink; ctx.lineWidth = 3; ctx.beginPath(); ctx.arc(toX(puck.l, puck.s), toY(puck.l, puck.s), (RK + 14) * k, -TAU / 4, -TAU / 4 + TAU * Math.min(1, wl / 700)); ctx.stroke(); }
}

function loop() {
  cancelAnimationFrame(raf); last = performance.now();
  const fr = (t) => {
    if (st !== 'play' || !onScreen || document.hidden) { draw(); return; }
    const dt = clamp(t - last, 1, 34); last = t;
    step(dt); draw(); raf = requestAnimationFrame(fr);
  };
  raf = requestAnimationFrame(fr);
}

// touch and mouse: each finger drives the paddle on the half it went down on
const local = (e) => { const r = cv.getBoundingClientRect(); return fromXY(e.clientX - r.left, e.clientY - r.top); };
cv.addEventListener('pointerdown', (e) => {
  if (e.button > 0) return;
  e.preventDefault(); box.focus({ preventScroll: true });
  if (st !== 'play') start();
  const q = local(e), i = solo || q.l < L / 2 ? 0 : 1, p = pads[i];
  if (p.ptr != null && p.ptr !== e.pointerId) return;
  p.ptr = e.pointerId; try { cv.setPointerCapture(e.pointerId); } catch { /* the finger is already gone */ }
  p.tl = q.l; p.ts = q.s; clampPad(p, i);
});
cv.addEventListener('pointermove', (e) => { const i = pads.findIndex((p) => p.ptr === e.pointerId); if (i < 0) return; const q = local(e), p = pads[i]; p.tl = q.l; p.ts = q.s; clampPad(p, i); });
const up = (e) => pads.forEach((p) => { if (p.ptr === e.pointerId) p.ptr = null; });
['pointerup', 'pointercancel', 'lostpointercapture'].forEach((t) => cv.addEventListener(t, up));
box.addEventListener('keydown', (e) => {
  const key = e.key.toLowerCase();
  if ((key === ' ' || key === 'enter')) { e.preventDefault(); if (st !== 'play') start(); return; }
  if (KEYS[key] && !e.ctrlKey && !e.metaKey && !e.altKey) { e.preventDefault(); held.add(key); }
});
box.addEventListener('keyup', (e) => held.delete(e.key.toLowerCase()));
box.addEventListener('blur', () => held.clear());

const paint = modeSwitch($('mode'), (m) => { solo = m === 'solo'; store.set('hockey-mode', m); st = 'idle'; score = [0, 0]; series = [0, 0]; flash = null; cancelAnimationFrame(raf); intro(); draw(); });
function intro() { paint(solo ? 'solo' : 'duel'); paintScore(); say('Air Hockey', `${solo ? 'You against the computer.' : 'One paddle each.'} First to 5. Tap to start`); }
document.addEventListener('visibilitychange', () => { if (!document.hidden && st === 'play') loop(); });
new IntersectionObserver((es) => { onScreen = es[0].isIntersecting; if (onScreen && st === 'play') loop(); }).observe(box);
new ResizeObserver(([e]) => { const w = Math.round(e.contentRect.width); if (w === lastW) return; lastW = w; requestAnimationFrame(size); }).observe(box.parentElement);
onTheme(draw);
intro();
if (import.meta.env.PUBLIC_TEST) window.__t = { puck, pads, start, goal, s: () => ({ st, score: score.slice(), solo, vert, k, held: [...held] }) };
