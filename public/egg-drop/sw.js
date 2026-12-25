// Lets Egg Drop start without internet. tools/web.js fills in the two __WORDS__.
//
// The rules that keep it safe:
// 1. The page itself is always asked for from the server first. Only when there is no answer does the
//    kept one step in. So a new version (or a repaired one) is there at the next start, never later.
// 2. A version is kept whole or not at all: every file is checked against its fingerprint, and only
//    then does this worker take over. A page asks for its files by fingerprint (?f=...), so a page of one
//    version is never given a file of another, and a file that did not change is never fetched twice.
// 3. It can be switched off from the server: publish a build made with OFFLINE=off. Its page and this
//    worker both see the word "off", throw everything away and sign off.
// 4. It only looks at its own folder, and only at the files it knows. The rest is none of its business.
const BUILD = '2d7adad0d668', FILES = {"index.js":"c9bf849fa7dbdbb5de3d2a30fed3a54dac2875257ada752e418b7b80b2e2c0ab","index.wasm":"ff9a6dd128625680e56144c68144397c3ae8118f7b4af23ade85e5adee4446e0","index.small.bin":"67b5480dd0b07da10db28c2b425bb21bfa920383284b363d9c6d9cff2d2ce7f3","index.pck":"8e3e9801a228157bc4d16e703b76e5e3a187bab3453638339f976576087c237f","later.pck":"6f237509297b1767ae632dcd82207f3dc2cdaa3f05c2ab366aa89df2c30a5313","index.audio.worklet.js":"5b476a9c9ce642c0ee4256436d1bc31d9c38f868aca0f9a8e2a57c18d2dec2a3","index.audio.position.worklet.js":"9563a71ccf01e408b2ca37f5a0c9945a49f03c24971c3c7b88bc0c8f047a74a9","index.html":"bc25d8c62584f557a2bf36a2a4a29780b54fac88ec63cc63f60d691fc3509846"}, ON = true;
const HOME = new URL('./', self.location).href, STORE = 'egg-drop', PATIENCE = 3500;
const TYPES = { html: 'text/html; charset=utf-8', js: 'text/javascript', wasm: 'application/wasm' };
const kept = hash => HOME + '~/file/' + hash;
const buildIn = html => (html.match(/<meta name="egg-build" content="(\w+)"/) || [])[1];
const isOff = html => /<meta name="egg-offline" content="off"/.test(html);

self.addEventListener('install', e => e.waitUntil((ON ? fill() : Promise.resolve()).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(ON ? tidy().then(() => self.clients.claim()) : signOff()));

// The engine is there twice (see shell.html): only the one that this browser takes is kept.
const OTHER = (() => { try { return new DecompressionStream('brotli') && 'index.wasm'; } catch (e) { return 'index.small.bin'; } })();

// Files that have not changed since the last version are not fetched again. Each file is written down
// the moment it has been checked, so an install that was cut short goes on where it stopped.
async function fill() {
	const store = await caches.open(STORE);
	for (const [name, hash] of Object.entries(FILES)) {
		if (name !== OTHER && !await store.match(kept(hash))) await store.put(kept(hash), await fetchChecked(name, hash));
	}
}

async function fetchChecked(name, hash) {
	for (const cache of ['default', 'reload']) {     // first what the browser may still have, then really anew
		const r = await fetch(HOME + name + '?f=' + hash, { cache });
		if (!r.ok) continue;
		const body = await r.arrayBuffer(), sum = await crypto.subtle.digest('SHA-256', body);
		if ([...new Uint8Array(sum)].map(b => b.toString(16).padStart(2, '0')).join('') === hash)
			return new Response(body, { headers: { 'Content-Type': TYPES[name.split('.').pop()] || 'application/octet-stream', 'Content-Length': body.byteLength } });
	}
	throw new Error(name + ' is not the one that belongs to ' + BUILD);
}

// Older versions go, unless a second window might still be loading one: then they stay until next time.
async function tidy() {
	if ((await self.clients.matchAll({ type: 'window', includeUncontrolled: true })).length > 1) return;
	const store = await caches.open(STORE), mine = new Set(Object.values(FILES).map(kept));
	for (const q of await store.keys()) if (!mine.has(q.url)) await store.delete(q);
}

async function signOff() {
	await caches.delete(STORE);
	await self.registration.unregister();
}

self.addEventListener('fetch', e => {
	const url = new URL(e.request.url), name = url.href.split(/[?#]/)[0].slice(HOME.length);
	if (!ON || e.request.method !== 'GET' || !url.href.startsWith(HOME)) return;
	if (e.request.mode === 'navigate') { if (name === '' || name === 'index.html') e.respondWith(page(e)); }
	else if (url.searchParams.has('f') && name in FILES) e.respondWith(file(e.request, url.searchParams.get('f')));
});

async function page(e) {
	const old = await keptFile(FILES['index.html']).catch(() => null);
	const ask = fetch(HOME, { cache: 'no-cache', credentials: 'same-origin' }).then(async r => {
		const html = r.ok ? await r.text() : '';
		if (!buildIn(html)) return null;             // an error page, or the login page of a hotel
		if (isOff(html)) e.waitUntil(signOff());
		return new Response(html, { headers: { 'Content-Type': TYPES.html } });
	}).catch(() => null);
	const fresh = await (old ? Promise.race([ask, new Promise(r => setTimeout(r, PATIENCE, null))]) : ask);
	return fresh || old || fetch(e.request);
}

const keptFile = async hash => (await caches.open(STORE)).match(kept(hash));

const current = {};      // does the page on the server ask for this one? Looked up once for each
async function file(request, hash) {
	const have = await keptFile(hash).catch(() => null);
	if (have) return have;
	// Not kept. The server only has its newest files, so it may only answer when this is one of them.
	if (!Object.values(FILES).includes(hash)) {
		current[hash] = current[hash] || fetch(HOME, { cache: 'no-cache' }).then(r => r.text()).then(html => html.includes(hash));
		if (!await current[hash].catch(() => true)) return new Response('', { status: 410, statusText: 'This version is gone' });
	}
	return fetch(request);
}
