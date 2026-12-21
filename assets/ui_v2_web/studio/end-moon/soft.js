// "Soft Outline": thin outlines in a darker tone of each object, bright colours, and a flat room with far less detail than the teacher.
const bx = (g, x, y, w, h, r, c) => { g.fillStyle = c; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); }, el = (g, x, y, a, b, c, r = 0) => { g.fillStyle = c; g.beginPath(); g.ellipse(x, y, a, b, r, 0, Math.PI * 2); g.fill(); };
export const PAL_SOFT = { y: '#FFD61C', side: '#FFC517', shirt: '#2FA6E3', collar: '#1B8AC9', ink: '#4A2C1E' };
export function roomSoft(g) {
  bx(g, 0, 0, 1084, 680, 0, '#DDF2F6'); el(g, 542, 420, 470, 400, '#EAF8F8'); bx(g, 0, 540, 1084, 140, 0, '#FBE3B4'); bx(g, 0, 532, 1084, 12, 0, '#F3D397');
  bx(g, 48, 104, 190, 240, 22, '#FFFFFF'); g.save(); g.beginPath(); g.roundRect(62, 118, 162, 212, 12); g.clip(); bx(g, 62, 118, 162, 212, 0, '#AEE0F7'); el(g, 122, 184, 34, 17, '#fff'); el(g, 150, 178, 30, 20, '#fff'); el(g, 96, 338, 74, 56, '#A6DB9B'); el(g, 196, 344, 70, 46, '#8FCF8A'); g.restore();
  bx(g, 56, 470, 196, 96, 14, '#F2B872'); [['#FF8F70', 78, 62, 22], ['#FFD75A', 104, 50, 20], ['#6FC3EC', 128, 66, 24], ['#A6DB9B', 156, 54, 20]].forEach(([c, x, h, w]) => bx(g, x, 470 - h, w, h, 5, c));
  bx(g, 738, 182, 292, 196, 20, '#F2B872'); bx(g, 754, 198, 260, 164, 10, '#5DB39A'); g.fillStyle = '#F3FBF4'; g.font = '400 58px "Lilita One", sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('Hello!', 884, 282);
  for (const [x, y, a] of [[904, 438, -.55], [932, 424, 0], [960, 438, .55]]) el(g, x, y, 15, 40, '#8FCF8A', a); bx(g, 898, 466, 68, 76, 14, '#FF9F7C');
}
