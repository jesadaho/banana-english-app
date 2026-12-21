// The bone rig shared by the whole cast.
// Every character is authored in the pixel coordinates of the user's group picture (so proportions come straight from it),
// then posed by bones: pelvis -> spine -> chest -> neck/head, shoulder -> elbow -> wrist, hip -> knee -> ankle.
// Legs are solved by IK from the planted foot, so feet stay on the ground whatever the body does.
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
  nina:     { G: 945, cx: 200, hip: [682, 42], sh: [216, 520, 56], ank: [52, 72], arm: [76, 70, 44, 36, 21], leg: [84, 98, 96], skin: '#FDB57C', skinD: '#FA9F66', neck: [228, 470], head: 'nina' },
  minnie:   { G: 925, cx: 428, hip: [690, 38], sh: [438, 502, 54], ank: [42, 54], arm: [72, 66, 42, 36, 22], leg: [72, 66, 62], skin: '#FDB67C', skinD: '#FBA365', neck: [440, 452], head: 'minnie' },
  teacherB: { G: 945, cx: 701, hip: [782, 54], sh: [712, 590, 96], ank: [56, 66], arm: [72, 66, 54, 56, 33], leg: [104, 98, 98], skin: '#FFD515', skinD: '#FFC20E', neck: [712, 560] },
  john:     { G: 908, cx: 908, hip: [650, 42], sh: [920, 442, 70], ank: [44, 58], arm: [88, 80, 54, 44, 23], leg: [92, 90, 90], skin: '#FDB880', skinD: '#FBA268', neck: [920, 377], head: 'john' },
  bogie:    { G: 940, cx: 1122, hip: [700, 38], sh: [1118, 516, 58], ank: [50, 54], arm: [80, 72, 46, 42, 24], leg: [88, 82, 78], skin: '#FDB880', skinD: '#F9A268', neck: [1126, 466], head: 'bogie' },
  torto:    { G: 930, cx: 1358, hip: [730, 42], sh: [1342, 552, 66], ank: [46, 54], arm: [70, 62, 54, 46, 22], leg: [86, 84, 84], skin: '#FDB880', skinD: '#F5935A', neck: [1342, 494], head: 'torto' },
  // Copy is measured off the user's own capybara picture: as wide as he is tall, tiny legs
  copy:     { G: 540, cx: 222, hip: [458, 66], sh: [222, 296, 128], ank: [30, 84], arm: [58, 46, 66, 54, 25], leg: [92, 84, 84], skin: '#BD7C40', skinD: '#A5672F', neck: [222, 262] },
};
for (const n in CAST) { const c = CAST[n]; c.n = n;
  const d = Math.hypot(c.ank[1] - c.hip[1], c.G - c.ank[0] - c.hip[0]); c.l1 = d * .507; c.l2 = d * .4945; } // just longer than the stance: straight legs at rest
const HEADS = { // unit head -> picture pixels: px per unit, which way it faces, where the chin sits
  bogie: { T: TR.bogie, u: 6.7, dir: -1, at: [1134, 467], c: { hair: P.bHair, brow: P.bHairD } },
  minnie: { T: TR.minnie, u: 6.15, dir: 1, at: [434, 452], c: { hair: P.mHair, brow: P.mHairD, clipY: -68 } },
  nina: { T: HD.nina, u: HD.nina.u, dir: 1, at: [228, 473], c: { brow: '#33282a' } },
  john: { T: HD.john, u: HD.john.u, dir: -1, at: [920, 378], c: { brow: '#86532b' } },
  torto: { T: HD.torto, u: HD.torto.u, dir: -1, at: [1350, 495], c: { brow: '#F0E4EA' } },
};

