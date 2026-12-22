// Echo: four pads play a sequence, one step longer each round. Play it back; one slip ends the run.
import { $, bring, modeSwitch, store } from './kit.js';

const pad = $('game'), pads = [...pad.querySelectorAll('.ec-p')], hub = $('msg'), lvEl = $('score'), bestEl = $('best');
const TONES = [261.63, 329.63, 392, 523.25];   // C E G C: pleasant in any order
let st = 'idle', seq = [], pos = 0, best = Number(store.get('echo-best', 0)) || 0, timers = [], snd = store.get('echo-sound', 'on') !== 'off', ac = null;

const show = () => { lvEl.textContent = seq.length ? String(st === 'over' ? seq.length - 1 : seq.length) : '0'; bestEl.textContent = best; };
const say = (big, small) => { hub.innerHTML = `<b>${big}</b><small>${small}</small>`; };
const setSt = (s) => { st = s; pad.dataset.st = s; };
const later = (fn, ms) => timers.push(setTimeout(fn, ms));
const clear = () => { timers.forEach(clearTimeout); timers = []; };

function tone(i, ms, wrong) {
  if (!snd) return;
  try {
    ac = ac || new (window.AudioContext || window.webkitAudioContext)();
    if (ac.state === 'suspended') ac.resume();
    const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime, d = Math.max(0.12, ms / 1000);
    o.type = wrong ? 'sawtooth' : 'triangle'; o.frequency.value = wrong ? 110 : TONES[i];
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(wrong ? 0.12 : 0.18, t + 0.02); g.gain.exponentialRampToValueAtTime(0.0001, t + d);
    o.connect(g); g.connect(ac.destination); o.start(t); o.stop(t + d + 0.05);
  } catch { /* no sound here: the pads still light up */ }
}
function flash(i, ms) { pads[i].classList.add('lit'); tone(i, ms); later(() => pads[i].classList.remove('lit'), ms); }
const stepMs = () => Math.max(260, 620 - 28 * (seq.length - 1));   // faster as the sequence grows

function playback() {
  clear(); pads.forEach((p) => p.classList.remove('lit', 'bad', 'hint')); setSt('show'); say(String(seq.length), 'watch…'); show();
  const on = stepMs(), gap = Math.round(on * 0.45);
  seq.forEach((k, n) => later(() => flash(k, on), 500 + n * (on + gap)));
  later(() => { pos = 0; setSt('input'); say(String(seq.length), 'your turn'); }, 500 + seq.length * (on + gap));
}
function grow() { seq.push(Math.floor(Math.random() * 4)); playback(); }
function start() { bring(pad); clear(); seq = []; grow(); }
function over() {
  clear(); setSt('over');
  const n = seq.length - 1, nb = n > best;
  if (nb) { best = n; store.set('echo-best', best); }
  pads[seq[pos]].classList.add('hint');   // the one it wanted
  later(() => pads.forEach((p) => p.classList.remove('hint', 'bad')), 1400);
  say(String(n), nb ? 'New best! Tap to play again' : 'Tap to play again'); show();
}
function press(i) {
  if (st === 'idle' || st === 'over') { start(); return; }
  if (st !== 'input') return;
  if (i !== seq[pos]) { tone(i, 380, true); pads[i].classList.add('bad'); over(); return; }
  flash(i, 220); pos++;
  if (pos === seq.length) { setSt('good'); say(String(seq.length), seq.length % 5 ? 'Yes!' : 'Nice run!'); later(grow, 700); }
}

pad.addEventListener('pointerdown', (e) => {
  if (e.button > 0) return;
  e.preventDefault(); pad.focus({ preventScroll: true });
  const p = e.target.closest('.ec-p');
  if (p) press(Number(p.dataset.i)); else if (st === 'idle' || st === 'over') start();
});
pad.addEventListener('keydown', (e) => {
  if (e.repeat) return;
  const k = '1234'.indexOf(e.key);
  if (k >= 0) { e.preventDefault(); press(k); } else if (e.key === ' ' || e.key === 'Enter') { e.preventDefault(); if (st === 'idle' || st === 'over') start(); }
});
const paint = modeSwitch($('mode'), (m) => { snd = m === 'on'; store.set('echo-sound', m); paint(m); });
document.addEventListener('visibilitychange', () => { if (document.hidden && ['show', 'input', 'good'].includes(st)) { clear(); pads.forEach((p) => p.classList.remove('lit')); seq = []; setSt('idle'); say('Echo', 'Tap to start'); show(); } });

paint(snd ? 'on' : 'off'); setSt('idle'); say('Echo', 'Tap to start'); show();
if (import.meta.env.PUBLIC_TEST) window.__t = { press, s: () => ({ st, seq: seq.slice(), best }) };
