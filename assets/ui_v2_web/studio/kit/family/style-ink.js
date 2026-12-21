// (copy for the dance test: adds o.legB / o.legF leg offsets)
// BANANA STORIES house style ("Banana Flat"), matched to the user's own group image (assets/ref-group.webp):
// no outlines; flat fills with one soft shade on the far side; rounded-rectangle heads in 3/4 view with the ear on the far side;
// two plain white round eyes set close together near the front, big dark pupils; thick short brows; small D-shaped mouth;
// tube arms, mitten hands, straight trousers, big rounded shoes; chunky hair blobs. Characters face +x (dir 1) or -x (dir -1).
import { lerp, TAU } from './engine/stick.js';
import TR from './traced.js';
import { ink, softClip } from './ink.js';

export const P = {
  sky: '#5BBEFC', skyL: '#A6DDFD', cloud: '#E6F5FF', leaf: '#8BC148', leafD: '#6EAD3A', trunk: '#945F4A',
  wall: '#FED9CF', wallD: '#F4C6BA', win: '#6FB4EE', winL: '#A9D6F8', frame: '#FFFFFF', door: '#6FA8D8', doorD: '#4F86BC',
  ground: '#D9C3CE', groundL: '#E6D4DD', groundD: '#C7AFBD', shadow: 'rgba(120,80,110,.22)',
  skin: '#FDB880', skinD: '#F39E64', ink: '#2F2626', mouth: '#8E2F3A', tongue: '#F27C7C', white: '#FFFFFF',
  bHair: '#5B3E36', bHairD: '#46332D', tee: '#FFF5F1', teeD: '#F1DFDC', pants: '#524A55', pantsD: '#443D47', shoe: '#FFF4F0', shoeD: '#E7D8DC',
  pack: '#7A4E33', strap: '#613E2A', book: '#F29A12', bookD: '#D07E06', page: '#FFF0CF',
  mHair: '#4E372D', mHairD: '#3D2D26', cardi: '#88B6F8', cardiD: '#6F9CE6', top: '#FFF5F1', shorts: '#3A6394', shortsD: '#2F527B', sock: '#FFF4F0', mShoe: '#665753', star: '#FFCD08', starD: '#F0B400',
  coffee: '#C9853E', cup: '#FFFFFF', yel: '#FFD23F', cream: '#FFF1C9', navy: '#2D3A66',
};

// ---------- primitives ----------
// optional line-art mode (test): set globalThis.OUTLINE = true; characters then get a dark warm outline on every shape
let OL = 0; const OLC = '#3A2A26', OLW = 1.05;
const fill = (g, c) => { g.fillStyle = c; g.fill(); if (OL && !/rgba/.test(c)) { g.lineWidth = OLW; g.strokeStyle = OLC; g.lineJoin = 'round'; g.stroke(); } };
const noOL = (f) => { const k = OL; OL = 0; f(); OL = k; };  // details that stay line-free: pupils, brows, tongue, beads
const olOn = () => { OL = globalThis.OUTLINE ? 1 : 0; }, olOff = () => { OL = 0; };
export const rr = (g, x, y, w, h, r) => { g.beginPath(); g.roundRect(x, y, w, h, r); };
export const elp = (g, x, y, rx, ry, c, rot = 0) => { g.beginPath(); g.ellipse(x, y, rx, ry, rot, 0, TAU); fill(g, c); };
export function smooth(g, pts, c) { // closed curve through the midpoints: soft blobs
  const n = pts.length, m = i => [(pts[i % n][0] + pts[(i + 1) % n][0]) / 2, (pts[i % n][1] + pts[(i + 1) % n][1]) / 2];
  g.beginPath(); const s = m(0); g.moveTo(s[0], s[1]);
  for (let i = 1; i <= n; i++) { const p = pts[i % n], q = m(i); g.quadraticCurveTo(p[0], p[1], q[0], q[1]); }
  g.closePath(); if (c) fill(g, c);
}
export function spline(g, pts, c, k = 1) { // closed Catmull-Rom through every point: locks keep their tips but stay soft
  const n = pts.length, Q = i => pts[(i + n) % n]; g.beginPath(); g.moveTo(pts[0][0], pts[0][1]);
  for (let i = 0; i < n; i++) { const p0 = Q(i - 1), p1 = Q(i), p2 = Q(i + 1), p3 = Q(i + 2);
    g.bezierCurveTo(p1[0] + (p2[0] - p0[0]) / 6 * k, p1[1] + (p2[1] - p0[1]) / 6 * k, p2[0] - (p3[0] - p1[0]) / 6 * k, p2[1] - (p3[1] - p1[1]) / 6 * k, p2[0], p2[1]); }
  g.closePath(); if (c) fill(g, c);
}
export function line(g, pts, w, c) { if (OL && w > 2) { OL = 0; line(g, pts, w + OLW * 2, OLC); OL = 1; } g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.lineWidth = w; g.strokeStyle = c; g.lineCap = 'round'; g.lineJoin = 'round'; g.stroke(); }
export function starPath(g, x, y, r, rot = -Math.PI / 2, inner = .5) { g.beginPath(); for (let i = 0; i < 10; i++) { const a = rot + i * Math.PI / 5, q = i % 2 ? r * inner : r; g[i ? 'lineTo' : 'moveTo'](x + Math.cos(a) * q, y + Math.sin(a) * q); } g.closePath(); }
export function sparkle(g, x, y, r, c = P.white) { g.beginPath(); g.moveTo(x, y - r); g.quadraticCurveTo(x, y, x + r, y); g.quadraticCurveTo(x, y, x, y + r); g.quadraticCurveTo(x, y, x - r, y); g.quadraticCurveTo(x, y, x, y - r); fill(g, c); }

