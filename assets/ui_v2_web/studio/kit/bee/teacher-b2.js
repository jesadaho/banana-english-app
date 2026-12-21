// Teacher B from the front, drawn after the user's picture (banana-stories-trio01/ref/app-front-target.webp): smooth head without a bottle neck, sleeves that grow out of the collar, big eyes that fill the glasses.
import { HANDS as FINGERS } from './fingers.js'; // .n = 4 or 5 fingers, thumb included
// Same paths and colours as the approved drawing; 4 units = 1 pixel of the group picture. Only the arms, hands and moving face parts are new.
const TAU = Math.PI * 2, clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k, ss = k => { k = clamp(k); return k * k * (3 - 2 * k); }, back = k => { k = clamp(k) - 1; return 1 + k * k * (3.4 * k + 2.4); };
const LINE = '#4A2C1C', LW = 12.5, TH = 12, FR = '#241C18', SK = '#FFDA32', SK2 = '#FCC728', SK3 = '#FFEA80', SHIRT = '#1594EC', SHIRT2 = '#0F82D6', P = d => new Path2D(d), rnd = i => { const v = Math.sin(i * 127.1 + 11.7) * 43758.5453; return v - Math.floor(v); };
const MX = 645, mirror = p => { const q = new Path2D(); q.addPath(p, new DOMMatrix([-1, 0, 0, 1, MX * 2, 0])); return q; }; // MX = the middle of the body
const D = {
  body: P('M404,394 C398,470 330,540 284,650 C236,770 220,960 212,1200 L200,2600 L1090,2600 L1074,1200 C1068,1010 1052,850 1004,700 C958,560 850,440 818,326 C690,290 520,310 404,394 Z'),
  bodyS: P('M760,300 C800,460 950,610 972,840 C984,980 978,1120 970,1500 L1300,1500 L1300,260 Z'), hi1: P('M444,488 C392,560 342,640 320,730'), hi2: P('M306,800 L304,824'),
  stem: P('M404,394 C390,330 368,268 350,212 C342,184 352,164 376,146 C460,88 570,58 690,58 C768,58 796,82 800,118 L818,326 C690,306 530,322 404,394 Z'), stemS: P('M720,40 L900,40 L900,360 L736,360 C744,240 742,140 720,40 Z'), stemH: P('M404,186 C480,136 580,108 686,104'),
  shirt: P('M206,1200 L648,1472 L1084,1200 L1118,1271 C1130,1380 1090,1440 1070,1536 C1090,1640 1100,1740 1110,1817 L1150,2600 L140,2600 L176,1817 C190,1720 206,1620 220,1540 C200,1440 160,1380 172,1271 Z'),
  shirtS: P('M1010,1300 L1300,1300 L1300,2660 L1066,2660 C1060,2000 1040,1600 1010,1300 Z'), sideL: P('M220,1540 C206,1620 190,1720 176,1817 L140,2600'), sideR: P('M1070,1540 C1084,1620 1100,1720 1112,1817 L1150,2600'),
  neck: P('M206,1200 L648,1472 L1084,1200'), placket: P('M648,1472 C622,1488 620,1508 620,1540 L622,2600'), strap: P('M960,1380 C880,1500 700,1660 478,1818 L160,2040'),
  collar: P('M206,1200 C190,1212 168,1256 174,1276 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428 C580,1436 610,1456 648,1472 Z'), collarLine: P('M648,1472 L222,1204 Q206,1194 198,1212 C184,1240 170,1262 178,1280 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428') };
const pen = (g, w, c) => { g.lineWidth = w; g.strokeStyle = c; }, fill = (g, p, c) => { g.fillStyle = c; g.fill(p); }, line = (g, p, w = LW, c = LINE) => { pen(g, w, c); g.stroke(p); };
const part = (g, p, c, inner) => { fill(g, p, c); if (inner) { g.save(); g.clip(p); inner(); g.restore(); } line(g, p); };
const el = (g, x, y, a, b, c, r = 0) => { g.fillStyle = c; g.beginPath(); g.ellipse(x, y, Math.max(0, a), Math.max(0, b), r, 0, TAU); g.fill(); };
const cv = (g, a, q, b, w, c) => { g.beginPath(); g.moveTo(...a); g.quadraticCurveTo(...q, ...b); pen(g, w, c); g.stroke(); };
const star4 = (g, x, y, r, c, a = 0) => { if (r <= 0) return; g.save(); g.translate(x, y); g.rotate(a); g.fillStyle = c; g.beginPath(); g.moveTo(0, -r); for (let i = 0; i < 4; i++) { g.rotate(Math.PI / 2); g.quadraticCurveTo(0, 0, 0, -r); } g.fill(); g.restore(); };
const flower = (g, x, y, r, a = 0) => { g.save(); g.translate(x, y); g.rotate(a); for (let i = 0; i < 5; i++) { g.save(); g.rotate(i * TAU / 5); el(g, 0, -r * .62, r * .36, r * .40, '#FFFFFF'); g.restore(); } el(g, 0, 0, r * .44, r * .44, '#FFFFFF'); el(g, 0, 0, r * .29, r * .29, '#FFC51C'); g.restore(); };

