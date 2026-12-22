// Orbit Hop: a ship circles a planet on one of two orbits, and a tap (or Space) hops it to the other.
// Catch the crystals, miss the debris; every crystal makes it faster. It pauses when you look away.
import { $, bring, C, calm, modeSwitch, onTheme, store } from './kit.js';

const box = $('game'), cv = box.querySelector('canvas'), ctx = cv.getContext('2d');
const scoreEl = $('score'), bestEl = $('best'), bestLb = $('bestLb'), msg = $('msg');
const TAU = Math.PI * 2;
let W = 0, H = 0, CX = 0, CY = 0, R0 = 0, R1 = 0, dpr = 1;
let best = Number(store.get('orbit-best', 0)) || 0;
let mode = store.get('orbit-mode', 'free') === 'daily' ? 'daily' : 'free';

// Daily: the same crystals and debris, in the same order, all day. The date seeds the random numbers.
const dayKey = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; };
const dayBest = () => { const [d, n] = String(store.get('orbit-day', '')).split('|'); return d === dayKey() ? Number(n) || 0 : 0; };
const seeded = (seed) => () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
let rnd = Math.random;
const bestNow = () => (mode === 'daily' ? dayBest() : best);

// st: ready (before the first tap), play, paused, over
let st = 'ready', score = 0, ang = -Math.PI / 2, lane = 0, laneT = 0, speed = 1.5, items = [], bits = [], spawnIn = 0.6, lastT = 0, overAt = 0, shake = 0, raf = 0, stars = [];

function size() {
  const w = Math.round(box.clientWidth), h = Math.round(Math.max(280, Math.min(w < 600 ? w : w * 0.5, 520, innerHeight - 190)));
  dpr = Math.min(devicePixelRatio || 1, 2.5);
  cv.style.width = `${w}px`; cv.style.height = `${h}px`;
  cv.width = Math.round(w * dpr); cv.height = Math.round(h * dpr);
  W = w; H = h; CX = w / 2; CY = h / 2;
  R1 = Math.min(h, w) / 2 - 24; R0 = R1 * 0.62;
  stars = Array.from({ length: 60 }, (_, i) => ({ x: (Math.sin(i * 91.7) * 0.5 + 0.5) * w, y: (Math.sin(i * 47.3 + 1) * 0.5 + 0.5) * h, r: i % 5 ? 1.2 : 2 }));
  draw(performance.now());
}

const laneR = (l) => (l ? R1 : R0);
const shipR = () => R0 + (R1 - R0) * laneT;
const angDiff = (a, b) => { let d = (a - b) % TAU; if (d < -Math.PI) d += TAU; if (d > Math.PI) d -= TAU; return d; };
const say = (big, mid, small) => { msg.innerHTML = `<b>${big}</b><span>${mid}</span><small>${small}</small>`; msg.hidden = false; };

function reset() {
  score = 0; ang = -Math.PI / 2; lane = 0; laneT = 0; speed = 1.5; items = []; bits = []; spawnIn = 0.5; shake = 0;
  rnd = mode === 'daily' ? seeded(Number(dayKey().replace(/-/g, ''))) : Math.random;
  scoreEl.textContent = '0';
}

function spawn() {
  // ahead of the ship, at least a third of a lap away, so there is always time to react
  const a = ang + Math.PI * (0.65 + rnd() * 0.9), l = rnd() < 0.5 ? 0 : 1, bad = rnd() < Math.min(0.55, 0.28 + score * 0.012);
  // never debris on both orbits at the same spot: nobody could pass that
  if (bad && items.some((it) => it.bad && it.lane !== l && Math.abs(angDiff(it.a, a)) * R1 < 46)) return;
  if (items.some((it) => it.lane === l && Math.abs(angDiff(it.a, a)) * laneR(l) < 34)) return;
  items.push({ a, lane: l, bad, born: performance.now() });
}

function burst(x, y, col, n) {
  if (calm) return;
  for (let i = 0; i < n; i++) { const t = Math.random() * TAU, v = 40 + Math.random() * 120; bits.push({ x, y, vx: Math.cos(t) * v, vy: Math.sin(t) * v, life: 0.6, col }); }
}

