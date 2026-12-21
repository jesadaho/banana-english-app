// The bone rig shared by the whole cast.
// Every character is authored in the pixel coordinates of the user's group picture (so proportions come straight from it),
// then posed by bones: pelvis -> spine -> chest -> neck/head, shoulder -> elbow -> wrist, hip -> knee -> ankle.
// Legs are solved by IK from the planted foot, so feet stay on the ground whatever the body does.
import { path as PH, fl, inside, st as SL, head as HEAD2, hairBack, pony, bun, flower as FLW } from './people.js';
import { tracedHead, shape, spline, smooth, elp, rr, line, starPath, flower, P } from './style-ink.js';
import TR from './traced.js';
import HD from './heads.js';
import { ink, minor } from './ink.js';

const TAU = Math.PI * 2, clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k;
const rot = (x, y, a) => [x * Math.cos(a) - y * Math.sin(a), x * Math.sin(a) + y * Math.cos(a)];
const poly = (g, pts, c) => { g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath(); g.fillStyle = c; g.fill(); g.lineWidth = 1.2; g.lineJoin = 'round'; g.strokeStyle = c; g.stroke(); };

// ---------- limbs: a tube of changing width along a two-bone chain with a soft joint ----------
function chain(a, b, c, r = .34) { // a-b-c with the corner at b rounded -> sampled centre line
  const p = [a], A = [lerp(b[0], a[0], r), lerp(b[1], a[1], r)], C = [lerp(b[0], c[0], r), lerp(b[1], c[1], r)];
  for (let i = 1; i < 6; i++) p.push([lerp(a[0], A[0], i / 6), lerp(a[1], A[1], i / 6)]);
  for (let i = 0; i <= 10; i++) { const u = i / 10, v = 1 - u; p.push([v * v * A[0] + 2 * u * v * b[0] + u * u * C[0], v * v * A[1] + 2 * u * v * b[1] + u * u * C[1]]); }
  for (let i = 1; i <= 6; i++) p.push([lerp(C[0], c[0], i / 6), lerp(C[1], c[1], i / 6)]);
  let L = 0; const s = [0]; for (let i = 1; i < p.length; i++) { L += Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]); s.push(L); }
  return { p, s: s.map(v => v / L) };
}
const at = (ch, k) => { let i = 1; while (i < ch.s.length - 1 && ch.s[i] < k) i++; const u = clamp((k - ch.s[i - 1]) / (ch.s[i] - ch.s[i - 1] || 1)); return [lerp(ch.p[i - 1][0], ch.p[i][0], u), lerp(ch.p[i - 1][1], ch.p[i][1], u), Math.atan2(ch.p[i][1] - ch.p[i - 1][1], ch.p[i][0] - ch.p[i - 1][0])]; };
function tube(g, ch, w, c, k0 = 0, k1 = 1, capEnd = false, capStart = true, hem = 0) { // w(k) = width at k
  const N = 26, l = [], r = [];
  for (let i = 0; i <= N; i++) { const k = lerp(k0, k1, i / N), h = w(k) / 2; let [x, y, a] = at(ch, k); if (hem) { const q = clamp((k - .55) / .45); a = lerp(a, Math.PI / 2, q * .85); } l.push([x - Math.sin(a) * h, y + Math.cos(a) * h]); r.push([x + Math.sin(a) * h, y - Math.cos(a) * h]); }
  g.fillStyle = c; g.strokeStyle = c; g.lineWidth = 1; g.lineJoin = 'round';
  // quads, so a tight bend never leaves a hole
  for (let i = 0; i < N; i++) { g.beginPath(); g.moveTo(...l[i]); g.lineTo(...l[i + 1]); g.lineTo(...r[i + 1]); g.lineTo(...r[i]); g.closePath(); g.fill(); g.stroke(); }
  if (capStart) { const [x, y] = at(ch, k0); g.beginPath(); g.arc(x, y, w(k0) / 2, 0, TAU); g.fill(); }
  if (capEnd) { const [x, y] = at(ch, k1); g.beginPath(); g.arc(x, y, w(k1) / 2, 0, TAU); g.fill(); }
}
function ik(h, f, l1, l2, side) { // hip h, ankle f -> knee, bending to `side`
  const dx = f[0] - h[0], dy = f[1] - h[1], d = Math.min(Math.hypot(dx, dy), (l1 + l2) * .9995), a = (l1 * l1 - l2 * l2 + d * d) / (2 * d), q = Math.sqrt(Math.max(0, l1 * l1 - a * a)), D = Math.hypot(dx, dy) || 1;
  return [h[0] + dx / D * a + dy / D * q * side, h[1] + dy / D * a - dx / D * q * side];
}

// ---------- the cast: measurements read off the picture (pixels) ----------
// G ground, cx centre between the feet, hip [y, half gap], sh [x, y, half gap], ank [height over ground, half gap], arm [upper, fore, width at shoulder, at wrist, hand]
export const CAST = {
  nina:     { G: 940, cx: 1122, hip: [700, 38], sh: [1124, 516, 50], ank: [50, 54], arm: [78, 72, 38, 34, 23], leg: [88, 82, 78], skin: '#F0A871', skinD: '#DB8E58', neck: [1126, 466], head: 'nina' },
  may:      { G: 925, cx: 428, hip: [690, 38], sh: [438, 499, 63], ank: [42, 54], arm: [72, 66, 42, 36, 22], leg: [72, 66, 62], skin: '#FFCFAA', skinD: '#F6B08C', neck: [440, 452], head: 'may' },
  minnie:   { G: 925, cx: 428, hip: [690, 38], sh: [438, 499, 63], ank: [42, 54], arm: [72, 66, 42, 36, 22], leg: [72, 66, 62], skin: '#FDB67C', skinD: '#FBA365', neck: [440, 452], head: 'minnie' },
  teacherB: { G: 945, cx: 701, hip: [782, 54], sh: [712, 590, 96], ank: [56, 66], arm: [72, 66, 54, 56, 33], leg: [104, 98, 98], skin: '#FFD515', skinD: '#FFC20E', neck: [712, 560] },
  john:     { G: 940, cx: 1122, hip: [700, 38], sh: [1118, 512, 69], ank: [50, 54], arm: [80, 72, 46, 42, 24], leg: [88, 82, 78], skin: '#FFCCA3', skinD: '#F3A67C', neck: [1126, 466], head: 'john' },
  bogie:    { G: 940, cx: 1122, hip: [700, 38], sh: [1118, 512, 69], ank: [50, 54], arm: [80, 72, 46, 42, 24], leg: [88, 82, 78], skin: '#FDB880', skinD: '#F9A268', neck: [1126, 466], head: 'bogie' },
  max:      { G: 940, cx: 1122, hip: [700, 38], sh: [1118, 512, 69], ank: [50, 54], arm: [80, 72, 46, 42, 24], leg: [88, 82, 78], skin: '#FDB880', skinD: '#F9A268', neck: [1126, 466], head: 'max' },
  torto:    { G: 940, cx: 1122, hip: [700, 38], sh: [1118, 514, 74], ank: [50, 54], arm: [80, 72, 46, 42, 24], leg: [88, 82, 78], skin: '#FDB880', skinD: '#F9A268', neck: [1126, 466], head: 'torto' },
  // Copy is measured off the user's own capybara picture: as wide as he is tall, tiny legs
  copy:     { G: 540, cx: 222, hip: [458, 66], sh: [222, 296, 128], ank: [30, 84], arm: [58, 46, 66, 54, 25], leg: [92, 84, 84], skin: '#BD7C40', skinD: '#A5672F', neck: [222, 262] },
};
for (const n in CAST) { const c = CAST[n]; c.n = n;
  const d = Math.hypot(c.ank[1] - c.hip[1], c.G - c.ank[0] - c.hip[0]); c.l1 = d * .507; c.l2 = d * .4945; } // just longer than the stance: straight legs at rest
const HEADS = { // unit head -> picture pixels: px per unit, which way it faces, where the chin sits
  bogie: { T: TR.bogie, u: 6.7, dir: -1, at: [1134, 467], c: { hair: P.bHair, brow: P.bHairD } },
  max: { T: TR.bogie, u: 6.7, dir: -1, at: [1134, 467], c: { hair: P.bHair, brow: P.bHairD } },
  minnie: { T: TR.minnie, u: 6.15, dir: 1, at: [434, 452], c: { hair: P.mHair, brow: P.mHairD, clipY: -68 } },
  nina: { T: TR.bogie, u: 6.7, dir: 1, at: [1118, 467], c: { hair: P.bHair, brow: P.bHairD } },
  may: { T: TR.minnie, u: 6.15, dir: -1, at: [434, 452], c: { hair: P.mHair, brow: P.mHairD, clipY: -68 } },
  john: { T: TR.bogie, u: 6.7, dir: -1, at: [1134, 467], c: { hair: P.bHair, brow: P.bHairD } },
  torto: { T: TR.bogie, u: 6.7, dir: -1, at: [1134, 467], c: { hair: P.bHair, brow: P.bHairD } },
};

// ---------- pose ----------
// x, dx: root; crouch (px down), hipX (sway), hipR, bend (spine), headTilt, nod (px), hair (swing)
// armL/armR [upper, elbow, wrist]: 0 = hanging, + = outwards/up, on both sides; elbow + keeps turning the same way, - folds in over the body
// footL/footR [outward px, lift px, toe rotation]; zL/zR 'back' puts that arm behind the body
export const REST = { dx: 0, crouch: 0, hipX: 0, hipR: 0, bend: 0, headTilt: 0, nod: 0, hair: 0, air: 0, armL: [.24, -.12, 0], armR: [.24, -.12, 0], footL: [0, 0, 0], footR: [0, 0, 0] };
export function mix(a, b, k) { const o = { ...(k < .5 ? a : b) }; for (const q of Object.keys(REST)) { const A = a[q] ?? REST[q], B = b[q] ?? REST[q]; o[q] = Array.isArray(A) ? A.map((v, i) => lerp(v, B[i], k)) : lerp(A, B, k); } return o; }

function solve(C, o) {
  const H0 = [C.cx, C.hip[0]], S0 = [C.sh[0], C.sh[1]];
  const H = [H0[0] + o.hipX, H0[1] + o.crouch - o.air], rp = o.hipR, rc = rp + o.bend;
  const v = rot(S0[0] - H0[0], S0[1] - H0[1], rp + o.bend * .5), S = [H[0] + v[0], H[1] + v[1]];
  const pel = (x, y) => { const q = rot(x - H0[0], y - H0[1], rp); return [H[0] + q[0], H[1] + q[1]]; };
  const che = (x, y) => { const q = rot(x - S0[0], y - S0[1], rc); return [S[0] + q[0], S[1] + q[1]]; };
  // skin: a torso point follows the pelvis at the hips and the chest at the shoulders, blended along the spine
  const B = (x, y) => { let k = clamp((H0[1] - y) / (H0[1] - S0[1])); k = k * k * (3 - 2 * k); const a = pel(x, y), b = che(x, y); return [lerp(a[0], b[0], k), lerp(a[1], b[1], k)]; };
  const J = { B, pel, che, rc, rp };
  for (const [s, K] of [[-1, 'L'], [1, 'R']]) {
    const f = o['foot' + K], ank = [C.cx + s * (C.ank[1] + f[0]), C.G - C.ank[0] - f[1] - o.air], hip = pel(C.cx + s * C.hip[1], C.hip[0]);
    J['leg' + K] = { hip, knee: ik(hip, ank, C.l1, C.l2, s), ank, r: f[2] * s };
    const a = o['arm' + K], sh = che(C.sh[0] + s * C.sh[2], C.sh[1]), a1 = a[0] * s - rc * -1, a2 = a1 + a[1] * s, a3 = a2 + a[2] * s; // angles from straight down, outwards
    // cartoon stretch: raised arms reach past the big heads, folded forearms reach the other elbow
    const up = 1 + .34 * clamp((a[0] - 1.4) / .8), fold = 1 + .55 * clamp((-a[1] - 1.5) / .3) * clamp((.6 - a[0]) / .2), l1 = C.arm[0] * up, l2 = C.arm[1] * up * fold;
    const el = [sh[0] + Math.sin(a1) * l1, sh[1] + Math.cos(a1) * l1], wr = [el[0] + Math.sin(a2) * l2, el[1] + Math.cos(a2) * l2];
    J['arm' + K] = { sh, el, wr, a: a3, s };
  }
  return J;
}

