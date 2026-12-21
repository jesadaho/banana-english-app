// Banana Toon: clean flat drawing kit + the round-head stick rig.
// Clean vector look: uniform warm-brown outline, flat fills, one flat shade, no texture.
// Limb curves after stick-explainer (one quadratic per limb, joint as control point);
// pie eyes and the take after rubber-hose.

export const C = {
  ink: '#292522', white: '#FFFDF7',
  yel: '#FFD23F', yelD: '#EBB21E', yelL: '#FFE98C',
  mint: '#CDEFE0', mintD: '#AEDFC9', sky: '#CFE6F8', skyD: '#A9D2F0', skyB: '#8EC9F2',
  pink: '#F6D3E2', pinkD: '#E9B5CB', lilac: '#E2D6F5', lilacD: '#C9B8EC', peach: '#FFE0C4',
  wood: '#E8C08A', woodD: '#CFA06A', woodDD: '#B5844F',
  skin: '#F5D9C0', skinD: '#E5BE9D', hairG: '#C9643A', hairB: '#4A342C',
  navy: '#4B5B8C', navyD: '#3C4A75', grey: '#8D8F99', greyL: '#D9DADF', coral: '#F28A7A', teal: '#3DB39A',
  blush: '#F7A8A0', sweat: '#BFE6FF', plant: '#6CC08B', plantD: '#4FA26F', pot: '#F28A7A',
};

// line width in world units; divided by the camera zoom so the outline stays the same on screen
export const LW = { k: 1 };
export const lw = w => w / LW.k;

export const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
export const lerp = (a, b, t) => a + (b - a) * t;
export const seg = (t, a, b) => clamp((t - a) / (b - a));
export const ss = t => { t = clamp(t); return t * t * (3 - 2 * t); };
export const eo = t => 1 - Math.pow(1 - clamp(t), 3);
export const back = (t, s = 1.8) => { t = clamp(t) - 1; return 1 + t * t * ((s + 1) * t + s); };
export const twos = t => Math.floor(t * 12 + 1e-6) / 12;
export const TAU = Math.PI * 2;

// ---- shapes ----
export function fillStroke(g, fill, w = 7, stroke = C.ink) {
  if (fill) { g.fillStyle = fill; g.fill(); }
  if (w > 0) { g.lineWidth = lw(w); g.strokeStyle = stroke; g.lineJoin = 'round'; g.lineCap = 'round'; g.stroke(); }
}
export function rr(g, x, y, w, h, r) { g.beginPath(); g.roundRect(x, y, w, h, r); }
export function box(g, x, y, w, h, r, fill, w2 = 7) { rr(g, x, y, w, h, r); fillStroke(g, fill, w2); }
export function circ(g, x, y, r, fill, w = 7) { g.beginPath(); g.arc(x, y, r, 0, TAU); fillStroke(g, fill, w); }
export function ell(g, x, y, rx, ry, fill, w = 7, rot = 0) { g.beginPath(); g.ellipse(x, y, rx, ry, rot, 0, TAU); fillStroke(g, fill, w); }
export function poly(g, pts, fill, w = 7, closed = true) { g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); if (closed) g.closePath(); fillStroke(g, closed ? fill : null, w); }
export function curve(g, a, c, b, w, color = C.ink) { g.beginPath(); g.moveTo(a[0], a[1]); g.quadraticCurveTo(c[0], c[1], b[0], b[1]); g.lineWidth = lw(w); g.strokeStyle = color; g.lineCap = 'round'; g.stroke(); }
// shade: clip to the current shape path builder, fill a plane
export function shade(g, buildClip, buildShade, color) { g.save(); buildClip(); g.clip(); buildShade(); g.fillStyle = color; g.fill('evenodd'); g.restore(); }

