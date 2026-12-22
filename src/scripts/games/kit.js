// Shared by Gio's games: the site's colours, saved scores, and the visitor's motion preference.
// Colours are read from global.css, so every game follows the light and dark theme.
const NAMES = { paper: 'paper', paper2: 'paper-2', card: 'card', ink: 'ink', ink2: 'ink-2', rule: 'rule', gio: 'gio', gioSoft: 'gio-soft', nika: 'nika', nikaSoft: 'nika-soft', sun: 'sun' };
export const C = {};
function read() {
  const s = getComputedStyle(document.documentElement);
  for (const k in NAMES) C[k] = s.getPropertyValue(`--${NAMES[k]}`).trim();
}
read();

/** Runs cb whenever the theme changes (the header's button, or the system's setting). */
export function onTheme(cb) {
  const again = () => { read(); cb(); };
  new MutationObserver(again).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', again);
}

/** Scores and settings stay in the visitor's own browser. */
export const store = {
  get(k, or) { try { return localStorage.getItem(`gio-${k}`) ?? or; } catch { return or; } },
  set(k, v) { try { localStorage.setItem(`gio-${k}`, String(v)); } catch { /* private mode: not kept */ } },
};

export const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
/** Brings the board fully on screen when a game starts, if it isn't already. */
export function bring(box) {
  const r = box.getBoundingClientRect(), bar = document.querySelector('.site-header')?.offsetHeight ?? 0;
  if (r.top >= bar && r.bottom <= innerHeight) return;
  scrollTo({ top: scrollY + r.top - bar - Math.max(8, (innerHeight - bar - r.height) / 2), behavior: calm ? 'auto' : 'smooth' });
}
export const $ = (id) => document.getElementById(id);

/** The two-way switch over a game. Returns a function that shows which side is on. */
export function modeSwitch(box, pick) {
  const paint = (m) => box.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.m === m)));
  box.addEventListener('click', (e) => { const b = e.target.closest('button[data-m]'); if (b && b.getAttribute('aria-pressed') !== 'true') pick(b.dataset.m); });
  return paint;
}
