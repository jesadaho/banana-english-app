const cv = document.getElementById('c'), g = cv.getContext('2d');
await Promise.all(['400 80px Lilita', '600 40px Mitr', '500 40px Mitr', '700 40px Jost', '500 40px Jost'].map(f => document.fonts.load(f, 'Aกข')));
const film = await import('./film.js'); window.DUR = film.DUR(); window.EV = []; window.TEXTS = []; window.SCENES = film.sceneList(); window.BTN = film.BTN; window.setLang = film.setLang; if (new URLSearchParams(location.search).get('lang')) film.setLang(new URLSearchParams(location.search).get('lang'));
window.render = t => { g.setTransform(1, 0, 0, 1, 0, 0); film.renderFilm(g, t); }; window.READY = true;
