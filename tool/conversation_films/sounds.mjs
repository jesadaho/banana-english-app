// Records each scene's own live sounds, mixed with the app's voices, into the files the app plays. Run after voices.py, with the art repo served (python3 serve.py).
// PLAYWRIGHT=/path/to/a/package.json node tool/conversation_films/sounds.mjs CLIPS
import fs from 'node:fs'; import { execFileSync } from 'node:child_process'; import { createRequire } from 'node:module';
const { chromium } = createRequire(process.env.PLAYWRIGHT)('playwright-core'), CLIPS = process.argv[2], OUT = 'assets/audio/conversation_films';
// film: { file: [the method that makes it, seconds] }
const FILMS = { max: { intro: ['start', 12], tap: ['five', 2.6] }, minnie: { intro: ['start', 9.4], tap: ['toast', 2], ending: ['ending', 4], keep: ['keep', 2.2] }, john: { intro: ['start', 12.4], tap: ['put', 3.4], ending: ['ending', 4.4] } };
fs.mkdirSync(OUT, { recursive: true }); const b = await chromium.launch();
for (const [film, files] of Object.entries(FILMS)) { const p = await b.newPage(); p.on('pageerror', e => { throw e; });
  await p.route('**/lips.json', r => r.fulfill({ path: `${CLIPS}/${film}/lips.json` })); await p.route('**/voice/*.mp3', r => { const f = `${CLIPS}/${film}/voice/${r.request().url().split('/').pop()}`; return r.fulfill({ path: f }); });
  if (film === 'max') await p.route('**/meet.js', async r => { const a = await r.fetch(), t = (await a.text()).replace("0, 4.42]", '0, 4.2]').replace("1, 5.32]", '1, 5]').replace("0, T_SEE + .08]", '0, T_SEE + .02]'); return r.fulfill({ response: a, body: t }); }); // same shifts as in port.mjs
  await p.route('**/blank.html', r => r.fulfill({ contentType: 'text/html', body: '<!doctype html>' })); await p.goto(`http://localhost:8830/scenes/${film}/blank.html`);
  for (const [name, [make, sec]] of Object.entries(files)) { const pcm = await p.evaluate(async ([film, make, sec]) => { const { Sound } = await import(`/scenes/${film}/sound.js`), s = new Sound(), c = s.c = new OfflineAudioContext(1, sec * 44100, 44100); c.resume = () => {}; await s.load(); if (make === 'start') s.start(); else { s.start(true); s[make](); }
      const d = (await c.startRendering()).getChannelData(0), u = new Uint8Array(d.buffer); let t = ''; for (let i = 0; i < u.length; i += 32768) t += String.fromCharCode(...u.subarray(i, i + 32768)); return btoa(t); }, [film, make, sec]);
    execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 'f32le', '-ar', '44100', '-ac', '1', '-i', '-', '-af', `afade=t=out:st=${sec - .2}:d=0.2`, '-b:a', '128k', `${OUT}/${film}_${name}.mp3`], { input: Buffer.from(pcm, 'base64') }); console.log(film, name); } await p.close(); }
await b.close();
