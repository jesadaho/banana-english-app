import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js';
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signOut,
} from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js';

// Clips editor: YouTube clip + timed sentences + Thai + dictation picks.
// `?api=staging|local|prod|<url>` picks the API (default: config.js = prod).
const API_PRESETS = {
  prod: 'https://banana-english-api-production.up.railway.app',
  staging: 'https://banana-english-api-staging.up.railway.app',
  local: 'http://localhost:8000',
};
const cfg = { ...window.ADMIN_CONFIG };
{
  const pick = new URLSearchParams(location.search).get('api');
  if (pick) cfg.apiBaseUrl = API_PRESETS[pick] ?? pick.replace(/\/$/, '');
}
const auth = getAuth(initializeApp(cfg.firebase));
const $ = (id) => document.getElementById(id);

const CATEGORIES = [
  ['movies', 'หนังและซีรีส์'],
  ['daily', 'บทสนทนาประจำวัน'],
  ['cartoons', 'การ์ตูน'],
  ['celebs', 'บันเทิง'],
  ['songs', 'เพลง'],
  ['motivation', 'แรงบันดาลใจ (Motivation)'],
  ['learning', 'Learning'],
  ['listening', 'ฝึกฟัง (Listening practice)'],
  ['toeic', 'TOEIC Listening Practice'],
  ['ielts', 'IELTS Listening'],
];

const state = {
  user: null,
  clips: [],
  clip: null, // meta
  lines: [], // {startMs,endMs,text,textTh,dictation:{hide:[],distractors:[]}}
  cursor: 0, // line the next Mark starts
  dirty: false,
  player: null,
  playUntil: null,
};

// ------------------------------------------------------------------ API