// a tube arm: shoulder (sx,sy); a1 = upper-arm angle from straight down (+ = towards the front), a2 = forearm bend (+ = up/forward); returns the hand
function arm(g, sx, sy, a1, a2, o) {
  const L1 = o.L1 || 12, L2 = o.L2 || 11, w = o.w || 6.6;
  const ex = sx + Math.sin(a1) * L1, ey = sy + Math.cos(a1) * L1, b = a1 + a2, hx = ex + Math.sin(b) * L2, hy = ey + Math.cos(b) * L2;
  line(g, [[sx, sy], [ex, ey], [hx, hy]], w, o.skin);
  if (o.sleeve) { const k = o.sleeveLen ?? .55; // fraction of the whole arm covered by the sleeve
    const pts = k <= .5 ? [[sx, sy], [lerp(sx, ex, k * 2), lerp(sy, ey, k * 2)]] : [[sx, sy], [ex, ey], [lerp(ex, hx, (k - .5) * 2), lerp(ey, hy, (k - .5) * 2)]];
    line(g, pts, w + 2.2, o.sleeve); }
  elp(g, hx, hy, 3.5, 3.9, o.skin, b);
  if (o.thumb) line(g, [[hx + .6, hy - .5], [hx + 1, hy - 4.6]], 2.4, o.skin);
  return [hx, hy];
}

// ---------- the face (3/4 view, front = +x) ----------
// o: look [x,y] (-1..1), eyes 'open'|'happy'|'half'|'wide'|'shut', brows (raise -1..1), browTilt (+ = cocky/angry front brow down),
//    mouth 0..1 (open amount), smile 'smile'|'grin'|'smug'|'o'|'flat'
function face(g, t, o, F) {
  const lx = (o.look || [0, 0])[0], ly = (o.look || [0, 0])[1];
  const blink = !o.noBlink && ((t + (o.blinkOff || 0)) % 3.7) < .12, eyes = blink ? 'shut' : (o.eyes || 'open');
  const E = [[F.ex0, F.r0], [F.ex1, F.r1]];
  for (const [x, r0] of E) {
    const r = eyes === 'wide' ? r0 * 1.12 : r0, y = F.ey;
    if (eyes === 'happy' || eyes === 'shut') { line(g, eyes === 'happy' ? [[x - r * .8, y + .8], [x, y - r * .55], [x + r * .8, y + .8]] : [[x - r * .8, y + .4], [x, y + r * .4], [x + r * .8, y + .4]], 1.5, P.ink); continue; }
    g.save(); g.beginPath(); g.arc(x, y, r, 0, TAU); fill(g, P.white); g.clip();
    const px = x + .9 + lx * r * .42, py = y + ly * r * .4;
    elp(g, px, py, r * .56, r * .6, P.ink); elp(g, px + r * .2, py - r * .24, r * .16, r * .16, P.white);
    if (o.sparkly) { g.fillStyle = P.white; g.beginPath(); g.arc(px - r * .18, py + r * .18, r * .1, 0, TAU); g.fill(); }
    if (eyes === 'half') { g.fillStyle = F.skin; g.fillRect(x - r - 1, y - r - 1, r * 2 + 2, r * .95 + 1); }
    g.restore();
  }
  const br = o.brows || 0, tilt = o.browTilt || 0;
  for (const [x, r] of E) { const y = F.ey - r - 2.2 - br * 1.2, d = x === F.ex1 ? 1 : -.4; line(g, [[x - 2.2, y - tilt * d * .7], [x + 2.2, y + tilt * d * .7 - .5]], 1.9, F.brow); }
  const mx = F.mx, my = F.my, m = o.mouth || 0, sm = o.smile || 'smile';
  if (m > .05 || sm === 'grin' || sm === 'o') {
    const w = sm === 'o' ? 1.8 : 3.2 + m * .6, h = sm === 'o' ? 2 + m : sm === 'grin' ? 2.7 + m * 1.2 : 1 + m * 2.8;
    g.beginPath(); if (sm === 'o') g.ellipse(mx, my + 1, w, h, 0, 0, TAU); else { g.moveTo(mx - w, my); g.lineTo(mx + w, my - .5); g.quadraticCurveTo(mx + w * .9, my + h * 1.5, mx, my + h * 1.4); g.quadraticCurveTo(mx - w * .9, my + h * 1.2, mx - w, my); }
    fill(g, P.mouth); g.save(); g.clip(); elp(g, mx + .3, my + h * 1.45, w * .62, h * .62, P.tongue); g.restore();
  } else if (sm === 'smug') line(g, [[mx - 2.8, my + .9], [mx + .8, my + 1.2], [mx + 3, my - .8]], 1.35, P.ink);
  else if (sm === 'flat') line(g, [[mx - 2, my + .8], [mx + 2.2, my + .6]], 1.35, P.ink);
  else { g.beginPath(); g.moveTo(mx - 2.8, my); g.quadraticCurveTo(mx, my + 2.6, mx + 2.8, my - .3); g.lineWidth = 1.35; g.strokeStyle = P.ink; g.lineCap = 'round'; g.stroke(); }
}

// the head: a rounded-rectangle face (front = +x), ear on the far side; hair is drawn by the caller around it
function headShape(g, sk) { smooth(g, [[-12, -91], [0, -93.5], [11.5, -91.5], [14.5, -83], [15, -73.5], [12.5, -65.5], [2, -64], [-9, -65], [-12.5, -71], [-13, -82]], sk); }

