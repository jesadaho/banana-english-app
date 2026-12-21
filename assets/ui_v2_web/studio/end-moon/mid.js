// "The middle way": flat characters with no outline, a warm room with a light paper texture, yellow / blue / cream,
// manga-sized expressions, and camera beats with comic timing. Scene units 1084 x 680.
const TAU = Math.PI * 2, clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k, ss = k => { k = clamp(k); return k * k * (3 - 2 * k); };
const back = k => { k = clamp(k) - 1; return 1 + k * k * (3.4 * k + 2.4); };
export const PAL = { y: '#FFD33D', side: '#F8BF2E', shirt: '#2F63B5', collar: '#234C92', petal: '#FFF4D6' };
let INK = '#2A2430'; const NAVY = '#22406F', CREAM = '#FFF6E0', YEL = '#FFC933';
const el = (g, x, y, a, b, c, r = 0) => { g.fillStyle = c; g.beginPath(); g.ellipse(x, y, Math.max(0, a), Math.max(0, b), r, 0, TAU); g.fill(); };
const bx = (g, x, y, w, h, r, c) => { g.fillStyle = c; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
const ln = (g, pts, w, c = INK) => { g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.lineWidth = w; g.lineCap = g.lineJoin = 'round'; g.strokeStyle = c; g.stroke(); };
const cv = (g, a, q, b, w, c = INK) => { g.beginPath(); g.moveTo(...a); g.quadraticCurveTo(...q, ...b); g.lineWidth = w; g.lineCap = 'round'; g.strokeStyle = c; g.stroke(); };
const star4 = (g, x, y, r, c, a = 0) => { if (r <= 0) return; g.save(); g.translate(x, y); g.rotate(a); g.fillStyle = c; g.beginPath(); g.moveTo(0, -r); for (let i = 0; i < 4; i++) { g.rotate(Math.PI / 2); g.quadraticCurveTo(0, 0, 0, -r); } g.fill(); g.restore(); };
const rnd = i => { const v = Math.sin(i * 127.1 + 11.7) * 43758.5453; return v - Math.floor(v); };

// ---------- the room ----------
export function roomMid(g) {
  const gr = g.createLinearGradient(0, 0, 0, 480); gr.addColorStop(0, '#FBE6BD'); gr.addColorStop(1, '#FFF1D2'); g.fillStyle = gr; g.fillRect(0, 0, 1084, 680);
  bx(g, 0, 452, 1084, 130, 0, '#F1CF92'); bx(g, 0, 446, 1084, 12, 0, '#E2B975'); for (let i = 0; i < 14; i++) bx(g, 24 + i * 80, 472, 5, 96, 2, '#E8C282'); bx(g, 0, 574, 1084, 110, 0, '#D9A566'); bx(g, 0, 574, 1084, 8, 0, '#C48E50');
  // window, with the afternoon coming in
  bx(g, 44, 84, 176, 252, 12, '#E2B975'); bx(g, 56, 96, 152, 228, 6, '#FFE39A'); g.save(); g.beginPath(); g.roundRect(56, 96, 152, 228, 6); g.clip(); el(g, 168, 150, 30, 30, '#FFF6D8'); el(g, 80, 322, 74, 62, '#7FA3C9'); el(g, 176, 336, 80, 58, '#5E86B5'); g.restore(); bx(g, 128, 96, 8, 228, 0, CREAM); bx(g, 56, 206, 152, 8, 0, CREAM); bx(g, 32, 330, 200, 16, 6, '#CF9F5C');
  // low shelf
  bx(g, 40, 430, 220, 176, 10, '#C48E50'); bx(g, 54, 444, 192, 68, 5, '#9C6B3C'); bx(g, 54, 526, 192, 68, 5, '#9C6B3C'); [[NAVY, 66, 50, 18], [YEL, 87, 42, 16], [CREAM, 106, 54, 15], ['#4E7FC4', 124, 46, 20], ['#E9825A', 147, 52, 15], [NAVY, 165, 44, 17]].forEach(([c, x, h, w]) => bx(g, x, 512 - h, w, h, 3, c)); bx(g, 68, 548, 74, 46, 7, YEL); bx(g, 158, 548, 74, 46, 7, '#4E7FC4');
  el(g, 206, 398, 30, 30, '#4E7FC4'); el(g, 198, 390, 13, 9, YEL, .4); el(g, 218, 408, 9, 11, YEL); bx(g, 190, 425, 32, 8, 4, NAVY);
  // board
  bx(g, 724, 182, 300, 204, 14, '#C48E50'); bx(g, 738, 196, 272, 176, 7, NAVY); g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = CREAM; g.font = '400 50px "Lilita One", sans-serif'; g.fillText("Let's", 874, 258); g.fillStyle = YEL; g.fillText('learn!', 874, 310); bx(g, 770, 370, 44, 8, 4, CREAM); bx(g, 944, 364, 46, 14, 4, YEL);
  // desk and plant
  bx(g, 800, 488, 230, 18, 7, '#E2B975'); bx(g, 820, 504, 92, 102, 6, '#B57F45'); bx(g, 832, 516, 68, 32, 4, '#C9935A'); bx(g, 832, 558, 68, 32, 4, '#C9935A'); bx(g, 828, 472, 84, 16, 4, '#4E7FC4'); bx(g, 836, 458, 68, 14, 4, YEL);
  for (const [x, y, a] of [[962, 430, -.5], [984, 420, 0], [1006, 430, .5]]) el(g, x, y, 12, 27, '#6E9A6A', a); bx(g, 958, 440, 52, 48, 9, CREAM);
  // light shaft, then haze so the teacher leads
  g.save(); g.globalCompositeOperation = 'screen'; const lg = g.createLinearGradient(130, 120, 700, 640); lg.addColorStop(0, 'rgba(255,226,140,.5)'); lg.addColorStop(1, 'rgba(255,226,140,0)'); g.fillStyle = lg; g.beginPath(); g.moveTo(60, 96); g.lineTo(208, 96); g.lineTo(820, 680); g.lineTo(380, 680); g.fill(); g.restore(); g.fillStyle = 'rgba(255,243,214,.3)'; g.fillRect(0, 0, 1084, 680);
  // dry-brush texture: long faint strokes + specks
  g.save(); g.globalCompositeOperation = 'multiply'; for (let i = 0; i < 150; i++) { const x = rnd(i) * 1084, y = rnd(i + 300) * 680, l = 40 + 130 * rnd(i + 600); const a = -.5 + .25 * rnd(i + 70), c = Math.cos(a) * l, n = Math.sin(a) * l; g.globalAlpha = .012 + .02 * rnd(i + 900); cv(g, [x, y], [x + c / 2 + 8, y + n / 2 + 6], [x + c, y + n], 6 + 22 * rnd(i + 120), '#C98F45'); } for (let i = 0; i < 900; i++) { g.globalAlpha = .1 * rnd(i + 40) + .03; el(g, rnd(i + 2000) * 1084, rnd(i + 4000) * 680, .6 + 1.5 * rnd(i), .6 + 1.2 * rnd(i), '#A46C2C'); } g.restore();
}

// ---------- what happens behind the teacher ----------
const rays = (g, t, c1, c2, a) => { g.save(); g.globalAlpha = a; g.fillStyle = c1; g.fillRect(-200, -200, 1500, 1100); g.translate(542, 340); g.fillStyle = c2; for (let i = 0; i < 18; i++) { const q = i / 18 * TAU + t * .12; g.beginPath(); g.moveTo(0, 0); g.lineTo(Math.cos(q) * 1100, Math.sin(q) * 1100); g.lineTo(Math.cos(q + .17) * 1100, Math.sin(q + .17) * 1100); g.fill(); } g.restore(); };
export function behind(g, m, age, t) {
  if (m === 'yay') rays(g, t, '#FFE08A', '#FFF1C4', clamp(age / .12));
  if (m === 'fire') { g.save(); g.globalAlpha = clamp(age / .1); g.fillStyle = '#2A5299'; g.fillRect(-200, -200, 1500, 1100); g.translate(542, 330); const f = Math.floor(t * 12); for (let i = 0; i < 64; i++) { const a = (i + rnd(i + f)) / 64 * TAU, r = 235 + 110 * rnd(i * 3 + f), w = .012 + .03 * rnd(i + 9 + f); g.fillStyle = i % 4 ? CREAM : YEL; g.beginPath(); g.moveTo(Math.cos(a) * r, Math.sin(a) * r); g.lineTo(Math.cos(a - w) * 1000, Math.sin(a - w) * 1000); g.lineTo(Math.cos(a + w) * 1000, Math.sin(a + w) * 1000); g.fill(); } g.restore(); }
  if (m === 'shock') { g.save(); g.globalAlpha = clamp(age / .05); g.fillStyle = '#1D335C'; g.fillRect(-200, -200, 1500, 1100); g.translate(542, 330); const n = 22, k = .9 + .1 * back(age / .2); g.fillStyle = '#FFE08A'; g.beginPath(); for (let i = 0; i < n * 2; i++) { const a = i / n / 2 * TAU, r = (i % 2 ? 255 : 400 + 90 * rnd(i)) * k; g.lineTo(Math.cos(a) * r * 1.15, Math.sin(a) * r); } g.fill(); g.restore(); }
  if (m === 'drama') { const a = ss(age / .5); g.save(); g.globalAlpha = a * .9; g.fillStyle = '#16294D'; g.fillRect(-200, -200, 1500, 1100); g.globalAlpha = a; const l = g.createLinearGradient(0, 0, 0, 640); l.addColorStop(0, 'rgba(255,236,178,.75)'); l.addColorStop(1, 'rgba(255,236,178,.12)'); g.fillStyle = l; g.beginPath(); g.moveTo(490, -60); g.lineTo(594, -60); g.lineTo(830, 700); g.lineTo(254, 700); g.fill(); g.restore(); }
  if (m === 'glare') { g.save(); g.globalAlpha = ss(age / .4) * .62; g.fillStyle = '#1D335C'; g.fillRect(-200, -200, 1500, 1100); g.restore(); }
  if (m === 'flat') { g.save(); g.globalAlpha = .55; g.fillStyle = '#E9DDC4'; g.fillRect(-200, -200, 1500, 1100); g.restore(); }
}
// ---------- and in front: petals, and the sound words of Thai comics ----------
const WORD = { yay: ['เย้!', 238, 330, -.16, YEL, NAVY], shock: ['ห๊ะ!?', 234, 300, -.14, '#FFFFFF', '#D9482B'], thumb: ['ปิ๊ง!', 238, 320, -.12, YEL, NAVY], drama: ['โถ่...', 236, 330, -.06, '#CFE2FF', '#22406F'], fire: ['ลุย!', 226, 310, -.16, YEL, '#C93F24'], glare: ['หึ...', 236, 330, -.08, CREAM, NAVY] };
export function front(g, m, age, t) {
  if (m === 'drama') for (let i = 0; i < 12; i++) { const u = (t * .09 + rnd(i)) % 1, x = rnd(i + 20) * 1084 + 60 * Math.sin(t * .8 + i), y = -40 + u * 740; if (Math.abs(x - 542) < 190 && y > 120) continue; g.save(); g.globalAlpha = ss(age / .8); g.translate(x, y); g.rotate(t * .7 + i * 2); el(g, 0, 0, 12, 6.5, '#FFD9A0'); g.restore(); }
  const w = WORD[m]; if (!w || age < .06) return; const k = back((age - .06) / .22), out = 1 - ss((age - 1.7) / .3); if (out <= 0) return;
  g.save(); g.globalAlpha = out; g.translate(w[1], w[2]); g.rotate(w[3] + (m === 'shock' ? .02 * Math.sin(t * 60) * (1 - clamp(age / .6)) : 0)); g.scale(k, k); g.font = `600 ${m === 'shock' ? 96 : 84}px Mitr, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.lineWidth = 20; g.strokeStyle = w[5]; g.strokeText(w[0], 0, 0); g.fillStyle = w[4]; g.fillText(w[0], 0, 0); g.restore();
}
// ---------- camera: cuts in on a reaction, creeps in on drama, snaps back on the punchline ----------
export function camera(m, age) { const z = { shock: 1.2, flat: 1.3, glare: 1 + .16 * ss(age / 1.6), drama: 1 + .14 * ss(age / 2.4), fire: 1.1, yay: 1.14 - .14 * ss(age / .18) }[m] || 1; return [z, m === 'shock' ? 13 * Math.sin(age * 75) * Math.exp(-age * 8) : 0]; }
// body squash on every change of pose: down, up, settle
export const squash = age => age > .9 ? 0 : .09 * Math.exp(-age * 7) * Math.cos(age * 24);

// ---------- the face. Origin = middle of the face; eyes at (+-43, -32), mouth at (0, 33) ----------
export function faceMid(g, o) {
  INK = (o.pal && o.pal.ink) || '#2A2430'; // dark brown in the soft-outline style
  const m = o.mood, age = o.age, t = o.time, [lx, ly] = o.look || [0, 0], bk = o.blink || 0, op = clamp(o.mouth || 0), sh = m === 'shock', k = back(age / .2);
  // forehead goes blue and lined with the shock
  if (sh || m === 'flat') { const a = clamp(age / .1) * (sh ? .55 : .28); g.save(); g.globalAlpha = a; for (let i = 0; i < 6; i++) ln(g, [[-52 + i * 21, -132 + Math.abs(i - 2.5) * 6], [-52 + i * 21, -100 + 8 * rnd(i)]], 5, '#3F6FB6'); g.restore(); }
  const blush = { yay: .75, thumb: .6, drama: .55, kind: .5 }[m] || .28; for (const s of [-1, 1]) { g.globalAlpha = blush; el(g, s * 83, 18, 21, 12, '#F07F55'); if (blush > .5) { g.globalAlpha = .8; for (const d of [-8, 0, 8]) ln(g, [[s * 83 + d + 2, 13], [s * 83 + d - 2, 23]], 3, '#D95F3C'); } g.globalAlpha = 1; }
  // eyes and glasses (the glasses jump on a shock)
  const gy = sh ? -12 * Math.exp(-age * 2) * k : 0; g.save(); g.translate(0, gy); g.rotate(sh ? .07 * Math.exp(-age * 1.5) : 0);
  for (const s of [-1, 1]) { const x = s * 43, y = -32, wink = m === 'thumb' && s > 0;
    if (m === 'glare') { el(g, x, y, 40, 42, '#F6FBFF'); g.save(); g.beginPath(); g.ellipse(x, y, 40, 42, 0, 0, TAU); g.clip(); const u = ((age * .7) % 1.6) * 150 - 90; g.fillStyle = '#BBD5F3'; g.beginPath(); g.moveTo(x + u, y - 50); g.lineTo(x + u + 22, y - 50); g.lineTo(x + u - 16, y + 50); g.lineTo(x + u - 38, y + 50); g.fill(); g.restore(); }
    else if (sh) { el(g, x, y, 37, 40, '#fff'); el(g, x, y, 5.5, 6.5, INK); }
    else if (m === 'flat') { const c = age > 1.15 && age < 1.35; el(g, x, y + 2, 27, c ? 3 : 15, '#FFFDF6'); if (!c) el(g, x, y + 6, 8, 9, INK); ln(g, [[x - 29, y - 9 + (c ? 12 : 0)], [x + 29, y - 9 + (c ? 12 : 0)]], 8); }
    else if (m === 'yay') { el(g, x, y, 34, 38, '#fff'); el(g, x, y + 1, 28, 33, NAVY); star4(g, x - 3, y - 5, 21 + 3 * Math.sin(t * 9 + s), YEL, .1 * Math.sin(t * 4)); el(g, x + 12, y + 17, 5, 5, '#fff'); el(g, x - 14, y + 15, 3, 3, '#fff'); }
    else if (m === 'drama' || m === 'kind') { const w = 2 * Math.sin(t * 9 + s); el(g, x, y, 33, 37, '#fff'); el(g, x + lx * 4, y + 2, 25, 30, NAVY); el(g, x + lx * 4, y + 17, 17, 11, '#4E7FC4'); el(g, x - 7 + w, y - 11, 10, 12, '#fff'); el(g, x + 10 - w, y + 9, 6, 6.5, '#fff'); }
    else if (wink || bk > .75 || (m !== 'fire' && m !== 'thumb' && o.eyes === 'happy')) { const d = wink || o.eyes === 'happy' ? -26 : 14; cv(g, [x - 22, y + 7], [x, y + 7 + d * 1.3], [x + 22, y + 7], 9); }
    else { const q = 1 - bk * .9, big = m === 'fire' ? .9 : 1; el(g, x, y, 28 * big, 36 * q * big, '#FFFDF6'); const px = x - s * 3 + lx * 10, py = y + 3 + ly * 12 * q; el(g, px, py, 13, 21 * q, INK); if (q > .5) { el(g, px + 4, py - 8, 5, 5.5, '#fff'); if (m === 'fire') star4(g, px, py + 4, 11 + 3 * Math.sin(t * 20), '#FF8A3D'); } }
    g.lineWidth = 12; g.strokeStyle = INK; g.beginPath(); g.ellipse(x, y, 41, 43, 0, 0, TAU); g.stroke(); ln(g, [[s * 85, y - 2], [s * 106 - lx * 5, y - 8]], 12); }
  g.restore();
  // brows: they act more than anything else
  const br = (o.brows || 0) * 11, B = { shock: [44, 0], flat: [-2, 0], yay: [20, .05], drama: [10, -.42], kind: [6, -.3], fire: [-8, .42], glare: [-2, .3] }[m] || [br, 0];
  for (const s of [-1, 1]) { g.save(); g.translate(s * 43, -89 - B[0] * (sh ? k : 1) + (s > 0 && (m === 'ask' || m === 'think') ? -14 : 0)); g.rotate(-s * B[1]); // inner ends up = sad, down = fierce
     m === 'flat' || m === 'fire' || m === 'glare' ? ln(g, [[-19, 0], [19, 0]], 13) : cv(g, [-19, 5], [0, -13], [19, 5], 12); g.restore(); }
  // mouth
  const R = '#6A2B2A', T = '#F2705B', D = (w, h, y = 24) => { g.beginPath(); g.moveTo(-w, y + 2); g.quadraticCurveTo(0, y + 8, w, y + 2); g.bezierCurveTo(w * 1.02, y + h * .7, w * .55, y + h, 0, y + h); g.bezierCurveTo(-w * .55, y + h, -w * 1.02, y + h * .7, -w, y + 2); g.fillStyle = R; g.fill(); g.save(); g.clip(); if (h > 26) bx(g, -w * .72, y - 4, w * 1.44, 14, 5, '#FFFDF6'); el(g, 0, y + h + 2, w * .72, h * .4, T); g.restore(); };
  if (sh) { const h = 50 * k; bx(g, -21, 22, 42, h, 20, R); el(g, 0, 22 + h - 8, 14, 10 * k, T); }
  else if (op > .07) D(34 * (1 + (o.wide || 0) * .2), 14 + op * 52);
  else if (m === 'yay') D(40, 50); else if (m === 'thumb') D(32, 26);
  else if (m === 'flat') ln(g, [[-15, 38], [15, 38]], 8, R);
  else if (m === 'drama') { g.beginPath(); for (let i = 0; i <= 20; i++) g.lineTo(-24 + i * 2.4, 42 - 9 * Math.sin(i / 20 * Math.PI) + 2.6 * Math.sin(i * 1.3 + t * 16)); g.lineWidth = 8; g.lineJoin = g.lineCap = 'round'; g.strokeStyle = R; g.stroke(); }
  else if (m === 'glare' || m === 'fire') cv(g, [-20, 40], [10, 46], [26, 26], 8, R); else if (m === 'think' || o.hmm > .5) cv(g, [-14, 42], [4, 44], [20, 32], 8, R); else cv(g, [-28, 30], [0, 58], [28, 30], 8, R);
  // marks that ride on the head
  if (m === 'drama') for (const s of [-1, 1]) { const a = ss((age - .35) / .5), l = 74 * a; if (a > 0) { bx(g, s * 52 - 9, 10, 18, l, 9, '#8CC4F2'); bx(g, s * 52 - 3, 14, 5, Math.max(0, l - 12), 2.5, '#DDF1FF'); const u = (t * 1.3 + (s > 0 ? .5 : 0)) % 1; if (a > .9) el(g, s * (52 + 3 * u), 84 + u * 50, 8 * (1 - u * .5), 10 * (1 - u * .4), '#8CC4F2'); } }
  if (m === 'flat' || m === 'think') { const a = clamp((age - .3) / .2), y = -112 + 34 * ss((age - .5) / 1.6); if (a) { g.save(); g.globalAlpha = a; g.translate(112, y); g.fillStyle = '#8CC4F2'; g.beginPath(); g.moveTo(0, -24); g.bezierCurveTo(6, -8, 15, -2, 15, 9); g.arc(0, 9, 15, 0, Math.PI); g.bezierCurveTo(-15, -2, -6, -8, 0, -24); g.fill(); el(g, -5, 10, 3.5, 6, '#E6F5FF', .3); g.restore(); } }
  if (m === 'flat') for (let i = 0; i < 3; i++) if (age > .45 + i * .28) el(g, -172 + i * 24, -60, 7, 7, NAVY);
  if (m === 'ask' || m === 'think') for (const [x, y, s, d, r] of [[-150, -70, 64, 0, -.25], [-176, 6, 44, .14, -.4]]) { const q = back((age - .1 - d) / .25) * clamp((age - .1 - d) * 99); if (q > 0) { g.save(); g.translate(x, y + 5 * Math.sin(t * 4 + x)); g.rotate(r); g.scale(q, q); g.font = `400 ${s}px "Lilita One", sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = NAVY; g.fillText('?', 0, 0); g.restore(); } }
  if (m === 'yay') for (const [x, y, r, d] of [[-150, -120, 26, 0], [150, -40, 22, .1], [-168, 0, 16, .2], [172, 50, 15, .05]]) star4(g, x, y, r * back((age - d) / .25) * (.75 + .25 * Math.sin(t * 8 + x)), '#FFFFFF', .2);
  if (m === 'thumb') star4(g, 24, 30, 24 * Math.sin(clamp((age - .25) / .5) * Math.PI), '#fff', age * 2);
  if (m === 'glare') star4(g, 78, -62, 34 * Math.sin(clamp((age - .45) / .6) * Math.PI), '#fff', age * 1.4);
  if (m === 'listen') for (let i = 0; i < 3; i++) { const u = (t * .9 + i / 3) % 1; g.save(); g.globalAlpha = Math.sin(u * Math.PI); g.beginPath(); g.arc(-128 - 46 * (1 - u), -20, 16 + 24 * (1 - u), -.8, .8); g.lineWidth = 7; g.lineCap = 'round'; g.strokeStyle = '#4E7FC4'; g.stroke(); g.restore(); }
}