// ---------- arms: a two-bone tube and a hand share one outline; then the sleeve goes on top ----------
const UP = 296, FO = 236, AW = 176; // upper arm, forearm, width
// hand shapes in hand space: origin = wrist, -y = away from the arm, +x = the thumb's side
const cap = (x0, y0, x1, y1, w) => ({ x0, y0, x1, y1, w }), HANDS = {
  mitt: { blobs: [cap(0, -40, 0, -78, 190)], thumb: [cap(70, -20, 84, -78, 74)], lines: [[[40, -6], [62, -40], [56, -82]]] },
  open: { blobs: [cap(0, -52, 0, -70, 192)], fingers: [cap(-70, -104, -118, -196, 66), cap(-26, -126, -44, -246, 68), cap(24, -126, 36, -244, 68), cap(68, -96, 112, -188, 64)], thumb: [cap(66, -32, 160, -70, 70)], lines: [] },
  // a thumb that leans out from a fist whose curled fingers show on the other side; a pointing finger at the edge of the fist, with lower knuckles and the thumb folded across the front. (One finger rising from the middle of a fist would read as a rude sign.)
  up: { blobs: [cap(-34, -66, 14, -66, 186)], fingers: [cap(20, -130, 82, -130, 50), cap(20, -86, 94, -86, 50), cap(20, -42, 92, -42, 50), cap(20, 0, 78, 0, 46)], thumb: [cap(-44, -110, -78, -226, 98)], lines: [[[34, -108], [76, -107], [118, -109]], [[38, -64], [80, -63], [122, -64]], [[34, -21], [76, -20], [114, -21]], [[34, -108], [14, -62], [32, -10]]] },
  point: { blobs: [cap(-24, -58, 22, -58, 184)], fingers: [cap(-84, -96, -88, -124, 50), cap(-40, -110, -42, -146, 54), cap(10, -112, 10, -154, 56), cap(66, -100, 80, -296, 72)], lines: [[[104, -36], [40, -84], [-36, -62]], [[-36, -62], [-58, -38], [-24, -24]], [[-64, -146], [-62, -118], [-66, -92]], [[-16, -160], [-14, -128], [-18, -98]], [[38, -158], [40, -126], [34, -98]]] } };
const HANDS4 = { mitt: HANDS.mitt,
  open: { ...HANDS.open, fingers: [cap(-62, -104, -108, -196, 78), cap(-2, -126, -8, -248, 80), cap(58, -100, 100, -194, 76)] },
  up: { ...HANDS.up, fingers: [cap(20, -124, 88, -124, 62), cap(20, -68, 98, -68, 62), cap(20, -12, 86, -12, 60)], lines: [[[34, -96], [80, -95], [124, -97]], [[34, -40], [80, -39], [124, -40]], [[34, -96], [12, -66], [34, -40]]] },
  point: { ...HANDS.point, fingers: [cap(-72, -98, -76, -132, 66), cap(-8, -112, -8, -152, 68), cap(62, -100, 78, -296, 80)], lines: [[[104, -36], [40, -84], [-36, -62]], [[-36, -62], [-58, -38], [-24, -24]], [[-42, -156], [-38, -124], [-44, -92]], [[30, -160], [34, -126], [26, -94]]] } };
// a hanging arm stands away from the body: the upper arm goes out, the forearm comes back down
const openUp = ([a0, a1, a2 = 0]) => { const h = 1 - ss((a0 - .2) / .4); return [a0 + .23 * h, a1 - .16 * h, a2]; };
function arm(g, sx, sy, s, A, th) { const [a0, a1, a2] = openUp(A); const u = a0 * s, f = u + a1 * s, E = [sx + Math.sin(u) * UP, sy + Math.cos(u) * UP], Wr = [E[0] + Math.sin(f) * FO, E[1] + Math.cos(f) * FO], HS = FINGERS.n === 4 ? HANDS4 : HANDS, H = HS[th] || HS.mitt, up = th === 'up', bone = new Path2D(), k = .46;
  bone.moveTo(sx, sy); bone.lineTo(lerp(E[0], sx, k), lerp(E[1], sy, k)); bone.quadraticCurveTo(E[0], E[1], lerp(E[0], Wr[0], k), lerp(E[1], Wr[1], k)); bone.lineTo(...Wr);
  // a thumbs-up always points at the sky; the other hands follow the forearm
  const ang = up ? (a0 * .06) * s : Math.PI - (f + a2 * s) , hand = fn => { g.save(); g.translate(...Wr); g.rotate(ang); g.scale(s > 0 ? -1.12 : 1.12, 1.12); fn(); g.restore(); }, all = [...H.blobs, ...(H.fingers || []), ...(H.thumb || [])], draw = (q, w, c, dx = 0, dy = 0) => { g.beginPath(); g.moveTo(q.x0 + dx, q.y0 + dy); g.lineTo(q.x1 + dx + .01, q.y1 + dy); pen(g, w, c); g.stroke(); };
  g.lineCap = g.lineJoin = 'round'; line(g, bone, AW + LW); hand(() => all.forEach(q => draw(q, q.w + LW, LINE)));
  line(g, bone, AW - LW, SK2); hand(() => all.forEach(q => draw(q, q.w - LW, SK2)));                              // shade first, then the lit part, shifted up and left
  g.save(); g.translate(-13, -10); line(g, bone, AW - LW - 34, SK); g.restore(); const lx = s > 0 ? 8 : -8; g.save(); hand(() => all.forEach(q => draw(q, q.w - LW - 22, SK, Math.cos(ang) * lx, -6))); g.restore();
  hand(() => H.lines.forEach(([a, q, b]) => cv(g, a, q, b, TH, LINE)));
}
// the sleeve grows out of the shirt: its line starts under the collar and ends at the armpit, with no seam between
function sleeve(g, sx, sy, s, A) { const u = openUp(A)[0] * s, d = [Math.sin(u), Math.cos(u)], n = [d[1] * s, -d[0] * s], W = (a, o) => [sx + d[0] * a + n[0] * o, sy + d[1] * a + n[1] * o], X = x => MX + s * (x - MX), Q = [X(1116), 1284], Pit = [X(1070), 1544], c1 = W(60, 134), c2 = W(150, 146), hO = W(246, 124), hO2 = W(254, 104), hI = W(244, -104), m = W(150, -84), S = new Path2D();
  S.moveTo(...Q); S.bezierCurveTo(...c1, ...c2, ...hO); S.quadraticCurveTo(...W(256, 120), ...hO2); S.lineTo(...hI); const rest = Math.cos(u) > .7; rest ? S.lineTo(...W(246, -104)) : S.quadraticCurveTo(...m, ...Pit);
  const F = new Path2D(S); if (rest) F.lineTo(...Pit); F.lineTo(X(1000), 1500); F.lineTo(X(1000), 1330); F.closePath(); fill(g, F, SHIRT); g.save(); g.clip(F); flower(g, ...W(106, 4), 102, u + .25 * s); g.restore(); line(g, S); if (rest) { line(g, P(`M${Pit[0]},${Pit[1]} L${hI[0]},${hI[1]}`), LW); } }