async function api(path, { method = 'GET', body } = {}) {
  const token = await state.user.getIdToken();
  const res = await fetch(`${cfg.apiBaseUrl}${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      ...(body ? { 'Content-Type': 'application/json' } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch { /* not JSON */ }
  if (!res.ok) throw new Error(json?.message || text || res.statusText);
  return json;
}

function msg(text, isError = false) {
  const el = $('ed-msg');
  el.hidden = !text;
  el.textContent = text || '';
  el.style.background = isError ? '#fde8e5' : '#fff6da';
}

// ------------------------------------------------------------------ auth

$('btn-google').onclick = async () => {
  try { await signInWithPopup(auth, new GoogleAuthProvider()); }
  catch (e) { $('login-error').hidden = false; $('login-error').textContent = e.message; }
};
$('btn-signout').onclick = () => signOut(auth);

onAuthStateChanged(auth, async (user) => {
  state.user = user;
  $('login').classList.toggle('hidden', !!user);
  $('app').classList.toggle('hidden', !user);
  if (!user) return;
  const env = Object.entries(API_PRESETS).find(([, url]) => url === cfg.apiBaseUrl)?.[0] ?? cfg.apiBaseUrl;
  $('who').textContent = `${user.email} · API: ${env}`;
  await loadList();
});

for (const sel of [$('new-category'), $('m-category'), $('voa-category')]) {
  sel.innerHTML = CATEGORIES.map(([v, l]) => `<option value="${v}">${l}</option>`).join('');
}
$('voa-category').value = 'learning';

// ------------------------------------------------------------------- VOA

function voaLog(line) {
  const el = $('voa-log');
  el.classList.remove('hidden');
  el.textContent += `${line}\n`;
  el.scrollTop = el.scrollHeight;
}

async function importVoaLesson(url, extra = {}) {
  const res = await api('/admin/clips/voa/lesson', {
    method: 'POST',
    body: {
      url,
      level: $('voa-level').value,
      category: $('voa-category').value,
      publish: $('voa-publish').checked,
      youtubeUrl: extra.youtubeUrl ?? '',
    },
  });
  return res;
}

$('voa-form').onsubmit = async (e) => {
  e.preventDefault();
  const url = $('voa-url').value.trim();
  const btn = e.submitter;
  btn.disabled = true;
  $('voa-log').textContent = '';
  try {
    if (/\/a\//.test(new URL(url).pathname)) {
      voaLog(`นำเข้า ${url} … (STT + AI ใช้เวลาราว 30–60 วิ)`);
      const res = await importVoaLesson(url, { youtubeUrl: $('voa-youtube').value.trim() });
      voaLog(res.skipped ? '• มีอยู่แล้ว (ข้าม)' : `✓ ${res.clip.title} · ${res.sentences.length} ประโยค · เล่นด้วย ${res.clip.source === 'youtube' ? 'YouTube' : 'mp4'}`);
      await loadList();
      applyClip(res);
    } else {
      const { lessons } = await api('/admin/clips/voa/series', { method: 'POST', body: { url } });
      renderVoaSeries(lessons);
    }
  } catch (err) {
    voaLog(`✕ ${err.message}`);
  }
  btn.disabled = false;
};

function renderVoaSeries(lessons) {
  const box = $('voa-series');
  box.classList.remove('hidden');
  box.innerHTML = `<div class="row"><b>${lessons.length} บทเรียน</b><span class="spacer"></span>
    <button type="button" id="voa-all" class="btn ghost">เลือกที่ยังไม่นำเข้า</button>
    <button type="button" id="voa-run" class="btn primary">นำเข้าที่เลือก</button></div>
    ${lessons.map((l, i) => `<label class="voa-item"><input type="checkbox" data-i="${i}" ${l.clipId ? '' : 'checked'}>
      <span>${escapeHtml(l.title)} ${l.clipId ? `<i>✓ ${l.status}</i>` : ''}</span></label>`).join('')}`;
  $('voa-all').onclick = () => box.querySelectorAll('input[data-i]').forEach((c) => {
    c.checked = !lessons[Number(c.dataset.i)].clipId;
  });
  $('voa-run').onclick = async () => {
    const picked = [...box.querySelectorAll('input[data-i]:checked')].map((c) => lessons[Number(c.dataset.i)]);
    if (!picked.length) return;
    $('voa-run').disabled = true;
    let ok = 0;
    for (const [n, l] of picked.entries()) {
      voaLog(`[${n + 1}/${picked.length}] ${l.title} …`);
      try {
        const res = await importVoaLesson(l.url);
        ok += 1;
        voaLog(res.skipped ? '   • มีอยู่แล้ว (ข้าม)' : `   ✓ ${res.sentences.length} ประโยค · ${res.clip.source === 'youtube' ? 'YouTube' : 'mp4 (ไม่เจอบน YouTube)'}`);
      } catch (err) {
        voaLog(`   ✕ ${err.message}`);
      }
    }
    voaLog(`เสร็จ ${ok}/${picked.length}`);
    $('voa-run').disabled = false;
    loadList();
  };
}

// ------------------------------------------------------------------ list

async function loadList() {
  try {
    const { clips } = await api('/admin/clips');
    state.clips = clips;
  } catch (e) {
    $('clip-list').innerHTML = `<li class="error">${escapeHtml(e.message)}</li>`;
    return;
  }
  renderList();
}

function renderList() {
  const ul = $('clip-list');
  ul.replaceChildren();
  for (const c of state.clips) {
    const li = document.createElement('li');
    li.className = state.clip?.id === c.id ? 'on' : '';
    li.innerHTML = `<img src="${c.thumbnailUrl}" alt=""><div><b>${escapeHtml(c.title)}</b>
      <span><i class="badge ${c.status}">${c.status}</i> ${c.level} · ${c.category} · ${c.sentenceCount} ประโยค</span></div>`;
    li.onclick = () => openClip(c.id);
    ul.append(li);
  }
}

$('new-form').onsubmit = async (e) => {
  e.preventDefault();
  $('new-error').hidden = true;
  try {
    const res = await api('/admin/clips', {
      method: 'POST',
      body: { url: $('new-url').value, level: $('new-level').value, category: $('new-category').value },
    });
    $('new-url').value = '';
    await loadList();
    applyClip(res);
  } catch (err) {
    $('new-error').hidden = false;
    $('new-error').textContent = err.message === 'youtube_url_invalid' ? 'ลิงก์ YouTube ไม่ถูกต้อง' : err.message;
  }
};

// ------------------------------------------------------- caption folder

function ccLog(line) {
  const el = $('cc-log');
  el.classList.remove('hidden');
  el.textContent += `${line}\n`;
  el.scrollTop = el.scrollHeight;
}

function guessCategory(title) {
  if (/listening practice|listening time/i.test(title)) return 'listening';
  if (/toeic/i.test(title)) return 'toeic';
  if (/ielts/i.test(title)) return 'ielts';
  if (/official (music )?video|lyrics?\b|\bsong\b|karaoke/i.test(title)) return 'songs';
  if (/bbc|voa|english we speak|english in a minute|eiam|learners' questions|phrasal verbs with|with georgie|news words/i.test(title)) return 'learning';
  if (/ghibli|disney|pixar|dreamworks|cartoon|spongebob|anime|nickelodeon|zootopia|toy story|mickey/i.test(title)) return 'cartoons';
  if (/trailer|scene|movie|nine-nine|friends|stranger things|netflix|harry potter|short film/i.test(title)) return 'movies';
  if (/interview|music video|blackpink|taylor swift|comedy/i.test(title)) return 'celebs';
  if (/tips?\b|how to (improve|learn|study)|fluent|mistake/i.test(title)) return 'learning';
  return 'daily';
}

/** Keep cues that start before [maxSec] so big caption files stay small. */
function trimCaptions(text, maxSec) {
  const lines = text.replace(/\r/g, '').split('\n');
  const out = [];
  for (const line of lines) {
    const m = /^(?:(\d+):)?(\d{1,2}):(\d{1,2})[.,]\d{1,3}\s*-->/.exec(line.trim());
    if (m) {
      const sec = (Number(m[1] ?? 0) * 60 + Number(m[2])) * 60 + Number(m[3]);
      if (sec > maxSec) break;
    }
    out.push(line);
  }
  return out.join('\n');
}

$('cc-folder').onchange = async (e) => {
  const files = [...e.target.files];
  const byName = new Map(files.map((f) => [f.name, f]));
  const summaryFile = files.find((f) => f.name === 'summary.json');
  $('cc-log').textContent = '';
  if (!summaryFile) return ccLog('✕ ไม่พบ summary.json ในโฟลเดอร์');
  let items;
  try { items = JSON.parse(await summaryFile.text()); } catch { return ccLog('✕ summary.json อ่านไม่ได้'); }
  const ready = items
    .filter((x) => x.ok && x.id)
    .map((x) => {
      const subs = (x.subtitle_files ?? []).filter((n) => !/-orig\./.test(n));
      const file = subs.map((n) => byName.get(n)).find(Boolean) ?? (x.subtitle_files ?? []).map((n) => byName.get(n)).find(Boolean);
      return { ...x, file, category: guessCategory(x.title ?? '') };
    });
  const known = new Set(state.clips.map((c) => c.youtubeId));
  const box = $('cc-list');
  box.classList.remove('hidden');
  box.innerHTML = `<div class="row"><b>${ready.length} คลิป</b><span class="spacer"></span><button type="button" id="cc-run" class="btn primary">นำเข้าที่เลือก</button></div>
    ${ready.map((x, i) => `<label class="voa-item"><input type="checkbox" data-i="${i}" ${x.file && !known.has(x.id) ? 'checked' : ''} ${x.file ? '' : 'disabled'}>
      <span><b>${x.level}</b> · ${escapeHtml(x.title)} <span class="muted">(${x.category}${x.duration ? ` · ${Math.round(x.duration / 60)} นาที` : ''})</span>
      ${x.file ? '' : '<i style="color:var(--bad)">ไม่มีไฟล์ซับ</i>'} ${known.has(x.id) ? '<i>✓ มีแล้ว</i>' : ''}</span></label>`).join('')}`;
  $('cc-run').onclick = async () => {
    const picked = [...box.querySelectorAll('input[data-i]:checked')].map((c) => ready[Number(c.dataset.i)]);
    if (!picked.length) return;
    $('cc-run').disabled = true;
    const maxSec = Number($('cc-max').value) || 420;
    let ok = 0;
    for (const [n, x] of picked.entries()) {
      ccLog(`[${n + 1}/${picked.length}] ${x.title} …`);
      try {
        const res = await api('/admin/clips/import-captions', {
          method: 'POST',
          body: {
            youtube: x.id,
            title: x.title,
            channel: x.channel ?? '',
            level: x.level,
            category: x.category,
            captions: trimCaptions(await x.file.text(), maxSec),
            maxSeconds: maxSec,
            publish: $('cc-publish').checked,
            replace: $('cc-replace').checked,
            videoSeconds: Number(x.duration) || undefined,
          },
        });
        ok += 1;
        ccLog(res.skipped ? '   • มีอยู่แล้ว (ข้าม) — ติ๊ก "แทนที่ของเดิม" เพื่อนำเข้าใหม่'
          : `   ✓ ${res.sentences.length} ประโยค · ซับ${res.auto ? 'อัตโนมัติ (AI ใส่วรรคตอน)' : 'จากเจ้าของ'}${res.truncated ? ` · ตัดที่ ${maxSec} วิ` : ''}`);
        if (!res.skipped && res.lowCoverage) {
          ccLog(`   ⚠ ซับมีแค่ ${Math.round(res.coverage * 100)}% ของวิดีโอ (คลิปจะจบที่ ${res.durationSec} วิ) — ควรเปลี่ยนคลิป?`);
        }
      } catch (err) {
        ccLog(`   ✕ ${err.message === 'captions_too_short' ? 'ซับน้อยเกินไป (เพลง/ไม่มีบทพูด?)' : err.message}`);
      }
    }
    ccLog(`เสร็จ ${ok}/${picked.length}`);
    $('cc-run').disabled = false;
    loadList();
  };
};

// ---------------------------------------------------------------- editor

async function openClip(id) {
  if (state.dirty && !confirm('มีประโยคที่ยังไม่บันทึก ทิ้งการแก้ไข?')) return;
  try { applyClip(await api(`/admin/clips/${id}`)); } catch (e) { alert(e.message); }
}

function applyClip({ clip, sentences }) {
  state.clip = clip;
  state.lines = sentences.map((s) => ({ ...s }));
  state.cursor = 0;
  state.dirty = false;
  $('editor').classList.remove('hidden');
  $('m-title').value = clip.title;
  $('m-titleTh').value = clip.titleTh;
  $('m-level').value = clip.level;
  $('m-category').value = clip.category;
  $('m-sort').value = clip.sortOrder;
  $('m-status').textContent = clip.status;
  $('m-status').className = `badge ${clip.status}`;
  $('btn-publish').textContent = clip.status === 'published' ? 'ซ่อน (draft)' : 'เผยแพร่';
  msg('');
  $('m-youtube').value = clip.youtubeId ? `https://youtu.be/${clip.youtubeId}` : '';
  $('m-credit').hidden = !clip.credit;
  $('m-credit').innerHTML = clip.credit
    ? `เครดิต: ${escapeHtml(clip.credit)}${clip.sourceUrl ? ` · <a href="${clip.sourceUrl}" target="_blank" rel="noopener">ต้นฉบับ ↗</a>` : ''}`
    : '';
  loadVideo(clip);
  renderList();
  renderLines();
}

$('btn-meta').onclick = async () => {
  try {
    applyClipKeepLines(await api(`/admin/clips/${state.clip.id}`, {
      method: 'PATCH',
      body: {
        title: $('m-title').value,
        titleTh: $('m-titleTh').value,
        level: $('m-level').value,
        category: $('m-category').value,
        sortOrder: Number($('m-sort').value),
      },
    }));
    msg('บันทึกข้อมูลคลิปแล้ว');
    loadList();
  } catch (e) { msg(e.message, true); }
};

$('btn-youtube').onclick = async () => {
  if (state.dirty) return msg('บันทึกประโยคก่อน', true);
  try {
    applyClip(await api(`/admin/clips/${state.clip.id}`, {
      method: 'PATCH',
      body: { youtubeUrl: $('m-youtube').value.trim() },
    }));
    msg(state.clip.source === 'youtube'
      ? 'เปลี่ยนเป็น YouTube แล้ว — กด ⇆ ซิงก์ ถ้าเวลาเลื่อน'
      : 'กลับไปใช้ mp4 ต้นฉบับแล้ว');
    loadList();
  } catch (e) { msg(e.message === 'youtube_url_invalid' ? 'ลิงก์ YouTube ไม่ถูกต้อง' : e.message, true); }
};

function shiftAll(deltaMs) {
  if (!state.lines.length || !deltaMs) return;
  for (const l of state.lines) {
    l.startMs = Math.max(0, l.startMs + deltaMs);
    l.endMs = Math.max(l.startMs + 200, l.endMs + deltaMs);
  }
  markDirty();
  renderLines();
  msg(`เลื่อนทั้งคลิป ${deltaMs > 0 ? '+' : ''}${(deltaMs / 1000).toFixed(2)}s — ตรวจแล้วกดบันทึก`);
}
$('btn-shift-minus').onclick = () => shiftAll(-500);
$('btn-shift-plus').onclick = () => shiftAll(500);
$('btn-sync').onclick = () => {
  // Pause where the selected (⏎) line really starts on this player, then click.
  const l = state.lines[state.cursor];
  if (!l) return msg('เลือกประโยคด้วยปุ่ม ⏎ ก่อน', true);
  shiftAll(nowMs() - l.startMs);
};

$('btn-publish').onclick = async () => {
  if (state.dirty) return msg('บันทึกประโยคก่อนเผยแพร่', true);
  const status = state.clip.status === 'published' ? 'draft' : 'published';
  try {
    applyClipKeepLines(await api(`/admin/clips/${state.clip.id}`, { method: 'PATCH', body: { status } }));
    msg(status === 'published' ? 'เผยแพร่แล้ว — ขึ้นในแอป' : 'ซ่อนแล้ว');
    loadList();
  } catch (e) {
    msg(e.message.startsWith('cannot_publish') ? `เผยแพร่ไม่ได้: ${e.message.split(':')[1]} (ทุกประโยคต้องมีเวลาเริ่ม < จบ และเรียงตามเวลา)` : e.message, true);
  }
};

$('btn-delete').onclick = async () => {
  if (!confirm(`ลบ "${state.clip.title}"? ลบแล้วกู้คืนไม่ได้`)) return;
  try {
    await api(`/admin/clips/${state.clip.id}`, { method: 'DELETE' });
    state.clip = null;
    $('editor').classList.add('hidden');
    loadList();
  } catch (e) { msg(e.message, true); }
};

function applyClipKeepLines({ clip }) {
  const lines = state.lines;
  const dirty = state.dirty;
  applyClip({ clip, sentences: [] });
  state.lines = lines;
  state.dirty = dirty;
  renderLines();
}

$('btn-import').onclick = async () => {
  const text = $('import-text').value;
  if (!text.trim()) return;
  if (state.lines.length && !confirm('แทนที่ประโยคทั้งหมด?')) return;
  try {
    const { lines } = await api('/admin/clips/parse-transcript', { method: 'POST', body: { text } });
    state.lines = lines.map((l) => ({ ...l, textTh: '', dictation: null }));
    state.cursor = 0;
    markDirty();
    renderLines();
    $('import-box').open = false;
  } catch (e) { msg(e.message, true); }
};

$('btn-save').onclick = saveLines;
async function saveLines() {
  try {
    applyClip(await api(`/admin/clips/${state.clip.id}/sentences`, {
      method: 'POST',
      body: { sentences: state.lines },
    }));
    msg('บันทึกประโยคแล้ว');
    loadList();
  } catch (e) { msg(e.message, true); }
}

$('btn-prepare').onclick = async () => {
  if (state.dirty) await saveLines();
  const force = confirm('ทำใหม่ทุกประโยค? (Cancel = เฉพาะประโยคที่ยังไม่มีคำแปล/คำฝึกฟัง)');
  $('btn-prepare').disabled = true;
  msg('AI กำลังแปลและเลือกคำ…');
  try {
    applyClip(await api(`/admin/clips/${state.clip.id}/prepare`, { method: 'POST', body: { force } }));
    msg('เสร็จแล้ว — ตรวจคำแปล/คำที่ซ่อน แล้วกดบันทึกถ้าแก้');
  } catch (e) { msg(e.message, true); }
  $('btn-prepare').disabled = false;
};

function markDirty() {
  state.dirty = true;
  $('btn-save').textContent = '💾 บันทึกประโยค *';
}

// -------------------------------------------------------------- sentences

const fmt = (ms) => (ms / 1000).toFixed(2);

function renderLines() {
  $('btn-save').textContent = state.dirty ? '💾 บันทึกประโยค *' : '💾 บันทึกประโยค';
  const body = $('sent-body');
  body.replaceChildren();
  state.lines.forEach((l, i) => {
    const tr = document.createElement('tr');
    tr.dataset.i = i;
    if (i === state.cursor) tr.className = 'cur';
    const words = l.text.split(/\s+/).filter(Boolean);
    const hide = new Set(l.dictation?.hide ?? []);
    tr.innerHTML = `
      <td>${i + 1}</td>
      <td class="t"><input data-k="startMs" value="${fmt(l.startMs)}"><div class="nudge"><button data-n="startMs:-100">-.1</button><button data-n="startMs:100">+.1</button><button data-set="startMs" title="ใช้เวลาปัจจุบันของคลิป">⏱</button></div></td>
      <td class="t"><input data-k="endMs" value="${fmt(l.endMs)}"><div class="nudge"><button data-n="endMs:-100">-.1</button><button data-n="endMs:100">+.1</button><button data-set="endMs" title="ใช้เวลาปัจจุบันของคลิป">⏱</button></div></td>
      <td>
        <input class="txt" data-k="text" value="${escapeAttr(l.text)}">
        <input class="th" data-k="textTh" placeholder="คำแปลไทย" value="${escapeAttr(l.textTh ?? '')}">
        <div class="words">${words.map((w, wi) => `<span data-w="${wi}" class="${hide.has(wi) ? 'hide' : ''}" title="คลิก = ซ่อน/แสดงในฝึกฟัง">${escapeHtml(w)}</span>`).join('')}</div>
        <input class="distr" data-k="distractors" placeholder="คำหลอกเสียงคล้าย คั่นด้วย , เช่น lunch, ice" value="${escapeAttr((l.dictation?.distractors ?? []).join(', '))}">
      </td>
      <td class="acts"><button data-play>▶</button> <button data-cursor title="จับเวลาต่อจากประโยคนี้">⏎</button> <button data-del title="ลบ">✕</button> <button data-add title="เพิ่มประโยคใต้นี้">＋</button></td>`;
    body.append(tr);
  });
  updateCursorInfo();
}

$('sent-body').addEventListener('change', (e) => {
  const tr = e.target.closest('tr');
  if (!tr) return;
  const l = state.lines[Number(tr.dataset.i)];
  const k = e.target.dataset.k;
  if (k === 'startMs' || k === 'endMs') l[k] = Math.round(Number(e.target.value) * 1000) || 0;
  else if (k === 'text') { l.text = e.target.value.trim(); l.dictation = null; }
  else if (k === 'textTh') l.textTh = e.target.value.trim();
  else if (k === 'distractors') {
    l.dictation = { hide: l.dictation?.hide ?? [], distractors: e.target.value.split(',').map((s) => s.trim()).filter(Boolean) };
  }
  markDirty();
  if (k === 'text') renderLines();
});

$('sent-body').addEventListener('click', (e) => {
  const tr = e.target.closest('tr');
  if (!tr) return;
  const i = Number(tr.dataset.i);
  const l = state.lines[i];
  const t = e.target;
  if (t.dataset.w !== undefined) {
    const wi = Number(t.dataset.w);
    const hide = new Set(l.dictation?.hide ?? []);
    hide.has(wi) ? hide.delete(wi) : hide.add(wi);
    l.dictation = { hide: [...hide].sort((a, b) => a - b), distractors: l.dictation?.distractors ?? [] };
    t.classList.toggle('hide');
    markDirty();
  } else if (t.dataset.n) {
    const [k, d] = t.dataset.n.split(':');
    l[k] = Math.max(0, l[k] + Number(d));
    markDirty();
    renderLines();
  } else if (t.dataset.set) {
    l[t.dataset.set] = nowMs();
    markDirty();
    renderLines();
  } else if (t.hasAttribute('data-play')) {
    playRange(l.startMs, l.endMs);
  } else if (t.hasAttribute('data-cursor')) {
    state.cursor = i;
    renderLines();
  } else if (t.hasAttribute('data-del')) {
    state.lines.splice(i, 1);
    markDirty();
    renderLines();
  } else if (t.hasAttribute('data-add')) {
    state.lines.splice(i + 1, 0, { startMs: l.endMs, endMs: l.endMs, text: '…', textTh: '', dictation: null });
    markDirty();
    renderLines();
  }
});

// ------------------------------------------------------------------ timing

function updateCursorInfo() {
  const l = state.lines[state.cursor];
  $('cursor-info').textContent = l
    ? `Mark ถัดไป → ประโยค ${state.cursor + 1}: "${l.text.slice(0, 50)}"`
    : 'จับเวลาครบทุกประโยคแล้ว';
}

function mark() {
  const t = nowMs();
  const prev = state.lines[state.cursor - 1];
  if (prev && (prev.endMs <= prev.startMs || prev.endMs > t)) prev.endMs = t;
  const cur = state.lines[state.cursor];
  if (!cur) return;
  cur.startMs = t;
  if (cur.endMs <= t) cur.endMs = t + 1500; // placeholder until next Mark / Enter
  state.cursor += 1;
  markDirty();
  renderLines();
  document.querySelector('#sent-body tr.cur')?.scrollIntoView({ block: 'center', behavior: 'smooth' });
}

function endCurrent() {
  const l = state.lines[state.cursor - 1];
  if (!l) return;
  l.endMs = Math.max(l.startMs + 200, nowMs());
  markDirty();
  renderLines();
}

$('btn-mark').onclick = mark;
$('btn-timing').onclick = () => {
  const l = state.lines[state.cursor];
  const from = Math.max(0, (state.lines[state.cursor - 1]?.startMs ?? l?.startMs ?? 0) - 1000);
  seek(from / 1000);
  play();
};

document.addEventListener('keydown', (e) => {
  if (!state.clip || ['INPUT', 'TEXTAREA', 'SELECT'].includes(document.activeElement?.tagName)) return;
  if (e.code === 'Space') { e.preventDefault(); mark(); }
  else if (e.key === 'Enter') { e.preventDefault(); endCurrent(); }
  else if (e.key === 'ArrowLeft') { e.preventDefault(); seek(Math.max(0, nowMs() / 1000 - 2)); }
  else if (e.key === 'ArrowRight') { e.preventDefault(); seek(nowMs() / 1000 + 2); }
});

window.addEventListener('beforeunload', (e) => { if (state.dirty) e.preventDefault(); });

// ---------------------------------------------------------------- player

// YouTube iframe or plain <video> (VOA mp4), same small API.
const video = $('video-player');
state.kind = 'yt';

function nowMs() {
  if (state.kind === 'video') return Math.round(video.currentTime * 1000);
  return Math.round((state.player?.getCurrentTime?.() ?? 0) * 1000);
}
function seek(sec) {
  if (state.kind === 'video') video.currentTime = sec;
  else state.player?.seekTo(sec, true);
}
function play() {
  if (state.kind === 'video') video.play();
  else state.player?.playVideo();
}
function pause() {
  if (state.kind === 'video') video.pause();
  else state.player?.pauseVideo();
}

function playRange(startMs, endMs) {
  seek(startMs / 1000);
  play();
  state.playUntil = endMs > startMs ? endMs : null;
}

setInterval(() => {
  if (state.playUntil != null && nowMs() >= state.playUntil) {
    pause();
    state.playUntil = null;
  }
  // Highlight the line under the playhead.
  const t = nowMs();
  document.querySelectorAll('#sent-body tr').forEach((tr) => {
    const l = state.lines[Number(tr.dataset.i)];
    tr.classList.toggle('playing', !!l && t >= l.startMs && t < l.endMs);
  });
}, 100);

function ytReady() {
  return new Promise((resolve) => {
    if (window.YT?.Player) return resolve();
    const prev = window.onYouTubeIframeAPIReady;
    window.onYouTubeIframeAPIReady = () => { prev?.(); resolve(); };
  });
}

async function loadVideo(clip) {
  const ytEl = () => document.getElementById('player');
  if (clip.source === 'video') {
    state.kind = 'video';
    state.player?.pauseVideo?.();
    ytEl()?.classList.add('hidden');
    video.classList.remove('hidden');
    if (video.src !== clip.videoUrl) video.src = clip.videoUrl;
    return;
  }
  state.kind = 'yt';
  video.pause();
  video.classList.add('hidden');
  ytEl()?.classList.remove('hidden');
  await ytReady();
  if (state.player) {
    state.player.cueVideoById(clip.youtubeId);
    return;
  }
  state.player = new YT.Player('player', {
    videoId: clip.youtubeId,
    playerVars: { playsinline: 1, rel: 0, modestbranding: 1, cc_load_policy: 0 },
  });
}

// ------------------------------------------------------------------ utils

function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
const escapeAttr = escapeHtml;