// ---------- pose ----------
// x, dx: root; crouch (px down), hipX (sway), hipR, bend (spine), headTilt, nod (px), hair (swing)
// armL/armR [upper, elbow, wrist]: 0 = hanging, + = outwards/up, on both sides; elbow + keeps turning the same way, - folds in over the body
// footL/footR [outward px, lift px, toe rotation]; zL/zR 'back' puts that arm behind the body
export const REST = { dx: 0, crouch: 0, hipX: 0, hipR: 0, bend: 0, headTilt: 0, nod: 0, hair: 0, air: 0, armL: [.16, .06, 0], armR: [.16, .06, 0], footL: [0, 0, 0], footR: [0, 0, 0] };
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
  if (th === 'open') { for (const [x, l, q] of [[-.6, 1.12, -.34], [-.21, 1.42, -.11], [.21, 1.4, .12], [.62, 1.06, .38]]) line(g, [[r * x, r * .9], [r * (x + Math.sin(q) * l), r * (.9 + Math.cos(q) * l)]], r * .44, c); }
  elp(g, 0, r * .55, r * .98, r * 1.12, c);
  line(g, [[-r * .5, r * .2], [-r * .98, r * .72]], r * .52, c);          // thumb, on the inner side
  if (th === 'point') line(g, [[r * .1, r], [r * .15, r * 2.1]], r * .58, c);
  if (th === 'peace') { line(g, [[-r * .2, r], [-r * .55, r * 2.2]], r * .5, c); line(g, [[r * .3, r], [r * .6, r * 2.2]], r * .5, c); }
  g.restore();
}
function arm(g, C, J, K, o, st) { // st: { skin, sleeve, len, w0, w1, cuff }
  const A = J['arm' + K], ch = chain(A.sh, A.el, A.wr, .4), [, , w0, w1] = C.arm, wf = k => lerp(w0, w1, k);
  ink(g, () => { const k0 = st.sleeve ? st.len * .6 : 0; tube(g, ch, wf, st.skin, k0, 1, true, !st.sleeve); hand(g, A, C, st.hand || st.skin, o, K); });
  if (st.sleeve) { const e = st.len, sw = k => lerp(w0 + (st.w0 ?? 8), w0 + (st.w1 ?? 16), k / e), all = () => tube(g, ch, sw, st.sleeve, 0, e), T = J.torso;
    // the sleeve grows out of the shirt: outside the body it has a full line, over the body the line only starts below the shoulder
    if (T) { g.save(); const p = new Path2D(); p.rect(-4000, -4000, 9000, 9000); T.forEach(([x, y], n) => n ? p.lineTo(x, y) : p.moveTo(x, y)); p.closePath(); g.clip(p, 'evenodd'); ink(g, all); g.restore(); ink(g, () => tube(g, ch, sw, st.sleeve, Math.min(.36, e * .6), e, false, false)); all(); } else ink(g, all);
    if (st.cuff) ink(g, () => tube(g, ch, k => sw(k) + 1, st.cuff, e - .07, e, false, false)); }
}
const W = (B, pts) => pts.map(([x, y]) => B(x, y));
function headAt(g, t, o, J, n, C) {
  const h = HEADS[n], a = J.che(h.at[0], h.at[1] + 0);
  g.save(); g.translate(a[0], a[1] + o.nod); g.rotate(J.rc * .55 + o.headTilt); g.scale(h.u * h.dir, h.u); g.translate(-1, 63.5);
  return () => g.restore();
}
function face(g, t, o, n, C) { const h = HEADS[n]; tracedHead(g, t, { look: o.look, eyes: o.eyes, brows: o.brows, browTilt: o.browTilt, mouth: o.mouth, smile: o.smile, blinkOff: o.blinkOff, noBlink: o.noBlink }, h.T, { skin: C.skin, ...h.c }); }
const neck = (g, C, J, w, d = 40) => poly(g, [J.che(C.neck[0] - w, C.neck[1] - 22), J.che(C.neck[0] + w, C.neck[1] - 22), J.che(C.neck[0] + w, C.neck[1] + d * .55), J.che(C.neck[0], C.neck[1] + d), J.che(C.neck[0] - w, C.neck[1] + d * .55)], C.skinD);

