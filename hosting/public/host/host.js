import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js';
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signOut,
} from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js';

// Same Firebase project + API as the admin dashboard.
const cfg = window.ADMIN_CONFIG;
const auth = getAuth(initializeApp(cfg.firebase));
const provider = new GoogleAuthProvider();

const $ = (id) => document.getElementById(id);
const els = {
  loginView: $('login-view'), appView: $('app-view'), loginError: $('login-error'),
  who: $('who'), calendar: $('calendar'), rangeLabel: $('range-label'),
  status: $('status'), tzNote: $('tz-note'), mineList: $('mine-list'),
  dlg: $('dlg'), form: $('dlg-form'), dlgTitle: $('dlg-title'), dlgOwner: $('dlg-owner'),
  fDate: $('f-date'), fTime: $('f-time'), fDuration: $('f-duration'),
  fTitle: $('f-title'), fDesc: $('f-desc'), dlgError: $('dlg-error'),
  btnSave: $('btn-save'), btnCancelSession: $('btn-cancel-session'),
};

const DAY_MS = 24 * 60 * 60 * 1000;
const LOCALE = 'th-TH';
const state = { user: null, me: null, weekStart: startOfWeek(new Date()), sessions: [], mine: [], editing: null };

const ERRORS = {
  startsAt_invalid: 'วันเวลาไม่ถูกต้อง',
  duration_invalid: 'เลือกความยาว 30 / 45 / 60 / 90 / 120 นาที',
  starts_too_soon: 'ต้องจองล่วงหน้าอย่างน้อย 5 นาที',
  starts_too_far: 'จองล่วงหน้าได้ไม่เกิน 60 วัน',
  title_required: 'ใส่หัวข้อด้วยนะ',
  official_host_only: 'เฉพาะ Official Host เท่านั้นที่จองเวลาได้',
  account_not_linked: 'บัญชี Google นี้ยังไม่ได้ผูกกับแอป · เปิดแอป แล้วเชื่อมบัญชี Google อันเดียวกันก่อน',
  not_your_session: 'แก้ได้เฉพาะรอบของตัวเอง',
  session_not_found: 'รอบนี้ถูกยกเลิกหรือลบไปแล้ว',
};

// ---------------------------------------------------------------- time utils

function startOfWeek(d) {
  const x = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  const dow = (x.getDay() + 6) % 7; // Monday = 0
  x.setDate(x.getDate() - dow);
  return x;
}
const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
const sameDay = (a, b) => a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
const pad = (n) => String(n).padStart(2, '0');
const hm = (d) => `${pad(d.getHours())}:${pad(d.getMinutes())}`;
const ymd = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const dayLabel = (d) => d.toLocaleDateString(LOCALE, { weekday: 'short', day: 'numeric', month: 'short' });

function tzLabel() {
  const tz = Intl.DateTimeFormat().resolvedOptions().timeZone || '';
  const off = -new Date().getTimezoneOffset() / 60;
  return `${tz} (GMT${off >= 0 ? '+' : ''}${off})`;
}

// ---------------------------------------------------------------------- API