export function starPts(cx, cy, r, n = 12, inner = 0.62, rot = 0) {
  const out = []; for (let i = 0; i < n * 2; i++) { const a = rot + i * Math.PI / n - Math.PI / 2, q = i % 2 ? r * inner : r; out.push([cx + Math.cos(a) * q, cy + Math.sin(a) * q]); } return out;
}
export function sparkle(g, x, y, r, fill = C.white, w = 5) {
  const p = []; for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 - Math.PI / 2, b = a + Math.PI / 4; p.push([x + Math.cos(a) * r, y + Math.sin(a) * r], [x + Math.cos(b) * r * .28, y + Math.sin(b) * r * .28]); }
  poly(g, p, fill, w);
}
export function drop(g, x, y, s, fill = C.sweat) { // sweat drop, point up
  g.beginPath(); g.moveTo(x, y - s * 1.6); g.bezierCurveTo(x + s * .9, y - s * .4, x + s, y + s * .9, x, y + s); g.bezierCurveTo(x - s, y + s * .9, x - s * .9, y - s * .4, x, y - s * 1.6); fillStroke(g, fill, 5);
  g.beginPath(); g.ellipse(x - s * .35, y + s * .1, s * .16, s * .28, -.3, 0, TAU); g.fillStyle = C.white; g.fill();
}