// ---------- parts ----------
function shoe(g, L, s, pts, parts, C) { // pts relative to the ankle, +x = outwards
  g.save(); g.translate(L.ank[0], L.ank[1]); g.scale(s, 1); g.translate(0, C.ank[0]); g.rotate(L.r * s); g.translate(0, -C.ank[0]);
  ink(g, () => { for (const [c, q, soft] of parts || [[pts.c, pts.p, 1]]) soft ? shape(g, q, c, 1) : poly(g, q, c); });
  g.restore();
}
const CH = L => chain(L.hip, L.knee, L.ank, .42);
function hand(g, A, C, c, o, K) {
  const r = C.arm[4]; g.save(); g.translate(A.wr[0], A.wr[1]); g.rotate(-A.a); g.scale(A.s, 1); // local +y runs along the forearm, +x outwards
  const th = o['hand' + K] || 'mitt';
  if (th === 'thumb') { g.rotate(Math.PI - A.a * -A.s * 0); }
  if (th === 'up') { g.rotate(A.a * A.s); elp(g, 0, 0, r * 1.02, r * .98, c); line(g, [[-r * .35, -r * .4], [-r * .42, -r * 1.75]], r * .68, c); for (const y of [-.3, .12, .54]) line(g, [[r * .3, r * y], [r * .8, r * y]], 5, o.soft ? '#B97A1C' : '#2B2420'); g.restore(); return; }
  if (th === 'open') { g.scale(-1, 1); for (const [x, l, q] of [[-.6, 1.12, -.34], [-.21, 1.42, -.11], [.21, 1.4, .12], [.62, 1.06, .38]]) line(g, [[r * x, r * .9], [r * (x + Math.sin(q) * l), r * (.9 + Math.cos(q) * l)]], r * .44, c); }
  elp(g, 0, r * .55, r * .98, r * 1.12, c);
  line(g, [[-r * .5, r * .2], [-r * .98, r * .72]], r * .52, c);          // thumb, on the inner side
  if (C.n === 'bogie' || C.n === 'minnie' || C.n === 'max' || C.n === 'john' || C.n === 'nina' || C.n === 'may' || C.n === 'torto') { if (!g.__ink && th === 'mitt') for (const x of [-.12, .34]) SL(g, [[r * x, r * 1.62], [r * (x + .03), r * 1.3], [r * x, r * .98]], 2.4, C.skinD === '#DB8E58' ? '#BF7443' : '#DE8A58'); }
  if (th === 'point') line(g, [[r * .1, r], [r * .15, r * 2.1]], r * .58, c);
  if (th === 'peace') { line(g, [[-r * .2, r], [-r * .55, r * 2.2]], r * .5, c); line(g, [[r * .3, r], [r * .6, r * 2.2]], r * .5, c); }
  g.restore();
}
function arm(g, C, J, K, o, st) { // st: { skin, sleeve, len, w0, w1, cuff }
  const A = J['arm' + K], ch = chain(A.sh, A.el, A.wr, .4), [, , w0, w1] = C.arm, wf = k => lerp(w0, w1, k);
  ink(g, () => { const k0 = st.sleeve ? st.len * .6 : 0; tube(g, ch, wf, st.skin, k0, 1, true, !st.sleeve); hand(g, A, C, st.hand || st.skin, o, K); });
  if (st.sleeve && st.len < .7 && (C.n === 'bogie' || C.n === 'minnie')) { // short sleeve: one clean cloth shape along the upper arm, however hard the elbow bends
    const dx = A.el[0] - A.sh[0], dy = A.el[1] - A.sh[1], U = Math.hypot(dx, dy) || 1, V = Math.hypot(A.wr[0] - A.el[0], A.wr[1] - A.el[1]), len = Math.min(U * 1.0, st.len * (U + V)), a = (w0 + (st.w0 ?? 8)) / 2, b = (w0 + (st.w1 ?? 16)) / 2, T = J.torso, S = new Path2D(), q = new Path2D();
    g.save(); g.translate(...A.sh); g.rotate(Math.atan2(dy, dx)); const M = new DOMMatrix().translate(...A.sh).rotate(Math.atan2(dy, dx) * 180 / Math.PI); g.restore(); const pt = (x, y) => { const v = M.transformPoint(new DOMPoint(x, y)); return [v.x, v.y]; };
    const A1 = pt(0, -a), A2 = pt(len * .5, -(a + b) / 2 - 2), A3 = pt(len, -b), H = pt(len + 9, 0), B3 = pt(len, b), B2 = pt(len * .5, (a + b) / 2 + 1), B1 = pt(0, a), C1 = pt(-a * (C.n === 'minnie' ? .5 : 1.2), a), C2 = pt(-a * (C.n === 'minnie' ? .9 : 1.33), -a);
    S.moveTo(...A1); S.quadraticCurveTo(...A2, ...A3); S.quadraticCurveTo(...H, ...B3); S.quadraticCurveTo(...B2, ...B1); S.bezierCurveTo(...C1, ...C2, ...A1); S.closePath();
    const body = () => { g.fillStyle = st.sleeve; g.fill(S); };
    if (T) { g.save(); q.rect(-4000, -4000, 9000, 9000); T.forEach(([x, y], n) => n ? q.lineTo(x, y) : q.moveTo(x, y)); q.closePath(); g.clip(q, 'evenodd'); ink(g, body); g.restore(); g.save(); const c = [pt(len * .34, -900), pt(len * .34, 900), pt(900, 900), pt(900, -900)], r = new Path2D(); c.forEach((p, i) => i ? r.lineTo(...p) : r.moveTo(...p)); r.closePath(); g.clip(r); ink(g, body); g.restore(); body(); } else ink(g, body);
    g.save(); g.clip(S); const s1 = pt(len - 9, -b - 6), s2 = pt(len + 1, 0), s3 = pt(len - 9, b + 6); SL(g, [s1, s2, s3], 13, st.hem || 'rgba(120,90,150,.16)'); g.restore(); return; }
  if (st.sleeve) { const e = st.len, sw = k => lerp(w0 + (st.w0 ?? 8), w0 + (st.w1 ?? 16), k / e), all = () => tube(g, ch, sw, st.sleeve, 0, e), T = J.torso;
    // the sleeve grows out of the shirt: outside the body it has a full line, over the body the line only starts below the shoulder
    if (T) { g.save(); const p = new Path2D(); p.rect(-4000, -4000, 9000, 9000); T.forEach(([x, y], n) => n ? p.lineTo(x, y) : p.moveTo(x, y)); p.closePath(); g.clip(p, 'evenodd'); ink(g, all); g.restore(); ink(g, () => tube(g, ch, sw, st.sleeve, Math.min(.36, e * .6), e, false, false)); all(); } else ink(g, all);
    if (st.cuff) ink(g, () => tube(g, ch, k => sw(k) + 1, st.cuff, e - .07, e, false, false)); }
}
const flowerAt = (g, x, y, r, c = '#FFFDF8') => { ink(g, () => { for (let i = 0; i < 5; i++) { const a = i / 5 * TAU - .3; elp(g, x + Math.cos(a) * r * .55, y + Math.sin(a) * r * .55, r * .48, r * .48, c); } }, 2.2); elp(g, x, y, r * .3, r * .3, '#FFD23F'); };
const W = (B, pts) => pts.map(([x, y]) => B(x, y));
function headAt(g, t, o, J, n, C) {
  if (o.noHead) { g.save(); g.beginPath(); g.clip(); return () => g.restore(); } // the scene draws the head itself
  const h = HEADS[n], a = J.che(h.at[0], h.at[1] + 0);
  g.save(); g.translate(a[0], a[1] + o.nod); g.rotate(J.rc * .55 + o.headTilt); g.scale(h.u * h.dir, h.u); g.translate(-1, 63.5);
  return () => g.restore();
}
function face(g, t, o, n, C) { if (n === 'bogie' || n === 'minnie' || n === 'max' || n === 'john' || n === 'nina' || n === 'may' || n === 'torto') return HEAD2(g, t, o, n); const h = HEADS[n]; tracedHead(g, t, { look: o.look, eyes: o.eyes, brows: o.brows, browTilt: o.browTilt, mouth: o.mouth, smile: o.smile, blinkOff: o.blinkOff, noBlink: o.noBlink, blush: o.blush, age: o.age, quiver: o.quiver }, h.T, { skin: C.skin, ...h.c }); }
const neck = (g, C, J, w, d = 40) => poly(g, [J.che(C.neck[0] - w, C.neck[1] - 22), J.che(C.neck[0] + w, C.neck[1] - 22), J.che(C.neck[0] + w, C.neck[1] + d * .55), J.che(C.neck[0], C.neck[1] + d), J.che(C.neck[0] - w, C.neck[1] + d * .55)], C.skinD);

const SHOE = [[-40, 3], [-36, -8], [0, -10], [26, -8], [46, 8], [58, 30], [58, 46], [50, 50], [-34, 50], [-41, 46]];
const BOW = [[0, -9], [-12, -18], [-30, -22], [-39, -14], [-40, 6], [-37, 18], [-26, 20], [-12, 14], [0, 11], [12, 14], [26, 20], [37, 18], [40, 6], [39, -14], [30, -22], [12, -18]];