// ---------- face ----------
const G1 = [MX - 178, 851, 153, 153], G2 = [MX + 178, 851, 153, 153], IN = '#5E2A22', TG = '#FA6A61';
const SMILE = P('M-136,14 C-138,-8 -118,-14 -94,-8 C-34,8 34,8 94,-8 C118,-14 138,-8 136,14 C126,112 76,178 0,178 C-76,178 -126,112 -136,14 Z'), GRIN = P('M-168,8 C-170,-18 -148,-26 -120,-20 C-44,2 44,2 120,-20 C148,-26 170,-18 168,8 C158,140 96,222 0,222 C-96,222 -158,140 -168,8 Z');
const at = (p, sx, sy) => { const q = new Path2D(); q.addPath(p, new DOMMatrix().translate(MX, 1034).scale(sx, sy)); return q; };
export function face(g, o) { const m = o.mood, age = o.age ?? 9, t = o.time || 0, [lx, ly] = o.look || [0, 0], bk = o.blink || 0, op = clamp(o.mouth || 0), sh = m === 'shock', k = back(age / .2), joy = m === 'yay' || (o.eyes === 'happy' && m !== 'thumb' && m !== 'fire');
  if (sh || m === 'flat') { g.save(); g.globalAlpha = clamp(age / .1) * (sh ? .55 : .28); g.translate(10, -70); for (let i = 0; i < 6; i++) { g.beginPath(); g.moveTo(430 + i * 62, 560 - i * 8); g.lineTo(430 + i * 62, 620 - i * 8 + 28 * rnd(i)); pen(g, 16, '#3F6FB6'); g.stroke(); } g.restore(); }
  const bl = { yay: .85, thumb: .7, kind: .7, drama: .6 }[m] || .55; g.globalAlpha = bl; el(g, MX - 252, 1042, 57, 36, '#FF9A2E'); el(g, MX + 252, 1042, 57, 36, '#FF9A2E'); g.globalAlpha = 1;
  g.save(); if (sh) g.translate(0, -42 * Math.exp(-age * 2) * k);
  for (const [x, y, rx0, ry0, dx, dy, s] of [[MX - 158, 855, 110, 122, 24, 4, -1], [MX + 158, 855, 110, 122, -24, 4, 1]]) { const big = sh ? 1.06 : 1, rx = rx0 * big, ry = ry0 * big, wink = m === 'thumb' && s > 0;
    if (m === 'glare') continue;
    if (joy || wink) { cv(g, [x - 76, y + 28], [x, y - 112], [x + 76, y + 28], 34, '#33201A'); continue; }
    const lid = Math.max(bk, m === 'flat' ? (age > 1.15 && age < 1.35 ? 1 : .46) : m === 'fire' ? .2 : m === 'think' ? .1 : 0); if (lid > .9) { cv(g, [x - 78, y + 8], [x, y + 74], [x + 78, y + 8], 30, '#33201A'); continue; }
    g.save(); g.translate(x, y); const E = new Path2D(); E.ellipse(0, 0, rx, ry, 0, 0, TAU); fill(g, E, '#FFFFFF'); g.save(); g.clip(E); g.globalAlpha = .3; g.fillStyle = '#E6D3DA'; g.beginPath(); g.moveTo(-200, -240); g.lineTo(200, -240); g.lineTo(200, -ry * .62); g.quadraticCurveTo(0, -ry * .86, -200, -ry * .62); g.fill(); g.globalAlpha = 1;
    const pr = sh ? .5 : m === 'wonder' ? 1.26 : m === 'drama' || m === 'kind' ? 1.08 : 1, px = dx * (sh ? .4 : 1) + lx * 30, py = dy + ly * 38 + (m === 'flat' ? 16 : 0) - (m === 'drama' ? 12 : 0); el(g, px, py, 49 * pr, 69 * pr, '#241C18'); el(g, px - 9 * pr, py - 27 * pr, 19 * pr, 20 * pr, '#FFFFFF');
    if (m === 'wonder') { const z = 3 * Math.sin(t * 7 + s); el(g, px, py + 44, 38, 26, '#6B4A33'); el(g, px + 22 + z, py + 34, 12, 13, '#FFFFFF'); el(g, px - 20 - z, py + 50, 7, 8, '#FFFFFF'); }
    if (m === 'fire') star4(g, px, py + 10, 40 + 9 * Math.sin(t * 20), '#FF8A3D'); if (m === 'drama') { const z = 5 * Math.sin(t * 13 + s); el(g, px - 14 + z, py + 34, 14, 16, 'rgba(255,255,255,.9)'); el(g, 0, ry + 4, rx, 34, '#B9DFF8'); }
    if (lid > .02) { const Y = -ry + ry * 2 * lid, q = m === 'fire' ? 26 : 0; g.fillStyle = '#FBC220'; g.beginPath(); g.moveTo(-200, -300); g.lineTo(200, -300); g.lineTo(200, Y - s * q * 2); g.quadraticCurveTo(0, Y + 14, -200, Y + s * q * 2); g.fill(); cv(g, [-160, Y + s * q * 1.6], [0, Y + 12], [160, Y - s * q * 1.6], 20, '#33201A'); }
    g.restore(); g.restore(); }
  if (m === 'glare') for (const [x, y, a, b] of [G1, G2]) { g.save(); g.beginPath(); g.ellipse(x, y, a, b, 0, 0, TAU); g.clip(); g.fillStyle = '#F6FBFF'; g.fillRect(x - 200, y - 200, 400, 400); const u = ((age * .7) % 1.6) * 560 - 330; g.fillStyle = '#B4D0F2'; g.beginPath(); g.moveTo(x + u, y - 200); g.lineTo(x + u + 90, y - 200); g.lineTo(x + u - 60, y + 200); g.lineTo(x + u - 150, y + 200); g.fill(); g.restore(); }
  pen(g, 35, FR); for (const [x, y, a, b] of [G1, G2]) { g.beginPath(); g.ellipse(x, y, a, b, 0, 0, TAU); g.stroke(); } g.lineCap = 'butt'; cv(g, [MX - 42, 838], [MX, 826], [MX + 42, 838], 50, FR); g.lineCap = 'round';
  g.globalAlpha = .42; for (const [x, y, a, b] of [G1, G2]) { g.beginPath(); g.ellipse(x, y, a + 2, b + 2, 0, Math.PI * 1.21, Math.PI * 1.39); pen(g, 11, '#FFFFFF'); g.stroke(); } g.globalAlpha = 1; g.restore();
  // brows [lift left, lift right, slant: + = fierce]
  const B = { yay: [20, 20, 0], thumb: [6, 26, 0], flat: [-26, -18, .06], shock: [58, 58, 0], drama: [4, 4, -.36], kind: [8, 8, -.16], fire: [-34, -30, .34], glare: [-24, -20, .26], think: [-4, 44, 0], ask: [4, 40, 0], worry: [16, 16, -.30], relief: [34, 34, -.16], glad: [34, 34, 0] }[m] || [(o.brows || 0) * 26, (o.brows || 0) * 26, 0], flatB = ['flat', 'fire', 'glare'].includes(m);
  for (const [x, y, a, q, b, i] of [[MX - 168, 598, [-62, 24], [-14, -48], [64, 0], 0], [MX + 168, 598, [62, 24], [14, -48], [-64, 0], 1]]) { g.save(); g.translate(x, y - B[i] * (sh ? k : 1)); g.rotate((i ? -1 : 1) * B[2] + 0); flatB ? cv(g, [-60, 0], [0, -10], [60, 0], 37, FR) : cv(g, a, q, b, 37, FR); g.restore(); }
  // mouth
  const open = (p, sx, sy, teeth) => { const q = at(p, sx * (1 + (o.wide || 0) * .12), sy); part(g, q, IN, () => { if (teeth) { g.fillStyle = '#FFFDF8'; g.beginPath(); g.moveTo(MX - 200, 944); g.lineTo(MX + 200, 944); g.lineTo(MX + 200, 1044); g.quadraticCurveTo(MX, 1100, MX - 200, 1044); g.fill(); } el(g, MX, 1034 + (p === GRIN ? 216 : 176) * sy, 122, 30 + 50 * sy, TG); }); };
  if (sh) { const q = new Path2D(); q.ellipse(MX, 1116, 72 * Math.min(1, k), 92 * k, 0, 0, TAU); part(g, q, IN, () => el(g, MX, 1206, 60, 46, TG)); }
  else if (o.ooh) { const q = new Path2D(); q.ellipse(MX, 1092, 46, 34 + 34 * o.ooh, 0, 0, TAU); part(g, q, IN, () => {}); }
  else if (op >= .07) m === 'drama' ? open(SMILE, .72, .4 + op * .6) : open(SMILE, .96, .26 + op * .86); else if (m === 'yay') open(GRIN, 1, 1, 1); else if (m === 'thumb') open(SMILE, 1, .9);
  else if (m === 'flat') cv(g, [MX - 66, 1092], [MX, 1092], [MX + 66, 1088], 24, LINE);
  else if (m === 'drama') { g.beginPath(); for (let i = 0; i <= 24; i++) { const u = i / 24; g.lineTo(MX - 85 + u * 170, 1122 - 40 * Math.sin(u * Math.PI) + 7 * Math.sin(i * 1.15 + t * 16)); } pen(g, 28, LINE); g.stroke(); }
  else if (m === 'glare' || m === 'fire') { cv(g, [MX - 100, 1076], [MX + 36, 1152], [MX + 116, 1040], 24, LINE); cv(g, [MX + 98, 1028], [MX + 126, 1026], [MX + 140, 1050], 18, LINE); } else if (m === 'think' || o.hmm > .5) cv(g, [MX - 70, 1090], [MX + 14, 1116], [MX + 74, 1070], 24, LINE);
  else { g.beginPath(); g.moveTo(MX - 102, 1058); g.bezierCurveTo(MX - 62, 1120, MX + 62, 1120, MX + 102, 1058); pen(g, 23, LINE); g.stroke(); }
  // marks that ride on the head
  if (m === 'drama') for (const [x, y, d] of [[MX - 178, 985, 0], [MX + 178, 985, .5]]) { const a = ss((age - .35) / .5), l = 300 * a; if (a > 0) { g.fillStyle = '#8CC4F2'; g.beginPath(); g.roundRect(x - 34, y, 68, l, 34); g.fill(); g.fillStyle = '#DDF1FF'; g.beginPath(); g.roundRect(x - 16, y + 14, 18, Math.max(0, l - 44), 9); g.fill(); const u = (t * 1.3 + d) % 1; if (a > .9) el(g, x, y + 320 + u * 160, 28 * (1 - u * .5), 34 * (1 - u * .4), '#8CC4F2'); } }
  if (m === 'flat' || m === 'think') { const a = clamp((age - .3) / .2), y = 560 + 110 * ss((age - .5) / 1.6); if (a) { g.save(); g.globalAlpha = a; g.translate(1120, y - 90); const q = P('M0,-88 C22,-30 54,-8 54,32 A54,54 0 0 1 -54,32 C-54,-8 -22,-30 0,-88 Z'); part(g, q, '#8CC4F2'); el(g, -18, 36, 12, 20, '#E6F5FF', .3); g.restore(); } }
  if (0) for (const [x, y, r, d] of [[10, 620, 88, 0], [1230, 760, 74, .1], [-20, 1010, 54, .2], [1290, 1060, 52, .05]]) star4(g, x, y, r * back((age - d) / .25) * (.75 + .25 * Math.sin(t * 8 + x)), '#FFFFFF', .2);
  if (m === 'thumb') star4(g, MX + 280, 1030, 84 * Math.sin(clamp((age - .25) / .5) * Math.PI), '#fff', age * 2); if (m === 'glare') star4(g, 960, 740, 120 * Math.sin(clamp((age - .45) / .6) * Math.PI), '#fff', age * 1.4);
  if (m === 'listen') for (let i = 0; i < 3; i++) { const u = (t * .9 + i / 3) % 1; g.save(); g.globalAlpha = Math.sin(u * Math.PI); g.beginPath(); g.arc(20 - 130 * (1 - u), 900, 56 + 80 * (1 - u), -.8, .8); pen(g, 24, '#4E7FC4'); g.stroke(); g.restore(); }
}