// ---- the face ----
// f: {eyes:'pie'|'pop'|'happy'|'closed', look:[x,y] -1..1, blink 0..1, brow:'flat'|'up'|'worry'|'angry'|'none', mouth:'smile'|'grin'|'A'|'E'|'O'|'flat'|'wobble'|'drop'|'closed', blush}
export function face(g, x, y, r, f = {}) {
  const look = f.look || [0, 0], eyes = f.eyes || 'pie', blink = f.blink || 0;
  const fx = x + look[0] * r * .18, fy = y + look[1] * r * .1;
  const ex = r * .34, ey = -r * .06;
  for (const s of [-1, 1]) {
    const cx = fx + s * ex, cy = fy + ey;
    if (eyes === 'happy') { g.beginPath(); g.arc(cx, cy + r * .05, r * .13, Math.PI * 1.1, Math.PI * 1.9); g.lineWidth = lw(7); g.strokeStyle = C.ink; g.lineCap = 'round'; g.stroke(); continue; }
    if (eyes === 'dot') { circ(g, cx + look[0] * r * .05, cy + look[1] * r * .04, r * .065 * (1 - blink * .8), C.ink, 0); const b = f.brow || 'flat'; if (b !== 'none') { const by = cy - r * .2, inn = [cx - s * r * .1, by], out = [cx + s * r * .16, by]; if (b === 'up') { inn[1] -= r * .08; out[1] -= r * .05; } if (b === 'worry') { inn[1] -= r * .08; out[1] += r * .03; } if (b === 'angry') { inn[1] += r * .05; out[1] -= r * .04; } curve(g, inn, [(inn[0] + out[0]) / 2, (inn[1] + out[1]) / 2], out, 9); } continue; }
    if (eyes === 'closed') { curve(g, [cx - r * .13, cy], [cx, cy + r * .07], [cx + r * .13, cy], 7); continue; }
    const pop = eyes === 'pop', k = pop ? 1.5 : (f.eyeK || 1);
    const rx = r * .14 * k, ry = r * .19 * k * (1 - blink * .9);
    ell(g, cx, cy, rx, ry, C.white, pop ? 6 : 5.5);
    if (blink < .7) {
      const pr = pop ? .3 : .6, px = cx + look[0] * rx * .35, py = cy + look[1] * ry * .3 + (pop ? 0 : ry * .1);
      g.save(); g.beginPath(); g.ellipse(cx, cy, rx, ry, 0, 0, TAU); g.clip();
      g.beginPath(); g.ellipse(px, py, rx * pr, ry * pr, 0, 0, TAU); g.fillStyle = C.ink; g.fill();
      if (!pop) { g.beginPath(); g.arc(px + rx * pr * .38, py - ry * pr * .4, rx * pr * .3, 0, TAU); g.fillStyle = C.white; g.fill(); }
      if (f.lid) { g.beginPath(); g.rect(cx - rx * 1.2, cy - ry * 1.2, rx * 2.4, ry * 2.4 * f.lid); g.fillStyle = f.lidC || C.white; g.fill(); curve(g, [cx - rx, cy - ry + ry * 2.4 * f.lid - ry * .2], [cx, cy - ry + ry * 2.4 * f.lid - ry * .2], [cx + rx, cy - ry + ry * 2.4 * f.lid - ry * .2], 6); }
      g.restore();
    }
    // brows: inner end = toward the centre (s * -1)
    const b = f.brow || 'flat'; if (b === 'none') continue;
    const by = cy - ry - r * (pop ? .14 : .1), inner = [cx - s * rx * .9, by], outer = [cx + s * rx * 1.05, by];
    if (b === 'up') { inner[1] -= r * .08; outer[1] -= r * .04; }
    if (b === 'worry') { inner[1] -= r * .09; outer[1] += r * .03; }
    if (b === 'angry') { inner[1] += r * .06; outer[1] -= r * .05; }
    if (b === 'confused') { if (s < 0) { inner[1] -= r * .1; outer[1] -= r * .1; } else { inner[1] += r * .04; outer[1] += r * .01; } }
    curve(g, inner, [(inner[0] + outer[0]) / 2, Math.min(inner[1], outer[1]) - r * .03], outer, f.browW || 9);
  }
  if (f.blush !== false) for (const s of [-1, 1]) { g.beginPath(); g.ellipse(fx + s * r * .55, fy + r * .22, r * .1, r * .055, 0, 0, TAU); g.fillStyle = C.blush; g.globalAlpha = .75; g.fill(); g.globalAlpha = 1; }
  mouth(g, fx, fy + r * .36, r, f.mouth || 'smile');
}
export function mouth(g, x, y, r, m) {
  const w = r * .22;
  const tongue = (cx, cy, rx, ry) => { g.save(); g.clip(); g.beginPath(); g.ellipse(cx, cy, rx, ry, 0, 0, TAU); g.fillStyle = C.coral; g.fill(); g.restore(); };
  if (m === 'smile') return curve(g, [x - w, y - r * .03], [x, y + r * .14], [x + w, y - r * .03], 7);
  if (m === 'flat') return curve(g, [x - w * .7, y], [x, y + r * .01], [x + w * .7, y], 7);
  if (m === 'closed') return curve(g, [x - w * .5, y], [x, y + r * .05], [x + w * .5, y], 7);
  if (m === 'wobble') { g.beginPath(); for (let i = 0; i <= 12; i++) { const u = i / 12, px = x - w + u * w * 2, py = y + Math.sin(u * TAU * 2) * r * .035; i ? g.lineTo(px, py) : g.moveTo(px, py); } g.lineWidth = lw(7); g.strokeStyle = C.ink; g.lineCap = 'round'; g.stroke(); return; }
  if (m === 'teeth') { rr(g, x - w * 1.35, y - r * .07, w * 2.7, r * .17, r * .07); fillStroke(g, C.white, 6); curve(g, [x - w * 1.25, y + r * .015], [x, y + r * .02], [x + w * 1.25, y + r * .015], 4); for (const u of [-.45, 0, .45]) curve(g, [x + u * w * 1.3, y - r * .06], [x + u * w * 1.3, y], [x + u * w * 1.3, y + r * .09], 3.5); return; }
  if (m === 'grin') { const gp = () => { g.beginPath(); g.moveTo(x - w * 1.2, y - r * .05); g.quadraticCurveTo(x, y - r * .02, x + w * 1.2, y - r * .05); g.quadraticCurveTo(x, y + r * .34, x - w * 1.2, y - r * .05); g.closePath(); }; gp(); g.fillStyle = C.ink; g.fill(); tongue(x, y + r * .22, w * .7, r * .12); gp(); g.strokeStyle = C.ink; g.lineWidth = lw(6); g.stroke(); return; }
  const shapes = { A: [w * .75, r * .16], E: [w * 1.05, r * .09], O: [w * .45, r * .14], drop: [w * .9, r * .42] };
  const [rx, ry] = shapes[m] || shapes.A, cy = y + ry * .5 - (m === 'drop' ? 0 : r * .02);
  g.beginPath(); g.ellipse(x, cy, rx, ry, 0, 0, TAU); g.fillStyle = C.ink; g.fill();
  g.beginPath(); g.ellipse(x, cy, rx, ry, 0, 0, TAU); tongue(x, cy + ry * .65, rx * .7, ry * .5);
  g.beginPath(); g.ellipse(x, cy, rx, ry, 0, 0, TAU); g.strokeStyle = C.ink; g.lineWidth = lw(6); g.stroke();
}