const DRAW = {
  nina(g, t, o, C, J) { // black tank, pink cargo trousers, studded belt, choker, hoops, black sneakers
    const B = J.B, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), PANT = '#F08AB8', PD = '#D66C9C', PL = '#F7A8CB', TOP = '#3B323C', TD = '#292229';
    let end = headAt(g, t, o, J, 'nina', C); pony(g, o.hair + .03 * Math.sin(t * 1.7)); end();
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#40363F', [[-38, 8], [-34, -8], [4, -12], [30, -6], [54, 10], [67, 30], [66, 46], [58, 50], [-32, 50], [-39, 46]], 1], ['#F08AB8', [[-6, 10], [4, 2], [30, 20], [20, 28]], 1], ['#FFF6F2', [[-38, 36], [67, 36], [66, 47], [58, 51], [-32, 51], [-39, 47]], 0]], C); }
    const hips = p([[1074, 640], [1124, 636], [1176, 640], [1198, 690], [1208, 742], [1166, 768], [1122, 772], [1080, 768], [1038, 742], [1048, 690]]);
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => k < .8 ? lerp(84, 98, k / .8) : lerp(98, 88, (k - .8) / .2), PANT, .16, 1, false, false, 1); fl(g, hips, PANT); });
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K]; SL(g, [[L.hip[0] - s * 8, L.hip[1] + 50], [L.knee[0] - s * 8, L.knee[1]], [L.ank[0] - s * 8, L.ank[1] - 24]], 4, PD); const [x, y, a] = at(CH(L), .4); g.save(); g.translate(x, y); g.rotate(a - Math.PI / 2); g.translate(s * 27, 0); ink(g, () => { rr(g, -23, -22, 46, 60, 8); g.fillStyle = PANT; g.fill(); }, 3); ink(g, () => { rr(g, -24, -29, 48, 22, 7); g.fillStyle = PL; g.fill(); }, 3); g.restore(); } SL(g, W(B, [[1124, 742], [1124, 760], [1123, 772]]), 4, PD);
    const tee = p([[1096, 484], [1080, 496], [1082, 530], [1074, 560], [1076, 610], [1074, 655, 1], [1124, 661], [1176, 655, 1], [1174, 610], [1174, 560], [1168, 530], [1170, 496], [1154, 484]]); ink(g, () => fl(g, tee, TOP)); inside(g, tee, () => fl(g, p([[1180, 490], [1156, 520], [1160, 600], [1160, 670], [1200, 670], [1200, 490]]), TD));
    { const a = B(1124, 566), b = B(1124, 596); g.save(); g.textAlign = 'center'; g.fillStyle = '#FFF6F2'; g.translate(a[0] - 2, a[1]); g.rotate(J.rc * .6); g.font = '600 17px Mitr, sans-serif'; g.fillText('ENGLISH', 0, 0); g.fillStyle = '#F7A0C6'; g.fillText('IS FUN!', b[0] - a[0], 19); g.restore(); }
    const belt = p([[1072, 644, 1], [1124, 650], [1178, 644, 1], [1180, 662, 1], [1124, 668], [1070, 662, 1]]); ink(g, () => fl(g, belt, '#2C2429'), 3); { const q = B(1124, 658); ink(g, () => { rr(g, q[0] - 13, q[1] - 10, 26, 20, 5); g.fillStyle = '#D9D3DC'; g.fill(); }, 2.5); rr(g, q[0] - 6, q[1] - 4, 12, 8, 2); g.fillStyle = '#2C2429'; g.fill(); }
    neck(g, C, J, 21, 34); { const a = J.che(1104, 482), b = J.che(1126, 494), c = J.che(1147, 482); SL(g, [a, b, c], 8, '#2C2429'); ink(g, () => elp(g, b[0], b[1] + 1, 4.5, 4.5, '#FFD25E'), 2); }
    J.torso = W(B, [[1096, 484], [1080, 490], [1078, 530], [1074, 560], [1074, 655], [1176, 655], [1174, 560], [1172, 530], [1170, 490], [1154, 484]]); const st = { skin: C.skin, sleeve: C.skin, len: .85, w0: 0, w1: 0 }; arms(g, C, J, o, st, st, (K, A) => { const x = lerp(A.el[0], A.wr[0], .84), y = lerp(A.el[1], A.wr[1], .84), a = Math.atan2(A.wr[1] - A.el[1], A.wr[0] - A.el[0]); g.save(); g.translate(x, y); g.rotate(a); ink(g, () => { rr(g, -8, -19, 16, 38, 5); g.fillStyle = '#2C2429'; g.fill(); }, 2.5); for (const q of [-9, 1, 11]) elp(g, 0, q, 2.4, 2.4, '#E9E4EC'); g.restore(); });
    end = headAt(g, t, o, J, 'nina', C); face(g, t, o, 'nina', C); const sw = o.hair * 2; ink(g, () => { g.beginPath(); g.ellipse(-9.8 + sw, -64.9, 2.4, 3.2, 0, 0, TAU); g.lineWidth = 1; g.strokeStyle = '#FFC93B'; g.stroke(); }, 2.2); end();
  },
  minnie(g, t, o, C, J) {
    const B = J.B, GW = o.gown, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), CA = '#8DB9F5', CD = '#6C9AE0', CL = '#A9CCFB';
    if (GW === 1) { const v = (x, y) => [x + o.hair * (y - 300) * .5, y], k = PH([v(432, 232), v(336, 266), v(282, 420), v(238, 660), v(186, 894), v(330, 928), v(540, 928), v(650, 894), v(596, 660), v(570, 420), v(532, 266)]); g.save(); g.globalAlpha *= .9; ink(g, () => fl(g, k, '#FFFEFB'), 2.4); inside(g, k, () => { for (const [x0, x1, w] of [[330, 262, 12], [300, 222, 7], [552, 606, 12], [566, 632, 6]]) SL(g, [v(x0, 380), v((x0 + x1) / 2 + 4, 640), v(x1, 920)], w, '#F4E4E0'); }); g.restore(); }
    let end = headAt(g, t, o, J, 'minnie', C); g.save(); g.translate(0, -85); g.rotate(o.hair * .5); g.translate(0, 85); hairBack(g); g.restore(); end();
    if (!GW) { for (const [K, s, c, cd, c2, c2d] of [['L', -1, '#FDB880', '#F5A06A', '#FFF8F3', '#EADFE6'], ['R', 1, '#FBAE75', '#F0955E', '#F8EDEC', '#E0D3DE']]) { const L = J['leg' + K], ch = CH(L);
        shoe(g, L, s, null, [['#6B5560', [[-32, 4], [-30, -6], [28, -7], [44, 4], [53, 22], [53, 38], [46, 42], [-27, 42], [-33, 38]], 1], ['#4B3A45', [[-32, 33], [53, 33], [52, 39], [46, 42], [-27, 42], [-33, 39]], 0]], C); ink(g, () => tube(g, ch, k => lerp(72, 62, k), c, 0, 1, false, true, 1)); tube(g, ch, k => 62, cd, .18, .36, false, false, 1); ink(g, () => tube(g, ch, k => 66 - (k - .72) * 8, c2, .72, 1, false, false, 1)); tube(g, ch, k => 61, c2d, .72, .755, false, false, 1); }
      const sk = p([[384, 580], [494, 580], [506, 625], [526, 724], [488, 734], [446, 735, 1], [442, 716, 1], [436, 737, 1], [396, 738], [350, 728], [370, 625]]); ink(g, () => fl(g, sk, '#3F6C9E')); inside(g, sk, () => { fl(g, p([[480, 590], [540, 590], [540, 750], [498, 750]]), '#325A88'); fl(g, p([[340, 590], [540, 590], [540, 612], [340, 612]]), '#2B4D77'); SL(g, W(B, [[442, 612], [444, 680], [441, 720]]), 4, '#2F5581'); SL(g, W(B, [[402, 640], [394, 690], [388, 728]]), 3.4, '#35608F'); }); }
    else { const k = PH([...W(B, [[390, 566], [492, 566], [510, 624]]), [556, 760], [606, 910], [520, 930], [440, 924], [360, 932], [276, 912], [326, 760], ...W(B, [[372, 624]])]); ink(g, () => fl(g, k, '#FFFBF4')); inside(g, k, () => { fl(g, PH([[500, 600], [560, 700], [640, 960], [520, 960], [512, 760]]), '#F1E1E4'); for (const [a, b, c, w] of [[404, 362, 330, 8], [440, 432, 424, 8], [470, 496, 506, 8]]) SL(g, [B(a, 604), [b, 760], [c, 925]], w, '#F3E5E2'); for (let i = 0; i < 12; i++) elp(g, 282 + i * 30, 914 + 8 * Math.sin(i * 1.4), 15, 12, '#FFFFFF'); }); const s1 = B(388, 580), s2 = B(494, 580); SL(g, [s1, [(s1[0] + s2[0]) / 2, s1[1] + 8], s2], 12, '#FFD9C6'); }
    const tee = p([[406, 476], [480, 476], [494, 520], [497, 582], [442, 588], [384, 582], [386, 520]]); ink(g, () => fl(g, tee, '#FFFBF7')); inside(g, tee, () => { fl(g, p([[470, 480], [510, 480], [510, 600], [478, 600]]), '#EBDFE8'); SL(g, W(B, [[404, 560], [424, 566], [438, 558]]), 3.6, '#EBDFE8'); });
    neck(g, C, J, 21, 30); for (let i = -4; i <= 4; i++) { const q = J.che(440 + i * 6, 487 - i * i * .9); ink(g, () => elp(g, q[0], q[1], 3.7, 3.7, '#FFFDF8'), 1.5); }
    const A = GW ? { skin: C.skin, sleeve: '#FFFBF4', len: .3, w0: 16, w1: 30 } : { skin: C.skin, sleeve: CA, len: .58, w0: 14, w1: 32 };
    if (!GW) { const l = p([[418, 468, 1], [398, 472], [380, 488], [376, 540], [374, 610], [362, 690], [370, 697], [410, 697], [418, 690], [427, 620], [434, 556], [430, 505]]), r = p([[466, 468, 1], [486, 472], [502, 488], [510, 540], [524, 610], [542, 688], [536, 696], [506, 698], [499, 690], [490, 620], [482, 556], [478, 505]]);
      ink(g, () => fl(g, l, CA)); ink(g, () => fl(g, r, CA)); inside(g, l, () => { fl(g, p([[360, 560], [384, 566], [380, 700], [350, 700]]), CD); SL(g, W(B, [[424, 486], [428, 556], [413, 690]]), 5, CL); }); inside(g, r, () => { fl(g, p([[506, 480], [550, 560], [556, 700], [522, 700], [508, 600]]), CD); SL(g, W(B, [[473, 486], [484, 560], [502, 690]]), 5, CL); }); }
    J.torso = W(B, [[398, 472], [486, 472], [502, 488], [510, 540], [524, 610], [542, 690], [362, 690], [374, 610], [376, 540], [380, 488]]); if (GW) J.torso = W(B, [[406, 476], [480, 476], [494, 520], [497, 582], [384, 582], [386, 520]]);
    arms(g, C, J, o, A, A);
    end = headAt(g, t, o, J, 'minnie', C); face(g, t, o, 'minnie', C); { const st = TR.minnie.star; g.lineJoin = 'round'; starPath(g, st[0], st[1], 4.5, -Math.PI / 2 - .2); g.fillStyle = g.strokeStyle = '#FFCB2E'; g.lineWidth = 1.3; ink(g, () => { g.fill(); g.stroke(); }, 3); starPath(g, st[0] - .35, st[1] - .5, 2.6, -Math.PI / 2 - .2); g.fillStyle = '#FFE27A'; g.fill(); if (GW) for (let i = 0; i < 6; i++) { const u = i / 5, x = -11 + 27 * u, y = -90.5 - 8.6 * Math.sin(u * Math.PI); if (i > 1) flowerAt(g, x, y, 2.5, i % 2 ? '#FFB3AE' : '#FFFDF6'); } } end();
  },
  teacherBFront(g, t, o, C, J) {
    const B = J.B, Q = o.pal || {}, K0 = Q.ink || '#2b2425', y = Q.y || '#FFD046', X = 712, mir = p => [...p.map(([x, v]) => [X - x, v]), ...[...p].reverse().map(([x, v]) => [X + x, v])];
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K], ch = CH(L);
      shoe(g, L, s, null, [['#FFF3F0', [[-45, 2], [48, 2], [60, 14], [67, 34], [67, 50], [60, 56], [-40, 56], [-46, 50]], 0]], C); }
    const body = W(B, mir([[0, 262], [44, 264], [48, 284], [55, 306], [69, 330], [86, 360], [102, 394], [112, 436], [118, 490], [122, 560], [121, 660], [121, 770], [66, 814], [0, 822]]));
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(112, 98, k), y, 0, 1, false, true, 1); shape(g, body, y, 1); }); // legs and body are one skin: no line across the hips
    g.save(); poly(g, body, 'rgba(0,0,0,0)'); g.clip(); poly(g, W(B, [[752, 262], [757, 300], [776, 338], [800, 386], [812, 440], [816, 500], [818, 620], [860, 620], [860, 262]]), Q.side || '#F3BC38'); g.restore(); // one soft side plane, so the banana is round
    g.save(); { const p = B(X, 284); g.translate(...p); g.rotate((o.stem || 0) - .09); g.translate(-p[0], -p[1]); } ink(g, () => shape(g, W(B, mir([[0, 230], [38, 231], [52, 236], [55, 246], [52, 276], [48, 285], [24, 290], [0, 291]])), '#74462B', 1)); g.restore();
    const shirt = W(B, [[586, 580], [591, 558], [604, 549], [652, 549], [712, 640], [772, 549], [820, 549], [833, 558], [838, 580], [836, 660], [840, 764], [584, 764], [588, 660]]); J.torso = shirt; ink(g, () => poly(g, shirt, (Q.shirt || '#4A9BCB'))); g.save(); poly(g, shirt, (Q.shirt || '#4A9BCB')); g.clip();
    for (const [x, y_, r] of [[652, 668, 33], [786, 664, 32], [706, 742, 31]]) { const p = B(x, y_); g.save(); g.translate(...p); g.rotate(J.rc); petal(g, r); g.restore(); } g.restore();
    if (!o.soft) line(g, W(B, [[712, 650], [712, 764]]), 4, '#2B2420');
    const st = { skin: y, sleeve: (Q.shirt || '#4A9BCB'), len: .5, w0: 12, w1: 34 }; arms(g, C, J, o, st, st, (K, A) => { const ch = chain(A.sh, A.el, A.wr, .4), [x, yy] = at(ch, .33); g.save(); g.translate(x, yy); petal(g, 26); g.restore(); }, () => {
      { const a = B(766, 612), b = B(750, 672), c = B(676, 720); g.beginPath(); g.moveTo(...a); g.quadraticCurveTo(...b, ...c); g.lineWidth = 29; g.lineCap = 'butt'; g.strokeStyle = '#7F5032'; ink(g, () => g.stroke()); }
      for (const d of [-1, 1]) { const c = q => W(B, q.map(([x, v]) => [X + d * x, v])); minor(g, () => poly(g, c([[60, 545], [84, 541], [107, 549], [114, 595], [111, 600], [70, 592], [87, 623], [84, 629], [0, 655], [0, 640]]), (Q.collar || '#3F86B3')), 3.4); }
      const p = J.pel(640, 702); g.save(); g.translate(...p); g.rotate(o.hair * .6); g.translate(-640, -702); ink(g, () => poly(g, [[560, 692], [570, 689], [682, 697], [696, 706], [694, 730], [682, 790], [676, 804], [664, 809], [556, 800], [540, 794], [536, 780], [544, 740]], '#74462B')); minor(g, () => poly(g, [[560, 692], [568, 689], [676, 697], [669, 720], [662, 748], [652, 757], [550, 748], [542, 740]], '#9A5C2C'), 3.4); minor(g, () => poly(g, [[590, 728], [612, 728], [610, 744], [606, 758], [584, 756]], '#C08A48'), 2.6); g.restore(); });
    const q = J.che(X, 470), [lx, ly] = o.look || [0, 0], bk = o.blink || 0, ey = o.eyes === 'happy' ? 'happy' : bk > .75 ? 'shut' : 'open';
    g.save(); g.translate(q[0] + lx * 5, q[1] + (o.nod || 0) * .5 + ly * 3); g.rotate(J.rc + o.headTilt * .35); g.scale(1.05 / (o.fat || 1), 1.05); g.lineCap = 'round'; // origin: the middle of the face
    if (o.faceFn) { o.faceFn(g, o); g.restore(); return; }
    for (const s of [-1, 1]) { const x = s * 43, yy = -32;
      if (ey !== 'open') { const d = ey === 'happy' ? -22 : 12; g.beginPath(); g.moveTo(x - 20, yy + 5); g.quadraticCurveTo(x, yy + 5 + d * 1.4, x + 20, yy + 5); g.lineWidth = 8; g.strokeStyle = K0; g.stroke(); }
      else { const k = 1 - bk * .9; ink(g, () => elp(g, x, yy, 25, 34 * k, '#FFF8F4'), 2.6); elp(g, x - s * 3 + lx * 9, yy + 3 + ly * 11 * k, 11.5, 19 * k, K0); if (k > .5) elp(g, x - s * 3 + lx * 9 + 4, yy - 5 + ly * 11, 3.8, 4.6, '#fff'); }
      g.lineWidth = 12; g.strokeStyle = K0; g.beginPath(); g.ellipse(x, yy, 41, 43, 0, 0, TAU); g.stroke(); g.beginPath(); g.moveTo(s * 85, yy - 2); g.lineTo(s * 111 * (o.fat || 1) / 1.05 - lx * 5, yy - 8); g.stroke();
      const br = (o.brows || 0) * 9; g.beginPath(); g.moveTo(s * 24, yy - 62 - br); g.quadraticCurveTo(s * 42, yy - 78 - br, s * 62, yy - 61 - br); g.stroke(); }
    g.globalAlpha = ey === 'happy' ? .5 : .24; for (const s of [-1, 1]) elp(g, s * 80, 26, 18, 11, '#EE7F5E'); g.globalAlpha = 1;
    const op = clamp(o.mouth || 0), mw = 1 + (o.wide || 0) * .16; g.translate(0, 33); g.scale(mw, 1);
    if (op < .07 && o.hmm > .5) { g.beginPath(); g.moveTo(-12, 12); g.quadraticCurveTo(4, 16, 20, 5); g.lineWidth = 8; g.strokeStyle = '#5A302A'; g.stroke(); }
    else if (op < .07) { g.beginPath(); g.moveTo(-28, 0); g.quadraticCurveTo(0, 26, 28, 0); g.lineWidth = 8; g.strokeStyle = '#5A302A'; g.stroke(); }
    else { g.scale(1, .24 + op * .96); g.beginPath(); g.moveTo(-35, 4); g.quadraticCurveTo(-35, -2, -27, -1); g.quadraticCurveTo(0, 5, 27, -1); g.quadraticCurveTo(35, -2, 35, 4); g.bezierCurveTo(32, 32, 18, 45, 0, 45); g.bezierCurveTo(-18, 45, -32, 32, -35, 4); g.fillStyle = '#5A302A'; ink(g, () => g.fill(), 3); g.clip(); elp(g, 0, 42, 25, 21, '#F45C55'); }
    g.restore();
  },
  teacherB(g, t, o, C, J) {
    const B = J.B, y = '#FFD046';
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K], ch = CH(L);
      shoe(g, L, s, null, [['#FFF3F0', [[-45, 2], [48, 2], [60, 14], [67, 34], [67, 50], [60, 56], [-40, 56], [-46, 50]], 0]], C); ink(g, () => tube(g, ch, k => lerp(112, 98, k), y, 0, 1, false, true, 1)); }
    // the whole banana: head and body in one skin, carried by the spine
    ink(g, () => shape(g, W(B, [[594, 300], [592, 342], [580, 380], [575, 430], [577, 490], [584, 560], [592, 660], [590, 770], [640, 812], [702, 822], [770, 812], [830, 770], [832, 660], [826, 560], [812, 500], [800, 440], [780, 396], [750, 350], [718, 318], [697, 305], [684, 286], [678, 270], [630, 268]]), y, 1));
    g.save(); { const p = B(634, 290); g.translate(...p); g.rotate(o.stem || 0); g.translate(-p[0], -p[1]); }
    ink(g, () => shape(g, W(B, [[590, 304], [580, 288], [569, 266], [572, 256], [590, 246], [630, 234], [662, 228], [672, 233], [678, 250], [681, 274], [660, 275], [634, 281], [606, 292]]), '#74462B', 1)); g.restore();
    // shirt
    const shirt = W(B, [[584, 545], [600, 530], [640, 538], [690, 564], [746, 606], [780, 570], [816, 530], [824, 538], [828, 560], [832, 660], [842, 758], [836, 763], [774, 766], [768, 762], [757, 728], [746, 762], [740, 766], [592, 766], [590, 680]]); J.torso = shirt; ink(g, () => poly(g, shirt, '#4A9BCB'));
    const FL = [[693, 632, 34], [640, 694, 31], [794, 690, 33], [735, 741, 28]]; for (const [x, y_, r] of FL) { const p = B(x, y_); g.save(); g.translate(...p); g.rotate(J.rc); petal(g, r); g.restore(); }
    ink(g, () => poly(g, W(B, [[640, 538], [690, 564], [711, 580], [676, 604], [662, 598], [626, 560]]), '#3F86B3'), 3.4);
    const st = { skin: y, sleeve: '#4A9BCB', len: .5, w0: 12, w1: 34 }; arms(g, C, J, o, st, st, (K, A) => { const ch = chain(A.sh, A.el, A.wr, .4), [x, yy] = at(ch, .25); g.save(); g.translate(x, yy); petal(g, 26); g.restore(); }, () => {
    { const a = B(800, 560), b = B(760, 660), c = B(680, 716); g.beginPath(); g.moveTo(...a); g.quadraticCurveTo(...b, ...c); g.lineWidth = 29; g.lineCap = 'butt'; g.strokeStyle = '#7F5032'; ink(g, () => g.stroke()); }
      ink(g, () => poly(g, W(B, [[746, 606], [816, 530], [826, 545], [828, 562], [820, 596], [776, 580]]), '#3F86B3'), 3.4);
      // bag swings from the strap
      const p = J.pel(640, 702); g.save(); g.translate(...p); g.rotate(o.hair * .6); g.translate(-640, -702); ink(g, () => poly(g, [[560, 692], [570, 689], [682, 697], [696, 706], [694, 730], [682, 790], [676, 804], [664, 809], [556, 800], [540, 794], [536, 780], [544, 740]], '#74462B')); ink(g, () => poly(g, [[560, 692], [568, 689], [676, 697], [669, 720], [662, 748], [652, 757], [550, 748], [542, 740]], '#9A5C2C'), 3.4); ink(g, () => poly(g, [[590, 728], [612, 728], [610, 744], [606, 758], [584, 756]], '#C08A48'), 2.6); g.restore(); });
    // face: rides the chest
    const q = J.che(700, 470); g.save(); g.translate(q[0], q[1] + o.nod * .5); g.rotate(J.rc + o.headTilt * .35); g.translate(-700, -470);
    const [lx, ly] = o.look || [0, 0], bk = o.blink || 0, ey = o.eyes === 'happy' ? 'happy' : bk > .75 ? 'shut' : 'open';
    for (const [x, yy, rx, ry, px] of [[676, 449, 25, 35, 5], [748, 434, 25, 33, -5]]) { if (ey === 'happy' || ey === 'shut') { const d = ey === 'happy' ? -22 : 12; g.beginPath(); g.moveTo(x - 20, yy + 5); g.quadraticCurveTo(x, yy + 5 + d * 1.4, x + 20, yy + 5); g.lineWidth = 8; g.lineCap = 'round'; g.strokeStyle = '#2b2425'; g.stroke(); }
      else { const q = 1 - bk * .9; ink(g, () => elp(g, x, yy, rx, ry * q, '#FFF8F4'), 2.6); elp(g, x + px * .6 + lx * 9, yy + 4 + ly * 11 * q, 11, 19 * q, '#2b2425'); if (q > .5) elp(g, x + px * .6 + lx * 9 + 4, yy - 4 + ly * 11, 3.8, 4.6, '#fff'); } }
    g.lineWidth = 12; g.strokeStyle = '#2b2425'; g.lineCap = 'round'; g.beginPath(); g.ellipse(674, 447, 41, 44, 0, 0, TAU); g.stroke(); g.beginPath(); g.ellipse(759, 431, 39, 43, 0, 0, TAU); g.stroke(); g.beginPath(); g.moveTo(632, 450); g.lineTo(579, 470); g.stroke();
    g.globalAlpha = ey === 'happy' ? .5 : .22; for (const [x, y_, w] of [[634, 506, 19], [792, 478, 13]]) elp(g, x, y_, w, 11, '#EE7F5E'); g.globalAlpha = 1;
    const br = (o.brows || 0) * 9; for (const [a, b, c] of [[[640, 392], [652, 374], [670, 375]], [[717, 368], [734, 360], [746, 370]]]) { g.beginPath(); g.moveTo(a[0], a[1] - br); g.quadraticCurveTo(b[0], b[1] - br, c[0], c[1] - br); g.lineWidth = 12; g.stroke(); }
    const op = clamp(o.mouth || 0), mw = 1 + (o.wide || 0) * .16; g.save(); g.translate(727, 492); g.scale(mw, 1); // shut = a smile; open = the dance's own mouth, as tall as the voice is loud
    if (op < .07 && o.hmm > .5) { g.beginPath(); g.moveTo(-14, 12); g.quadraticCurveTo(4, 14, 20, 2); g.lineWidth = 8; g.strokeStyle = '#5A302A'; g.stroke(); }
    else if (op < .07) { g.beginPath(); g.moveTo(-28, 4); g.quadraticCurveTo(2, 26, 28, -2); g.lineWidth = 8; g.strokeStyle = '#5A302A'; g.stroke(); }
    else { g.scale(1, .24 + op * .96); g.beginPath(); g.moveTo(-34, 6); g.quadraticCurveTo(-35, 1, -27, 1); g.quadraticCurveTo(4, 6, 24, -3); g.quadraticCurveTo(33, -5, 33, 5); g.quadraticCurveTo(31, 40, 8, 45); g.quadraticCurveTo(-26, 46, -34, 6); g.fillStyle = '#5A302A'; ink(g, () => g.fill(), 3); g.clip(); elp(g, -6, 40, 28, 22, '#F45C55', .3); }
    g.restore();
    g.restore();
  },
  john(g, t, o, C, J) { // Bogie's body, sandy hair: navy overshirt with rolled sleeves, white tee, cargo trousers, headphones, black backpack
    const B = J.B, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), PANT = '#D6B88C', PD = '#B8966A', TOP = '#33507F', TD = '#263D64', TL = '#4A6A9C', BAG = '#3C3A42', BD = '#2A282F';
    { const k = p([[1082, 494], [1120, 486], [1196, 496], [1228, 536], [1234, 620], [1218, 664], [1124, 672], [1030, 664], [1016, 620], [1022, 536], [1052, 496]]); ink(g, () => fl(g, k, BAG)); inside(g, k, () => fl(g, p([[1000, 604], [1250, 598], [1250, 690], [1000, 690]]), BD)); }
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#FFFAF6', [[-38, 8], [-34, -8], [4, -12], [30, -6], [54, 10], [67, 30], [66, 46], [58, 50], [-32, 50], [-39, 46]], 1], ['#F7C344', [[2, 34], [10, 14], [22, 22], [44, 16], [32, 34]], 1], ['#E4DFE4', [[-37, 41], [66, 41], [65, 48], [58, 50], [-32, 50], [-38, 47]], 0]], C); }
    const hips = p([[1060, 655], [1124, 650], [1190, 655], [1199, 705], [1196, 742], [1160, 764], [1122, 772], [1086, 764], [1050, 742], [1047, 705]]);
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(86, 84, k), PANT, 0, 1, false, true, 1); fl(g, hips, PANT); });
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K]; SL(g, [[L.hip[0] - s * 8, L.hip[1] + 50], [L.knee[0] - s * 8, L.knee[1]], [L.ank[0] - s * 8, L.ank[1] - 26]], 4, PD); const [x, y, a] = at(CH(L), .42); g.save(); g.translate(x, y); g.rotate(a - Math.PI / 2); g.translate(s * 25, 0); ink(g, () => { rr(g, -21, -22, 42, 56, 7); g.fillStyle = PANT; g.fill(); }, 3); ink(g, () => { rr(g, -22, -28, 44, 20, 6); g.fillStyle = '#E2C79F'; g.fill(); }, 3); g.restore(); } SL(g, W(B, [[1124, 742], [1124, 760], [1123, 772]]), 4, PD);
    const tee = p([[1098, 480], [1086, 500], [1084, 600], [1084, 672, 1], [1124, 680], [1166, 672, 1], [1166, 600], [1164, 500], [1152, 480]]); ink(g, () => fl(g, tee, '#FFF8F3')); SL(g, W(B, [[1100, 630], [1118, 638], [1132, 630]]), 4, '#E7DCE6');
    const T = [[1098, 480], [1074, 488], [1060, 508], [1060, 560], [1058, 620], [1050, 690, 1], [1124, 694], [1202, 690, 1], [1194, 620], [1192, 560], [1192, 508], [1178, 488], [1152, 480]]; J.torso = W(B, T);
    for (const s of [-1, 1]) { const x = v => 1125 + s * v, k = p([[x(28), 478], [x(52), 487], [x(66), 508], [x(66), 560], [x(68), 620], [x(75), 690, 1], [x(50), 697], [x(27), 692, 1], [x(30), 600], [x(31), 530]]); ink(g, () => fl(g, k, TOP)); inside(g, k, () => { if (s > 0) fl(g, p([[1182, 500], [1172, 600], [1176, 710], [1220, 710], [1220, 500]]), TD); SL(g, W(B, [[x(34), 520], [x(34), 600], [x(32), 690]]), 5, TL); }); for (const y of [572, 612, 652]) { const c = B(x(40), y); elp(g, c[0], c[1], 3.4, 3.4, '#E9C27A'); }
      const q = p([[x(40), 482], [x(53), 487], [x(58), 520], [x(58), 560, 1], [x(46), 560, 1], [x(45), 530]]); ink(g, () => fl(g, q, BAG), 3); }
    neck(g, C, J, 25, 30); SL(g, W(B, [[1098, 486], [1126, 520], [1154, 486]]), 8, '#F3E6E6');
    const st = { skin: C.skin, sleeve: TOP, len: .7, w0: 14, w1: 24, cuff: TL }; arms(g, C, J, o, st, st, (K, A) => { if (K !== 'R') return; const x = lerp(A.el[0], A.wr[0], .86), y = lerp(A.el[1], A.wr[1], .86), a = Math.atan2(A.wr[1] - A.el[1], A.wr[0] - A.el[0]); g.save(); g.translate(x, y); g.rotate(a); ink(g, () => { rr(g, -6, -22, 12, 44, 4); g.fillStyle = BD; g.fill(); }, 2.5); ink(g, () => { rr(g, -11, -12, 22, 24, 6); g.fillStyle = '#45434E'; g.fill(); }, 2.5); g.restore(); });
    for (const s of [-1, 1]) { const q = J.che(1125 + s * 47, 486); g.save(); g.translate(...q); g.rotate(J.rc + s * .16); g.scale(s, 1); ink(g, () => elp(g, -3, 0, 22, 31, '#2F2C36')); ink(g, () => elp(g, 7, 0, 18, 27, '#C9CBD8'), 3); elp(g, 9, 0, 10, 17, '#E9EAF2'); g.restore(); }
    const end = headAt(g, t, o, J, 'john', C); face(g, t, o, 'john', C); end();
  },
  max(g, t, o, C, J) { // Bogie's body, dressed as Max: blue hoodie, tan trousers, two-strap backpack
    const B = J.B, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), PANT = '#DDBB90', PD = '#C19C6E', TOP = '#3F74CC', TD = '#2F59A8', BAG = '#8A5738', BD = '#6F442C';
    { const k = p([[1082, 494], [1120, 486], [1196, 496], [1228, 536], [1234, 620], [1218, 664], [1124, 672], [1030, 664], [1016, 620], [1022, 536], [1052, 496]]); ink(g, () => fl(g, k, BAG)); inside(g, k, () => fl(g, p([[1000, 604], [1250, 598], [1250, 690], [1000, 690]]), BD)); }
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#FFFAF6', [[-38, 8], [-34, -8], [4, -12], [30, -6], [54, 10], [67, 30], [66, 46], [58, 50], [-32, 50], [-39, 46]], 1], ['#DCE3F2', [[-37, 41], [66, 41], [65, 48], [58, 50], [-32, 50], [-38, 47]], 0]], C); }
    const hips = p([[1060, 655], [1124, 650], [1190, 655], [1199, 705], [1196, 742], [1160, 764], [1122, 772], [1086, 764], [1050, 742], [1047, 705]]);
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(86, 82, k), PANT, 0, 1, false, true, 1); fl(g, hips, PANT); });
    for (const K of 'LR') { const L = J['leg' + K]; SL(g, [[L.hip[0], L.hip[1] + 40], L.knee, [L.ank[0], L.ank[1] - 22]], 4, PD); } SL(g, W(B, [[1124, 742], [1124, 760], [1123, 772]]), 4, PD);
    const T = [[1098, 480], [1074, 488], [1060, 508], [1060, 560], [1059, 620], [1054, 682, 1], [1124, 692], [1198, 682, 1], [1193, 620], [1192, 560], [1192, 508], [1178, 488], [1152, 480]]; J.torso = W(B, T); const tp = p(T); ink(g, () => fl(g, tp, TOP));
    inside(g, tp, () => { fl(g, p([[1198, 500], [1172, 520], [1168, 600], [1176, 700], [1220, 700], [1220, 500]]), TD); fl(g, p([[1040, 664], [1124, 675], [1210, 662], [1210, 710], [1040, 710]]), TD); const k = p([[1092, 600, 1], [1156, 600, 1], [1174, 650, 1], [1172, 668, 1], [1124, 674], [1076, 668, 1], [1074, 650, 1]]); SL(g, W(B, [[1076, 664], [1078, 640], [1094, 602]]), 4, TD); SL(g, W(B, [[1094, 602], [1124, 604], [1154, 602]]), 4, TD); SL(g, W(B, [[1154, 602], [1170, 640], [1172, 664]]), 4, TD); });
    for (const s of [-1, 1]) { const q = x => 1124 + s * x, k = p([[q(34), 480], [q(54), 486], [q(60), 520], [q(60), 600], [q(57), 634, 1], [q(43), 634, 1], [q(42), 590], [q(38), 530]]); ink(g, () => fl(g, k, BAG), 3); SL(g, W(B, [[q(44), 496], [q(50), 540], [q(50), 610]]), 3, '#A8744F'); }
    neck(g, C, J, 25, 30);
    const st = { skin: C.skin, sleeve: TOP, len: .9, w0: 14, w1: 18, cuff: TD }; arms(g, C, J, o, st, st);
    { const k = p([[1094, 462], [1072, 472], [1062, 490], [1072, 508], [1100, 522], [1124, 540, 1], [1152, 522], [1180, 508], [1190, 490], [1180, 472], [1158, 462], [1152, 486], [1126, 512, 1], [1100, 486]]); ink(g, () => fl(g, k, TOP)); inside(g, k, () => { SL(g, W(B, [[1096, 474], [1106, 500], [1126, 518]]), 9, TD); SL(g, W(B, [[1156, 474], [1146, 500], [1126, 518]]), 9, TD); });
      for (const x of [1106, 1144]) { const a = B(x, 530), b = B(x + o.hair * 20, 576); ink(g, () => SL(g, [a, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], b], 5, '#FFFDF8'), 2); } }
    const end = headAt(g, t, o, J, 'max', C); face(g, t, o, 'max', C); end();
  },
  bogie(g, t, o, C, J) {
    const B = J.B, SU = o.suit, PANT = SU ? '#2F3A66' : '#54505E', PD = SU ? '#252E54' : '#433F4D', TOP = SU ? '#36437A' : '#FFF8F3', TD = SU ? '#2B3665' : '#E7DCE6', p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]]));
    if (!SU) { const k = p([[1140, 496], [1196, 504], [1226, 540], [1232, 620], [1216, 668], [1150, 672]]); ink(g, () => fl(g, k, '#8A5738')); inside(g, k, () => { fl(g, p([[1140, 600], [1240, 596], [1240, 690], [1140, 690]]), '#6F442C'); }); }
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#FFFAF6', [[-38, 8], [-34, -8], [4, -12], [30, -6], [54, 10], [67, 30], [66, 46], [58, 50], [-32, 50], [-39, 46]], 1], ['#E9DDE4', [[-37, 41], [66, 41], [65, 48], [58, 50], [-32, 50], [-38, 47]], 0]], C); }
    const hips = p([[1060, 655], [1124, 650], [1190, 655], [1199, 705], [1196, 742], [1160, 764], [1122, 772], [1086, 764], [1050, 742], [1047, 705]]);
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(86, 82, k), PANT, 0, 1, false, true, 1); fl(g, hips, PANT); });
    for (const K of 'LR') { const L = J['leg' + K], q = [[L.hip[0], L.hip[1] + 40], L.knee, [L.ank[0], L.ank[1] - 22]]; SL(g, q, 4, PD); } SL(g, W(B, [[1124, 742], [1124, 760], [1123, 772]]), 4, PD);
    const T = [[1098, 480], [1074, 488], [1060, 508], [1062, 560], [1057, 620], [1046, 682, 1], [1124, 692], [1202, 682, 1], [1193, 620], [1190, 560], [1192, 508], [1178, 488], [1152, 480]]; J.torso = W(B, T); const tp = p(T); ink(g, () => fl(g, tp, TOP));
    inside(g, tp, () => { fl(g, p([[1196, 500], [1168, 520], [1164, 600], [1174, 700], [1220, 700], [1220, 500]]), TD); fl(g, p([[1050, 664], [1124, 676], [1200, 662], [1200, 700], [1050, 700]]), TD); const q = (a, b, c) => SL(g, W(B, [a, b, c]), 4, TD); q([1070, 598], [1084, 610], [1090, 628]); q([1074, 640], [1094, 642], [1108, 634]); });
    neck(g, C, J, 25, 30); { const a = W(B, [[1096, 484], [1126, 520], [1156, 484]]); if (!SU) SL(g, a, 8, '#F3E6E6'); }
    if (SU) { fl(g, p([[1094, 482, 1], [1156, 482, 1], [1124, 606, 1]]), '#FFFDF8'); fl(g, p([[1094, 478, 1], [1076, 484], [1070, 530, 1], [1122, 610, 1], [1100, 530]]), '#50609F'); fl(g, p([[1156, 478, 1], [1172, 484], [1180, 530, 1], [1126, 610, 1], [1150, 530]]), '#465690'); ink(g, () => { fl(g, p([[1124, 502], [1098, 487], [1098, 518]]), '#F0634D'); fl(g, p([[1124, 502], [1150, 487], [1150, 518]]), '#F0634D'); const c = B(1124, 502); elp(g, c[0], c[1], 7, 8, '#D94F3C'); }, 3); for (const y of [628, 652]) { const c = B(1124, y); elp(g, c[0], c[1], 4, 4, '#FFD25E'); } }
    else { const k = p([[1146, 478], [1172, 484], [1188, 510], [1193, 570], [1194, 650, 1], [1182, 610], [1170, 566], [1160, 520]]); ink(g, () => fl(g, k, '#7A4A31'), 3); SL(g, W(B, [[1158, 490], [1178, 540], [1183, 620]]), 3, '#9B6546'); }
    const st = SU ? { skin: C.skin, sleeve: TOP, len: .92, w0: 12, w1: 18, cuff: '#FFFDF8' } : { skin: C.skin, sleeve: TOP, len: .44, w0: 14, w1: 34 }; arms(g, C, J, o, st, st);
    const end = headAt(g, t, o, J, 'bogie', C); face(g, t, o, 'bogie', C); end();
  },
  may(g, t, o, C, J) { // cream hoodie, denim skirt, white socks and sneakers, pink backpack
    const B = J.B, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), TOP = '#FFF3E2', TD = '#EBD8C6', BAG = '#F59CAC', BD = '#DB7C90';
    let end = headAt(g, t, o, J, 'may', C); bun(g, o.hair); end();
    { const k = p([[404, 488], [440, 480], [500, 488], [528, 524], [534, 598], [520, 640], [440, 648], [360, 640], [346, 598], [352, 524], [380, 488]]); ink(g, () => fl(g, k, BAG)); inside(g, k, () => fl(g, p([[330, 588], [550, 584], [550, 670], [330, 670]]), BD)); }
    for (const [K, s, c, cd] of [['L', -1, '#FFCFAA', '#F4A985'], ['R', 1, '#FCC49D', '#EE9F7A']]) { const L = J['leg' + K], ch = CH(L);
      shoe(g, L, s, null, [['#FFFAF6', [[-34, 6], [-31, -8], [4, -12], [28, -6], [46, 8], [56, 24], [55, 38], [48, 42], [-28, 42], [-34, 38]], 1], ['#F9BFC8', [[-33, 33], [56, 33], [55, 39], [48, 42], [-28, 42], [-34, 39]], 0]], C);
      ink(g, () => tube(g, ch, k => lerp(70, 60, k), c, .2, 1, false, false, 1)); tube(g, ch, k => 60, cd, .12, .3, false, false, 1); ink(g, () => tube(g, ch, k => 63, '#FFFAF6', .8, 1, false, false, 1)); tube(g, ch, k => 58, '#EADFE6', .8, .835, false, false, 1); }
    const sk = p([[392, 648], [488, 648], [508, 680], [530, 728, 1], [484, 742], [440, 746], [396, 742], [350, 728, 1], [372, 680]]); ink(g, () => fl(g, sk, '#5F8FC2')); inside(g, sk, () => { fl(g, p([[484, 600], [550, 600], [560, 760], [500, 760]]), '#4A78AA'); SL(g, W(B, [[356, 716], [440, 732], [526, 716]]), 3, '#8DB4DD'); for (const [a, b] of [[412, 402], [468, 480]]) SL(g, W(B, [[a, 668], [(a + b) / 2, 700], [b, 740]]), 3.4, '#4A78AA'); });
    const T = [[418.4, 474.0], [398.5, 481.2], [386.9, 499.2], [386.9, 546.0], [386.1, 600.0], [381.9, 655.8, 1], [440.0, 664.8], [501.4, 655.8, 1], [497.3, 600.0], [496.4, 546.0], [496.4, 499.2], [484.8, 481.2], [463.2, 474.0]]; J.torso = W(B, T); const tp = p(T); ink(g, () => fl(g, tp, TOP));
    inside(g, tp, () => { fl(g, p([[501.4, 492.0], [479.8, 510.0], [476.5, 582.0], [483.2, 672.0], [519.7, 672.0], [519.7, 492.0]]), TD); fl(g, p([[370.3, 639.6], [440.0, 649.5], [511.4, 637.8], [511.4, 681.0], [370.3, 681.0]]), TD); const k = p([[413.4, 582.0, 1], [466.6, 582.0, 1], [481.5, 627.0, 1], [479.8, 643.2, 1], [440.0, 648.6], [400.2, 643.2, 1], [398.5, 627.0, 1]]); SL(g, W(B, [[400.2, 639.6], [401.8, 618.0], [415.1, 583.8]]), 4, TD); SL(g, W(B, [[415.1, 583.8], [440.0, 585.6], [464.9, 583.8]]), 4, TD); SL(g, W(B, [[464.9, 583.8], [478.2, 618.0], [479.8, 639.6]]), 4, TD); });
    for (const s of [-1, 1]) { const q = x => 440 + s * x * .83, k = p([[q(34), 474.0], [q(54), 479.4], [q(60), 510.0], [q(60), 582.0], [q(57), 612.6, 1], [q(43), 612.6, 1], [q(42), 573.0], [q(38), 519.0]]); ink(g, () => fl(g, k, BAG), 3); SL(g, W(B, [[q(44), 488.4], [q(50), 528.0], [q(50), 591.0]]), 3, '#FBC3CC'); }
    neck(g, C, J, 21, 28);
    const st = { skin: C.skin, sleeve: TOP, len: .9, w0: 13, w1: 18, cuff: TD }; arms(g, C, J, o, st, st);
    { const k = p([[415.1, 457.8], [396.8, 466.8], [388.5, 483.0], [396.8, 499.2], [420.1, 511.8], [440.0, 528.0, 1], [463.2, 511.8], [486.5, 499.2], [494.8, 483.0], [486.5, 466.8], [468.2, 457.8], [463.2, 479.4], [441.7, 502.8, 1], [420.1, 479.4]]); ink(g, () => fl(g, k, TOP)); inside(g, k, () => { SL(g, W(B, [[416.8, 468.6], [425.1, 492.0], [441.7, 508.2]]), 9, TD); SL(g, W(B, [[466.6, 468.6], [458.3, 492.0], [441.7, 508.2]]), 9, TD); });
      for (const x of [425, 457]) { const a = B(x, 520), b = B(x + o.hair * 20, 562); ink(g, () => SL(g, [a, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], b], 5, '#F59CAC'), 2); } }
    end = headAt(g, t, o, J, 'may', C); face(g, t, o, 'may', C); FLW(g, -8.6, -87.4, 3.7); end();
  },
  torto(g, t, o, C, J) { // olive field jacket, cream shirt, mustard bow tie, khaki shorts, pocket watch, green sneakers, turtle-shell backpack
    const B = J.B, p = a => PH(W(B, a).map((q, i) => [...q, a[i][2]])), PANT = '#DDC199', PD = '#BFA072', TOP = '#6B7344', TD = '#525A33', TL = '#8A9160', SH = '#5E8C46', SD = '#47702F';
    { const k = p([[1124, 478], [1190, 486], [1236, 520], [1256, 590], [1240, 662], [1190, 694], [1124, 700], [1058, 694], [1008, 662], [992, 590], [1012, 520], [1058, 486]]); ink(g, () => fl(g, k, '#8A5738')); const q = p([[1124, 490], [1184, 498], [1224, 530], [1242, 590], [1228, 652], [1184, 682], [1124, 688], [1064, 682], [1020, 652], [1006, 590], [1024, 530], [1064, 498]]); fl(g, q, SH); inside(g, q, () => { for (const s of [-1, 1]) for (const [a, b] of [[[60, 548], [130, 520]], [[60, 596], [130, 596]], [[60, 640], [130, 662]]]) SL(g, W(B, [[1124 + s * a[0], a[1]], [1124 + s * (a[0] + b[0]) / 2, (a[1] + b[1]) / 2], [1124 + s * b[0], b[1]]]), 5, SD); }); }
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K], ch = CH(L);
      shoe(g, L, s, null, [['#6B8A4A', [[-38, 4], [-34, -16], [4, -18], [30, -8], [54, 10], [67, 30], [66, 46], [58, 50], [-32, 50], [-39, 46]], 1], ['#FFF4E2', [[40, 12], [56, 14], [68, 32], [66, 44], [42, 40]], 1], ['#FFF4E2', [[-38, 38], [67, 38], [66, 47], [58, 51], [-32, 51], [-39, 47]], 0], ['#F7C344', [[-8, 8], [2, 0], [14, 8], [10, 22], [-4, 22]], 1]], C);
      ink(g, () => tube(g, ch, k => lerp(64, 60, k), C.skin, 0, 1, false, true, 1)); tube(g, ch, () => 60, '#F5A06A', .4, .56, false, false, 1); ink(g, () => tube(g, ch, () => 65, '#FFF6EA', .86, 1, false, false, 1)); }
    const hips = p([[1056, 655], [1124, 650], [1194, 655], [1201, 705], [1198, 742], [1160, 764], [1122, 772], [1086, 764], [1048, 742], [1045, 705]]);
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(86, 92, k * 2), PANT, 0, .48, false, true, 1); fl(g, hips, PANT); }); for (const K of 'LR') ink(g, () => tube(g, CH(J['leg' + K]), () => 94, '#EAD3B0', .4, .49, false, false, 1), 3); SL(g, W(B, [[1124, 736], [1124, 756], [1123, 772]]), 4, PD);
    const tee = p([[1098, 480], [1080, 500], [1076, 600], [1076, 668, 1], [1124, 676], [1174, 668, 1], [1174, 600], [1170, 500], [1152, 480]]); ink(g, () => fl(g, tee, '#FFF3DC')); for (const y of [570, 600, 630]) { const c = B(1124, y); elp(g, c[0], c[1], 3.2, 3.2, '#CDB48F'); }
    const belt = p([[1070, 660, 1], [1124, 667], [1180, 660, 1], [1180, 680, 1], [1124, 687], [1070, 680, 1]]); ink(g, () => fl(g, belt, '#7A4B2C'), 3); { const q = B(1124, 676); ink(g, () => { rr(g, q[0] - 13, q[1] - 10, 26, 20, 4); g.fillStyle = '#F2C14A'; g.fill(); }, 2.5); rr(g, q[0] - 6, q[1] - 4, 12, 8, 2); g.fillStyle = '#7A4B2C'; g.fill(); }
    J.torso = W(B, [[1098, 480], [1070, 488], [1054, 508], [1054, 560], [1052, 620], [1044, 700, 1], [1124, 704], [1206, 700, 1], [1198, 620], [1196, 560], [1196, 508], [1180, 488], [1152, 480]]);
    for (const s of [-1, 1]) { const x = v => 1125 + s * v, k = p([[x(26), 478], [x(54), 487], [x(71), 508], [x(71), 560], [x(74), 620], [x(82), 700, 1], [x(58), 707], [x(38), 702, 1], [x(38), 600], [x(36), 530]]); ink(g, () => fl(g, k, TOP)); inside(g, k, () => { if (s > 0) fl(g, p([[1186, 500], [1178, 600], [1184, 720], [1226, 720], [1226, 500]]), TD); SL(g, W(B, [[x(41), 520], [x(42), 600], [x(43), 700]]), 5, TL); });
      const l = p([[x(24), 476, 1], [x(50), 484], [x(60), 520, 1], [x(38), 556, 1], [x(30), 520]]); ink(g, () => fl(g, l, TL), 3); }
    { const a = B(1086, 682), c = B(1076 + o.hair * 30, 742); SL(g, [a, [a[0] - 16, (a[1] + c[1]) / 2 + 12], [c[0], c[1] - 12]], 3.4, '#D9A52F'); ink(g, () => elp(g, c[0], c[1], 15, 15, '#F2C14A'), 3); elp(g, c[0], c[1], 10, 10, '#FFFDF5'); SL(g, [[c[0], c[1] - 6], [c[0], c[1]], [c[0] + 4, c[1] + 2]], 2.2, '#4A352A'); }
    neck(g, C, J, 25, 26);
    const st = { skin: C.skin, sleeve: TOP, len: .76, w0: 16, w1: 22, cuff: TL }; arms(g, C, J, o, st, st);
    { const c = J.che(1125, 506); g.save(); g.translate(...c); g.rotate(J.rc + o.hair * .3); ink(g, () => { for (const s of [-1, 1]) fl(g, PH([[0, -5], [s * 16, -15], [s * 30, -13], [s * 31, 0], [s * 30, 13], [s * 16, 13], [0, 6]]), '#F5B82E'); }, 3.4); for (const s of [-1, 1]) SL(g, [[s * 9, 0], [s * 16, -2], [s * 22, -5]], 3, '#D8961A'); ink(g, () => elp(g, 0, 0, 7.5, 9, '#E5A41F'), 3); g.restore(); }
    const end = headAt(g, t, o, J, 'torto', C); face(g, t, o, 'torto', C); end();
  },
  copy(g, t, o, C, J) { // extra pose values: jig (belly wobble), sign 0..1, glint 0..1
    const GR = '#86B548', GD = '#5E8F38', GL = '#A5CC68', j = o.jig || 0, B = (x, y) => { const k = Math.sin(clamp((y - 250) / 260) * Math.PI); return J.B(222 + (x - 222) * (1.1 + .14 * k + j * k), y + j * 26 * k); }, F = C.skin;
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K]; ink(g, () => tube(g, CH(L), k => lerp(100, 78, k), '#AE7036', 0, 1, false, true, 1));
      g.save(); g.translate(...L.ank); g.scale(s, 1); g.translate(0, 30); g.rotate(L.r * s); g.translate(0, -30); ink(g, () => shape(g, [[-40, 8], [-30, -6], [10, -10], [36, -2], [52, 14], [52, 27], [40, 31], [-34, 31], [-42, 24]], '#5B3B2B', 1)); for (const x of [8, 24, 40]) line(g, [[x, 17], [x + 2, 27]], 3.5, '#43291d'); g.restore(); }
    // pear body, pale tummy, open daisy shirt
    ink(g, () => shape(g, W(B, [[150, 262], [112, 290], [82, 350], [66, 420], [80, 478], [130, 506], [222, 512], [314, 506], [364, 478], [378, 420], [362, 350], [332, 290], [294, 262]]), F, 1));
    shape(g, W(B, [[222, 300], [176, 330], [158, 400], [172, 468], [222, 488], [272, 468], [286, 400], [268, 330]]), '#CF9457', 1);
    { const bp = PH(W(B, [[150, 262], [112, 290], [82, 350], [66, 420], [80, 478], [130, 506], [222, 512], [314, 506], [364, 478], [378, 420], [362, 350], [332, 290], [294, 262]])); inside(g, bp, () => { fl(g, PH(W(B, [[330, 440], [352, 470], [300, 494], [222, 500], [130, 496], [60, 470], [60, 540], [390, 540], [400, 420]])), '#A5672F'); }); }
    const sh = s => [[222 + s * 42, 258], [222 + s * 96, 268], [222 + s * 126, 310], [222 + s * 146, 366], [222 + s * 157, 426], [222 + s * 146, 440], [222 + s * 74, 448], [222 + s * 62, 436], [222 + s * 58, 370], [222 + s * 48, 310]];
    for (const s of [-1, 1]) { const q = sh(s), k = PH(W(B, q).map((v, i) => [...v, [0, 5, 6, 7].includes(i) ? 1 : 0])); ink(g, () => fl(g, k, GR)); inside(g, k, () => {
      if (s > 0) fl(g, PH(W(B, [[346, 300], [350, 360], [356, 460], [400, 460], [400, 300]])), GD);
      for (const [x, y, a] of [[52, 326, .5], [78, 372, -.6], [66, 424, .8], [112, 378, .3], [134, 428, -.5], [98, 300, 1]]) { const v = B(222 + s * x, y); g.save(); g.translate(...v); g.rotate(J.rc + a * s); for (const u of [-.5, .5]) { g.save(); g.rotate(u); elp(g, 0, -9, 4.4, 10, GD); g.restore(); } g.restore(); } });
      SL(g, W(B, [[222 + s * 50, 300], [222 + s * 61, 370], [222 + s * 66, 438]]), 4, GL); } J.torso = W(B, [...sh(-1).slice(0, 7), ...sh(1).slice(0, 7).reverse()]);
    for (const [x, y, r] of [[146, 340, 15], [138, 408, 18], [96, 424, 14], [298, 340, 15], [306, 408, 18], [348, 424, 14]]) { const q = B(x, y); g.save(); g.translate(...q); g.rotate(J.rc + x); petal(g, r); g.restore(); }
    const st = { skin: F, sleeve: GR, hem: 'rgba(50,90,30,.28)', len: .5, w0: 12, w1: 24, hand: '#6B4633' };
    const k = o.sign || 0, sc = J.che(222, lerp(470, 372, k)), tilt = -.06 * k;
    if (k > 0) for (const [K, s] of [['L', -1], ['R', 1]]) { const A = J['arm' + K], w = rot(s * 98, 14, tilt), T = [lerp(A.wr[0], sc[0] + w[0], clamp(k * 1.5)), lerp(A.wr[1], sc[1] + w[1], clamp(k * 1.5))]; A.el = ik(A.sh, T, 62, 58, -s); A.wr = T; A.a = lerp(A.a, -s * .9, k); }
    const board = () => { if (k <= 0) return; g.save(); g.translate(...sc); g.rotate(tilt); g.scale(Math.min(1, .3 + k * .7), Math.min(1, .3 + k * .7)); ink(g, () => { rr(g, -100, -58, 200, 120, 9); g.fillStyle = '#C99F6B'; g.fill(); }); rr(g, -100, -60, 200, 114, 9); g.fillStyle = '#F6DDB8'; g.fill(); for (const [x, y] of [[-88, -49], [88, -49], [-88, 43], [88, 43]]) elp(g, x, y, 4, 4, '#C08A3E');
      g.fillStyle = '#4A2C1E'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '600 76px Mitr'; { const T = o.signText || 'ก็ดี', m = g.measureText(T).width; if (m > 150) g.font = '600 ' + Math.floor(76 * 150 / m) + 'px Mitr'; g.fillText(T, 0, 0); } g.restore(); };
    const fs = (K, A) => { for (const [u, d, q] of [[.3, 8, 15], [.74, -12, 11]]) { const x = lerp(A.sh[0], A.el[0], u), y = lerp(A.sh[1], A.el[1], u); g.save(); g.translate(x + d * A.s, y); petal(g, q); g.restore(); } };
    if (k <= 0) arms(g, C, J, o, st, st, fs);
    for (const s of [-1, 1]) { const l = PH(W(B, [[222 + s * 34, 262], [222 + s * 92, 268], [222 + s * 104, 296, 1], [222 + s * 66, 330, 1], [222 + s * 46, 300]]).map((v, i) => [...v, i === 2 || i === 3 ? 1 : 0])); ink(g, () => fl(g, l, GL), 3.4); }
    // head: no neck, cheeks wider than the crown
    const hp = J.che(222, 268); g.save(); g.translate(hp[0], hp[1] + o.nod); g.rotate(J.rc * .6 + o.headTilt); g.scale(1.1 + j * .25, .98 - j * .25); g.translate(-222, -268);
    for (const [x, y, r] of [[146, 74, -.5], [298, 74, .5]]) { ink(g, () => elp(g, x, y, 27, 23, '#A96C33', r)); elp(g, x, y + 3, 14, 12, '#7C4A28', r); }
    ink(g, () => shape(g, [[222, 50], [172, 56], [132, 82], [112, 128], [98, 184], [100, 232], [130, 264], [176, 278], [222, 281], [268, 278], [314, 264], [344, 232], [346, 184], [332, 128], [312, 82], [272, 56]], F, 1));
    { const hp2 = PH([[222, 50], [172, 56], [132, 82], [112, 128], [98, 184], [100, 232], [130, 264], [176, 278], [222, 281], [268, 278], [314, 264], [344, 232], [346, 184], [332, 128], [312, 82], [272, 56]]); inside(g, hp2, () => { fl(g, PH([[322, 120], [326, 190], [312, 240], [250, 272], [150, 268], [90, 240], [90, 300], [360, 300], [370, 120]]), '#A8692F'); SL(g, [[150, 84], [176, 66], [214, 62]], 7, '#D59A5C'); }); for (const x of [128, 316]) elp(g, x, 190, 21, 12, 'rgba(240,120,80,.38)'); }
    shape(g, [[222, 134], [180, 142], [162, 180], [156, 222], [172, 252], [222, 262], [272, 252], [288, 222], [282, 180], [264, 142]], '#CF9457', 1);
    ink(g, () => shape(g, [[222, 148], [190, 152], [178, 168], [188, 188], [222, 197], [256, 188], [266, 168], [254, 152]], '#6B4633', 1), 3); SL(g, [[196, 160], [212, 154], [232, 155]], 5, '#93674F'); elp(g, 206, 173, 6.5, 8.5, '#3d261b', .3); elp(g, 238, 173, 6.5, 8.5, '#3d261b', -.3);
    g.lineWidth = 5; g.lineCap = 'round'; g.strokeStyle = '#6B4633'; g.beginPath(); g.moveTo(222, 197); g.lineTo(222, 216); g.moveTo(194, 219); g.quadraticCurveTo(210, 231, 222, 216); g.quadraticCurveTo(234, 231, 250, 219); g.stroke();
    if (o.mouth > .05) { const h = 8 + o.mouth * 24, M = PH([[203, 224, 1], [213, 225], [222, 219], [231, 225], [241, 224, 1], [236, 224 + h * .8], [222, 226 + h], [208, 224 + h * .8]]); fl(g, M, '#6A2B2B'); inside(g, M, () => elp(g, 222, 228 + h, 13, h * .5, '#F4736B')); g.lineWidth = 4; g.stroke(M); }
    // the shades
    const lens = s => [[222 + s * 12, 94], [222 + s * 90, 90], [222 + s * 93, 102], [222 + s * 90, 134], [222 + s * 72, 146], [222 + s * 38, 146], [222 + s * 20, 134]];
    const lp = s => { const q = lens(s); g.beginPath(); g.moveTo((q[0][0] + q[6][0]) / 2, (q[0][1] + q[6][1]) / 2); for (let i = 0; i < 7; i++) { const a = q[i], b = q[(i + 1) % 7]; g.arcTo(a[0], a[1], b[0], b[1], 11); } g.closePath(); };
    for (const s of [-1, 1]) { lp(s); g.fillStyle = '#1c191b'; g.fill(); g.lineWidth = 6; g.strokeStyle = '#1c191b'; g.stroke(); line(g, [[222 + s * 88, 97], [222 + s * 103, 104]], 10, '#1c191b'); } line(g, [[205, 99], [239, 99]], 10, '#1c191b');
    for (const s of [-1, 1]) { g.save(); lp(s); g.clip(); g.fillStyle = '#37363f'; g.beginPath(); g.moveTo(222 + s * 58 - 14, 86); g.lineTo(222 + s * 58 + 8, 86); g.lineTo(222 + s * 58 - 20, 150); g.lineTo(222 + s * 58 - 42, 150); g.fill();
      if (o.glint > 0 && o.glint < 1) { const x = lerp(100, 390, o.glint); g.fillStyle = 'rgba(255,255,255,.9)'; g.beginPath(); g.moveTo(x, 86); g.lineTo(x + 26, 86); g.lineTo(x - 4, 150); g.lineTo(x - 30, 150); g.fill(); } g.restore(); }
    if (o.glint > 0 && o.glint < 1) { const r = 34 * Math.sin(o.glint * Math.PI); g.save(); g.translate(316, 92); g.rotate(o.glint * 1.2); g.fillStyle = '#fff'; g.beginPath(); for (let i = 0; i < 8; i++) { const q = i % 2 ? r * .2 : r, a = i * Math.PI / 4; g.lineTo(Math.cos(a) * q, Math.sin(a) * q); } g.fill(); g.restore(); }
    g.restore();
    if (k > 0) { arms(g, C, J, { ...o, handL: 0, handR: 0 }, st, st); board(); for (const K of 'LR') { const A = J['arm' + K], s = A.s; for (const d of [-11, 0, 11]) line(g, [[A.wr[0], A.wr[1] + d], [A.wr[0] - s * 17, A.wr[1] + d]], 11, '#6B4633'); } }
  },
};
function petal(g, r) { for (let i = 0; i < 5; i++) { const a = -Math.PI / 2 + i / 5 * TAU; elp(g, Math.cos(a) * r * .58, Math.sin(a) * r * .58, r * .42, r * .36, '#fff', a); } elp(g, 0, 0, r * .28, r * .28, '#F9D21B'); }
// arms: hanging/folded ones go over the body now; raised ones are drawn after the head by pose()
let LATE = [];
function arms(g, C, J, o, sL, sR, deco, between) {
  if (o.noArms) return;
  for (const [K, st] of [['L', sL], ['R', sR]]) { if (K === 'L' && o.noL) continue; const f = () => { arm(g, C, J, K, o, st); if (deco) deco(K, J['arm' + K]); }; o['late' + K] ? LATE.push(f) : f(); }
  if (between) between();
}

