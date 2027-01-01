// src/data/gio.ts — Gio's projects and games. Edit the words here; the cards and pages follow.
export const GAMES = [
  { slug: 'amirani', title: 'Amirani', emoji: '⛰️', summary: 'A pixel duel between the masters of fire, water, earth and wind, in the world of the Georgian legend of Amirani. Two on one keyboard, alone against the computer, or all four at once. For a computer, not a phone.', tools: ['PixiJS', 'TypeScript', 'WebGL'] },
  { slug: 'stroke-of-midnight', title: 'Stroke of Midnight', emoji: '🕛', summary: 'A pixel sword game. Draw your cuts with the mouse, keep the beat, and climb twelve hours to the King who stopped the clock. For a computer, not a phone.', tools: ['PixiJS', 'TypeScript', 'WebGL'] },
  { slug: 'ashen-vow', title: 'Ashen Vow', emoji: '⚔️', summary: 'An anime sword duel built around the parry. Draw your cuts with the mouse, and strike straight into theirs to turn the fight around. For a computer, not a phone.', tools: ['Three.js', 'TypeScript', 'WebGL'] },
  { slug: 'orbit-hop', title: 'Orbit Hop', emoji: '🪐', summary: 'A one-tap space game. Hop between two orbits, catch the crystals and dodge the spikes. It gets faster with every catch.', tools: ['Canvas', 'JavaScript'] },
  { slug: 'air-hockey', title: 'Air Hockey', emoji: '🏒', summary: 'First to 5. Play the computer, or a friend on the same screen or keyboard.', tools: ['Canvas', 'JavaScript'] },
  { slug: 'echo', title: 'Echo', emoji: '🎵', summary: 'A memory game with four pads. Play the sequence back, and it grows by one each round.', tools: ['CSS', 'Web Audio'] },
  { slug: 'quick-draw', title: 'Quick Draw', emoji: '🤠', summary: 'Wait for it… then tap first. A reflex duel for two, or test yourself alone.', tools: ['CSS', 'JavaScript'] },
];

// shot: the wide picture (public/gio/projects/<slug>-wide.webp), shown on /gio and at the top of the project's own page
export const PROJECTS = [
  {
    slug: 'questlog', title: 'Questlog', kind: 'Workout tracker',
    summary: 'A workout tracker that plays like an RPG. Every lift is a fight, the last one of the week is the boss, and a coach suggests what to train next.',
    tools: ['Node.js', 'SQLite', 'JavaScript'],
    alt: 'Questlog: a pixel-art camp at dusk with a castle, a tavern and a dragon at the gate, next to a quest board',
  },
  {
    slug: 'command-center', title: 'Command Center', kind: 'Home dashboard',
    summary: 'The home page for our house. Weather, games, workouts and the server on live tiles, plus a wall display that matches the sky outside.',
    tools: ['Raspberry Pi', 'Docker', 'JavaScript'],
    alt: 'The Command Center on a wide screen: neon tiles for the weather, a workout and the week',
  },
];
