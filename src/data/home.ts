// src/data/home.ts: the work shown on the home page, in this order. Swap entries as you make new things.
import type { TwinId } from './site';
export const WORK: { title: string; kind: string; by: TwinId; href: string; img: string; alt: string }[] = [
  { title: 'Amirani', kind: 'Pixel duel of the elements', by: 'gio', href: '/gio/games/amirani', img: '/gio/games/amirani.webp', alt: 'Amirani, a pixel duel between masters of the elements' },
  { title: 'Crosscut', kind: 'Directional sword duel', by: 'nika', href: '/nika/games/crosscut', img: '/crosscut/cover.jpg', alt: 'Crosscut title screen' },
  { title: 'Egg Drop', kind: 'Pack a box, save the egg', by: 'nika', href: '/nika/games/egg-drop', img: '/egg-drop/cover.jpg', alt: 'Egg Drop title screen' },
  { title: 'Questlog', kind: 'A workout tracker that plays like an RPG', by: 'gio', href: '/gio/projects/questlog', img: '/gio/projects/questlog-wide.webp', alt: 'Questlog, a pixel-art camp next to a quest board' },
  { title: 'Stroke of Midnight', kind: 'Draw your cuts, keep the beat', by: 'gio', href: '/gio/games/stroke-of-midnight', img: '/gio/games/stroke-of-midnight.webp', alt: 'Stroke of Midnight, a pixel sword game' },
  { title: 'Rank & File', kind: 'Chess roguelite', by: 'nika', href: '/nika/games/rank-and-file', img: '/rank-and-file/cover.jpg', alt: 'Rank & File title screen' },
];
