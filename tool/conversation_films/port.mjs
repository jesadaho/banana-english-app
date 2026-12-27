// Turns the art repo's canvas scenes into Dart, line for line, so the app draws exactly what the demo draws.
// The drawings are edited in the art repo, never in lib/features/conversation_films/art/*.dart. To refresh them:
//   ACORN=/path/to/node_modules/acorn/dist/acorn.mjs node tool/conversation_films/port.mjs ~/Project/banana-english-art && dart format lib/features/conversation_films/art
import fs from 'node:fs'; import path from 'node:path';
const acorn = await import(process.env.ACORN || 'acorn');
const ART = path.resolve(process.argv[2]), OUT = path.resolve('lib/features/conversation_films/art');
const RUNTIME = new Set([`${ART}/source/family/ink.js`, `${ART}/scenes/max/ink.js`]); // canvas2d.dart has these by hand
const ROOTS = {
  'scenes/max/meet.js': ['render', 'ACT', 'WAIT', 'HAND', 'CHAT', 'cues', 'bg'],
  'scenes/minnie/scene.js': ['render', 'ACT', 'WAIT', 'CUP', 'CHAT', 'CLINK', 'T_TOO', 'T_KEEP', 'cues', 'room'],
  'scenes/john/scene.js': ['render', 'ACT', 'WAIT', 'PIECE', 'CHAT', 'SNAP', 'T_DID', 'E_BYE', 'E_CARD', 'cues'],
  'scenes/john/sky.js': ['A', 'B', 'N'],
  'scenes/beach/stage.js': ['render', 'A', 'G', 'reset', 'pose', 'hop', 'gullOff', 'stepUp', 'toot', 'deck', 'catchHat', 'duck', 'setSail', 'atSea'],
  'scenes/beach/place.js': ['SKY', 'SUN', 'SAND'],
};
// ---- text changes made before porting: [file, from, to]
const PATCH = [
  ['source/family/rig.js', /^(\s*)(nina|teacherBFront|teacherB|bogie|may|torto|copy)\(g, t, o, C, J\) \{/gm, '$1__drop_$2(g, t, o, C, J) {'],
  ['source/family/rig.js', /const h = HEADS\[n\]; tracedHead\([^\n]*/, '}'],
  ['source/family/rig.js', /  if \(globalThis\.BONES\) \{[\s\S]*?\} \}\n/, ''],
  ['source/family/rig.js', /T: TR\.\w+, /g, ''],
  ['source/family/rig.js', /TR\.minnie\.star/g, () => JSON.stringify(starOf())],
  ['source/family/rig.js', /, c: \{ hair[^}]*\} \}/g, ' }'],
  // the app's Max speaks a little longer than the demo's (sounds.mjs makes the same shifts)
  ['scenes/max/meet.js', /0, 4\.42\]/, '0, 4.2]'], ['scenes/max/meet.js', /1, 5\.32\]/, '1, 5]'], ['scenes/max/meet.js', /0, T_SEE \+ \.08\]/, '0, T_SEE + .02]'],
  // the phone is taller than 9:16: keep what is near an edge inside the visible part
  ['scenes/max/meet.js', /RR\(560, 1478/, 'RR(520, 1478'], ['scenes/max/meet.js', /'High five!', 780/, "'High five!', 740"], ['scenes/max/meet.js', /'แตะมือ Max เลย', 780/, "'แตะมือ Max เลย', 740"],
  ['scenes/minnie/scene.js', /x = 780, y = 1770/, 'x = 740, y = 1770'],
  ['scenes/minnie/scene.js', /const k = sg\(KP, \.75, 1\.05\); if \(k > 0\) \{/, 'const k = sg(KP, .75, 1.05); if (k > 0) { g.translate(0, filmTop());'],
  // the app's button comes up where this line stood
  ['scenes/john/scene.js', /E_BYE \+ LIPS\.bye\.dur \+ 30/, 'E_BYE + LIPS.bye.dur + 1.1'],
  ['scenes/john/scene.js', /g\.translate\(0, -40 \* \(1 - k\)\); fill\(g, RR\(230, 80/, 'g.translate(0, filmTop() - 40 * (1 - k)); fill(g, RR(230, 80'],
];
const starOf = () => { const src = fs.readFileSync(`${ART}/source/family/traced.js`, 'utf8'); return new Function(src.replace(/^[\s\S]*?export default /, 'return '))().minnie.star; };
const OVERRIDE = { cv: f => f === 'john' ? 'dynamic cv() => makeCanvas(BW, BH, true)..translate(-X0, -Y0);' : 'dynamic cv([dynamic w, dynamic h]) => makeCanvas(w, h, true);', LIPS: f => `dynamic get LIPS => filmLips('${f}');`, lit: 'dynamic lit([dynamic g, dynamic fn, dynamic o]) => filmLit(g, fn, o);' };
const HAND_MADE = new Set(['filmTop']);
// ---- load
const mods = new Map();
function load(file) { if (mods.has(file)) return mods.get(file); const m = { file, decls: new Map(), side: [], imp: new Map(), need: new Set() }; mods.set(file, m); let src = fs.readFileSync(file, 'utf8');
  for (const [f, a, b] of PATCH) if (`${ART}/${f}` === file) { const n = src.replace(a, b); if (n === src) throw Error(`patch did not apply: ${f} ${a}`); src = n; }
  m.ast = acorn.parse(src, { ecmaVersion: 2024, sourceType: 'module' }); m.id = path.relative(ART, file).replace(/^(source|scenes)\//, '').replace(/\.js$/, '').replace(/[^a-z0-9]+/gi, '_').toLowerCase();
  for (let n of m.ast.body) { if (n.type === 'ImportDeclaration') { const t = path.resolve(path.dirname(file), n.source.value); for (const s of n.specifiers) m.imp.set(s.local.name, { file: t, name: s.type === 'ImportDefaultSpecifier' ? 'default' : s.type === 'ImportNamespaceSpecifier' ? '*' : s.imported.name }); continue; }
    if (n.type === 'ExportNamedDeclaration') { if (n.declaration) n = n.declaration; else { m.alias ||= {}; for (const s of n.specifiers) m.alias[s.exported.name] = s.local.name; continue; } }
    if (n.type === 'FunctionDeclaration') m.decls.set(n.id.name, n); else if (n.type === 'VariableDeclaration') for (const d of n.declarations) { if (d.id.type !== 'Identifier') throw Error('top-level pattern'); m.decls.set(d.id.name, d); } else m.side.push(n); }
  return m; }
// ---- names bound by a pattern
const names = (p, o = []) => { if (!p) return o; if (p.type === 'Identifier') o.push(p.name); else if (p.type === 'ArrayPattern') p.elements.forEach(e => names(e, o)); else if (p.type === 'ObjectPattern') p.properties.forEach(q => names(q.type === 'RestElement' ? q.argument : q.value, o)); else if (p.type === 'AssignmentPattern') names(p.left, o); else if (p.type === 'RestElement') names(p.argument, o); return o; };
const RES = new Set('assert break case catch class const continue default do else enum extends false final finally for if in is new null rethrow return super switch this throw true try var void while with num int double bool String List Map Object dynamic Function Iterable await yield'.split(' ')), nm = s => RES.has(s) ? s + '$' : s;
const METHODS = new Set('beginPath moveTo lineTo quadraticCurveTo bezierCurveTo closePath rect arc ellipse arcTo roundRect fill stroke clip fillRect clearRect save restore translate rotate scale transform setTransform getTransform createLinearGradient createRadialGradient drawImage fillText strokeText measureText setLineDash addPath addColorStop transformPoint'.split(' '));
const PROPS = new Set('fillStyle strokeStyle lineWidth lineCap lineJoin globalAlpha globalCompositeOperation filter font textAlign textBaseline imageSmoothingQuality canvas'.split(' '));
const MATH = { sin: 'msin', cos: 'mcos', atan2: 'matan2', sqrt: 'msqrt', abs: 'mabs', floor: 'mfloor', round: 'mround', ceil: 'mceil', exp: 'mexp', min: 'mmin', max: 'mmax', hypot: 'mhypot', pow: 'mpow', sign: 'msign' };
const queue = []; let M, scope, tmp = 0; const has = n => scope.some(s => s.has(n));
const want = (file, name) => { if (RUNTIME.has(file)) return; const m = load(file); name = m.alias?.[name] || name; if (m.need.has(name)) return; if (!m.decls.has(name)) throw Error(`${file}: no ${name}`); m.need.add(name); queue.push([m, name]); };
function ident(n) { if (n === 'undefined') return 'null'; if (n === 'NaN') return 'double.nan'; if (n === 'Infinity') return 'double.infinity'; if (has(n)) return nm(n);
  if (M.decls.has(n)) { want(M.file, n); return nm(n); } const i = M.imp.get(n); if (i) { if (RUNTIME.has(i.file)) return i.name; want(i.file, i.name); const t = load(i.file); M.uses.add(t); return `${t.id}.${nm(t.alias?.[i.name] || i.name)}`; }
  if (HAND_MADE.has(n)) return n; throw Error(`${M.file}: unknown name ${n}`); }
const CMP = new Set(['<', '>', '<=', '>=', '==', '!=', '===', '!==', 'instanceof', 'in']);
const isB = n => n.type === 'BinaryExpression' ? CMP.has(n.operator) : n.type === 'UnaryExpression' ? n.operator === '!' : n.type === 'LogicalExpression' ? n.operator !== '??' && isB(n.left) && isB(n.right) : n.type === 'Literal' ? typeof n.value === 'boolean' : n.type === 'CallExpression' && n.callee.type === 'MemberExpression' ? ['isArray', 'includes', 'startsWith', 'some', 'every', 'test'].includes(n.callee.property.name) : false;
const isS = n => n.type === 'Literal' ? typeof n.value === 'string' : n.type === 'TemplateLiteral' || n.type === 'BinaryExpression' && n.operator === '+' && (isS(n.left) || isS(n.right));
const test = n => isB(n) ? ex(n) : n.type === 'LogicalExpression' && n.operator !== '??' ? `(${test(n.left)} ${n.operator} ${test(n.right)})` : `tr(${ex(n)})`;
const N = n => isB(n) ? `b2n(${ex(n)})` : ex(n);
const str = s => JSON.stringify(s).replace(/\$/g, '\\$'), pure = n => n.type === 'Literal' || n.type === 'Identifier' || (n.type === 'ArrayExpression' && n.elements.every(pure)) || (n.type === 'ObjectExpression' && !n.properties.length) || (n.type === 'UnaryExpression' && pure(n.argument));
const list = a => `<dynamic>[${a.map(e => e === null ? 'null' : e.type === 'SpreadElement' ? `...it(${ex(e.argument)})` : ex(e)).join(', ')}]`;
function fn(n, pad = 0) { scope.push(new Set(n.params.flatMap(p => names(p)))); const pre = [], ps = []; let rest = null;
  n.params.forEach((p, i) => { let d = null; if (p.type === 'AssignmentPattern') { d = p.right; p = p.left; } if (p.type === 'RestElement') { rest = p.argument; return; } const id = p.type === 'Identifier' ? nm(p.name) : `p${++tmp}$`; ps.push(id); if (d) pre.push(`${id} ??= ${ex(d)};`); if (p.type !== 'Identifier') pre.push(...bind(p, id)); });
  if (rest) { const rs = Array.from({ length: 8 }, () => `p${++tmp}$`); ps.push(...rs); pre.push(`dynamic ${nm(rest.name)} = restOf([${rs.join(', ')}]);`); } while (ps.length < pad) ps.push(`p${++tmp}$`);
  const sig = `(${ps.length ? `[${ps.map(p => 'dynamic ' + p).join(', ')}]` : ''})`; let body; if (n.body.type === 'BlockStatement') body = `{ ${pre.join(' ')} ${block(n.body.body)} }`; else if (n.body.type === 'SequenceExpression') body = `{ ${pre.join(' ')} ${n.body.expressions.slice(0, -1).map(st).join(' ')} return ${ex(n.body.expressions.at(-1))}; }`; else body = pre.length ? `{ ${pre.join(' ')} return ${ex(n.body)}; }` : `=> ${ex(n.body)}`; scope.pop(); return { sig, body, arrow: body.startsWith('=>') }; }
const lam = (n, pad) => { const f = fn(n, pad); return `(${f.sig} ${f.body})`; };
function bind(p, src, decl = true) { const out = [], D = decl ? 'dynamic ' : ''; const one = (q, s) => { if (!q) return; let d = null; if (q.type === 'AssignmentPattern') { d = q.right; q = q.left; } if (d) s = `(${s} ?? ${ex(d)})`; if (q.type === 'Identifier') out.push(`${D}${decl ? nm(q.name) : ident(q.name)} = ${s};`); else if (q.type === 'MemberExpression') out.push(set(q, s) + ';'); else { const t = `p${++tmp}$`; out.push(`dynamic ${t} = ${s};`, ...bind(q, t, decl)); } };
  if (p.type === 'ArrayPattern') p.elements.forEach((e, i) => e && one(e, `gi(${src}, ${i})`)); else { const seen = []; for (const q of p.properties) if (q.type === 'RestElement') one(q.argument, `omit(${src}, const [${seen.join(', ')}])`); else { const k = q.key.name ?? q.key.value; seen.push(str(k)); one(q.value, `${src}[${str(k)}]`); } } return out; }
const key = n => n.computed ? null : n.property.name;
function set(l, v) { if (l.type === 'Identifier') return `${ident(l.name)} = ${v}`; if (!l.computed && PROPS.has(l.property.name)) return `${ex(l.object)}.${l.property.name} = ${v}`; return l.computed ? `si(${ex(l.object)}, ${ex(l.property)}, ${v})` : `${ex(l.object)}[${str(l.property.name)}] = ${v}`; }
// the function a call reaches, when it is one of the ported top-level ones
function known(c) { let m = M, name; if (c.type === 'Identifier' && !has(c.name)) { name = c.name; const i = !m.decls.has(name) && m.imp.get(name); if (i) { if (RUNTIME.has(i.file)) return null; m = load(i.file); name = m.alias?.[i.name] || i.name; } }
  else if (c.type === 'MemberExpression' && !c.computed && c.object.type === 'Identifier' && !has(c.object.name) && !m.decls.has(c.object.name) && m.imp.get(c.object.name)?.name === '*') { m = load(m.imp.get(c.object.name).file); name = m.alias?.[c.property.name] || c.property.name; } else return null;
  const d = m.decls.get(name); return !d ? null : d.type === 'FunctionDeclaration' ? d : /Function/.test(d.init?.type) ? d.init : null; }
function call(n) { const c = n.callee; let A = n.arguments; const spread = A.some(a => a.type === 'SpreadElement'), args = () => A.map(ex).join(', ');
  if (c.type === 'MemberExpression') { const o = c.object, k = key(c); if (o.regex && k === 'test') return `RegExp(r'${o.regex.pattern}').hasMatch(s$(${args()}))`;
    if (o.type === 'Identifier' && !has(o.name)) { if (o.name === 'Math') { if (k === 'min' || k === 'max') { if (spread) return `${MATH[k]}All(${list(A)})`; return A.map(N).reduce((a, b) => `${MATH[k]}(${a}, ${b})`); } if (!MATH[k]) throw Error('Math.' + k); return `${MATH[k]}(${A.map(N).join(', ')})`; }
      if (o.name === 'Object') return { keys: `keysOf(${args()})`, entries: `entriesOf(${args()})`, assign: `assign(<dynamic>[${args()}])` }[k] || (() => { throw Error('Object.' + k); })(); if (o.name === 'Array' && k === 'isArray') return `(${args()} is List)`; }
    const O = () => ex(o); switch (k) { case 'getContext': return O(); case 'map': case 'flatMap': case 'forEach': case 'some': case 'every': case 'find': case 'filter': case 'sort': case 'reduce': { const f = A[0].type === 'ArrowFunctionExpression' ? lam(A[0], k === 'sort' ? 2 : k === 'reduce' ? 3 : 2) : A[0].type === 'MemberExpression' && A[0].object.name === 'Math' ? `(([dynamic a, dynamic b]) => ${MATH[A[0].property.name]}(a))` : `wrap(${ex(A[0])})`; return `${k}L(${[O(), f, ...A.slice(1).map(ex)].join(', ')})`; }
      case 'push': return `pushL(${O()}, ${list(A)})`; case 'slice': case 'reverse': case 'join': case 'concat': case 'indexOf': case 'flat': return `${k}L(${[O(), ...A.map(ex)].join(', ')})`; case 'includes': return `it(${O()}).contains(${args()})`; case 'toFixed': return `fixed(${O()}, ${args()})`; case 'startsWith': return `${O()}.startsWith(${args()})`;
      case 'replace': if (A[0].regex?.pattern !== '[\\d.]+\\)$') throw Error('replace ' + A[0].regex?.pattern); return `${O()}.replaceFirst(RegExp(r'[\\d.]+\\)\$'), ${ex(A[1])})`; case 'call': throw Error('call'); }
    if (c.computed && o.type === 'Identifier' && c.property.type === 'ConditionalExpression' && METHODS.has(c.property.consequent.value)) return `callM(${O()}, ${ex(c.property)}, ${list(A)})`;
    if (k && METHODS.has(k)) { const q = c.optional ? '?.' : '.'; return spread ? `callM(${O()}, '${k}', ${list(A)})` : `${O()}${q}${k}(${A.map(N).join(', ')})`; } }
  if (!spread) { const f = known(c); if (f && f.params.length < A.length && f.params.at(-1)?.type !== 'RestElement') A = A.slice(0, f.params.length); }
  if (c.type === 'Identifier' && c.name === 'P' && !has('P') && A[0].type === 'Literal') return `svgPath(${str(A[0].value)})`; const f = c.type === 'ArrowFunctionExpression' ? lam(c) : ex(c); return spread ? `Function.apply(${f} as Function, ${list(A)})` : `${f}(${args()})`; }
function obj(n) { const m = n.properties.some(p => p.method), parts = n.properties.filter(p => !(p.key?.name || '').startsWith('__drop_')).map(p => { if (p.type === 'SpreadElement') return `...mp(${ex(p.argument)})`; const k = p.computed ? ex(p.key) : str(String(p.key.name ?? p.key.value)); return `${k}: ${p.value.type === 'FunctionExpression' ? lam(p.value) : ex(p.value)}`; }); const b = `<String, dynamic>{${parts.join(', ')}}`; return m && /self\$/.test(b) ? `withSelf((dynamic self$) => ${b})` : b; }
function ex(n) { switch (n.type) {
  case 'Literal': if (n.regex) throw Error(`${M.file}: regex at ${n.start} ${n.raw}`); if (typeof n.value === 'string') return str(n.value); if (n.value === null) return 'null'; return String(n.value);
  case 'TemplateLiteral': return `"${n.quasis.map((q, i) => str(q.value.cooked).slice(1, -1) + (i < n.expressions.length ? `\${s$(${ex(n.expressions[i])})}` : '')).join('')}"`;
  case 'Identifier': return ident(n.name); case 'ThisExpression': return 'self$';
  case 'ArrayExpression': return list(n.elements); case 'ObjectExpression': return obj(n); case 'ArrowFunctionExpression': case 'FunctionExpression': return lam(n);
  case 'ChainExpression': return ex(n.expression); case 'CallExpression': return call(n);
  case 'NewExpression': if (n.callee.name === 'Path2D') return n.arguments.length ? `svgPathDyn(${ex(n.arguments[0])})` : 'Path2D()'; return `${n.callee.name}(${n.arguments.map(ex).join(', ')})`;
  case 'MemberExpression': { const k = key(n); if (n.object.type === 'Identifier' && n.object.name === 'Math' && !has('Math')) return k === 'PI' ? 'mpi' : MATH[k]; const im = n.object.type === 'Identifier' && !has(n.object.name) && !M.decls.has(n.object.name) && M.imp.get(n.object.name); if (im && im.name === '*') { want(im.file, k); const t = load(im.file); M.uses.add(t); return `${t.id}.${k}`; }
    if (k === 'length') return `len(${ex(n.object)})`; if (n.computed) return `gi(${ex(n.object)}, ${ex(n.property)})`; if (PROPS.has(k)) return `${ex(n.object)}.${k}`; return `${ex(n.object)}${n.optional ? '?' : ''}[${str(k)}]`; }
  case 'UnaryExpression': return n.operator === '!' ? `!${test(n.argument)}` : n.operator === '-' ? `(-${N(n.argument)})` : (() => { throw Error('unary ' + n.operator); })();
  case 'BinaryExpression': { const o = n.operator; if (o === '+' && isS(n)) return `"\${s$(${ex(n.left)})}\${s$(${ex(n.right)})}"`; if (o === '%') return `jmod(${N(n.left)}, ${N(n.right)})`; if (o === '**') return `mpow(${N(n.left)}, ${N(n.right)})`; if (o === '===' || o === '!==' || o === '==' || o === '!=') return `(${ex(n.left)} ${o.slice(0, 2)} ${ex(n.right)})`; if (o === 'in') return `(${ex(n.right)} as Map).containsKey(${ex(n.left)})`; if (o === 'instanceof') return `(${ex(n.left)} is ${n.right.name})`; return `(${N(n.left)} ${o} ${N(n.right)})`; }
  case 'LogicalExpression': if (n.operator === '??') return `(${ex(n.left)} ?? ${ex(n.right)})`; if (isB(n)) return `(${ex(n.left)} ${n.operator} ${ex(n.right)})`; return `${n.operator === '||' ? 'or' : 'and'}(${ex(n.left)}, () => ${ex(n.right)})`;
  case 'ConditionalExpression': return `(${test(n.test)} ? ${ex(n.consequent)} : ${ex(n.alternate)})`;
  case 'AssignmentExpression': { const o = n.operator; if (n.left.type === 'ArrayPattern') { const t = `p${++tmp}$`; return `(() { dynamic ${t} = ${ex(n.right)}; ${bind(n.left, t, false).join(' ')} return ${t}; })()`; } if (o === '=') return `(${set(n.left, ex(n.right))})`; if (o === '||=' || o === '??=') return `(${set(n.left, o === '||=' ? `or(${ex(n.left)}, () => ${ex(n.right)})` : `(${ex(n.left)} ?? ${ex(n.right)})`)})`; return `(${set(n.left, isS(n.right) ? `"\${s$(${ex(n.left)})}\${s$(${ex(n.right)})}"` : `${ex(n.left)} ${o[0]} ${N(n.right)}`)})`; }
  case 'UpdateExpression': return n.argument.type === 'Identifier' ? (n.prefix ? n.operator + ident(n.argument.name) : ident(n.argument.name) + n.operator) : (() => { throw Error('update'); })();
  case 'SequenceExpression': return `seq(<dynamic>[${n.expressions.map(ex).join(', ')}])`; }
  throw Error('expression ' + n.type); }
const unwrap = s => { if (s[0] !== '(' || s.at(-1) !== ')') return s; let d = 0, q = null; for (let i = 0; i < s.length; i++) { const c = s[i]; if (q) { if (c === '\\') i++; else if (c === q) q = null; continue; } if (c === '"' || c === "'") return s; if (c === '(') d++; if (c === ')' && !--d && i < s.length - 1) return s; } return s.slice(1, -1); };
function st(n) { switch (n.type) {
  case 'ExpressionStatement': return st(n.expression); case 'EmptyStatement': return ';'; case 'BlockStatement': return `{ ${block(n.body)} }`; case 'SequenceExpression': return n.expressions.map(st).join(' ');
  case 'LogicalExpression': if (n.operator !== '??') return `if (${n.operator === '&&' ? test(n.left) : `!${test(n.left)}`}) { ${st(n.right)} }`; break;
  case 'ConditionalExpression': return `if (${test(n.test)}) { ${st(n.consequent)} } else { ${st(n.alternate)} }`;
  case 'AssignmentExpression': if (n.left.type === 'ArrayPattern') { const t = `p${++tmp}$`; return `{ dynamic ${t} = ${ex(n.right)}; ${bind(n.left, t, false).join(' ')} }`; } break;
  case 'VariableDeclaration': return n.declarations.map(vd).join(' '); case 'FunctionDeclaration': { const f = fn(n); return `dynamic ${nm(n.id.name)}${f.sig} ${f.body}${f.arrow ? ';' : ''}`; }
  case 'ReturnStatement': return n.argument ? `return ${ex(n.argument)};` : 'return null;'; case 'BreakStatement': return 'break;'; case 'ContinueStatement': return 'continue;';
  case 'IfStatement': return `if (${test(n.test)}) { ${st(n.consequent)} }${n.alternate ? ` else { ${st(n.alternate)} }` : ''}`; case 'WhileStatement': return `while (${test(n.test)}) { ${st(n.body)} }`;
  case 'ForStatement': { scope.push(new Set(n.init?.type === 'VariableDeclaration' ? n.init.declarations.flatMap(d => names(d.id)) : [])); const pre = n.init ? (n.init.type === 'VariableDeclaration' ? (n.init.declarations.every(d => d.id.type === 'Identifier') ? '' : n.init.declarations.map(vd).join(' ')) : st(n.init)) : ''; const init = n.init?.type === 'VariableDeclaration' && !pre ? 'dynamic ' + n.init.declarations.map(d => `${nm(d.id.name)} = ${ex(d.init)}`).join(', ') : ''; const upd = n.update ? (n.update.type === 'SequenceExpression' ? n.update.expressions : [n.update]).map(u => unwrap(ex(u))).join(', ') : ''; const b = st(n.body), cond = n.test ? test(n.test) : ''; scope.pop(); const f = `for (${init}; ${cond}; ${upd}) { ${b} }`; return pre ? `{ ${pre} ${f} }` : f; }
  case 'ForOfStatement': case 'ForInStatement': { const p = n.left.declarations[0].id, src = n.type === 'ForInStatement' ? `keysOf(${ex(n.right)})` : `it(${ex(n.right)})`; scope.push(new Set(names(p))); const v = p.type === 'Identifier' ? nm(p.name) : `p${++tmp}$`, b = p.type === 'Identifier' ? '' : bind(p, v).join(' '); const s = `for (dynamic ${v} in ${src}) { ${b} ${st(n.body)} }`; scope.pop(); return s; } }
  return unwrap(ex(n)) + ';'; }
const vd = d => { if (d.id.type === 'Identifier') return `dynamic ${nm(d.id.name)}${d.init ? ` = ${ex(d.init)}` : ''};`; const t = `p${++tmp}$`; return `dynamic ${t} = ${ex(d.init)}; ${bind(d.id, t).join(' ')}`; };
function block(b) { scope.push(new Set(b.flatMap(n => n.type === 'VariableDeclaration' ? n.declarations.flatMap(d => names(d.id)) : n.type === 'FunctionDeclaration' ? [n.id.name] : []))); const s = b.map(st).join('\n'); scope.pop(); return s; }
function top(m, name) { const d = m.decls.get(name), o = OVERRIDE[name]; if (o && name === 'cv' && m.id === 'john_sky') for (const k of ['BW', 'BH', 'X0', 'Y0']) want(m.file, k); if (o && !(name === 'cv' && m.id.startsWith('bee'))) return typeof o === 'function' ? o(m.id.split('_')[0]) : o; if (d.type === 'FunctionDeclaration' || d.init?.type === 'ArrowFunctionExpression') { const f = fn(d.type === 'FunctionDeclaration' ? d : d.init); return `dynamic ${nm(name)}${f.sig} ${f.body}${f.arrow ? ';' : ''}`; }
  if (d.init?.type === 'MemberExpression' && d.init.object.name === 'Math' && d.init.property.name !== 'PI') return `dynamic ${nm(name)}([dynamic a]) => ${MATH[d.init.property.name]}(a);`; return `dynamic ${nm(name)}${d.init ? ` = ${ex(d.init)}` : ''};`; }
// ---- run
const enter = m => { M = m; m.uses ||= new Set(); scope = [new Set()]; m.out ||= new Map(); };
for (const [f, ns] of Object.entries(ROOTS)) for (const n of ns) want(`${ART}/${f}`, n);
const sideDone = new Set(); let again = true;
while (again) { again = false; while (queue.length) { const [m, n] = queue.shift(); enter(m); m.out.set(n, top(m, n)); again = true; }
  for (const m of [...mods.values()]) if (!sideDone.has(m) && m.need.size) { sideDone.add(m); enter(m); m.sideOut = m.side.map(st).join('\n'); again = true; } }
fs.mkdirSync(OUT, { recursive: true }); for (const f of fs.readdirSync(OUT)) fs.unlinkSync(`${OUT}/${f}`);
for (const m of mods.values()) { if (!m.need.size) continue; const deps = [...m.uses].filter(d => d !== m); const order = [...m.decls.keys()].filter(k => m.out.has(k));
  fs.writeFileSync(`${OUT}/${m.id}.dart`, `// GENERATED by tool/conversation_films/port.mjs from the art repo's ${path.relative(ART, m.file)}. Do not edit here.\n// ignore_for_file: type=lint, unused_element, unused_local_variable, unused_import, dead_code, unnecessary_cast, unnecessary_null_comparison, prefer_typing_uninitialized_variables, non_constant_identifier_names, avoid_dynamic_calls\nimport '../canvas2d.dart';\nimport '../film_lips.dart';\n${deps.map(d => `import '${d.id}.dart' as ${d.id};`).join('\n')}\n\nbool _ready = false;\nvoid setUp$() {\n  if (_ready) return;\n  _ready = true;\n${deps.map(d => `  ${d.id}.setUp$();`).join('\n')}\n${m.sideOut}\n}\n\n${order.map(k => m.out.get(k)).join('\n\n')}\n`); console.log(m.id, order.length); }