const clampU = v => Math.max(-1, Math.min(1, v));
// ---------- the traced head ----------
// T (traced.js): head + hair outlines, brows (outlines), eyes/pupils/mouth (centre + radii), all in local units, facing +x.
// The outlines are drawn as soft splines; the eyes, pupils and mouth are drawn live so the puppet can blink, look, emote and talk.
export function shape(g, pts, c, seam = .45) { spline(g, pts, c, 1); if (OL) return; g.lineWidth = seam; g.strokeStyle = c; g.lineJoin = 'round'; g.stroke(); }
export function tracedHead(g, t, o, T, c) {
  ink(g, () => { for (const [col, pts] of T.back || []) shape(g, pts, col); });
  ink(g, () => shape(g, T.head, c.skin));
  if (T.layers) { for (const [col, pts] of T.layers) pts.length > 30 ? ink(g, () => shape(g, pts, col)) : shape(g, pts, col); }
  else ink(g, () => { if (c.clipY) { g.save(); g.beginPath(); g.rect(-60, -140, 120, 140 + c.clipY); softClip(g); shape(g, T.hair, c.hair); g.restore(); } else shape(g, T.hair, c.hair); });
  const lx = (o.look || [0, 0])[0], ly = (o.look || [0, 0])[1];
  const blink = !o.noBlink && ((t + (o.blinkOff || 0)) % 3.7) < .12, eyes = blink ? 'shut' : (o.eyes || 'open');
  // brows: the traced strokes, raised / tilted per expression (front brow = the one nearer +x)
  const br = o.brows || 0, tilt = o.browTilt || 0, B = T.brows.slice();
  if (c.extraBrow && B.length === 1) { const dx = T.eyes[0][0] - T.eyes[1][0]; B.unshift(B[0].map(([x, y]) => [x + dx, y + 1.2])); }
  B.forEach((pts, k) => { const cx = pts.reduce((a, p) => a + p[0], 0) / pts.length, cy = pts.reduce((a, p) => a + p[1], 0) / pts.length, front = k === B.length - 1;
    g.save(); g.translate(cx, cy - br * .8); g.rotate((front ? 1 : -.5) * tilt * .22); g.translate(-cx, -cy); noOL(() => shape(g, pts, c.brow, .3)); g.restore(); });
  // eyes: wide ovals almost touching (as in the reference); the pupil stays inside the white and slides with the look
  const dxE = T.eyes.length > 1 ? Math.abs(T.eyes[1][0] - T.eyes[0][0]) : 0;
  T.eyes.forEach(([x, y, , ry0], k) => {
    const w = eyes === 'tiny' ? 1.14 : eyes === 'wide' ? 1.08 : 1, ry = ry0 * w, rx = Math.min(ry0 * .74, dxE / 2 - .25) * (k ? 1 : .94) * w;
    if (eyes === 'dream') { const R = 1.16, a = rx * R, b = ry * R; noOL(() => { elp(g, x, y, a, b, '#FFFAF5'); elp(g, x + .1, y + .2, a * .84, b * .86, '#2C2B58'); elp(g, x + .1, y + b * .42, a * .56, b * .34, '#6E86DA'); }); g.fillStyle = '#FFD75A'; const q = a * (.62 + .07 * Math.sin(t * 9 + k)); g.beginPath(); for (let i = 0; i < 8; i++) { const u = i * Math.PI / 4 + .2, z = i % 2 ? q * .36 : q; g.lineTo(x + Math.cos(u) * z, y - .4 + Math.sin(u) * z * 1.15); } g.closePath(); g.fill(); noOL(() => { elp(g, x + a * .36, y - b * .46, 1, 1.1, '#fff'); elp(g, x - a * .34, y + b * .4, .5, .55, '#fff'); }); g.beginPath(); g.ellipse(x, y, a, b, 0, 0, TAU); g.lineWidth = .62; g.strokeStyle = '#2B2420'; g.stroke(); return; }
    if (eyes === 'happy' || eyes === 'shut') { g.beginPath(); if (eyes === 'happy') { g.moveTo(x - rx, y + 1.2); g.quadraticCurveTo(x, y - 3.6, x + rx, y + 1.2); } else { g.moveTo(x - rx, y + .5); g.quadraticCurveTo(x, y + 2.4, x + rx, y + .5); }
      g.lineWidth = 1.35; g.strokeStyle = P.ink; g.lineCap = 'round'; g.stroke(); return; }
    g.save(); g.beginPath(); g.ellipse(x, y, rx, ry, 0, 0, TAU); fill(g, '#FFFAF5'); g.clip();
    const pr = eyes === 'tiny' ? .42 : eyes === 'wide' ? .78 : 1, prx = rx * .5 * pr, pry = ry * .66 * pr;
    const px = x + clampU(lx * .85 + .2) * (rx - prx - .3), py = y + .3 + clampU(ly) * (ry - pry - .4);
    noOL(() => elp(g, px, py, prx, pry, '#2B2327')); noOL(() => elp(g, px + prx * .38, py - pry * .42, .62, .72, P.white)); // the glint of the house style
    if (o.sparkly) { elp(g, px + prx * .3, py - pry * .4, .6, .6, P.white); elp(g, px - prx * .25, py + pry * .35, .32, .32, P.white); }
    if (eyes === 'half') { g.fillStyle = c.skin; g.fillRect(x - rx - 1, y - ry - 1, rx * 2 + 2, ry * .95 + 1); line(g, [[x - rx, y - .1], [x + rx, y - .1]], .9, c.brow); }
    g.restore(); g.beginPath(); g.ellipse(x, y, rx, ry, 0, 0, TAU); g.lineWidth = .62; g.strokeStyle = '#2B2420'; g.stroke();
  });
  // mouth at the traced spot: a small smile, or a small rounded D when talking
  if (o.blush) { g.save(); g.globalAlpha *= o.blush; T.eyes.forEach(([x, y, , r], k) => { const bx = x + (k ? -1.6 : 1.6) * (T.eyes[0][0] > T.eyes[1][0] ? 1 : -1), by = y + r + 1.9; noOL(() => elp(g, bx, by, 3.1, 1.7, 'rgba(244,110,96,.55)')); g.lineWidth = .42; g.lineCap = 'round'; g.strokeStyle = 'rgba(206,70,60,.8)'; for (let i = -1; i < 2; i++) { g.beginPath(); g.moveTo(bx + i * 1.4 + .35, by - .75); g.lineTo(bx + i * 1.4 - .35, by + .75); g.stroke(); } }); g.restore(); }
  const [mx, my0, mw] = T.mouth, my = my0 - .6, m = o.mouth || 0, sm = o.smile || 'smile', lip = '#7A3530';
  if (m > .05 || sm === 'grin' || sm === 'o') {
    const w = sm === 'o' ? 1.5 : Math.min(3, mw * .85) + m * .4, h = sm === 'o' ? 1.8 + m * .8 : sm === 'grin' ? 2.4 + m * 1 : .9 + m * 2.3;
    g.beginPath(); if (sm === 'o') g.ellipse(mx, my + 1, w, h, 0, 0, TAU); else { g.moveTo(mx - w, my); g.quadraticCurveTo(mx, my - .5, mx + w, my - .2); g.quadraticCurveTo(mx + w * .95, my + h * 1.25, mx + .1, my + h * 1.2); g.quadraticCurveTo(mx - w * .95, my + h * 1.15, mx - w, my); }
    fill(g, P.mouth); g.save(); g.clip(); noOL(() => elp(g, mx + .2, my + h * 1.3, w * .6, h * .55, P.tongue)); g.restore();
  } else { g.beginPath();
    if (sm === 'smug') { g.moveTo(mx - 2.2, my + .9); g.quadraticCurveTo(mx + .4, my + 1.7, mx + 2.6, my - .4); }
    else if (sm === 'hold') { const q = o.quiver || 0; for (let i = 0; i <= 12; i++) { const u = i / 12 * 2 - 1; g.lineTo(mx + u * 3, my + .9 - q * 1.5 * u * u + .34 * Math.sin(i * 1.7 + t * 34) * (1 - Math.abs(u) * .5)); } }
    else if (sm === 'flat') { g.moveTo(mx - 1.8, my + .8); g.lineTo(mx + 1.9, my + .6); }
    else { g.moveTo(mx - 2.4, my); g.quadraticCurveTo(mx, my + 2.1, mx + 2.4, my - .2); }
    g.lineWidth = 1.25; g.strokeStyle = lip; g.lineCap = 'round'; g.stroke(); }
}