function hop() {
  if (st === 'over' && performance.now() - overAt < 650) return;   // a tap meant for the crash doesn't restart
  if (st === 'ready' || st === 'over') { reset(); bring(box); st = 'play'; msg.hidden = true; lastT = 0; loop(); return; }
  if (st === 'paused') { st = 'play'; msg.hidden = true; lastT = 0; loop(); return; }
  lane = 1 - lane;
}

function crash() {
  st = 'over'; overAt = performance.now(); shake = calm ? 0 : 10;
  burst(CX + Math.cos(ang) * shipR(), CY + Math.sin(ang) * shipR(), 'gio', 26);
  const daily = mode === 'daily', nb = score > bestNow();
  if (score > best) { best = score; store.set('orbit-best', best); }
  if (daily && nb) store.set('orbit-day', `${dayKey()}|${score}`);
  bestEl.textContent = bestNow();
  say(nb ? (daily ? 'Today’s best!' : 'New best!') : 'Crashed', `${score} crystal${score === 1 ? '' : 's'}${nb ? '' : `, ${daily ? 'today’s best' : 'best'} ${bestNow()}`}`, daily ? 'Same course all day. Tap to fly again' : 'Tap to fly again');
}

function step(dt) {
  ang += speed * dt;
  laneT += Math.sign(lane - laneT) * Math.min(Math.abs(lane - laneT), dt / 0.12);
  spawnIn -= dt;
  if (spawnIn <= 0) { spawn(); spawnIn = Math.max(0.32, 0.8 - score * 0.02) * (0.7 + rnd() * 0.6); }
  const r = shipR();
  for (const it of items) {
    const ir = laneR(it.lane);
    if (Math.abs(it.a - ang) * ir >= 15 || Math.abs(ir - r) >= 15) continue;
    if (it.bad) { crash(); return; }
    it.got = true; score += 1; speed += 0.045; scoreEl.textContent = score;
    burst(CX + Math.cos(it.a) * ir, CY + Math.sin(it.a) * ir, 'nika', 14);
  }
  items = items.filter((it) => !it.got && ang - it.a < TAU - 0.9);
}
function drift(dt) {
  for (const b of bits) { b.x += b.vx * dt; b.y += b.vy * dt; b.vx *= 0.96; b.vy *= 0.96; b.life -= dt; }
  bits = bits.filter((b) => b.life > 0);
}

const blob = (fill, w = 2) => { ctx.fillStyle = fill; ctx.fill(); ctx.strokeStyle = C.ink; ctx.lineWidth = w; ctx.stroke(); };
function draw(now) {
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  ctx.clearRect(0, 0, W, H);
  ctx.lineJoin = 'round';
  if (shake > 0.2) { ctx.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake); shake *= 0.88; }
  ctx.fillStyle = C.rule;
  for (const s of stars) { ctx.beginPath(); ctx.arc(s.x, s.y, s.r, 0, TAU); ctx.fill(); }
  // the orbits; the one you're on is darker
  [R0, R1].forEach((rr, i) => { const on = i === lane && st === 'play'; ctx.setLineDash([3, 8]); ctx.lineWidth = on ? 3 : 2; ctx.strokeStyle = on ? C.ink : C.ink2; ctx.globalAlpha = on ? 0.8 : 0.45; ctx.beginPath(); ctx.arc(CX, CY, rr, 0, TAU); ctx.stroke(); });
  ctx.setLineDash([]); ctx.globalAlpha = 1;
  // the planet and its ring
  const pr = R0 * 0.48;
  ctx.beginPath(); ctx.arc(CX, CY, pr, 0, TAU); blob(C.sun, 2.5);
  ctx.save(); ctx.beginPath(); ctx.arc(CX, CY, pr - 1, 0, TAU); ctx.clip(); ctx.fillStyle = C.gio; ctx.globalAlpha = 0.45;
  [[-0.35, -0.3, 0.3], [0.4, 0.15, 0.22], [-0.1, 0.55, 0.26]].forEach(([x, y, r]) => { ctx.beginPath(); ctx.arc(CX + pr * x, CY + pr * y, pr * r, 0, TAU); ctx.fill(); });
  ctx.restore();
  ctx.strokeStyle = C.ink; ctx.lineWidth = 2.5; ctx.beginPath(); ctx.ellipse(CX, CY, pr * 1.5, pr * 0.36, -0.35, -0.35, Math.PI + 0.35); ctx.stroke();
  for (const it of items) {
    const ir = laneR(it.lane), age = Math.min(1, (now - it.born) / 250);
    ctx.save(); ctx.translate(CX + Math.cos(it.a) * ir, CY + Math.sin(it.a) * ir); ctx.scale(age, age); ctx.beginPath();
    if (it.bad) {
      ctx.rotate((calm ? 0 : now / 400) + it.a);
      for (let k = 0; k < 10; k++) { const rr = k % 2 ? 5 : 11, t = (k / 10) * TAU; ctx.lineTo(Math.cos(t) * rr, Math.sin(t) * rr); }
      ctx.closePath(); ctx.fillStyle = C.ink; ctx.fill();
    } else { ctx.moveTo(0, -10); ctx.lineTo(8, 0); ctx.lineTo(0, 10); ctx.lineTo(-8, 0); ctx.closePath(); blob(C.nika); }
    ctx.restore();
  }
  if (st !== 'over') {
    const r = shipR();
    ctx.save(); ctx.translate(CX + Math.cos(ang) * r, CY + Math.sin(ang) * r); ctx.rotate(ang + Math.PI);
    if (st === 'play' && !calm) { ctx.fillStyle = C.sun; ctx.beginPath(); ctx.moveTo(-4, 9); ctx.lineTo(4, 9); ctx.lineTo(0, 16 + Math.random() * 7); ctx.closePath(); ctx.fill(); }
    ctx.beginPath(); ctx.moveTo(0, -13); ctx.lineTo(9, 10); ctx.lineTo(0, 6); ctx.lineTo(-9, 10); ctx.closePath(); blob(C.gio);
    ctx.restore();
  }
  for (const b of bits) { ctx.globalAlpha = Math.max(0, b.life / 0.6); ctx.fillStyle = C[b.col]; ctx.fillRect(b.x - 2, b.y - 2, 4, 4); }
  ctx.globalAlpha = 1;
}