// x = where the middle between the feet goes, gy = ground line, k = scale (1 = picture size)
export function puppet(g, n, t, o0, x, gy, k = 1) {
  const C = CAST[n], o = { ...REST, ...o0 }, J = solve(C, o);
  g.save(); g.translate(x + o.dx * k, gy); g.scale(k * (o.fat || 1), k); g.translate(-(o.front ? 712 : C.cx), -C.G);
  const sh = o.noShadow ? 0 : 1 - clamp(o.air / 260); g.fillStyle = `rgba(95,70,105,${.3 * sh})`; const fl = J.legL.ank[0], fr = J.legR.ank[0]; g.beginPath(); g.ellipse((fl + fr) / 2, C.G - 2, ((fr - fl) / 2 + 92) * (.6 + .4 * sh), 15 * (.6 + .4 * sh), 0, 0, TAU); g.fill();
  LATE = []; DRAW[o.front ? n + 'Front' : n](g, t, o, C, J); for (const f of LATE) f();
  if (globalThis.BONES) { g.lineCap = 'round'; const b = (...p) => { line(g, p, 5, '#FF2D87'); for (const q of p) { elp(g, q[0], q[1], 9, 9, '#fff'); elp(g, q[0], q[1], 6, 6, '#FF2D87'); } };
    const H = J.pel(C.cx, C.hip[0]), S = J.che(C.sh[0], C.sh[1]), N = J.che(...C.neck); b(H, S, N); for (const K of 'LR') { const L = J['leg' + K], A = J['arm' + K]; b(H, L.hip, L.knee, L.ank); b(S, A.sh, A.el, A.wr); } }
  g.restore();
}