// a visible neck, as in the reference: the head sits NECK units above the collar; KN keeps the overall height
const NECK = 2, KN = 100 / (100 + NECK);

// ---------- Bogie ----------
export function bogie(g, t, o) {
  olOn();
  const s = o.h / 100 * KN; g.save(); g.translate(o.x, o.y); g.scale(s * (o.dir || 1), s);
  elp(g, 0, 0, 19, 2.6, P.shadow);
  const bob = o.bob || 0;
  // trousers + shoes (far leg first)
  const lB = o.legB || [0, 0], lF = o.legF || [0, 0];
  g.save(); g.translate(lB[0], -lB[1]); g.beginPath(); g.moveTo(-10.5, -38); g.lineTo(-1, -38); g.lineTo(-2.5, -5); g.lineTo(-12.5, -5); g.closePath(); fill(g, P.pantsD); smooth(g, [[-15.5, 0], [-15.5, -5.5], [-11, -8], [-3, -7.5], [.5, -3], [0, 0]], P.shoeD); g.restore();
  g.save(); g.translate(lF[0], -lF[1]); g.beginPath(); g.moveTo(-1.5, -38); g.lineTo(10.5, -38); g.lineTo(12, -5); g.lineTo(1.5, -5); g.closePath(); fill(g, P.pants); smooth(g, [[-.5, 0], [-.5, -5.5], [4, -8.2], [12, -7.8], [16.5, -3], [16, 0]], P.shoe); rr(g, -.2, -1.4, 16.4, 1.4, .7); fill(g, P.shoeD); g.restore();
  g.translate(0, bob); g.rotate(o.tilt || 0);
  const ar = { skin: P.skin, sleeve: P.tee, sleeveLen: .3 };
  // far arm, backpack
  const aB = o.armB || [-.08, .05];
  if (!o.cross) arm(g, -9.5, -60, aB[0], aB[1], { ...ar, skin: P.skinD, sleeve: P.teeD });
  rr(g, -16.5, -60, 7, 21, 3.5); fill(g, P.pack);
  // tee
  smooth(g, [[-12, -65], [12.5, -65], [15.5, -61], [15.5, -54], [12, -52.5], [11.5, -36], [-11, -36], [-11.5, -52.5], [-15, -54], [-15, -61]], P.tee); rr(g, -11, -55, 4.5, 19, [0, 0, 0, 2]); fill(g, P.teeD);
  line(g, [[-7.5, -63.5], [-9.5, -46]], 3.2, P.strap);
  rr(g, -3, -65 - NECK - 4, 8, NECK + 6, 2.5); fill(g, P.skinD);
  // near arm (+ book)
  const aF = o.armF || [.05, -.75];
  if (o.cross) { line(g, [[-9.5, -59], [-10.5, -49], [8, -49.5]], 6.6, P.skinD); line(g, [[-9.5, -59], [-10.2, -54]], 8.8, P.teeD);
    line(g, [[10.5, -59], [12, -48], [-6, -46.5]], 6.6, P.skin); line(g, [[10.5, -59], [11.5, -53]], 8.8, P.tee); elp(g, -6.5, -46.5, 3.5, 3.9, P.skin); }
  else { const hF = arm(g, 10.5, -60, aF[0], aF[1], { ...ar, thumb: o.thumb });
    if (o.book !== false) { g.save(); g.translate(hF[0] - 3, hF[1] - 7); g.rotate(-.18); rr(g, -6.5, -8, 13, 16, 1.4); fill(g, P.book); rr(g, 5, -7.4, 1.8, 14.8, .8); fill(g, P.page); rr(g, -6.5, -8, 2.2, 16, 1); fill(g, P.bookD); g.restore(); elp(g, hF[0], hF[1], 3.5, 3.9, P.skin); } }
  // head: traced from the reference (tools/trace.py → traced.js)
  g.translate(0, -NECK); g.translate(0, -64); g.rotate(o.headTilt || 0); g.translate(0, 64);
  tracedHead(g, t, o, TR.bogie, { skin: P.skin, hair: P.bHair, brow: P.bHairD });
  g.restore();
  olOff();
}

