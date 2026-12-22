// src/data/gio.ts — Gio's projects and games. Edit the words here; the cards and pages follow.
export const GAMES = [
  { slug: 'orbit-hop', title: 'Orbit Hop', emoji: '🪐', summary: 'A one-tap space game. Hop between two orbits, catch the crystals and dodge the spikes. It gets faster with every catch.', tools: ['Canvas', 'JavaScript', 'built with Claude'] },
  { slug: 'air-hockey', title: 'Air Hockey', emoji: '🏒', summary: 'First to 5. Play the computer, or a friend on the same screen or keyboard.', tools: ['Canvas', 'JavaScript', 'built with Claude'] },
  { slug: 'echo', title: 'Echo', emoji: '🎵', summary: 'A memory game with four pads. Play the sequence back, and it grows by one each round.', tools: ['CSS', 'Web Audio', 'built with Claude'] },
  { slug: 'quick-draw', title: 'Quick Draw', emoji: '🤠', summary: 'Wait for it… then tap first. A reflex duel for two, or test yourself alone.', tools: ['CSS', 'JavaScript', 'built with Claude'] },
];

// shot: the wide picture (public/gio/projects/<slug>-wide.webp), shown on /gio and at the top of the project's own page
export const PROJECTS = [
  {
    slug: 'questlog', title: 'Questlog', kind: 'Workout tracker',
    summary: 'A workout tracker that plays like an RPG. Every lift is a fight, the last one of the week is the boss, and a coach suggests what to train next.',
    tools: ['Node.js', 'SQLite', 'JavaScript', 'built with Claude'],
    alt: 'Questlog: a pixel-art camp at dusk with a castle, a tavern and a dragon at the gate, next to a quest board',
  },
  {
    slug: 'command-center', title: 'Command Center', kind: 'Home dashboard',
    summary: 'The home page for our house. Weather, games, workouts and the server on live tiles, plus a wall display that matches the sky outside.',
    tools: ['Raspberry Pi', 'Docker', 'JavaScript', 'built with Claude'],
    alt: 'The Command Center on a wide screen: neon tiles for the weather, a workout and the week',
  },
];
