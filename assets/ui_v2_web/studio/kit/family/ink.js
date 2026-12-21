// Ink lines for any vector drawing: ink(g, fn) runs fn twice. First every fill/stroke is laid down as a thick dark stroke,
// then fn draws normally on top. Only the outside of the UNION keeps its line, so there is never a seam between pieces of one object.
export const INK = '#2B2420'; let ON = true, SC = 1; export const inkScale = v => { SC = v; };
// soft mode: every object is outlined in its own colour, darkened and warmed
let SOFT = false; export const setSoft = v => { SOFT = v; }; const MEMO = {};
const tone = c => MEMO[c] ||= (() => { const m = /^#(..)(..)(..)/.exec(c); if (!m) return '#5A3A28'; const [r, g, b] = m.slice(1).map(v => parseInt(v, 16)); if (r > 225 && g > 215 && b > 200) return '#6B4A38'; if (r > 200 && g > 150 && b < 110) return '#95580F'; const k = .5, q = [r * k + 8, g * k * .94, b * k * .96 + 4]; return `rgb(${q.map(Math.round)})`; })();
export const minor = (g, fn, w) => SOFT ? fn() : ink(g, fn, w); // inner lines that the soft style leaves out export const setInk = v => { ON = v; };
const CP = CanvasRenderingContext2D.prototype;
export function ink(g, fn, w = 4.2, col = INK) { // w = visible line width in picture pixels
  if (g.__ink || !ON) return fn();
  let clips = 0; const st = []; g.__ink = true;
  const pen = (p, base) => { if (clips || /rgba\(0,0,0,0\)/.test(g.fillStyle)) return; const m = g.getTransform(), s = Math.sqrt(Math.abs(m.a * m.d - m.b * m.c)) || 1, cap = g.lineCap, cc = SOFT && col === INK ? tone(base ? g.strokeStyle : g.fillStyle) : col; CP.save.call(g); g.globalAlpha = 1; g.setLineDash([]); g.strokeStyle = cc; g.lineWidth = base + 2 * w * SC / s; g.lineJoin = 'round'; g.lineCap = base ? cap : 'round'; p ? CP.stroke.call(g, p) : CP.stroke.call(g); CP.restore.call(g); };
  g.fill = a => pen(a instanceof Path2D ? a : null, 0); g.stroke = a => pen(a instanceof Path2D ? a : null, g.lineWidth);
  g.fillRect = (x, y, a, b) => { const p = new Path2D(); p.rect(x, y, a, b); pen(p, 0); }; g.fillText = () => {};
  g.save = () => { st.push(clips); CP.save.call(g); }; g.restore = () => { clips = st.pop() ?? 0; CP.restore.call(g); }; g.clip = (...a) => { clips++; CP.clip.apply(g, a); };
  try { fn(); } finally { for (const k of ['fill', 'stroke', 'fillRect', 'fillText', 'save', 'restore', 'clip', '__ink']) delete g[k]; }
  fn();
}
export const softClip = g => CP.clip.call(g); // a cut that keeps its ink (hair trimmed at the chin)