// ---------- Minnie ----------
export function minnie(g, t, o) {
  olOn();
  const s = o.h / 100 * KN; g.save(); g.translate(o.x, o.y); g.scale(s * (o.dir || 1), s);
  elp(g, 0, 0, 17, 2.4, P.shadow);
  const wk = o.walking ? Math.sin((o.walk || 0) * TAU) : 0, bob = (o.bob || 0) - (o.walking ? Math.abs(wk) * 1.2 : 0);
  // legs: far then near (skin, socks, shoes)
  for (const [lx, far, sg] of [[-5.5, true, 1], [4, false, -1]]) { const sw = wk * sg * 2.4, lift = Math.max(0, wk * sg) * 2.4;
    const lo = (far ? o.legB : o.legF) || [0, 0];
    g.save(); g.translate(sw + lo[0], -lift - lo[1]); rr(g, lx - 3.6, -30, 7.4, 24, 2.4); fill(g, far ? P.skinD : P.skin); rr(g, lx - 4, -13, 8.2, 8, 1.5); fill(g, far ? '#EDE0E2' : P.sock); smooth(g, [[lx - 5, 0], [lx - 5, -4.5], [lx - 1, -6.3], [lx + 5, -6], [lx + 8, -2.4], [lx + 7.6, 0]], P.mShoe); g.restore(); }
  g.translate(0, bob); g.rotate(o.tilt || 0);
  // long hair behind
  rr(g, -16.5, -64 - NECK - 3, 37, 27 + NECK, [0, 0, 5, 5]); fill(g, P.mHair);
  const aB = o.armB || [-.06, .05];
  arm(g, -8.5, -60, aB[0], aB[1], { skin: P.skinD, sleeve: P.cardiD, sleeveLen: .75, w: 6 });
  // shorts with a belt, white top, open cardigan
  g.beginPath(); g.moveTo(-11, -45); g.lineTo(11, -45); g.lineTo(13.5, -29); g.lineTo(-13.5, -29); g.closePath(); fill(g, P.shorts); rr(g, -11, -45, 22, 3, 1); fill(g, P.shortsD); g.beginPath(); g.moveTo(-.6, -33); g.lineTo(.6, -33); g.lineTo(1.2, -29); g.lineTo(-1.2, -29); g.closePath(); fill(g, P.shortsD);
  rr(g, -9.5, -64, 19, 21, [5, 5, 1, 1]); fill(g, P.top);
  smooth(g, [[-11.5, -64], [-4, -64], [-4.5, -50], [-5, -37], [-13.5, -37.5], [-13.3, -56]], P.cardiD);
  smooth(g, [[11.5, -64], [5.5, -64], [6, -50], [6.5, -37], [14, -37.5], [13.5, -56]], P.cardi);
  noOL(() => { for (let i = -3; i <= 3; i++) elp(g, 1 + i * 1.3, -61 + Math.abs(i) * .35, .7, .7, P.white); });
  rr(g, -2.6, -65 - NECK - 4, 7.6, NECK + 6, 2.5); fill(g, P.skinD);
  const aF = o.armF || [.12, 2.45];
  const hF = arm(g, 9.5, -60, aF[0], aF[1], { skin: P.skin, sleeve: P.cardi, sleeveLen: .75, w: 6 });
  if (o.cup !== false) { g.save(); g.translate(hF[0] + 1.5, hF[1] - 3); line(g, [[1.4, -10], [3.4, -15.5]], 1.3, '#E9B56E');
    g.beginPath(); g.moveTo(-4.4, -9); g.lineTo(4.4, -9); g.lineTo(3.6, 6); g.lineTo(-3.6, 6); g.closePath(); fill(g, 'rgba(255,255,255,.85)');
    g.beginPath(); g.moveTo(-4, -5); g.lineTo(4, -5); g.lineTo(3.5, 5.4); g.lineTo(-3.5, 5.4); g.closePath(); fill(g, P.coffee); rr(g, -5, -10.6, 10, 2.4, 1); fill(g, P.cup); g.restore(); elp(g, hF[0], hF[1], 3.3, 3.7, P.skin); }
  // head: traced from the reference (tools/trace.py → traced.js)
  g.translate(0, -NECK); g.translate(0, -64); g.rotate(o.headTilt || 0); g.translate(0, 64);
  tracedHead(g, t, o, TR.minnie, { skin: P.skin, hair: P.mHair, brow: P.mHairD, clipY: -63.5 });
  { const st = TR.minnie.star || [-8.8, -88.5]; starPath(g, st[0], st[1], 4.6, -Math.PI / 2 - .2); fill(g, P.star); }
  g.restore();
  olOff();
}