// where a hand is on screen, for things that are held or picked
export function handAt(n, o0, x, gy, k, K, d = 58) { const C = CAST[n], o = { ...REST, ...o0 }, A = solve(C, o)['arm' + K]; return [x + o.dx * k + (A.wr[0] + Math.sin(A.a) * d - (o.front ? 712 : C.cx)) * k, gy + (A.wr[1] + Math.cos(A.a) * d - C.G) * k]; }

// ---------- pieces for scenes that move the arms by hand position: all in the character's own picture pixels ----------
export const ANCHOR = n => ({ chin: HEADS[n].at, neck: CAST[n].neck, sh: CAST[n].sh, G: CAST[n].G });
export function bodyOnly(g, n, t, o0 = {}) { const C = CAST[n], o = { ...REST, ...o0, noHead: 1, noArms: 1 }; LATE = []; DRAW[n](g, t, o, C, solve(C, o)); }
export function headSpace(g, n, fn) { const h = HEADS[n]; g.save(); g.translate(h.at[0], h.at[1]); g.scale(h.u * h.dir, h.u); g.translate(-1, 63.5); fn(); g.restore(); }
export function headOnly(g, n, t, o) { headSpace(g, n, () => { face(g, t, o, n, CAST[n]); if (n === 'minnie') { const s = TR.minnie.star; g.lineJoin = 'round'; starPath(g, s[0], s[1], 4.5, -Math.PI / 2 - .2); g.fillStyle = g.strokeStyle = '#FFCB2E'; g.lineWidth = 1.3; ink(g, () => { g.fill(); g.stroke(); }, 3); starPath(g, s[0] - .35, s[1] - .5, 2.6, -Math.PI / 2 - .2); g.fillStyle = '#FFE27A'; g.fill(); } }); }
export const backHair = (g, sw = 0) => headSpace(g, 'minnie', () => { g.translate(0, -85); g.rotate(sw); g.translate(0, 85); hairBack(g); });
// an arm through three given points; st: { skin, sleeve, len, w0, w1 (sleeve widths), f0, f1 (arm widths), cuff }
export function armOnly(g, sh, el, wr, st) { const mid = (a, b, k) => [0, 1].map(i => lerp(a[i], b[i], k)), line3 = (a, b) => chain(a, mid(a, b, .5), b), up = line3(sh, el), lo = line3(el, wr), sl = line3(sh, mid(sh, el, st.len)), w = k => lerp(st.w0, st.w1, k), j = lerp(st.f0, st.f1, .35), u = k => lerp(st.f0, j, k), f = k => lerp(j, st.f1, k); // two straight bones and a round elbow: no bend can crease or turn angular
  const fore = () => tube(g, lo, f, st.skin, 0, 1, false, true); if (st.only === 'fore') return ink(g, fore); ink(g, () => { tube(g, up, u, st.skin, .12, 1, true, false); fore(); });
  ink(g, () => tube(g, sl, w, st.sleeve)); if (st.cuff) ink(g, () => tube(g, sl, k => w(k) + 1, st.cuff, .84, 1, false, false)); else tube(g, sl, w, st.hem, .88, .94, false, false);
  if ((el[0] - sh[0]) * (wr[0] - el[0]) + (el[1] - sh[1]) * (wr[1] - el[1]) < .15 * Math.hypot(el[0] - sh[0], el[1] - sh[1]) * Math.hypot(wr[0] - el[0], wr[1] - el[1])) ink(g, fore); } // a folded forearm lies in front of its sleeve