// x = the middle of the body on screen, top = where the stem's highest point sits at rest, k = screen pixels per unit
export function teacherB2F(g, t, o, x, top, k) { const [lx, ly] = o.look || [0, 0]; g.save(); g.lineCap = g.lineJoin = 'round'; g.translate(x + (o.hipX || 0) * .8, top + (o.crouch || 0)); g.scale(k, k); g.translate(-MX, -58);
  const tilt = (o.bend || 0) * .8 + (o.headTilt || 0) * .30; g.translate(MX, 2300); g.rotate(tilt); g.translate(-MX, -2300);
  const hL = o.handL || 'mitt', hR = o.handR || 'mitt', A = a => [a[0], a[1], a[2] || 0];
  const wv = o.mood === 'wave' ? a => [a[0], a[1] - .30 * clamp(a[1]), a[2]] : a => a, aL = A(o.armL || [.2, .12, 0]), aR = wv(A(o.armR || [.2, .12, 0])), SX = 205, SY = 1400; arm(g, SX, SY, -1, aL, hL); arm(g, MX * 2 - SX, SY, 1, aR, hR);
  part(g, D.body, SK, () => { fill(g, D.bodyS, SK2); line(g, D.hi1, 30, SK3); line(g, D.hi2, 28, SK3); });
  g.save(); g.translate(610, 340); g.rotate((o.stem || 0) * .35); g.translate(-610, -340); part(g, D.stem, '#8B4F24', () => { fill(g, D.stemS, '#7A4219'); line(g, D.stemH, 24, '#A8683A'); }); g.restore();
  fill(g, D.shirt, SHIRT); g.save(); g.clip(D.shirt); fill(g, D.shirtS, SHIRT2); flower(g, 415, 1640, 120, 0); flower(g, 921, 1726, 120, .1); flower(g, 800, 2160, 116, .3); flower(g, 250, 2180, 116, 0); line(g, D.placket, TH); for (const y of [1552, 1782, 2012]) { el(g, 668, y, 37, 37, LINE); el(g, 668, y, 27, 27, '#FFFFFF'); }
  g.lineCap = 'butt'; line(g, D.strap, 124); line(g, D.strap, 90, '#8B4F24'); g.lineCap = 'round'; g.restore(); line(g, D.sideL); line(g, D.sideR);
  sleeve(g, SX, SY, -1, aL); sleeve(g, MX * 2 - SX, SY, 1, aR);
  for (const s of [1, -1]) { g.save(); g.translate(MX + 2, 0); g.scale(s, 1); g.translate(-MX - 2, 0); fill(g, D.collar, SHIRT); line(g, D.collarLine); g.restore(); }
  const place = () => { g.translate(MX + lx * 16, 900 + ly * 12 + (o.nod || 0) * 2.4); g.rotate((o.headTilt || 0) * .12); g.translate(-MX, -900); };
  g.save(); place(); g.beginPath(); const up = o.mood === 'shock' ? -42 * Math.exp(-(o.age ?? 9) * 2) : 0; for (const s of [-1, 1]) { g.moveTo(MX + s * 318, 846 + up); g.lineTo(MX + s * 424, 868 + up); } pen(g, 40, FR); g.stroke(); g.restore(); // the glasses' arms, hooked just over the edge of the head
  g.save(); place(); face(g, { ...o, time: t }); g.restore(); g.restore(); }

