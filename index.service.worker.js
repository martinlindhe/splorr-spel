// Runs in the browser beside the web version. Every start asks the server for the newest
// files; the saved copy is only for when there is no connection.
// Takes the place of Godot's own worker, which shows the saved copy first and keeps an old
// version alive until every tab with the game is closed. See addons/web_worker.

const SAVED = 'splorr-spel-files';
// Godot's own worker saved under names that begin like this.
const GODOTS = 'splorr-spel-sw-cache-';
const PAGE = 'index.html';
const FILES = [PAGE, 'index.js', 'index.wasm', 'index.pck', 'index.audio.worklet.js', 'index.audio.position.worklet.js'];
const OFFLINE = 'index.offline.html';
// How long a saved file waits for a slow connection.
const PATIENCE = 5000;

self.addEventListener('install', (event) => {
	self.skipWaiting();
	event.waitUntil(caches.open(SAVED).then((saved) => saved.add(new Request(OFFLINE, { cache: 'no-cache' }))));
});

self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		const old = (await caches.keys()).filter((name) => name.startsWith(GODOTS));
		await Promise.all(old.map((name) => caches.delete(name)));
		await self.clients.claim();
		if (old.length > 0) {
			// The open pages may show an old version. Not waited for: they load through this
			// worker, which has to be active first.
			(await self.clients.matchAll({ type: 'window' })).forEach((page) => page.navigate(page.url).catch(() => {}));
		}
	})());
});

self.addEventListener('fetch', (event) => {
	const here = self.registration.scope;
	const url = event.request.url.split(/[?#]/)[0];
	if (event.request.method !== 'GET' || !url.startsWith(here)) {
		return;
	}
	const file = url.slice(here.length) || PAGE;
	if (FILES.includes(file)) {
		event.respondWith(newest(event, file));
	}
});

async function newest(event, file) {
	const saved = await caches.open(SAVED);
	const copy = await saved.match(file);
	const answer = download(event, saved, file, copy);
	event.waitUntil(answer.catch(() => {}));
	try {
		if (!copy) {
			return await answer;
		}
		const late = new Promise((resolve) => { setTimeout(() => resolve(copy), PATIENCE); });
		const first = await Promise.race([answer, late]);
		return first.ok ? first : copy;
	} catch (error) {
		return copy || (file === PAGE && await saved.match(OFFLINE)) || Response.error();
	}
}

// Asks the server even if the browser thinks its own copy is fresh. An unchanged file is not
// sent again.
async function download(event, saved, file, copy) {
	const response = await fetch(file, { cache: 'no-cache' });
	const tag = response.headers.get('ETag');
	if (response.ok && !(copy && tag && tag === copy.headers.get('ETag'))) {
		event.waitUntil(saved.put(file, response.clone()).catch(() => {}));
	}
	return response;
}