// ---------- the school (outside the classroom) ----------
export const GY = 1640;
function cloud(g, x, y, s) { g.save(); g.translate(x, y); g.scale(s, s); smooth(g, [[-62, 14], [-60, -6], [-36, -16], [-22, -40], [10, -46], [32, -28], [54, -24], [66, -4], [62, 14]], P.cloud); g.restore(); }
export function sky(g, t) {
  const gr = g.createLinearGradient(0, -200, 0, 1500); gr.addColorStop(0, P.sky); gr.addColorStop(1, P.skyL); g.fillStyle = gr; g.fillRect(-900, -900, 2900, 2600);
  cloud(g, 180 + t * 4, 330, 2.0); cloud(g, 860 + t * 3, 220, 1.5); cloud(g, 640 + t * 5, 520, 1.1);
}
export function school(g, t, TX) {
  elp(g, 100, 1270, 420, 170, '#A5D46E'); elp(g, 900, 1280, 460, 160, '#9BCF66');
  rr(g, -300, 560, 1700, 900, 0); fill(g, P.wall); rr(g, -300, 540, 1700, 40, 0); fill(g, P.wallD);
  for (const x of [-160, 140, 1060]) { rr(g, x, 700, 220, 260, 14); fill(g, P.frame); rr(g, x + 12, 712, 196, 236, 8); fill(g, P.win); g.beginPath(); g.moveTo(x + 30, 712); g.lineTo(x + 90, 712); g.lineTo(x + 30, 820); g.closePath(); fill(g, P.winL); rr(g, x + 105, 712, 10, 236, 0); fill(g, P.frame); }
  rr(g, 600, 640, 330, 820, 18); fill(g, P.frame); rr(g, 618, 660, 294, 800, 12); fill(g, P.door); rr(g, 640, 700, 110, 300, 10); fill(g, P.winL); rr(g, 780, 700, 110, 300, 10); fill(g, P.winL); elp(g, 772, 1100, 10, 10, P.white);
  rr(g, 650, 560, 230, 70, 16); fill(g, P.white); g.save(); g.font = '400 44px Lilita'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = P.doorD; g.fillText('CLASS 4/1', 765, 598); g.restore();
  if (TX) TX.push({ id: 'sign', text: 'CLASS 4/1', x0: 650, y0: 560, x1: 880, y1: 630, world: true });
  rr(g, -300, 1420, 1700, 40, 0); fill(g, P.wallD);
  rr(g, 40, 700, 70, 760, 30); fill(g, P.trunk); line(g, [[90, 900], [190, 760]], 34, P.trunk);
  smooth(g, [[-180, 720], [-150, 520], [-20, 420], [140, 430], [280, 520], [300, 700], [180, 790], [0, 800], [-140, 790]], P.leaf);
  smooth(g, [[-120, 760], [-60, 650], [80, 640], [220, 700], [210, 790], [40, 820]], P.leafD);
  for (let x = -260, i = 0; x < 1400; x += 120, i++) elp(g, x, 1440, 86, 60 + (i % 2) * 14, i % 2 ? P.leafD : P.leaf);
  rr(g, -400, 1450, 1900, 900, 0); fill(g, P.ground); rr(g, -400, 1450, 1900, 26, 0); fill(g, P.groundL);
  for (let x = -380; x < 1500; x += 260) { rr(g, x, 1760, 200, 10, 5); fill(g, P.groundD); }
}