// ---------- the whole figure, for films: same head, shirt and arms, plus legs, shoes and the bag ----------
// x, gy = the point on the ground between the feet; k = size (1 = about 730 px tall). Poses: crouch, bend, headTilt, hipX, dx, armL / armR, footL / footR [dx, dy, turn], as in the older puppets.
const FS = 3.78, FLOOR = 2820, HIP = 2160, mir = p => { const q = new Path2D(); q.addPath(p, new DOMMatrix([-1, 0, 0, 1, MX * 2, 0])); return q; };
const FB = {
  body: P('M404,394 C398,470 330,540 284,650 C236,770 220,960 212,1200 L214,1400 L646,1540 L1072,1400 L1074,1200 C1068,1010 1052,850 1004,700 C958,560 850,440 818,326 C690,290 520,310 404,394 Z'),
  shirt: P('M206,1200 L648,1472 L1084,1200 L1118,1271 C1130,1380 1090,1440 1070,1536 C1086,1640 1096,1740 1104,1817 L1126,2150 C960,2186 800,2186 668,2176 L646,2128 L624,2176 C480,2186 330,2186 162,2150 L182,1817 C192,1720 206,1620 220,1540 C200,1440 160,1380 172,1271 Z'),
  line: P('M220,1540 C206,1620 192,1720 182,1817 L162,2150 C330,2186 480,2186 624,2176 L646,2128 L668,2176 C800,2186 960,2186 1126,2150 L1104,1817 C1096,1720 1084,1620 1070,1540'), placket: P('M648,1472 C622,1488 620,1508 620,1540 L624,2176'), strap: P('M960,1380 C880,1500 700,1660 478,1818 L330,1920'),
  shoe: P('M258,2488 C262,2570 250,2600 214,2638 C182,2672 168,2708 168,2756 L168,2778 Q170,2820 212,2820 L576,2820 Q618,2820 618,2778 L612,2640 C608,2580 606,2540 606,2488 C500,2464 360,2464 258,2488 Z'), sole: P('M100,2752 L700,2752 L700,2900 L100,2900 Z'), soleL: P('M168,2752 L618,2752'), shoeS: P('M520,2440 C540,2560 530,2660 536,2760 L700,2760 L700,2440 Z'), lace: P('M316,2584 L440,2576 M324,2622 L452,2614'),
  bag: P('M44,1900 Q46,1872 78,1872 L372,1884 Q404,1886 402,1916 L386,2256 Q384,2290 350,2288 L58,2270 Q26,2268 28,2234 Z'), flap: P('M44,1900 Q46,1872 78,1872 L372,1884 Q404,1886 402,1916 L396,2062 Q392,2090 362,2088 L66,2076 Q34,2072 36,2044 Z'), clasp: P('M184,2040 Q186,2024 202,2024 L240,2026 Q256,2028 255,2044 L250,2128 Q248,2144 232,2143 L196,2140 Q180,2138 181,2122 Z') };