// ---- the head ----
// back: draw the back of the head (over-the-shoulder), hair covers the top
export function head(g, x, y, r, o = {}) {
  const { fill = C.yel, shadeC = C.yelD, sq = 1, tilt = 0, hair = null, back: isBack = false, ear = false } = o;
  g.save(); g.translate(x, y); g.rotate(tilt); g.scale(1 / Math.sqrt(sq), sq);
  const outline = () => { g.beginPath(); g.arc(0, 0, r, 0, TAU); };
  if (ear) for (const s of [-1, 1]) ell(g, s * r * .97, r * .08, r * .14, r * .2, fill, 6);
  outline(); g.fillStyle = fill; g.fill();
  shade(g, outline, () => { g.beginPath(); g.arc(-r * .22, -r * .2, r * 1.08, 0, TAU); g.rect(-r * 2, -r * 2, r * 4, r * 4); }, shadeC);
  if (hair) hair(g, r);
  outline(); fillStroke(g, null, 7.5);
  if (!isBack && o.face) face(g, 0, 0, r, o.face);
  g.restore();
}

// ---- the stick body ----
// p: {x, y (ground), h, lean, armL:[dx,dy], armR:[dx,dy] hand targets from the shoulder in units of h,
//     legL/legR foot offsets, sit (hide legs), headO (head options), sq (head squash), bend}
export function person(g, p) {
  const h = p.h, w = h / 22, x = p.x, y = p.y, r = h * .2;
  const hip = [x + (p.lean || 0) * h * .05, y - h * .32 + (p.bob || 0) * h];
  const neck = [x + (p.lean || 0) * h * .18, hip[1] - h * .27];
  const hc = [neck[0] + (p.tilt || 0) * r * .3, neck[1] - r * .92];
  const sh = [neck[0], neck[1] + h * .05];
  if (p.only === 'hands') { for (const [s, t] of [[-1, p.armL || [-.16, .2]], [1, p.armR || [.16, .2]]]) { const hd = [sh[0] + t[0] * h, sh[1] + t[1] * h]; glove(g, hd[0], hd[1], h * .05, Math.atan2(hd[1] - sh[1], hd[0] - sh[0]), s); } return { hc, r, neck, hip }; }
  // legs
  if (!p.sit) for (const [s, off] of [[-1, p.legL || [-.1, 0]], [1, p.legR || [.1, 0]]]) {
    const foot = [x + off[0] * h, y + off[1] * h], knee = [(hip[0] + foot[0]) / 2 + s * h * .03, (hip[1] + foot[1]) / 2];
    curve(g, hip, knee, foot, w);
    ell(g, foot[0] + s * h * .03, foot[1] - h * .012, h * .055, h * .03, C.ink, 0);
    g.beginPath(); g.ellipse(foot[0] + s * h * .045, foot[1] - h * .022, h * .015, h * .008, 0, 0, TAU); g.fillStyle = C.white; g.fill();
  }
  // shadow
  if (!p.sit) { g.beginPath(); g.ellipse(x, y + h * .005, h * .17, h * .022, 0, 0, TAU); g.fillStyle = 'rgba(58,42,40,.14)'; g.fill(); }
  // spine
  curve(g, hip, [lerp(hip[0], neck[0], .5) - (p.bend || 0) * h * .05, lerp(hip[1], neck[1], .5)], neck, w);
  if (p.tie) { poly(g, [[neck[0] - w * .6, neck[1] + w], [neck[0] + w * .6, neck[1] + w], [neck[0] + w * .9, neck[1] + h * .1], [neck[0], neck[1] + h * .13], [neck[0] - w * .9, neck[1] + h * .1]], p.tie, 4.5); }
  // arms
  const arm = (s, t) => {
    const hand = [sh[0] + t[0] * h, sh[1] + t[1] * h];
    const mx = (sh[0] + hand[0]) / 2, my = (sh[1] + hand[1]) / 2, dx = hand[0] - sh[0], dy = hand[1] - sh[1], L = Math.hypot(dx, dy) || 1;
    const b = (p.armBend ?? .28) * L * s, el = [mx - dy / L * b * -1, my + dx / L * b * -1];
    curve(g, sh, [el[0], el[1] + L * .1], hand, w);
    glove(g, hand[0], hand[1], h * .05, Math.atan2(dy, dx), s);
  };
  if (p.armBehind !== true) { arm(-1, p.armL || [-.16, .2]); arm(1, p.armR || [.16, .2]); }
  head(g, hc[0], hc[1], r, { ...(p.headO || {}), tilt: (p.tilt || 0) * .25, sq: p.sq || 1 });
  return { hc, r, neck, hip };
}
export function glove(g, x, y, s, ang, side = 1) {
  g.save(); g.translate(x, y); g.rotate(ang);
  g.beginPath(); g.ellipse(s * .2, 0, s * .95, s * .78, 0, 0, TAU); // mitten
  g.moveTo(-s * .1 + s * .55, -s * .55 * side); g.ellipse(-s * .05, -s * .72 * side, s * .34, s * .26, -.5 * side, 0, TAU); // thumb
  g.fillStyle = C.white; g.fill(); g.strokeStyle = C.ink; g.lineWidth = lw(5.5); g.stroke();
  g.beginPath(); g.ellipse(s * .2, 0, s * .9, s * .73, 0, 0, TAU); g.fillStyle = C.white; g.fill();
  g.restore();
}