function loop() {
  cancelAnimationFrame(raf);
  const f = (now) => {
    const dt = lastT ? Math.min(0.05, (now - lastT) / 1000) : 0;
    lastT = now;
    if (st === 'play') step(dt);
    drift(dt); draw(now);
    if (st === 'play' || bits.length || shake > 0.2) raf = requestAnimationFrame(f);
  };
  raf = requestAnimationFrame(f);
}
function pause() { if (st !== 'play') return; st = 'paused'; say('Paused', `${score} so far`, 'Tap to carry on'); draw(performance.now()); }

box.addEventListener('pointerdown', (e) => { if (e.button > 0) return; e.preventDefault(); box.focus({ preventScroll: true }); hop(); });
box.addEventListener('keydown', (e) => { if ([' ', 'Enter', 'ArrowUp', 'ArrowDown'].includes(e.key)) { e.preventDefault(); if (!e.repeat) hop(); } });
document.addEventListener('visibilitychange', () => { if (document.hidden) pause(); });
new IntersectionObserver(([e]) => { if (!e.isIntersecting) pause(); }, { threshold: 0.4 }).observe(box);
let wasW = 0, rz = 0;
new ResizeObserver(() => { if (box.clientWidth === wasW) return; clearTimeout(rz); rz = setTimeout(() => { wasW = box.clientWidth; size(); }, wasW ? 120 : 0); }).observe(box);
onTheme(() => draw(performance.now()));

function intro() {
  bestEl.textContent = bestNow(); bestLb.textContent = mode === 'daily' ? 'Today' : 'Best'; paint(mode);
  if (mode === 'daily') say('Today’s course', `Everyone gets the same crystals and debris today.${dayBest() ? ` Your best: ${dayBest()}.` : ''}`, 'Tap to start');
  else say('Orbit Hop', 'Tap to hop between the orbits. Catch the crystals, dodge the spikes.', 'Tap to start');
}
const paint = modeSwitch($('mode'), (m) => { mode = m; store.set('orbit-mode', m); cancelAnimationFrame(raf); st = 'ready'; reset(); intro(); draw(performance.now()); });
intro();
if (import.meta.env.PUBLIC_TEST) window.__t = { hop, pause, s: () => ({ st, score, lane, ang, items, speed, R0, R1 }), seq: (n) => { reset(); return Array.from({ length: n }, () => rnd().toFixed(4)).join(); } };