// ---------- Teacher B (the banana: round glasses, blue Hawaiian shirt, crossbody bag) — hand-built from the user's group image ----------
const PB = { y: '#FFD93B', yD: '#F2BF1E', stem: '#6B4A2B', shirt: '#2F9BE8', shirtD: '#2183CC', flower: '#FFFFFF', fc: '#FFD23F', bag: '#7A4E33', bagD: '#5E3A24', shoe: '#FFF6F2', shoeD: '#E8DADF', frame: '#1F1A1C' };
function simpleFace(g, t, o, F) { // eyes behind glasses or open, plus mouth; F: { eyes:[[x,y,r],..], mouth:[x,y,w], skin }
  const lx = (o.look || [0, 0])[0], ly = (o.look || [0, 0])[1];
  const blink = !o.noBlink && ((t + (o.blinkOff || 0)) % 3.7) < .12, eyes = blink ? 'shut' : (o.eyes || 'open');
  F.eyes.forEach(([x, y, r]) => {
    if (eyes === 'happy' || eyes === 'shut') { g.beginPath(); if (eyes === 'happy') { g.moveTo(x - r * .7, y + 1); g.quadraticCurveTo(x, y - r * .9, x + r * .7, y + 1); } else { g.moveTo(x - r * .7, y + .4); g.quadraticCurveTo(x, y + r * .5, x + r * .7, y + .4); }
      g.lineWidth = 1.4; g.strokeStyle = P.ink; g.lineCap = 'round'; g.stroke(); return; }
    const w = eyes === 'wide' ? 1.1 : 1; elp(g, x, y, r * .82 * w, r * w, '#FFFAF5');
    elp(g, x + clampU(lx * .85 + .25) * r * .35, y + .3 + clampU(ly) * r * .35, r * .42, r * .58, '#2B2327'); });
  const [mx, my, mw] = F.mouth, m = o.mouth || 0, sm = o.smile || 'smile';
  if (m > .05 || sm === 'grin') { const w = mw + m * .6, h = (sm === 'grin' ? 2.6 : 1) + m * 2.6;
    g.beginPath(); g.moveTo(mx - w, my); g.quadraticCurveTo(mx, my - .6, mx + w, my - .2); g.quadraticCurveTo(mx + w * .9, my + h * 1.2, mx, my + h * 1.15); g.quadraticCurveTo(mx - w * .9, my + h * 1.1, mx - w, my); fill(g, P.mouth);
    g.save(); g.clip(); elp(g, mx + .3, my + h * 1.25, w * .6, h * .5, P.tongue); g.restore(); }
  else { g.beginPath(); if (sm === 'smug') { g.moveTo(mx - mw, my + .8); g.quadraticCurveTo(mx + .5, my + 1.8, mx + mw, my - .5); } else { g.moveTo(mx - mw, my); g.quadraticCurveTo(mx, my + 2.2, mx + mw, my - .2); }
    g.lineWidth = 1.3; g.strokeStyle = '#7A3530'; g.lineCap = 'round'; g.stroke(); }
}
export function flower(g, x, y, r) { for (let i = 0; i < 5; i++) { const a = i / 5 * TAU; elp(g, x + Math.cos(a) * r * .55, y + Math.sin(a) * r * .55, r * .45, r * .45, PB.flower); } elp(g, x, y, r * .32, r * .32, PB.fc); }
export function teacherB(g, t, o) {
  const s = o.h / 100; g.save(); g.translate(o.x, o.y); g.scale(s * (o.dir || 1), s);
  elp(g, 0, 0, 18, 2.6, P.shadow);
  const lB = o.legB || [0, 0], lF = o.legF || [0, 0];
  // legs + shoes
  for (const [lx, l, c, sc] of [[-6, lB, PB.yD, PB.shoeD], [6, lF, PB.y, PB.shoe]]) { g.save(); g.translate(l[0], -l[1]);
    rr(g, lx - 3.6, -26, 7.2, 22, 3); fill(g, c); smooth(g, [[lx - 6, 0], [lx - 6, -5], [lx - 1, -7.5], [lx + 6, -7], [lx + 9, -2.5], [lx + 8.6, 0]], sc); g.restore(); }
  g.translate(0, o.bob || 0); g.rotate(o.tilt || 0);
  const ar = { skin: PB.y, sleeve: PB.shirt, sleeveLen: .32, w: 6.8 };
  const aB = o.armB || [-.1, .1]; arm(g, -13.5, -53, aB[0], aB[1], { ...ar, skin: PB.yD, sleeve: PB.shirtD });
  // banana body (head and body in one), stem on top, shade on the back
  g.save(); g.translate(0, -60); g.rotate(o.headTilt || 0); g.translate(0, 60);
  const body = [[-6, -97], [3, -99.5], [9, -95], [14, -83], [17.5, -67], [19, -50], [18, -33], [14, -23], [-12.5, -23], [-16, -35], [-16, -56], [-13.5, -76], [-10.5, -90]];
  spline(g, body, PB.y); g.save(); spline(g, body); g.clip(); g.beginPath(); g.ellipse(-22, -55, 10, 50, .08, 0, TAU); fill(g, PB.yD); g.restore();
  g.save(); g.translate(-1.5, -97); g.rotate(-.18); rr(g, -3.2, -9, 6.4, 11, [2.5, 2.5, 1, 1]); fill(g, PB.stem); g.restore();
  // face: big eyes behind round black glasses
  simpleFace(g, t, o, { eyes: [[3, -75, 4.6], [12.2, -75.5, 4.4]], mouth: [8.5, -64.5, 3.6] });
  g.lineWidth = 1.5; g.strokeStyle = PB.frame; g.beginPath(); g.arc(3, -75, 5.6, 0, TAU); g.stroke(); g.beginPath(); g.arc(12.2, -75.5, 5.4, 0, TAU); g.stroke();
  g.beginPath(); g.moveTo(7.2, -76); g.quadraticCurveTo(7.6, -77.5, 8.1, -76); g.stroke(); g.beginPath(); g.moveTo(-2.6, -75.5); g.lineTo(-11, -77); g.stroke();
  g.restore();
  // Hawaiian shirt (with flowers), strap and bag
  const shirt = [[-16.3, -56], [-5, -57.5], [3.5, -50], [11, -57.5], [18.8, -55], [19, -40], [18, -30], [14.5, -24.5], [-12.5, -24.5], [-16, -34]];
  spline(g, shirt, PB.shirt, .6); g.save(); spline(g, shirt, null, .6); g.clip();
  g.beginPath(); g.ellipse(-22, -40, 10, 25, 0, 0, TAU); fill(g, PB.shirtD);
  [[-9, -48, 3.2], [7, -44, 3.6], [15, -33, 3], [-2, -31, 3.3], [-13, -30, 2.6], [13, -52, 2.4]].forEach(([x, y, r]) => flower(g, x, y, r)); g.restore();
  g.beginPath(); g.moveTo(-5, -57.5); g.lineTo(3.5, -50); g.lineTo(11, -57.5); g.lineTo(3.5, -54); g.closePath(); fill(g, PB.y);
  line(g, [[12, -56], [-9, -36]], 2.6, PB.bagD);
  rr(g, -16, -38, 13, 11, 2.5); fill(g, PB.bag); rr(g, -16, -38, 13, 5, [2.5, 2.5, 1, 1]); fill(g, PB.bagD); rr(g, -10.5, -34.5, 2, 2.4, .6); fill(g, '#C99A5C');
  const aF = o.armF || [.1, .4]; arm(g, 16.5, -53, aF[0], aF[1], { ...ar, thumb: o.thumb });
  g.restore();
}

// ---------- Copy (a deadpan capybara in black sunglasses and a green Hawaiian shirt) — after the user's reference picture ----------
// Front-facing and round. Meme energy: a flat face that never changes, a cool glint on the shades, a "LET'S GO!" sign.
const PC = { fur: '#B8793F', furD: '#985F2E', furL: '#C98B52', nose: '#6A4330', noseD: '#4E2F22', ear: '#9A5F30', earIn: '#7A4524', glass: '#18151A',
  shirt: '#A9CB6E', shirtD: '#8AB056', toe: '#5E3B27', sign: '#F2DDB5', signD: '#DCC294' };