// ---- the "tee" build: round head, T-shirt torso, outlined tube arms, ink legs, big shoes ----
// p: {x, y ground, h total height, skin, hair(g,R), shirt, pants, face, armL/armR hand offsets from the shoulder (units of h),
//     sit, back, sq, tilt, bob, lean, only:'hands', ow (outline width)}
export function tee(g, p) {
  const h = p.h, x = p.x + (p.lean || 0) * h * .03, y = p.y, ow = p.ow ?? 9, R = h * .225;
  const bob = (p.bob || 0) * h;
  const tTop = y - h * .45 + bob, tH = h * .27 * (p.tl || 1), tW = h * .28 * (p.tw || 1), hipY = tTop + tH * .92;
  const hc = [x + (p.tilt || 0) * R * .15, tTop - R * .8 + bob * .3];
  const sh = s => [x + s * tW * .44, tTop + h * .03];
  const hand = (s, t) => { const a = sh(s); return [a[0] + t[0] * h, a[1] + t[1] * h]; };
  const arms = [[-1, p.armL || [-.06, .2]], [1, p.armR || [.06, .2]]];
  const drawHand = (s, t) => { const q = hand(s, t), hr = h * .036, kind = s < 0 ? p.handL : p.handR, hc2 = p.handC || C.white;
    if (kind === 'thumb') ell(g, q[0] + s * hr * .15, q[1] - hr * 1.05, hr * .36, hr * .62, hc2, ow * .75);
    if (kind === 'point') ell(g, q[0] + s * hr * 1.05, q[1] - hr * .2, hr * .66, hr * .3, hc2, ow * .75, -.35 * s);
    circ(g, q[0], q[1], hr * (kind === 'fist' ? 1.15 : 1), hc2, ow * .85);
    if (kind === 'fist') for (const v of [-.35, .05, .45]) curve(g, [q[0] - hr * .5, q[1] + v * hr], [q[0], q[1] + v * hr + hr * .08], [q[0] + hr * .5, q[1] + v * hr], 3.5); };
  if (p.only === 'hands') { for (const [s, t] of arms) drawHand(s, t); return { hc, R }; }
  // legs + shoes + shadow
  if (!p.sit) {
    g.beginPath(); g.ellipse(x, y + h * .005, h * .2, h * .025, 0, 0, TAU); g.fillStyle = 'rgba(58,42,40,.16)'; g.fill();
    for (const s of [-1, 1]) {
      const lx = x + s * h * .065 + (s < 0 ? (p.legL || 0) : (p.legR || 0)) * h;
      const lf = (s < 0 ? (p.liftL || 0) : (p.liftR || 0)) * h; // a lifted foot (running)
      g.beginPath(); g.moveTo(x + s * h * .065, hipY); g.lineTo(lx, y - h * .04 - lf); g.lineCap = 'round'; g.lineWidth = lw(h * .085 + ow * 2); g.strokeStyle = C.ink; g.stroke();
      g.lineWidth = lw(h * .085); g.strokeStyle = p.pants || '#2E2A2B'; g.stroke();
      ell(g, lx + s * h * .02, y - h * .035 - lf, h * .08, h * .042, p.shoe || '#2E2A2B', ow);
      if (p.sole) { g.save(); g.beginPath(); g.ellipse(lx + s * h * .02, y - h * .035 - lf, h * .08, h * .042, 0, 0, TAU); g.clip(); g.fillStyle = p.sole; g.fillRect(lx - h * .1, y - h * .03 - lf, h * .2, h * .05); g.restore(); ell(g, lx + s * h * .02, y - h * .035 - lf, h * .08, h * .042, null, ow); }
    }
  }
  // arms behind the torso: outlined tube, short sleeve in the shirt colour
  const arm = (s, t) => {
    const a = sh(s), b = hand(s, t), dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy) || 1;
    const bend = (p.armBend ?? .12) * L * s, c = [(a[0] + b[0]) / 2 + dy / L * bend, (a[1] + b[1]) / 2 - dx / L * bend];
    const tube = (w, col, u = 1) => { g.beginPath(); g.moveTo(a[0], a[1]); if (u >= 1) g.quadraticCurveTo(c[0], c[1], b[0], b[1]); else { const m = [lerp(a[0], c[0], u), lerp(a[1], c[1], u)], m2 = [lerp(c[0], b[0], u), lerp(c[1], b[1], u)]; g.quadraticCurveTo(m[0], m[1], lerp(m[0], m2[0], u), lerp(m[1], m2[1], u)); } g.lineCap = 'round'; g.lineWidth = lw(w); g.strokeStyle = col; g.stroke(); };
    tube(h * .05 + ow * 2, C.ink); tube(h * .05, p.armC || C.white);
    tube(h * .07 * (p.sw || 1) + ow * 2, C.ink, p.sleeve || .32); tube(h * .07 * (p.sw || 1), p.shirt || C.yel, p.sleeve || .32);
    drawHand(s, t);
  };
  if (!p.back && !p.armsFront) for (const [s, t] of arms) arm(s, t);
  // torso
  box(g, x - tW / 2, tTop, tW, tH, h * .06, p.shirt || C.yel, ow);
  g.save(); rr(g, x - tW / 2, tTop, tW, tH, h * .06); g.clip(); g.fillStyle = p.shirtD || 'rgba(0,0,0,.08)'; g.fillRect(x + tW * .22, tTop, tW, tH); g.restore();
  rr(g, x - tW / 2, tTop, tW, tH, h * .06); fillStroke(g, null, ow);
  if (p.logo) p.logo(g, x, tTop + tH * .45, h);
  if (p.front) p.front(g, { x, tTop, tH, tW, hand: s => hand(s, s < 0 ? arms[0][1] : arms[1][1]) });
  if (p.back || p.armsFront) for (const [s, t] of arms) arm(s, t);
  // head
  g.save(); g.translate(hc[0], hc[1]); g.rotate((p.tilt || 0) * .2); const sq = p.sq || 1; g.scale(1 / Math.sqrt(sq), sq);
  if (p.back) { for (const s of [-1, 1]) ell(g, s * R * .98, R * .1, R * .13, R * .19, p.skin || C.white, ow * .8); }
  if (p.ears && !p.back) for (const s of [-1, 1]) ell(g, s * R * .99, R * .12, R * .12, R * .17, p.skin || C.white, ow * .8); // behind the head: only the outer half shows
  if (p.hairBack) p.hairBack(g, R, !!p.back);
  circ(g, 0, 0, R, p.skin || C.white, 0);
  g.save(); g.beginPath(); g.arc(0, 0, R, 0, TAU); g.clip(); g.beginPath(); g.arc(-R * .2, -R * .18, R * 1.08, 0, TAU); g.rect(-R * 2, -R * 2, R * 4, R * 4); g.fillStyle = p.skinD || 'rgba(0,0,0,.06)'; g.fill('evenodd'); g.restore();
  if (!p.back && p.face) face(g, 0, R * .08, R, { ...p.face, lidC: p.skin });
  if (p.hair) p.hair(g, R, !!p.back);
  circ(g, 0, 0, R, null, ow);
  if (p.hairTop) p.hairTop(g, R, !!p.back);
  g.restore();
  return { hc, R, tTop };
}