const lateFace = a => a[0] > 1.25 || a[0] + a[1] > 2.2, lateShirt = a => !lateFace(a) && a[1] < -.9, SXL = 205, SYL = 1400;
const tf = o => { const tilt = (o.bend || 0) * .8 + (o.headTilt || 0) * .30, c = Math.cos(tilt), s = Math.sin(tilt), X = (o.hipX || 0) * FS, Y = (o.crouch || 0) * FS; return { tilt, X, Y, at: (x, y) => [MX + X + (x - MX) * c - (y - HIP) * s, HIP + Y + (x - MX) * s + (y - HIP) * c] }; };
// where a hand is on screen: K = 'L' (left side of the picture) or 'R'
export function handAtB(o, x, gy, k, K) { const s = K === 'L' ? -1 : 1, [a0, a1] = openUp(o['arm' + K]), u = a0 * s, f = u + a1 * s, r = FO + 120, p = tf(o).at((s < 0 ? SXL : MX * 2 - SXL) + Math.sin(u) * UP + Math.sin(f) * r, SYL + Math.cos(u) * UP + Math.cos(f) * r), q = k / FS; return [x + ((o.dx || 0) * FS + p[0] - MX) * q, gy + (p[1] - FLOOR) * q]; }
export function teacherFull(g, t, o, x, gy, k) { const q = k / FS, T = tf(o), hL = o.handL || 'mitt', hR = o.handR || 'mitt', aL = o.armL, aR = o.armR, XR = MX * 2 - SXL; g.save(); g.lineCap = g.lineJoin = 'round'; g.translate(x + (o.dx || 0) * k, gy); g.scale(q, q); g.translate(-MX, -FLOOR);
  if (!o.noShadow) el(g, MX, FLOOR - 4, 600, 52, 'rgba(60,30,40,.20)');
  // legs: from the hem to each ankle, wherever the foot is
  const limb = [], parts = [], foot = {}; for (const s of [-1, 1]) { const F = s < 0 ? o.footL : o.footR, [dx, dy, r] = F || [0, 0, 0], ax = MX + s * 217, ay = 2500, rot = r * s * .6, c = Math.cos(rot), n = Math.sin(rot), A = (px, py) => [ax + dx * FS + s * Math.abs(r) * 130 + (px - ax) * c - (py - ay) * n, ay + dy * FS + (px - ax) * n + (py - ay) * c]; foot[s] = { ax, ay, dx: dx * FS + s * Math.abs(r) * 130, dy: dy * FS, rot };
    const hO = T.at(MX + s * 412, HIP - 60), hI = T.at(MX + s * 34, HIP + 84), kO = A(MX + s * 372, 2625), kI = A(MX + s * 56, 2625), b = Math.max(0, T.Y - dy * FS) * .55, p = new Path2D(); p.moveTo(...hO); p.quadraticCurveTo((hO[0] + kO[0]) / 2 + s * (16 + b), (hO[1] + kO[1]) / 2, ...kO); p.lineTo(...kI); p.quadraticCurveTo((hI[0] + kI[0]) / 2 + s * 10, (hI[1] + kI[1]) / 2, ...hI); p.lineTo(...T.at(MX - s * 30, HIP + 84)); p.lineTo(...T.at(MX - s * 30, HIP - 60)); p.closePath(); parts.push(p); limb.push([s, hO, hI, kO, kI]); }
  for (const p of parts) line(g, p, LW * 2); for (const p of parts) fill(g, p, SK); g.save(); { const U = new Path2D(); parts.forEach(p => U.addPath(p)); g.clip(U); } g.save(); g.translate(T.X, T.Y); g.translate(MX, HIP); g.rotate(T.tilt); g.translate(-MX, -HIP);  g.restore(); for (const s of [-1, 1]) { const f = foot[s]; g.fillStyle = SK2; g.fillRect(f.ax + f.dx + 70, HIP, 200, 700); } g.restore();
  // tan shorts, bare knees, white socks with two yellow bands (the user's own picture: ref/teacher-b-shorts.png)
  const mixP = (a, b, u) => [a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u], quad = (a, b, c, d, sag = 0) => { const p = new Path2D(); p.moveTo(...a); p.lineTo(...b); p.quadraticCurveTo((b[0] + c[0]) / 2, (b[1] + c[1]) / 2 + sag, ...c); p.lineTo(...d); p.closePath(); return p; };
  for (const [s, hO, hI, kO, kI] of limb) { const O = (u, w = 0) => { const q = mixP(hO, kO, u); return [q[0] + s * w, q[1]]; }, I = (u, w = 0) => { const q = mixP(hI, kI, u); return [q[0] - s * w, q[1]]; };
    part(g, quad(O(.74, 10), O(1, 6), I(1, 6), I(.69, 10), 10), '#FFFFFF', () => { for (const u of [.79, .87]) { const a = O(u, 40), b = I(u - .03, 40), p = new Path2D(); p.moveTo(...a); p.lineTo(...b); line(g, p, 26, '#FFC62B'); } const p = quad(s > 0 ? O(.6, 40) : I(.6, 40), s > 0 ? O(1.1, 40) : I(1.1, 40), s > 0 ? O(1.1, -60) : I(1.1, -60), s > 0 ? O(.6, -60) : I(.6, -60)); fill(g, p, 'rgba(120,110,150,.18)'); }); }
  for (const [s, hO, hI, kO, kI] of limb) { const h1 = mixP(hO, kO, .47), h2 = mixP(hI, kI, .36), top = [(hI[0] * 3 - hO[0]) / 2, hO[1]]; h1[0] += s * 34; h2[0] -= s * 8; const p = new Path2D(); p.moveTo(hO[0] + s * 10, hO[1]); p.lineTo(...h1); p.quadraticCurveTo((h1[0] + h2[0]) / 2, (h1[1] + h2[1]) / 2 + 22, ...h2); p.lineTo(hI[0] - s * 44, hI[1]); p.lineTo(hI[0] - s * 44, hO[1]); p.closePath(); part(g, p, '#C99F68', () => { const x = s > 0 ? h1[0] : h2[0]; g.fillStyle = '#B18650'; g.fillRect(x - 120, hO[1] - 40, 220, 700); const q = new Path2D(); q.moveTo(h1[0] + s * 20, h1[1] - 30); q.quadraticCurveTo((h1[0] + h2[0]) / 2, (h1[1] + h2[1]) / 2 - 8, h2[0] - s * 20, h2[1] - 30); line(g, q, 9, '#8F6A3C'); }); }
  for (const s of [-1, 1]) { const f = foot[s], c = p => s < 0 ? p : mir(p); g.save(); g.translate(f.ax + f.dx, f.ay + f.dy); g.rotate(f.rot); g.translate(-f.ax, -f.ay); g.translate(0, FLOOR * .24); g.scale(1, .76); part(g, c(FB.shoe), '#FFFFFF', () => { if (s < 0) fill(g, FB.shoeS, '#E6E5F0'); else { g.save(); g.translate(500, 0); fill(g, FB.shoeS, '#E6E5F0'); g.restore(); } line(g, c(P('M236,2760 L300,2640 M322,2760 L386,2640')), 36, '#FFC62B'); fill(g, FB.sole, '#D9DAE4'); line(g, c(FB.soleL), 13); }); line(g, c(FB.lace), 13); g.restore(); }
  // everything above the hem leans and sinks together
  g.translate(T.X, T.Y); g.translate(MX, HIP); g.rotate(T.tilt); g.translate(-MX, -HIP);
  const armL = () => arm(g, SXL, SYL, -1, aL, hL), armR = () => arm(g, XR, SYL, 1, aR, hR), slL = () => sleeve(g, SXL, SYL, -1, aL), slR = () => sleeve(g, XR, SYL, 1, aR), collar = s => { g.save(); g.translate(MX + 2, 0); g.scale(s, 1); g.translate(-MX - 2, 0); fill(g, D.collar, SHIRT); line(g, D.collarLine); g.restore(); };
  if (!lateFace(aL) && !lateShirt(aL)) armL(); if (!lateFace(aR) && !lateShirt(aR)) armR();
  part(g, FB.body, SK, () => { fill(g, D.bodyS, SK2); line(g, D.hi1, 30, SK3); line(g, D.hi2, 28, SK3); });
  g.save(); g.translate(610, 340); g.rotate((o.stem || 0) * .35 + (o.hair || 0) * .4); g.translate(-610, -340); part(g, D.stem, '#8B4F24', () => { fill(g, D.stemS, '#7A4219'); line(g, D.stemH, 24, '#A8683A'); }); g.restore();
  fill(g, FB.shirt, SHIRT); g.save(); g.clip(FB.shirt); fill(g, D.shirtS, SHIRT2); flower(g, 415, 1640, 120, 0); flower(g, 921, 1726, 120, .1); flower(g, 500, 2030, 106, .3); flower(g, 930, 2070, 100, -.1); line(g, FB.placket, TH); for (const y of [1552, 1782, 2012]) { el(g, 668, y, 37, 37, LINE); el(g, 668, y, 27, 27, '#FFFFFF'); }
  g.lineCap = 'butt'; line(g, FB.strap, 124); line(g, FB.strap, 90, '#8B4F24'); g.lineCap = 'round'; g.restore(); line(g, FB.line);
  if (lateShirt(aL)) armL(); if (lateShirt(aR)) armR(); if (!lateFace(aL)) slL(); if (!lateFace(aR)) slR(); collar(1); collar(-1);
  const [lx, ly] = o.look || [0, 0], place = () => { g.translate(MX + lx * 16, 900 + ly * 12 + (o.nod || 0) * 2.4); g.rotate((o.headTilt || 0) * .12); g.translate(-MX, -900); };
  g.save(); place(); g.beginPath(); const up = o.mood === 'shock' ? -42 * Math.exp(-(o.age ?? 9) * 2) : 0; for (const s of [-1, 1]) { g.moveTo(MX + s * 318, 846 + up); g.lineTo(MX + s * 424, 868 + up); } pen(g, 40, FR); g.stroke(); g.restore();
  g.save(); place(); face(g, { ...o, time: t }); g.restore();
  if (lateFace(aL)) { armL(); slL(); collar(1); } if (lateFace(aR)) { armR(); slR(); collar(-1); }
  g.save(); g.translate(372, 1900); g.rotate((o.bag || 0) - T.tilt * .6); g.translate(-372, -1900); part(g, FB.bag, '#7A4219', () => { g.fillStyle = '#69370F'; g.fillRect(300, 1800, 160, 600); }); part(g, FB.flap, '#A5642B', () => { line(g, P('M76,1904 L360,1916'), 16, '#C07E42'); }); part(g, FB.clasp, '#C98A45'); g.restore();
  g.restore(); }