async function api(path, { method = 'GET', body, search } = {}) {
  const qs = search ? `?${new URLSearchParams(search)}` : '';
  const token = await state.user.getIdToken();
  const res = await fetch(`${cfg.apiBaseUrl}${path}${qs}`, {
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
  if (!res.ok) {
    const err = new Error(json?.message || text || res.statusText);
    err.status = res.status;
    err.code = typeof json?.message === 'string' ? json.message : null;
    err.clash = json?.clash || null;
    throw err;
  }
  return json;
}

function explain(err) {
  if (err.code === 'slot_taken' && err.clash) {
    const s = new Date(err.clash.startsAt);
    const e = new Date(err.clash.endsAt);
    return `ช่วงนี้ ${err.clash.hostName} จองไว้แล้ว (${dayLabel(s)} ${hm(s)}–${hm(e)} · ${err.clash.title})`;
  }
  return ERRORS[err.code] || `ทำรายการไม่สำเร็จ (${err.status || ''} ${err.message})`;
}

// ------------------------------------------------------------------- auth

$('btn-google').addEventListener('click', async () => {
  els.loginError.hidden = true;
  try {
    await signInWithPopup(auth, provider);
  } catch (err) {
    showLoginError(err?.message || 'เข้าสู่ระบบไม่สำเร็จ');
  }
});
$('btn-signout').addEventListener('click', () => signOut(auth));

function showLoginError(msg) {
  els.loginError.hidden = false;
  els.loginError.textContent = msg;
}

onAuthStateChanged(auth, async (user) => {
  state.user = user;
  if (!user) {
    els.appView.classList.add('hidden');
    els.loginView.classList.remove('hidden');
    return;
  }
  try {
    state.me = await api('/host/live-talk/me');
  } catch (err) {
    const msg = explain(err);
    await signOut(auth);
    showLoginError(msg);
    return;
  }
  els.loginView.classList.add('hidden');
  els.appView.classList.remove('hidden');
  const name = state.me.user?.displayName || state.me.email;
  const role = state.me.user?.hostLevel === 'official' ? 'Official Host' : state.me.isAdmin ? 'Admin' : 'Host';
  els.who.textContent = `${name} · ${role}`;
  $('btn-new').disabled = !state.me.canBook;
  if (!state.me.canBook) {
    setStatus('บัญชีนี้ดู/แก้ตารางได้ (admin) แต่จองเองไม่ได้ เพราะยังไม่ได้เป็น Official Host ในแอป');
  }
  els.tzNote.textContent = `เวลาทั้งหมดเป็นเวลาเครื่องนี้: ${tzLabel()} · คนในแอปจะเห็นเป็นเวลาเครื่องของเขา`;
  await refresh();
});

function setStatus(msg) {
  els.status.hidden = !msg;
  els.status.textContent = msg || '';
}

// ----------------------------------------------------------------- loading

async function refresh() {
  const from = state.weekStart;
  const to = addDays(from, 7);
  const now = new Date();
  try {
    const [week, ahead] = await Promise.all([
      api('/host/live-talk/sessions', { search: { from: from.toISOString(), to: to.toISOString() } }),
      api('/host/live-talk/sessions', { search: { from: now.toISOString(), to: new Date(now.getTime() + 60 * DAY_MS).toISOString() } }),
    ]);
    state.sessions = week.sessions || [];
    state.mine = (ahead.sessions || []).filter((s) => s.mine);
  } catch (err) {
    setStatus(explain(err));
  }
  renderCalendar();
  renderMine();
}

$('btn-prev').addEventListener('click', () => { state.weekStart = addDays(state.weekStart, -7); refresh(); });
$('btn-next').addEventListener('click', () => { state.weekStart = addDays(state.weekStart, 7); refresh(); });
$('btn-today').addEventListener('click', () => { state.weekStart = startOfWeek(new Date()); refresh(); });
$('btn-new').addEventListener('click', () => {
  const t = new Date(Date.now() + 60 * 60 * 1000);
  t.setMinutes(0, 0, 0);
  openNew(t);
});

// ---------------------------------------------------------------- rendering

function hourPx() {
  return parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--hour')) || 44;
}

function renderCalendar() {
  const cal = els.calendar;
  cal.replaceChildren();
  const days = [...Array(7)].map((_, i) => addDays(state.weekStart, i));
  const now = new Date();
  els.rangeLabel.textContent = `${dayLabel(days[0])} – ${days[6].toLocaleDateString(LOCALE, { day: 'numeric', month: 'short', year: 'numeric' })}`;

  const corner = document.createElement('div');
  corner.className = 'cal-corner';
  cal.append(corner);
  for (const d of days) {
    const head = document.createElement('div');
    head.className = `cal-head${sameDay(d, now) ? ' today' : ''}`;
    head.innerHTML = `${d.toLocaleDateString(LOCALE, { weekday: 'short' })}<b>${d.getDate()}</b>`;
    cal.append(head);
  }

  const hours = document.createElement('div');
  hours.className = 'hours';
  for (let h = 0; h < 24; h++) {
    const label = document.createElement('div');
    label.className = 'hour-label';
    label.textContent = h === 0 ? '' : `${pad(h)}:00`;
    hours.append(label);
  }
  cal.append(hours);

  const px = hourPx();
  for (const day of days) {
    const col = document.createElement('div');
    col.className = 'day-col';
    for (let i = 0; i < 48; i++) {
      const slot = document.createElement('div');
      const at = new Date(day.getFullYear(), day.getMonth(), day.getDate(), Math.floor(i / 2), (i % 2) * 30);
      slot.className = `slot${at.getTime() + 30 * 60 * 1000 <= now.getTime() ? ' past' : ''}`;
      if (!slot.classList.contains('past')) {
        slot.title = `${hm(at)} · กดเพื่อจอง`;
        slot.addEventListener('click', () => openNew(at));
      }
      col.append(slot);
    }
    if (sameDay(day, now)) {
      const line = document.createElement('div');
      line.className = 'now-line';
      line.style.top = `${((now.getHours() * 60 + now.getMinutes()) / 60) * px}px`;
      col.append(line);
    }
    const dayStart = day.getTime();
    const dayEnd = addDays(day, 1).getTime();
    for (const s of state.sessions) {
      const start = new Date(s.startsAt).getTime();
      const end = new Date(s.endsAt).getTime();
      if (end <= dayStart || start >= dayEnd) continue;
      const top = ((Math.max(start, dayStart) - dayStart) / 3_600_000) * px;
      const height = Math.max(((Math.min(end, dayEnd) - Math.max(start, dayStart)) / 3_600_000) * px - 2, 18);
      const ev = document.createElement('button');
      ev.type = 'button';
      ev.className = `ev ${s.mine ? 'mine' : 'other'}${end <= now.getTime() ? ' past' : ''}`;
      ev.style.top = `${top + 1}px`;
      ev.style.height = `${height}px`;
      const b = document.createElement('b');
      b.textContent = s.title;
      const span = document.createElement('span');
      span.textContent = `${hm(new Date(s.startsAt))}–${hm(new Date(s.endsAt))} · ${s.host.displayName}`;
      ev.append(b, span);
      ev.title = `${s.title}\n${span.textContent}`;
      ev.addEventListener('click', (e) => { e.stopPropagation(); openExisting(s); });
      col.append(ev);
    }
    cal.append(col);
  }

  // Start the view around 08:00 (or now, if today is in view).
  const wrap = cal.parentElement;
  const focusHour = days.some((d) => sameDay(d, now)) ? Math.max(now.getHours() - 1, 0) : 8;
  wrap.scrollTop = focusHour * px;
}

function renderMine() {
  els.mineList.replaceChildren();
  if (state.mine.length === 0) {
    const li = document.createElement('li');
    li.className = 'empty';
    li.textContent = state.me?.canBook ? 'ยังไม่มีรอบที่จองไว้ · กดช่องว่างในตารางเพื่อจอง' : '—';
    els.mineList.append(li);
    return;
  }
  for (const s of state.mine) {
    const start = new Date(s.startsAt);
    const li = document.createElement('li');
    const left = document.createElement('div');
    const when = document.createElement('div');
    when.className = 'when';
    when.textContent = `${dayLabel(start)} · ${hm(start)}–${hm(new Date(s.endsAt))}`;
    const title = document.createElement('div');
    title.textContent = s.title;
    left.append(when, title);
    const edit = document.createElement('button');
    edit.type = 'button';
    edit.className = 'btn ghost';
    edit.textContent = 'แก้ไข';
    edit.addEventListener('click', () => {
      state.weekStart = startOfWeek(start);
      refresh();
      openExisting(s);
    });
    li.append(left, edit);
    els.mineList.append(li);
  }
}

// ------------------------------------------------------------------ dialog

for (let m = 0; m < 24 * 60; m += 15) {
  const opt = document.createElement('option');
  opt.value = `${pad(Math.floor(m / 60))}:${pad(m % 60)}`;
  opt.textContent = opt.value;
  els.fTime.append(opt);
}

function fillForm({ start, durationMin = 60, title = '', description = '' }) {
  els.fDate.value = ymd(start);
  const mins = Math.round((start.getHours() * 60 + start.getMinutes()) / 15) * 15 % (24 * 60);
  els.fTime.value = `${pad(Math.floor(mins / 60))}:${pad(mins % 60)}`;
  els.fDuration.value = String(durationMin);
  els.fTitle.value = title;
  els.fDesc.value = description;
  els.dlgError.hidden = true;
}

function setEditable(on) {
  for (const el of [els.fDate, els.fTime, els.fDuration, els.fTitle, els.fDesc]) el.disabled = !on;
  els.btnSave.hidden = !on;
}

function openNew(start) {
  if (!state.me?.canBook) {
    setStatus('เฉพาะ Official Host เท่านั้นที่จองเวลาได้');
    return;
  }
  state.editing = null;
  els.dlgTitle.textContent = 'จองเวลา Live Talk';
  els.dlgOwner.hidden = true;
  els.btnCancelSession.hidden = true;
  fillForm({ start });
  setEditable(true);
  els.btnSave.textContent = 'จองเลย';
  els.dlg.showModal();
  els.fTitle.focus();
}

function openExisting(s) {
  state.editing = s;
  const canEdit = !!s.canEdit && new Date(s.endsAt) > new Date();
  els.dlgTitle.textContent = canEdit ? 'แก้ไขรอบ Live Talk' : s.title;
  els.dlgOwner.hidden = false;
  els.dlgOwner.textContent = s.mine ? 'รอบของคุณ' : `Host: ${s.host.displayName}`;
  els.btnCancelSession.hidden = !canEdit;
  fillForm({ start: new Date(s.startsAt), durationMin: s.durationMin, title: s.title, description: s.description });
  setEditable(canEdit);
  els.btnSave.textContent = 'บันทึก';
  els.dlg.showModal();
}

$('btn-close').addEventListener('click', () => els.dlg.close());

els.form.addEventListener('submit', async (e) => {
  e.preventDefault();
  const [y, mo, d] = els.fDate.value.split('-').map(Number);
  const [h, mi] = els.fTime.value.split(':').map(Number);
  if (!y || Number.isNaN(h)) return;
  const body = {
    startsAt: new Date(y, mo - 1, d, h, mi).toISOString(),
    durationMin: Number(els.fDuration.value),
    title: els.fTitle.value.trim(),
    description: els.fDesc.value.trim(),
  };
  els.btnSave.disabled = true;
  els.dlgError.hidden = true;
  try {
    if (state.editing) {
      await api(`/host/live-talk/sessions/${state.editing.id}`, { method: 'PATCH', body });
    } else {
      await api('/host/live-talk/sessions', { method: 'POST', body });
    }
    els.dlg.close();
    state.weekStart = startOfWeek(new Date(body.startsAt));
    setStatus('');
    await refresh();
  } catch (err) {
    els.dlgError.hidden = false;
    els.dlgError.textContent = explain(err);
  } finally {
    els.btnSave.disabled = false;
  }
});

els.btnCancelSession.addEventListener('click', async () => {
  const s = state.editing;
  if (!s) return;
  if (!window.confirm(`ยกเลิก "${s.title}"?\nคนในแอปจะไม่เห็นรอบนี้แล้ว`)) return;
  try {
    await api(`/host/live-talk/sessions/${s.id}`, { method: 'DELETE' });
    els.dlg.close();
    await refresh();
  } catch (err) {
    els.dlgError.hidden = false;
    els.dlgError.textContent = explain(err);
  }
});
