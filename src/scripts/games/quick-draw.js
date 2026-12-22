// Quick Draw: wait for it… then the first tap wins. For two (A and L, or a half of the screen each) or alone.
import { $, bring, modeSwitch, store } from './kit.js';

const pad = $('game'), msg = $('msg'), sides = [$('sideL'), $('sideR')], scoreEl = $('score'), bestEl = $('best');
let st = 'idle', goAt = 0, timer = 0, hits = [null, null], wins = [0, 0], solo = store.get('draw-mode', 'solo') !== 'duel', best = Number(store.get('draw-best', 0)) || 0;

const show = () => { bestEl.textContent = best ? `${best} ms` : '–'; scoreEl.textContent = `${wins[0]} – ${wins[1]}`; scoreEl.parentElement.hidden = solo; };
const say = (big, small = '') => { msg.innerHTML = `<b>${big}</b>${small ? `<small>${small}</small>` : ''}`; };
const setSt = (s) => { st = s; pad.dataset.st = s; };
const mark = (i, txt, cls = '') => { sides[i].querySelector('b').textContent = txt; sides[i].className = `qd-side ${cls}`; };
const keep = (ms) => { const nb = !best || ms < best; if (nb) { best = ms; store.set('draw-best', ms); } return nb; };

function arm() {
  bring(pad); clearTimeout(timer); hits = [null, null]; mark(0, ''); mark(1, ''); setSt('wait');
  say('Wait for it…', solo ? 'Tap when it says DRAW' : 'Tap your side when it says DRAW');
  timer = setTimeout(() => { setSt('go'); goAt = performance.now(); say('DRAW!'); timer = setTimeout(finish, solo ? 2500 : 1500); }, 1400 + Math.random() * 2600);
}
function finish() {
  clearTimeout(timer);
  if (st !== 'go') return;
  setSt('done');
  if (solo) {
    const h = hits[0] || hits[1];
    if (!h) { say('Too slow', 'Tap to try again'); return; }
    const nb = keep(h.ms), word = h.ms < 200 ? 'Lightning.' : h.ms < 260 ? 'Sharp.' : h.ms < 330 ? 'Solid.' : 'Keep at it.';
    say(`${h.ms} ms`, `${word} ${nb ? 'Your best so far!' : `Best ${best} ms.`} Tap to go again`); show(); return;
  }
  // exact times decide, so two equal-looking results still have a winner
  const r = hits.map((h) => (h ? h.raw : Infinity)), w = r[0] === r[1] ? -1 : r[0] < r[1] ? 0 : 1;
  hits.forEach((h, i) => mark(i, h ? `${h.ms} ms` : '–', i === w ? 'win' : ''));
  if (w < 0) { say('Nobody drew', 'Tap to go again'); return; }
  wins[w]++; keep(hits[w].ms); round(w, `Player ${w + 1} takes it`);
}
function round(w, text) {
  show();
  if (wins[w] >= 3) { say(`Player ${w + 1} wins!`, `${wins[0]} – ${wins[1]}. Tap for a new duel`); wins = [0, 0]; } else say(text, 'First to 3. Tap for the next round');
}
function hit(i) {
  if (st === 'idle' || st === 'done') { arm(); return; }
  if (hits[i]) return;
  if (st === 'wait') {   // a false start: alone it restarts the wait, in a duel the round goes to the other side
    clearTimeout(timer); setSt('done');
    if (solo) { say('Too soon!', 'Wait for DRAW. Tap to try again'); return; }
    wins[1 - i]++; mark(i, 'too soon', 'early'); mark(1 - i, '', 'win'); round(1 - i, `Too soon, player ${i + 1}!`); return;
  }
  const raw = performance.now() - goAt;
  hits[i] = { raw, ms: Math.round(raw) }; mark(i, `${hits[i].ms} ms`);
  if (solo || hits[1 - i]) finish();
}

pad.addEventListener('pointerdown', (e) => {
  if (e.button > 0) return;
  e.preventDefault(); pad.focus({ preventScroll: true });
  const r = pad.getBoundingClientRect();
  hit(r.width >= r.height ? (e.clientX - r.left < r.width / 2 ? 0 : 1) : e.clientY - r.top < r.height / 2 ? 0 : 1);
});
pad.addEventListener('keydown', (e) => {
  const i = { a: 0, l: 1, ' ': 0, enter: 0 }[e.key.toLowerCase()];
  if (i !== undefined) { e.preventDefault(); if (!e.repeat) hit(i); }
});
function intro() {
  mark(0, ''); mark(1, ''); setSt('idle'); pad.classList.toggle('solo', solo); paint(solo ? 'solo' : 'duel'); show();
  if (solo) say('How fast are you?', 'Tap to start, then tap the moment it says DRAW'); else say('Quick Draw for two', 'A side each. First to 3 wins, and tapping early loses the round. Tap to start');
}
const paint = modeSwitch($('mode'), (m) => { solo = m === 'solo'; store.set('draw-mode', m); clearTimeout(timer); wins = [0, 0]; intro(); });
document.addEventListener('visibilitychange', () => { if (document.hidden && (st === 'wait' || st === 'go')) { clearTimeout(timer); intro(); } });
intro();
if (import.meta.env.PUBLIC_TEST) window.__t = { hit, s: () => ({ st, wins: wins.slice(), solo, best }) };