const SHOE = [[-40, 3], [-36, -8], [0, -10], [26, -8], [46, 8], [58, 30], [58, 46], [50, 50], [-34, 50], [-41, 46]];
const BOW = [[0, -9], [-12, -18], [-30, -22], [-39, -14], [-40, 6], [-37, 18], [-26, 20], [-12, 14], [0, 11], [12, 14], [26, 20], [37, 18], [40, 6], [39, -14], [30, -22], [12, -18]];

const DRAW = {
  nina(g, t, o, C, J) {
    const B = J.B, pL = '#4e4340', pD = '#4a3e3b';
    // ponytail: its own bone at the scrunchie, so it swings after the head
    let end = headAt(g, t, o, J, 'nina', C); const T = HD.nina, pv = T.pivot;
    ink(g, () => shape(g, [[-12, -88], [8, -86], [15, -72], [14, -60], [6, -56], [-10, -56], [-15, -66]], '#3a2c2a'));
    g.save(); g.translate(pv[0], pv[1]); g.rotate(o.hair); g.translate(-pv[0], -pv[1]); ink(g, () => { for (const [c, p] of T.pony) shape(g, p, c); }); g.restore(); end();
    for (const [K, s, c] of [['L', -1, pL], ['R', 1, pD]]) { const L = J['leg' + K], ch = CH(L);
      ink(g, () => {
      tube(g, ch, () => 86, '#3d2f2d', .84, 1.0, false, false, 1);
      g.save(); g.translate(L.ank[0], L.ank[1]); g.scale(s, 1); g.translate(0, C.ank[0]); g.rotate(L.r * s); g.translate(0, -C.ank[0]);
      shape(g, [[-43, -10], [-20, -14], [24, -14], [42, -4], [56, 14], [62, 34], [20, 40], [-44, 36]], '#453633', 1);
      rr(g, -46, 24, 112, 28, 9); g.fillStyle = '#FCE7DF'; g.fill(); shape(g, [[-6, 27], [8, 18], [40, 18], [60, 24], [63, 28], [0, 30]], '#453633', 1);
      g.beginPath(); g.moveTo(-2, 12); g.quadraticCurveTo(14, -6, 36, 2); g.lineWidth = 11; g.lineCap = 'round'; g.strokeStyle = '#FCE7DF'; if (!g.__ink) g.stroke(); g.restore(); }); }
    ink(g, () => { for (const [K, s, c] of [['L', -1, pL], ['R', 1, pD]]) { const L = J['leg' + K], ch = CH(L);
      tube(g, ch, k => k < .78 ? lerp(88, 108, k / .78) : lerp(108, 96, (k - .78) / .12), c, 0, .9, false, true, 1); }
    shape(g, W(B, [[146, 638], [276, 638], [288, 665], [296, 715], [262, 735], [206, 742], [150, 735], [112, 715], [130, 665]]), pL, 1); });
    for (const [K, s] of [['L', -1], ['R', 1]]) { const ch = CH(J['leg' + K]), [x, y, a] = at(ch, .5); g.save(); g.translate(x, y); g.rotate(a - Math.PI / 2); g.translate(s * 30, 4); ink(g, () => { rr(g, -33, -34, 66, 76, 10); g.fillStyle = '#40302e'; g.fill(); }, 3); ink(g, () => { rr(g, -32, -38, 62, 44, 9); g.fillStyle = '#57494a'; g.fill(); }, 3); g.restore(); }
    poly(g, W(B, [[146, 638], [276, 638], [284, 664], [134, 664]]), '#443634'); poly(g, W(B, [[182, 639], [214, 639], [214, 664], [182, 664]]), '#5a4b48');
    ink(g, () => poly(g, W(B, [[153, 610], [269, 610], [271, 640], [150, 640]]), '#FDAF70')); poly(g, W(B, [[156, 636], [266, 636], [266, 646], [156, 646]]), '#443634');
    ink(g, () => shape(g, W(B, [[192, 492], [208, 488], [250, 488], [264, 494], [270, 530], [277, 575], [278, 616], [215, 619], [151, 616], [156, 575], [164, 530]]), '#463b40', 1));
    poly(g, W(B, [[152, 596], [277, 596], [278, 618], [151, 618]]), '#3a2d2f');
    neck(g, C, J, 22, 26);
    // the chain hangs from the belt
    for (const [x1, y1, d] of [[288, 696, 22], [294, 728, 44]]) { const a = J.pel(217, 662), b = J.pel(x1, y1), sw = o.hair * -30, m = [(a[0] + b[0]) / 2 - 12 + sw, Math.max(a[1], b[1]) + d]; g.beginPath(); g.moveTo(...a); g.quadraticCurveTo(...m, ...b); g.lineWidth = 7; g.lineCap = 'round'; g.strokeStyle = '#CDBFCB'; ink(g, () => g.stroke(), 2.5); g.setLineDash([4, 11]); g.lineCap = 'butt'; g.lineWidth = 4; g.strokeStyle = '#4c4145'; g.stroke(); g.setLineDash([]); }
    const A = { skin: C.skin }; arms(g, C, J, o, A, A);
    end = headAt(g, t, o, J, 'nina', C);
    for (const i of [1, 0]) { if (!i) face(g, t, o, 'nina', C); const q = T.ring[i]; g.beginPath(); g.ellipse(q[0], q[1], 2.5, 3.3, 0, 0, TAU); g.lineWidth = 1.3; g.strokeStyle = '#FCC90A'; ink(g, () => g.stroke(), 2.8); } end();
  },
  minnie(g, t, o, C, J) {
    const B = J.B; let end = headAt(g, t, o, J, 'minnie', C);
    g.save(); g.translate(0, -85); g.rotate(o.hair * .5); g.translate(0, 85); ink(g, () => shape(g, [[-17, -88], [-18, -74], [-20, -55], [-23, -38], [-24, -30], [-19, -25], [-10, -27], [0, -29], [10, -27], [19, -26], [22, -31], [21, -48], [19, -66], [17, -85], [10, -94], [-8, -94]], P.mHair)); g.restore(); end();
    for (const [K, s, c, c2] of [['L', -1, '#FDB67A', '#FFF2EF'], ['R', 1, '#FDA566', '#FBEDEB']]) { const L = J['leg' + K], ch = CH(L);
      shoe(g, L, s, null, [['#665551', [[-31, 3], [-30, -4], [30, -5], [44, 6], [52, 22], [52, 38], [46, 42], [-26, 42], [-32, 38]], 1]], C); ink(g, () => tube(g, ch, k => lerp(70, 62, k), c, 0, 1, false, true, 1)); ink(g, () => tube(g, ch, k => 66 - (k - .74) * 8, c2, .74, 1, false, false, 1)); }
    ink(g, () => { for (const [K, s, c] of [['L', -1, '#3A628D'], ['R', 1, '#355B85']]) tube(g, CH(J['leg' + K]), k => lerp(84, 104, k / .2), c, 0, .2);
    shape(g, W(B, [[383, 575], [496, 575], [508, 625], [516, 682], [484, 692], [430, 694], [376, 692], [356, 682], [370, 625]]), '#38608B', 1); });
    poly(g, W(B, [[384, 572], [494, 572], [499, 598], [378, 598]]), '#2C4668'); poly(g, W(B, [[440, 572], [468, 572], [468, 598], [440, 598]]), '#36557c');
    ink(g, () => shape(g, W(B, [[408, 474], [480, 474], [492, 520], [494, 576], [386, 576], [388, 520]]), '#FFF8F5', 1));
    neck(g, C, J, 21, 30); for (let i = -4; i <= 4; i++) { const p = J.che(440 + i * 6, 486 - i * i * .9); ink(g, () => elp(g, p[0], p[1], 3.6, 3.6, '#fff'), 1.6); }
    const A = { skin: C.skin, sleeve: '#86B1F0', len: .58, w0: 14, w1: 26 }, A2 = { skin: C.skin, sleeve: '#86B1F0', len: .58, w0: 14, w1: 26 };
    ink(g, () => poly(g, W(B, [[413, 466], [398, 470], [380, 486], [374, 540], [370, 610], [360, 680], [366, 683], [412, 683], [417, 676], [424, 610], [432, 550], [430, 505]]), '#86B1F0'));
    ink(g, () => poly(g, W(B, [[468, 466], [486, 470], [500, 486], [508, 540], [524, 610], [544, 676], [538, 682], [506, 682], [501, 672], [494, 610], [488, 550], [482, 505]]), '#86B1F0')); J.torso = W(B, [[398, 470], [486, 470], [500, 486], [508, 540], [524, 610], [538, 682], [366, 683], [374, 540], [380, 486]]);
    arms(g, C, J, o, A, A2);
    end = headAt(g, t, o, J, 'minnie', C); face(g, t, o, 'minnie', C); { const st = TR.minnie.star; starPath(g, st[0], st[1], 4.7, -Math.PI / 2 - .2); g.lineJoin = 'round'; g.fillStyle = g.strokeStyle = P.star; g.lineWidth = .9; ink(g, () => { g.fill(); g.stroke(); }, 3); } end();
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
  john(g, t, o, C, J) {
    const B = J.B;
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#FFF2EF', [[-38, 4], [-36, -6], [0, -12], [32, -8], [48, 8], [57, 30], [54, 42], [-32, 44], [-38, 38]], 1]], C); }
    ink(g, () => { for (const [K, c] of [['L', '#E8AA5A'], ['R', '#EDAF5E']]) tube(g, CH(J['leg' + K]), k => lerp(94, 88, k), c, 0, 1, false, true, 1);
    shape(g, W(B, [[852, 600], [970, 600], [984, 660], [986, 700], [940, 716], [900, 716], [852, 700], [850, 660]]), '#EBAD5C', 1); }); poly(g, W(B, [[868, 600], [972, 600], [972, 618], [868, 618]]), '#D6964A');
    ink(g, () => shape(g, W(B, [[886, 396], [950, 396], [966, 480], [966, 602], [878, 602], [880, 480]]), '#FFF7F4', 1));
    neck(g, C, J, 24, 34);
    ink(g, () => poly(g, W(B, [[890, 404], [862, 398], [842, 410], [836, 470], [838, 560], [838, 628], [846, 635], [890, 635], [897, 628], [898, 560], [895, 480]]), '#374C6C')); ink(g, () => poly(g, W(B, [[938, 404], [968, 398], [994, 410], [1004, 470], [1006, 560], [1008, 628], [1000, 635], [956, 635], [949, 628], [946, 560], [938, 480]]), '#374C6C')); J.torso = W(B, [[862, 398], [968, 398], [994, 410], [1004, 470], [1008, 628], [838, 628], [836, 470], [842, 410]]);
    const st = { skin: C.skin, sleeve: '#374C6C', len: .93, w0: 8, w1: 6, cuff: '#2c3e5c' }; arms(g, C, J, o, st, { ...st, sleeve: '#374C6C' }, null, () => {
      for (const s of [-1, 1]) { const p = J.che(920 + s * 49, 408); g.save(); g.translate(...p); g.rotate(J.rc + s * .06); g.scale(s, 1); ink(g, () => elp(g, 1, -2, 36, 41, '#2f282a')); elp(g, 8, 0, 24, 35, '#9C94AC'); elp(g, 17, 2, 14, 21, '#D3CBDF'); g.restore(); } });
    const end = headAt(g, t, o, J, 'john', C); face(g, t, o, 'john', C); end();
  },
  bogie(g, t, o, C, J) {
    const B = J.B;
    ink(g, () => poly(g, W(B, [[1180, 490], [1200, 500], [1212, 540], [1212, 610], [1200, 640], [1170, 640], [1160, 520]]), '#5b3a26'));
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#FFF1EE', [[-38, 6], [-34, -6], [4, -8], [34, -4], [54, 12], [66, 32], [64, 46], [56, 50], [-32, 50], [-38, 46]], 1]], C); }
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(84, 80, k), '#504852', 0, 1, false, true, 1);
    shape(g, W(B, [[1058, 650], [1192, 650], [1200, 705], [1196, 745], [1150, 765], [1122, 768], [1090, 765], [1050, 745], [1046, 705]]), '#504852', 1); });
    J.torso = W(B, [[1076, 484], [1164, 484], [1180, 498], [1188, 600], [1192, 666], [1056, 664], [1054, 540], [1058, 498]]); ink(g, () => shape(g, W(B, [[1100, 478], [1076, 484], [1058, 498], [1054, 540], [1056, 600], [1056, 664], [1122, 670], [1192, 666], [1188, 600], [1184, 540], [1180, 498], [1164, 484], [1148, 478]]), '#FFF4F1', 1));
    neck(g, C, J, 25, 30);
    ink(g, () => poly(g, W(B, [[1152, 480], [1176, 486], [1186, 498], [1192, 550], [1190, 612], [1182, 600], [1168, 550]]), '#613D28'), 3);
    const st = { skin: C.skin, sleeve: '#FFF4F1', len: .42, w0: 12, w1: 30 }; arms(g, C, J, o, st, { ...st, sleeve: '#FFF4F1' });
    const end = headAt(g, t, o, J, 'bogie', C); face(g, t, o, 'bogie', C); end();
  },
  torto(g, t, o, C, J) {
    const B = J.B;
    ink(g, () => shape(g, W(B, [[1280, 520], [1330, 500], [1400, 500], [1450, 512], [1485, 550], [1500, 610], [1500, 680], [1485, 708], [1440, 718], [1300, 715], [1270, 640]]), '#5F3D28', 1));
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K];
      shoe(g, L, s, null, [['#633F28', [[-40, 4], [-38, -4], [32, -5], [50, 8], [62, 28], [60, 44], [-34, 46], [-40, 40]], 1]], C); }
    ink(g, () => { for (const K of 'LR') tube(g, CH(J['leg' + K]), k => lerp(90, 84, k), '#E29D4C', 0, 1, false, true, 1);
    shape(g, W(B, [[1300, 670], [1392, 670], [1426, 720], [1424, 770], [1380, 788], [1356, 792], [1320, 788], [1276, 770], [1274, 720]]), '#E29D4C', 1); });
    ink(g, () => shape(g, W(B, [[1308, 520], [1372, 520], [1366, 600], [1364, 660], [1300, 660], [1306, 600]]), '#F6DFCC', 1));
    poly(g, W(B, [[1296, 654], [1366, 654], [1366, 681], [1296, 681]]), '#3f2b25'); poly(g, W(B, [[1316, 654], [1344, 654], [1344, 681], [1316, 681]]), '#6f472c');
    neck(g, C, J, 24, 30);
    J.torso = W(B, [[1300, 506], [1398, 506], [1416, 530], [1434, 660], [1434, 712], [1260, 709], [1276, 570], [1282, 516]]); ink(g, () => shape(g, W(B, [[1300, 506], [1282, 516], [1276, 570], [1266, 640], [1254, 700], [1260, 709], [1294, 709], [1301, 700], [1306, 640], [1312, 570], [1320, 530]]), '#95592C', 1)); ink(g, () => shape(g, W(B, [[1378, 512], [1398, 506], [1416, 530], [1422, 600], [1434, 660], [1441, 704], [1434, 712], [1366, 709], [1359, 700], [1358, 620], [1364, 560]]), '#95592C', 1));
    for (const p of [[[1284, 512], [1306, 506], [1296, 560], [1284, 600], [1274, 560]], [[1388, 506], [1404, 500], [1416, 520], [1410, 560], [1422, 608], [1410, 618], [1390, 580], [1384, 540]]]) ink(g, () => shape(g, W(B, p), '#57341f', 1), 3);
    const st = { skin: C.skin, sleeve: '#95592C', len: .95, w0: 8, w1: 4, cuff: '#7d4a24' }; arms(g, C, J, o, st, st, null, () => { const p = J.che(1340, 520); g.save(); g.translate(...p); g.rotate(J.rc + o.hair * .3); ink(g, () => shape(g, BOW, '#FFC107', 1)); elp(g, 0, 1, 9, 12, '#F5AE00'); g.restore(); });
    const end = headAt(g, t, o, J, 'torto', C); face(g, t, o, 'torto', C); end();
  },
  copy(g, t, o, C, J) { // extra pose values: jig (belly wobble), sign 0..1, glint 0..1
    const j = o.jig || 0, B = (x, y) => { const k = Math.sin(clamp((y - 250) / 260) * Math.PI); return J.B(222 + (x - 222) * (1.1 + .14 * k + j * k), y + j * 26 * k); }, F = C.skin;
    for (const [K, s] of [['L', -1], ['R', 1]]) { const L = J['leg' + K]; ink(g, () => tube(g, CH(L), k => lerp(100, 78, k), '#AE7036', 0, 1, false, true, 1));
      g.save(); g.translate(...L.ank); g.scale(s, 1); g.translate(0, 30); g.rotate(L.r * s); g.translate(0, -30); ink(g, () => shape(g, [[-40, 8], [-30, -6], [10, -10], [36, -2], [52, 14], [52, 27], [40, 31], [-34, 31], [-42, 24]], '#5B3B2B', 1)); for (const x of [8, 24, 40]) line(g, [[x, 17], [x + 2, 27]], 3.5, '#43291d'); g.restore(); }
    // pear body, pale tummy, open daisy shirt
    ink(g, () => shape(g, W(B, [[150, 262], [112, 290], [82, 350], [66, 420], [80, 478], [130, 506], [222, 512], [314, 506], [364, 478], [378, 420], [362, 350], [332, 290], [294, 262]]), F, 1));
    shape(g, W(B, [[222, 300], [176, 330], [158, 400], [172, 468], [222, 488], [272, 468], [286, 400], [268, 330]]), '#CF9457', 1);
    const sh = s => [[222 + s * 42, 258], [222 + s * 96, 268], [222 + s * 126, 310], [222 + s * 146, 366], [222 + s * 157, 426], [222 + s * 146, 440], [222 + s * 74, 448], [222 + s * 62, 436], [222 + s * 58, 370], [222 + s * 48, 310]];
    for (const s of [-1, 1]) ink(g, () => poly(g, W(B, sh(s)), '#93BD52')); J.torso = W(B, [...sh(-1).slice(0, 7), ...sh(1).slice(0, 7).reverse()]);
    for (const [x, y, r] of [[112, 340, 17], [132, 408, 19], [92, 420, 13], [326, 336, 16], [308, 404, 19], [350, 416, 14]]) { const q = B(x, y); g.save(); g.translate(...q); g.rotate(J.rc + x); petal(g, r); g.restore(); }
    const st = { skin: F, sleeve: '#93BD52', len: .5, w0: 12, w1: 24, hand: '#6B4633' };
    const k = o.sign || 0, sc = J.che(222, lerp(470, 372, k)), tilt = -.06 * k;
    if (k > 0) for (const [K, s] of [['L', -1], ['R', 1]]) { const A = J['arm' + K], w = rot(s * 98, 14, tilt), T = [lerp(A.wr[0], sc[0] + w[0], clamp(k * 1.5)), lerp(A.wr[1], sc[1] + w[1], clamp(k * 1.5))]; A.el = ik(A.sh, T, 62, 58, -s); A.wr = T; A.a = lerp(A.a, -s * .9, k); }
    const board = () => { if (k <= 0) return; g.save(); g.translate(...sc); g.rotate(tilt); g.scale(Math.min(1, .3 + k * .7), Math.min(1, .3 + k * .7)); ink(g, () => { rr(g, -100, -58, 200, 120, 9); g.fillStyle = '#C99F6B'; g.fill(); }); rr(g, -100, -60, 200, 114, 9); g.fillStyle = '#F6DDB8'; g.fill(); for (const [x, y] of [[-88, -49], [88, -49], [-88, 43], [88, 43]]) elp(g, x, y, 4, 4, '#C08A3E');
      g.fillStyle = '#4A2C1E'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '600 76px Mitr'; g.fillText(o.signText || 'ก็ดี', 0, 0); g.restore(); };
    if (k <= 0) arms(g, C, J, o, st, st);
    // head: no neck, cheeks wider than the crown
    const hp = J.che(222, 268); g.save(); g.translate(hp[0], hp[1] + o.nod); g.rotate(J.rc * .6 + o.headTilt); g.scale(1.1 + j * .25, .98 - j * .25); g.translate(-222, -268);
    for (const [x, y, r] of [[146, 74, -.5], [298, 74, .5]]) { ink(g, () => elp(g, x, y, 27, 23, '#A96C33', r)); elp(g, x, y + 3, 14, 12, '#7C4A28', r); }
    ink(g, () => shape(g, [[222, 50], [172, 56], [132, 82], [112, 128], [98, 184], [100, 232], [130, 264], [176, 278], [222, 281], [268, 278], [314, 264], [344, 232], [346, 184], [332, 128], [312, 82], [272, 56]], F, 1));
    shape(g, [[222, 134], [180, 142], [162, 180], [156, 222], [172, 252], [222, 262], [272, 252], [288, 222], [282, 180], [264, 142]], '#CF9457', 1);
    ink(g, () => shape(g, [[222, 148], [190, 152], [178, 168], [188, 188], [222, 197], [256, 188], [266, 168], [254, 152]], '#6B4633', 1), 3); elp(g, 206, 173, 6.5, 8.5, '#3d261b', .3); elp(g, 238, 173, 6.5, 8.5, '#3d261b', -.3);
    g.lineWidth = 5; g.lineCap = 'round'; g.strokeStyle = '#6B4633'; g.beginPath(); g.moveTo(222, 197); g.lineTo(222, 216); g.moveTo(198, 225); g.quadraticCurveTo(212, 226, 222, 216); g.quadraticCurveTo(232, 226, 246, 225); g.stroke();
    // the shades
    const lens = s => [[222 + s * 12, 94], [222 + s * 94, 90], [222 + s * 98, 102], [222 + s * 90, 134], [222 + s * 72, 146], [222 + s * 38, 146], [222 + s * 20, 134]];
    const lp = s => { const q = lens(s); g.beginPath(); g.moveTo((q[0][0] + q[6][0]) / 2, (q[0][1] + q[6][1]) / 2); for (let i = 0; i < 7; i++) { const a = q[i], b = q[(i + 1) % 7]; g.arcTo(a[0], a[1], b[0], b[1], 11); } g.closePath(); };
    for (const s of [-1, 1]) { lp(s); g.fillStyle = '#1c191b'; g.fill(); g.lineWidth = 6; g.strokeStyle = '#1c191b'; g.stroke(); line(g, [[222 + s * 94, 97], [222 + s * 112, 104]], 11, '#1c191b'); } line(g, [[205, 99], [239, 99]], 10, '#1c191b');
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
  for (const [K, st] of [['L', sL], ['R', sR]]) { const f = () => { arm(g, C, J, K, o, st); if (deco) deco(K, J['arm' + K]); }; o['late' + K] ? LATE.push(f) : f(); }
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
export function handAt(n, o0, x, gy, k, K) { const C = CAST[n], o = { ...REST, ...o0 }, A = solve(C, o)['arm' + K]; return [x + o.dx * k + (A.wr[0] + Math.sin(A.a) * 58 - (o.front ? 712 : C.cx)) * k, gy + (A.wr[1] + Math.cos(A.a) * 58 - C.G) * k]; }