export function copy(g, t, o) {
  const s = o.h / 100; g.save(); g.translate(o.x, o.y); g.scale(s * (o.dir || 1), s);
  elp(g, 0, 0, 24, 3, P.shadow);
  const lB = o.legB || [0, 0], lF = o.legF || [0, 0];
  for (const [lx, l] of [[-10, lB], [10, lF]]) { g.save(); g.translate(l[0], -l[1]);
    rr(g, lx - 6, -16, 12, 14, 5); fill(g, PC.furD); smooth(g, [[lx - 8, 0], [lx - 8, -4], [lx - 3, -6], [lx + 3, -6], [lx + 8, -4], [lx + 8, 0]], PC.toe);
    for (const k of [-4.5, 0, 4.5]) elp(g, lx + k, -.8, 1.6, 1, '#7A5038'); g.restore(); }
  g.translate(0, o.bob || 0); g.rotate(o.tilt || 0);
  const ar = { skin: PC.fur, sleeve: PC.shirt, sleeveLen: .34, w: 8, L1: 9.5, L2: 9 };
  // round body, open shirt
  const body = [[-15, -62], [15, -62], [20, -52], [23, -36], [21.5, -20], [12, -12.5], [-12, -12.5], [-21.5, -20], [-23, -36], [-20, -52]];
  spline(g, body, PC.fur);
  const sh = side => [[side * 3.5, -62], [side * 15.5, -62], [side * 21, -52], [side * 23.4, -36], [side * 22.6, -25], [side * 6, -24], [side * 4.5, -40], [side * 5.5, -54]];
  spline(g, sh(-1), PC.shirtD, .6); spline(g, sh(1), PC.shirt, .6);
  g.save(); g.beginPath(); for (const q of [sh(-1), sh(1)]) { g.moveTo(q[0][0], q[0][1]); q.forEach(p => g.lineTo(p[0], p[1])); g.closePath(); } g.clip();
  [[-15, -50, 2.6], [-9, -36, 2.4], [-19, -32, 2.2], [13, -54, 2.4], [16, -40, 2.7], [10, -30, 2.3], [20, -28, 2]].forEach(([x, y, r]) => flower(g, x, y, r)); g.restore();
  // head: wide dome, little ears, big rounded muzzle with a dark nose, black wayfarers
  g.save(); g.translate(0, -62); g.rotate(o.headTilt || 0); g.translate(0, 62);
  for (const sx of [-1, 1]) { elp(g, sx * 14.5, -98, 4.6, 4, PC.ear); elp(g, sx * 14.3, -97.4, 2.4, 2.1, PC.earIn); }
  spline(g, [[-12, -100], [0, -103], [12, -100], [18.5, -92], [20, -80], [17, -68], [10, -62], [-10, -62], [-17, -68], [-20, -80], [-18.5, -92]], PC.fur);
  spline(g, [[-10.5, -82], [10.5, -82], [12.5, -74], [9.5, -65.5], [0, -63.5], [-9.5, -65.5], [-12.5, -74]], PC.furL);
  spline(g, [[-6.8, -81.5], [6.8, -81.5], [7.6, -77], [4, -74], [-4, -74], [-7.6, -77]], PC.nose); elp(g, -2.6, -77.4, 1.1, .7, PC.noseD); elp(g, 2.6, -77.4, 1.1, .7, PC.noseD);
  line(g, [[0, -74], [0, -71.5]], .9, PC.noseD);
  const m = o.mouth || 0;
  if (m > .1) { g.beginPath(); g.ellipse(0, -69.3, 2.6, .8 + m * 1.6, 0, 0, TAU); fill(g, '#5A2E2A'); }
  else { g.beginPath(); g.moveTo(-3.4, -70.2); g.quadraticCurveTo(-1.6, -69.2, 0, -71); g.quadraticCurveTo(1.6, -69.2, 3.4, -70.2); g.lineWidth = .9; g.strokeStyle = PC.noseD; g.lineCap = 'round'; g.stroke(); }
  // the shades: two wayfarer lenses, a thick top bar, arms to the ears
  const L = [[-15.5, -91.5], [-2, -91.5], [-2.3, -86], [-4.5, -83.2], [-12.5, -83.2], [-15, -86.5]], R = L.map(([x, y]) => [-x, y]);
  spline(g, L, PC.glass, .45); spline(g, R, PC.glass, .45); rr(g, -16.5, -92.8, 33, 2.8, 1.2); fill(g, PC.glass);
  line(g, [[-16, -91], [-19, -90]], 1.4, PC.glass); line(g, [[16, -91], [19, -90]], 1.4, PC.glass);
  const gl = o.glint ?? -1;
  g.save(); g.beginPath(); for (const q of [L, R]) { g.moveTo(q[0][0], q[0][1]); q.forEach(p => g.lineTo(p[0], p[1])); g.closePath(); } g.clip();
  if (gl >= 0 && gl <= 1) { const gx = lerp(-20, 22, gl); g.beginPath(); g.moveTo(gx, -93); g.lineTo(gx + 3.4, -93); g.lineTo(gx - 1.6, -82); g.lineTo(gx - 5, -82); g.closePath(); fill(g, 'rgba(255,255,255,.7)'); }
  else { line(g, [[-12.5, -89], [-9.5, -89.4]], .9, 'rgba(255,255,255,.3)'); line(g, [[5, -89.4], [8, -89]], .9, 'rgba(255,255,255,.3)'); }
  g.restore(); g.restore();
  // front arm; or both arms holding the sign up
  if (o.sign) { const k = o.sign;  // 0..1 raise
    const sy = lerp(-30, -44, k);
    g.save(); g.translate(0, sy); g.rotate(-.04); rr(g, -19, -11, 38, 22, 1.5); fill(g, PC.sign); rr(g, -19, 7.5, 38, 3.5, [0, 0, 1.5, 1.5]); fill(g, PC.signD);
    elp(g, -17, -9, .6, .6, '#B8954E'); elp(g, 17, -9, .6, .6, '#B8954E');
    g.fillStyle = '#1D1A1A'; g.font = '400 9.6px Lilita'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText("LET'S", 0, -4.2); g.fillText('GO!', 0, 5); g.restore();
    elp(g, -17.5, sy + 6, 4.4, 4.2, PC.fur); elp(g, 17.5, sy + 6, 4.4, 4.2, PC.fur);
  } else if (o.point) { // pointing straight at the viewer: forearm comes towards camera, big hand with a finger
    line(g, [[16.5, -56], [21, -46]], 8, PC.fur); line(g, [[16.5, -56], [18.5, -51.5]], 10.2, PC.shirt);
    elp(g, 17, -44, 5.4, 5, PC.fur); rr(g, 12.6, -50.5, 3.2, 7, 1.6); fill(g, PC.furL); elp(g, 14.2, -50.2, 1.6, 1.6, PC.furL);
  } else { const aB = o.armB || [-.22, -.1], aF = o.armF || [.22, .1]; // front-facing: both arms hang at the sides, in front of the body
    arm(g, -18, -54, aB[0], aB[1], { ...ar, skin: PC.furD, sleeve: PC.shirtD }); arm(g, 18, -54, aF[0], aF[1], { ...ar }); }
  g.restore();
}
