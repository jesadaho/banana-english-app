import { initializeApp } from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-app.js';
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signOut,
} from 'https://www.gstatic.com/firebasejs/11.6.0/firebase-auth.js';

const cfg = window.ADMIN_CONFIG;
const app = initializeApp(cfg.firebase);
const auth = getAuth(app);
const provider = new GoogleAuthProvider();

const els = {
  loginView: document.getElementById('login-view'),
  appView: document.getElementById('app-view'),
  loginError: document.getElementById('login-error'),
  btnGoogle: document.getElementById('btn-google'),
  btnSignout: document.getElementById('btn-signout'),
  btnRefresh: document.getElementById('btn-refresh'),
  btnMenu: document.getElementById('btn-menu'),
  sidebarBackdrop: document.getElementById('sidebar-backdrop'),
  topbarPageTitle: document.getElementById('topbar-page-title'),
  fromDate: document.getElementById('from-date'),
  toDate: document.getElementById('to-date'),
  page: document.getElementById('page'),
  status: document.getElementById('status-bar'),
  nav: document.getElementById('nav'),
};

function setNavOpen(open) {
  els.appView?.classList.toggle('nav-open', open);
  if (els.sidebarBackdrop) els.sidebarBackdrop.hidden = !open;
  if (els.btnMenu) els.btnMenu.setAttribute('aria-expanded', open ? 'true' : 'false');
}

function setActivePage(page) {
  state.page = page;
  els.nav?.querySelectorAll('.nav-btn').forEach((b) => {
    b.classList.toggle('active', b.dataset.page === page);
  });
  const active = els.nav?.querySelector(`.nav-btn.active`);
  if (els.topbarPageTitle) {
    els.topbarPageTitle.textContent = active?.textContent?.trim() || page;
  }
  setNavOpen(false);
}

const FILTER_KEY = 'banana_admin_filters_v1';

const filterEls = {
  onboarding: document.getElementById('f-onboarding'),
  appOpen: document.getElementById('f-app-open'),
  signedIn: document.getElementById('f-signed-in'),
  unsetSource: document.getElementById('f-unset-source'),
};

function loadSavedFilters() {
  try {
    const raw = localStorage.getItem(FILTER_KEY);
    if (!raw) return;
    const saved = JSON.parse(raw);
    if (typeof saved.requireOnboarding === 'boolean') {
      filterEls.onboarding.checked = saved.requireOnboarding;
    }
    if (typeof saved.requireAppOpen === 'boolean') {
      filterEls.appOpen.checked = saved.requireAppOpen;
    }
    if (typeof saved.requireSignedIn === 'boolean') {
      filterEls.signedIn.checked = saved.requireSignedIn;
    }
    if (typeof saved.excludeUnsetSource === 'boolean') {
      filterEls.unsetSource.checked = saved.excludeUnsetSource;
    }
  } catch {
    /* ignore */
  }
}

function currentFilters() {
  return {
    requireOnboarding: filterEls.onboarding.checked,
    requireAppOpen: filterEls.appOpen.checked,
    requireSignedIn: filterEls.signedIn.checked,
    excludeUnsetSource: filterEls.unsetSource.checked,
  };
}

function saveFilters() {
  localStorage.setItem(FILTER_KEY, JSON.stringify(currentFilters()));
}

loadSavedFilters();

Object.values(filterEls).forEach((el) => {
  el.addEventListener('change', () => {
    saveFilters();
    state.cache.clear();
    loadPage();
  });
});

const state = {
  page: 'overview',
  user: null,
  cache: new Map(),
  acqView: localStorage.getItem('banana_admin_acq_view') || 'total',
  placementPlatform:
    localStorage.getItem('banana_admin_placement_platform') || 'ios',
  videosMode: localStorage.getItem('banana_admin_videos_mode') || 'all',
  contentCourse: (() => {
    const saved = localStorage.getItem('banana_admin_content_course') || 'all';
    return saved === 'basic' ? 'foundation' : saved;
  })(),
  ledgerQuery: '',
  ledgerUserId: '',
  usersSortKey: 'xp',
  usersSortDir: 'desc',
  bugStatus: localStorage.getItem('banana_admin_bug_status') || 'open',
  articleEditId: '',
  articleSlugDirty: false,
  eventEditId: '',
  eventBoard: 'live',
  grantUserId: '',
  grantUserLabel: '',
  userInfoQuery: '',
  userInfoUserId: '',
  ttsSource: localStorage.getItem('banana_admin_tts_source') || 'all',
  ttsClipStatus: localStorage.getItem('banana_admin_tts_clip_status') || 'all',
  ttsWindow: localStorage.getItem('banana_admin_tts_window') || 'range',
  ttsSince: '',
  ttsUntil: '',
  presaleStatus: 'all',
  presaleQuery: '',
  presalePage: 1,
  /** Invite admin tab: Invite V3 is the default; invite_v2 / banana_v1 are older cohorts. */
  inviteProgram: localStorage.getItem('banana_admin_invite_program') || 'invite_v3',
  cfoPeriod: localStorage.getItem('banana_admin_cfo_period') || 'monthly',
  cfoCompare: localStorage.getItem('banana_admin_cfo_compare') || 'previous_month',
  cfoFrom: '',
  cfoTo: '',
  cfoPayload: null,
};

const TTS_WINDOW_HOURS = { '1h': 1, '6h': 6, '24h': 24 };

function isoDate(d) {
  return d.toISOString().slice(0, 10);
}

function setRangeDays(days) {
  const to = new Date();
  const from = new Date(to.getTime() - (days - 1) * 86_400_000);
  els.toDate.value = isoDate(to);
  els.fromDate.value = isoDate(from);
  document.querySelectorAll('.presets .chip').forEach((c) => {
    c.classList.toggle('active', Number(c.dataset.days) === days);
  });
}

setRangeDays(30);

/** The header date range is the default Live TTS window; picking it drops the hour window. */
function useHeaderRangeForTts() {
  state.ttsWindow = 'range';
  localStorage.setItem('banana_admin_tts_window', 'range');
}

els.btnGoogle.addEventListener('click', async () => {
  els.loginError.hidden = true;
  try {
    await signInWithPopup(auth, provider);
  } catch (err) {
    els.loginError.hidden = false;
    els.loginError.textContent = err?.message || 'Sign-in failed';
  }
});

els.btnSignout.addEventListener('click', () => signOut(auth));
els.btnRefresh.addEventListener('click', () => {
  state.cache.clear();
  loadPage();
});

els.fromDate.addEventListener('change', () => {
  useHeaderRangeForTts();
  state.cache.clear();
  loadPage();
});
els.toDate.addEventListener('change', () => {
  useHeaderRangeForTts();
  state.cache.clear();
  loadPage();
});

document.querySelectorAll('.presets .chip').forEach((chip) => {
  chip.addEventListener('click', () => {
    setRangeDays(Number(chip.dataset.days));
    useHeaderRangeForTts();
    state.cache.clear();
    loadPage();
  });
});

els.btnMenu?.addEventListener('click', () => {
  setNavOpen(!els.appView.classList.contains('nav-open'));
});
els.sidebarBackdrop?.addEventListener('click', () => setNavOpen(false));
window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') setNavOpen(false);
});

els.nav.addEventListener('click', (e) => {
  const btn = e.target.closest('[data-page]');
  if (!btn) return;
  setActivePage(btn.dataset.page);
  loadPage();
});

els.page.addEventListener('click', (e) => {
  const goto = e.target.closest('[data-goto-page]');
  if (goto) {
    e.preventDefault();
    setActivePage(goto.dataset.gotoPage);
    loadPage();
    return;
  }
  const cohortTier = e.target.closest('[data-cohort-tier]');
  if (cohortTier) {
    e.preventDefault();
    state.cohortTier = cohortTier.dataset.cohortTier;
    loadPage();
    return;
  }
  const ttsFilter = e.target.closest('[data-tts-source]');
  if (ttsFilter) {
    state.ttsSource = ttsFilter.dataset.ttsSource;
    localStorage.setItem('banana_admin_tts_source', state.ttsSource);
    loadPage();
    return;
  }
  const ttsClipStatus = e.target.closest('[data-tts-clip-status]');
  if (ttsClipStatus) {
    state.ttsClipStatus = ttsClipStatus.dataset.ttsClipStatus;
    localStorage.setItem('banana_admin_tts_clip_status', state.ttsClipStatus);
    loadPage();
    return;
  }
  const ttsWindow = e.target.closest('[data-tts-window]');
  if (ttsWindow) {
    state.ttsWindow = ttsWindow.dataset.ttsWindow;
    if (state.ttsWindow !== 'custom') {
      localStorage.setItem('banana_admin_tts_window', state.ttsWindow);
    }
    loadPage();
    return;
  }
  const ttsExport = e.target.closest('[data-tts-export]');
  if (ttsExport) {
    exportLiveTtsCsv(ttsExport);
    return;
  }
  const ttsApply = e.target.closest('[data-tts-apply]');
  if (ttsApply) {
    state.ttsSince = document.getElementById('tts-since')?.value || '';
    state.ttsUntil = document.getElementById('tts-until')?.value || '';
    state.ttsWindow = 'custom';
    loadPage();
    return;
  }
  const presaleStatus = e.target.closest('[data-presale-status]');
  if (presaleStatus) {
    state.presaleStatus = presaleStatus.dataset.presaleStatus;
    state.presalePage = 1;
    loadPage();
    return;
  }
  const presalePage = e.target.closest('[data-presale-page]');
  if (presalePage) {
    state.presalePage = Math.max(1, Number(presalePage.dataset.presalePage) || 1);
    loadPage();
    return;
  }
  const presaleSearch = e.target.closest('[data-presale-search]');
  if (presaleSearch) {
    state.presaleQuery = document.getElementById('presale-q')?.value.trim() || '';
    state.presalePage = 1;
    loadPage();
    return;
  }
  const presaleExport = e.target.closest('[data-presale-export]');
  if (presaleExport) {
    exportPresaleCsv(presaleExport);
    return;
  }
  const bugFilter = e.target.closest('[data-bug-filter]');
  if (bugFilter) {
    state.bugStatus = bugFilter.dataset.bugFilter;
    localStorage.setItem('banana_admin_bug_status', state.bugStatus);
    loadPage();
    return;
  }
  const bugReply = e.target.closest('[data-bug-reply]');
  if (bugReply) {
    e.preventDefault();
    sendBugReply(bugReply.dataset.bugReply, bugReply);
    return;
  }
  const bugStatus = e.target.closest('[data-bug-status]');
  if (bugStatus) {
    e.preventDefault();
    updateBugStatus(bugStatus.dataset.bugId, bugStatus.dataset.bugStatus);
    return;
  }
  const acqBtn = e.target.closest('[data-acq-view]');
  if (acqBtn) {
    state.acqView = acqBtn.dataset.acqView;
    localStorage.setItem('banana_admin_acq_view', state.acqView);
    loadPage();
    return;
  }
  const placementPlatformBtn = e.target.closest('[data-placement-platform]');
  if (placementPlatformBtn) {
    state.placementPlatform = placementPlatformBtn.dataset.placementPlatform;
    localStorage.setItem(
      'banana_admin_placement_platform',
      state.placementPlatform,
    );
    loadPage();
    return;
  }
  const inviteProgBtn = e.target.closest('[data-invite-program]');
  if (inviteProgBtn) {
    state.inviteProgram = inviteProgBtn.dataset.inviteProgram;
    localStorage.setItem('banana_admin_invite_program', state.inviteProgram);
    state.cache.clear();
    loadPage();
    return;
  }
  const cfoPeriod = e.target.closest('[data-cfo-period]');
  if (cfoPeriod) {
    state.cfoPeriod = cfoPeriod.dataset.cfoPeriod;
    localStorage.setItem('banana_admin_cfo_period', state.cfoPeriod);
    state.cache.clear();
    loadPage();
    return;
  }
  const cfoCompare = e.target.closest('[data-cfo-compare]');
  if (cfoCompare) {
    state.cfoCompare = cfoCompare.dataset.cfoCompare;
    localStorage.setItem('banana_admin_cfo_compare', state.cfoCompare);
    state.cache.clear();
    loadPage();
    return;
  }
  const cfoApply = e.target.closest('[data-cfo-apply]');
  if (cfoApply) {
    state.cfoFrom = document.getElementById('cfo-from')?.value || '';
    state.cfoTo = document.getElementById('cfo-to')?.value || '';
    state.cfoPeriod = 'custom';
    localStorage.setItem('banana_admin_cfo_period', 'custom');
    state.cache.clear();
    loadPage();
    return;
  }
  const cfoExport = e.target.closest('[data-cfo-export]');
  if (cfoExport) {
    exportCfoCsv(cfoExport.dataset.cfoExport);
    return;
  }
  const videosBtn = e.target.closest('[data-videos-mode]');
  if (videosBtn) {
    state.videosMode = videosBtn.dataset.videosMode;
    localStorage.setItem('banana_admin_videos_mode', state.videosMode);
    loadPage();
    return;
  }
  const courseBtn = e.target.closest('[data-content-course]');
  if (courseBtn) {
    state.contentCourse = courseBtn.dataset.contentCourse;
    localStorage.setItem('banana_admin_content_course', state.contentCourse);
    loadPage();
    return;
  }
  const hostLevelBtn = e.target.closest('[data-set-host-level]');
  if (hostLevelBtn) {
    setHostLevel(hostLevelBtn);
    return;
  }
  const communityAdminBtn = e.target.closest('[data-community-admin]');
  if (communityAdminBtn) {
    e.preventDefault();
    e.stopPropagation();
    toggleCommunityAdmin(communityAdminBtn);
    return;
  }
  const grantOpen = e.target.closest('[data-grant-user]');
  if (grantOpen) {
    e.preventDefault();
    state.grantUserId = grantOpen.dataset.grantUser || '';
    state.grantUserLabel = grantOpen.dataset.grantLabel || state.grantUserId;
    loadPage();
    return;
  }
  const grantCancel = e.target.closest('[data-grant-cancel]');
  if (grantCancel) {
    state.grantUserId = '';
    state.grantUserLabel = '';
    loadPage();
    return;
  }
  const grantSubmit = e.target.closest('[data-grant-submit]');
  if (grantSubmit) {
    submitSubscriptionGrant(grantSubmit);
    return;
  }
  const revokeBtn = e.target.closest('[data-revoke-user]');
  if (revokeBtn) {
    revokeSubscription(revokeBtn.dataset.revokeUser, revokeBtn);
    return;
  }
  const resetPlacementBtn = e.target.closest('[data-reset-placement]');
  if (resetPlacementBtn) {
    resetPlacement(resetPlacementBtn.dataset.resetPlacement, resetPlacementBtn);
    return;
  }
  const userInfoOpen = e.target.closest('[data-open-user-info]');
  if (userInfoOpen) {
    e.preventDefault();
    openUserInfo(userInfoOpen.dataset.openUserInfo || '');
    return;
  }
  const userInfoSearch = e.target.closest('[data-user-info-search]');
  if (userInfoSearch) {
    state.userInfoQuery = document.getElementById('user-info-q')?.value.trim() || '';
    state.userInfoUserId = '';
    loadPage();
    return;
  }
  const sortBtn = e.target.closest('[data-users-sort]');
  if (sortBtn) {
    const key = sortBtn.dataset.usersSort;
    if (state.usersSortKey === key) {
      state.usersSortDir = state.usersSortDir === 'desc' ? 'asc' : 'desc';
    } else {
      state.usersSortKey = key;
      state.usersSortDir = key === 'user' || key === 'lastOnline' ? 'asc' : 'desc';
    }
    loadPage();
    return;
  }
  const ledgerUser = e.target.closest('[data-open-ledger]');
  if (ledgerUser) {
    openLedger(ledgerUser.dataset.openLedger);
    return;
  }
  const articleNew = e.target.closest('[data-article-new]');
  if (articleNew) {
    state.articleEditId = '';
    state.articleSlugDirty = false;
    loadPage();
    return;
  }
  const articleEdit = e.target.closest('[data-article-edit]');
  if (articleEdit) {
    state.articleEditId = articleEdit.dataset.articleEdit;
    state.articleSlugDirty = true;
    loadPage();
    return;
  }
  const articleDelete = e.target.closest('[data-article-delete]');
  if (articleDelete) {
    deleteArticle(articleDelete.dataset.articleDelete, articleDelete.dataset.articleTitle);
    return;
  }
  const eventNew = e.target.closest('[data-event-new]');
  if (eventNew) {
    state.eventEditId = '';
    loadPage();
    return;
  }
  const eventEdit = e.target.closest('[data-event-edit]');
  if (eventEdit) {
    state.eventEditId = eventEdit.dataset.eventEdit;
    loadPage();
    return;
  }
  const eventDelete = e.target.closest('[data-event-delete]');
  if (eventDelete) {
    deleteEvent(eventDelete.dataset.eventDelete, eventDelete.dataset.eventName);
    return;
  }
  const eventHold = e.target.closest('[data-event-hold]');
  if (eventHold) {
    setEventHold(eventHold.dataset.eventHold, eventHold.dataset.hold === 'true');
    return;
  }
  const eventApprove = e.target.closest('[data-event-approve]');
  if (eventApprove) {
    approveEventRewards(eventApprove.dataset.eventApprove);
    return;
  }
  const eventSnapshot = e.target.closest('[data-event-snapshot]');
  if (eventSnapshot) {
    snapshotEvent(eventSnapshot.dataset.eventSnapshot);
    return;
  }
  const eventBoard = e.target.closest('[data-event-board]');
  if (eventBoard) {
    state.eventBoard = eventBoard.dataset.eventBoard;
    loadPage();
    return;
  }
  const eventAddTier = e.target.closest('[data-event-add-tier]');
  if (eventAddTier) {
    addEventTierRow(eventAddTier.closest('form'));
    return;
  }
  const eventBg = e.target.closest('[data-event-bg]');
  if (eventBg) {
    const row = eventBg.closest('.event-tier');
    const input = row?.querySelector('[name="avatarBgColor"]');
    if (input) {
      input.value = eventBg.dataset.eventBg || '';
      syncEventTierBg(row);
    }
    return;
  }
  const eventRemoveTier = e.target.closest('[data-event-remove-tier]');
  if (eventRemoveTier) {
    eventRemoveTier.closest('.event-tier')?.remove();
  }
});

els.page.addEventListener('submit', (e) => {
  const form = e.target.closest('#ledger-search-form');
  if (form) {
    e.preventDefault();
    const q = form.querySelector('[name="q"]')?.value?.trim() || '';
    state.ledgerQuery = q;
    state.ledgerUserId = '';
    loadPage();
    return;
  }
  const credit = e.target.closest('#ledger-credit-form');
  if (credit) {
    e.preventDefault();
    submitLedgerCredit(credit);
    return;
  }
  const grantAvatar = e.target.closest('#ledger-grant-avatar-form');
  if (grantAvatar) {
    e.preventDefault();
    submitLedgerGrantAvatar(grantAvatar);
    return;
  }
  const articleForm = e.target.closest('#article-form');
  if (articleForm) {
    e.preventDefault();
    submitArticleForm(articleForm);
    return;
  }
  const eventForm = e.target.closest('#event-form');
  if (eventForm) {
    e.preventDefault();
    submitEventForm(eventForm);
  }
});

els.page.addEventListener('input', (e) => {
  const picker = e.target.closest?.('[data-color-for]');
  if (picker) {
    const text = picker.closest('form')?.querySelector(`[name="${picker.dataset.colorFor}"]`);
    if (text) text.value = picker.value.toUpperCase();
    return;
  }
  if (e.target.matches?.('#event-form [name="themeColor"], #event-form [name="accentColor"]')) {
    const hex = normalizeHexColor(e.target.value);
    const pickerFor = e.target.closest('form')?.querySelector(`[data-color-for="${e.target.name}"]`);
    if (hex && pickerFor) pickerFor.value = hex;
    return;
  }
  if (e.target.matches?.('[name="avatarBgColor"]')) {
    syncEventTierBg(e.target.closest('.event-tier'));
  }
  const title = e.target.closest('#article-form [name="title"]');
  const slug = e.target.closest('#article-form [name="slug"]');
  const form = e.target.closest('#article-form');
  if (slug) {
    state.articleSlugDirty = true;
    return;
  }
  if (title && form && !state.articleSlugDirty && !state.articleEditId) {
    const slugInput = form.querySelector('[name="slug"]');
    if (slugInput) slugInput.value = slugifyArticle(title.value);
  }
});

onAuthStateChanged(auth, (user) => {
  state.user = user;
  if (!user) {
    els.loginView.classList.remove('hidden');
    els.appView.classList.add('hidden');
    return;
  }
  els.loginView.classList.add('hidden');
  els.appView.classList.remove('hidden');
  loadPage();
});

async function apiGet(path, extra = {}) {
  return apiGetFrom(cfg.apiBaseUrl, path, extra);
}

async function apiGetFrom(baseUrl, path, extra = {}) {
  const from = els.fromDate.value;
  const to = els.toDate.value;
  const f = currentFilters();
  const qs = new URLSearchParams({
    from,
    to,
    requireOnboarding: f.requireOnboarding ? '1' : '0',
    requireAppOpen: f.requireAppOpen ? '1' : '0',
    requireSignedIn: f.requireSignedIn ? '1' : '0',
    excludeUnsetSource: f.excludeUnsetSource ? '1' : '0',
    ...extra,
  });
  const url = `${baseUrl}${path}?${qs.toString()}`;
  const cacheKey = url;
  if (state.cache.has(cacheKey)) return state.cache.get(cacheKey);

  const token = await state.user.getIdToken();
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`${res.status}: ${text || res.statusText}`);
  }
  const json = await res.json();
  state.cache.set(cacheKey, json);
  return json;
}

async function apiSend(path, { method = 'GET', body, search } = {}) {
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
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`${res.status}: ${text || res.statusText}`);
  }
  if (res.status === 204) return null;
  return res.json();
}

async function apiUpload(path, file) {
  const token = await state.user.getIdToken();
  const body = new FormData();
  body.append('file', file);
  const res = await fetch(`${cfg.apiBaseUrl}${path}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}` },
    body,
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`${res.status}: ${text || res.statusText}`);
  }
  return res.json();
}

function openUserInfo(userId) {
  state.userInfoUserId = userId || '';
  setActivePage('userinfo');
  loadPage();
}

function openLedger(userId) {
  state.ledgerUserId = userId;
  setActivePage('ledger');
  loadPage();
}

async function healthCheck() {
  try {
    const res = await fetch(`${cfg.apiBaseUrl}/health`);
    if (!res.ok) return { ok: false, label: `HTTP ${res.status}` };
    const json = await res.json();
    return {
      ok: json.status === 'ok',
      label: `${json.status} · db ${json.database || '?'}`,
    };
  } catch {
    return { ok: false, label: 'unreachable' };
  }
}

function fmt(n, opts) {
  if (n == null || Number.isNaN(n)) return '—';
  return new Intl.NumberFormat('en-US', opts).format(n);
}

function fmtThb(n) {
  return `฿${fmt(n, { maximumFractionDigits: 0 })}`;
}

function deltaHtml(deltaPct) {
  if (deltaPct === false) return '';
  if (deltaPct == null) return `<span class="delta flat">vs prior —</span>`;
  const cls = deltaPct > 0 ? 'up' : deltaPct < 0 ? 'down' : 'flat';
  const sign = deltaPct > 0 ? '+' : '';
  return `<span class="delta ${cls}">${sign}${deltaPct}% vs prior</span>`;
}

function kpiCard(label, value, deltaPct, sub) {
  return `<div class="kpi"><div class="label">${label}</div><div class="value">${value}</div>${deltaHtml(deltaPct)}${sub ? `<div class="sub">${sub}</div>` : ''}</div>`;
}

function niceCeil(value) {
  if (value <= 5) return 5;
  const magnitude = 10 ** Math.floor(Math.log10(value));
  const step = [1, 2, 2.5, 5, 10].find((s) => s * magnitude >= value);
  return step * magnitude;
}

function sparkline(points, color = '#d4a017') {
  if (!points.length) return '<p class="empty">No data</p>';
  const values = points.map((p) => p.value);
  const max = niceCeil(Math.max(...values, 1));
  const w = 600;
  const h = 160;
  const step = values.length > 1 ? w / (values.length - 1) : w;
  const yOf = (v) => h - (v / max) * h;
  const coords = values.map((v, i) => `${i * step},${yOf(v)}`).join(' ');
  const area = `0,${h} ${coords} ${w},${h}`;
  const ticks = [max, max * 0.75, max * 0.5, max * 0.25, 0];
  const grid = ticks
    .map(
      (t) =>
        `<line x1="0" x2="${w}" y1="${yOf(t)}" y2="${yOf(t)}" stroke="#e8e0d4" stroke-width="1" vector-effect="non-scaling-stroke"></line>`,
    )
    .join('');
  const labels = ticks
    .map((t) => `<span style="top:${(1 - t / max) * 100}%">${fmt(Math.round(t))}</span>`)
    .join('');
  const first = points[0]?.day;
  const last = points[points.length - 1]?.day;
  const tooltip = points
    .map((p) => (p.day ? `${p.day}: ${fmt(p.value)}` : fmt(p.value)))
    .join('\n');
  return `<div class="spark-chart" title="${tooltip}">
    <div class="spark-y">${labels}</div>
    <div class="spark-plot">
      <svg class="sparkline" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none">
        ${grid}
        <polygon points="${area}" fill="${color}" opacity="0.18"></polygon>
        <polyline points="${coords}" fill="none" stroke="${color}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round" vector-effect="non-scaling-stroke"></polyline>
      </svg>
      ${first ? `<div class="spark-x"><span>${first}</span><span>${last}</span></div>` : ''}
    </div>
  </div>`;
}

function barChart(items, valueKey = 'count', labelKey = 'label') {
  if (!items.length) return '<p class="empty">No data</p>';
  const max = Math.max(...items.map((i) => i[valueKey] || 0), 1);
  return `<div class="bars">${items
    .map((item) => {
      const v = item[valueKey] || 0;
      const h = Math.max(4, Math.round((v / max) * 140));
      return `<div class="bar-col" title="${item[labelKey]}: ${v}">
        <div class="bar-value">${fmt(v)}</div>
        <div class="bar" style="height:${h}px"></div>
        <div class="bar-label">${item[labelKey]}</div>
      </div>`;
    })
    .join('')}</div>`;
}

const PLATFORM_COLORS = {
  ios: '#5b7cfa',
  android: '#3ddc84',
  other: '#c9956a',
  unknown: '#b0a48f',
};

function donutChart(slices, { size = 180 } = {}) {
  const items = (slices || []).filter((s) => (s.count || 0) > 0);
  if (!items.length) return '<p class="empty">No data</p>';
  const total = items.reduce((sum, s) => sum + s.count, 0);
  if (total <= 0) return '<p class="empty">No data</p>';

  const r = 64;
  const c = 2 * Math.PI * r;
  let offset = 0;
  const rings = items
    .map((s) => {
      const pct = s.count / total;
      const dash = pct * c;
      const color =
        s.color ||
        PLATFORM_COLORS[String(s.label || s.platform || '').toLowerCase()] ||
        '#d4a017';
      const circle = `<circle cx="90" cy="90" r="${r}" fill="none" stroke="${color}" stroke-width="28" stroke-dasharray="${dash} ${c - dash}" stroke-dashoffset="${-offset}" transform="rotate(-90 90 90)"></circle>`;
      offset += dash;
      return circle;
    })
    .join('');

  const legend = items
    .map((s) => {
      const label = s.label || s.platform;
      const color =
        s.color ||
        PLATFORM_COLORS[String(label).toLowerCase()] ||
        '#d4a017';
      const pct = Math.round((s.count / total) * 1000) / 10;
      return `<div class="donut-legend-row"><span class="swatch" style="background:${color}"></span><span>${label}</span><strong>${fmt(s.count)}</strong><span class="muted">${pct}%</span></div>`;
    })
    .join('');

  return `<div class="donut-wrap">
    <svg class="donut" width="${size}" height="${size}" viewBox="0 0 180 180" aria-hidden="true">
      <circle cx="90" cy="90" r="${r}" fill="none" stroke="#efe4cf" stroke-width="28"></circle>
      ${rings}
      <text x="90" y="86" text-anchor="middle" class="donut-total">${fmt(total)}</text>
      <text x="90" y="106" text-anchor="middle" class="donut-total-label">total</text>
    </svg>
    <div class="donut-legend">${legend}</div>
  </div>`;
}

function table(headers, rows) {
  if (!rows.length) return '<p class="empty">No rows</p>';
  return `<table class="data"><thead><tr>${headers
    .map((h) => `<th>${h}</th>`)
    .join('')}</tr></thead><tbody>${rows
    .map((r) => `<tr>${r.map((c) => `<td>${c}</td>`).join('')}</tr>`)
    .join('')}</tbody></table>`;
}

function escapeHtml(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function starsHtml(n) {
  const stars = Math.max(0, Math.min(5, Number(n) || 0));
  return `<span class="stars" aria-label="${stars} stars">${'★'.repeat(stars)}${'☆'.repeat(5 - stars)}</span>`;
}

function lessonCell(row) {
  const id = escapeHtml(row.lessonId || row.simulationId || '');
  const title = escapeHtml(row.titleEn || id);
  if (row.titleEn && row.titleEn !== (row.lessonId || row.simulationId)) {
    return `${title}<div class="cell-id">${id}</div>`;
  }
  return title;
}

function courseLabel(course) {
  if (course === 'foundation' || course === 'basic') return 'Foundation';
  if (course === 'adventure_a2') return 'Adventure A2';
  if (course === 'everyday') return 'Adventure (old)';
  if (course === 'pronunciation') return 'Pronunciation';
  if (course === 'minigame') return 'Minigames';
  if (course === 'other') return 'Other';
  return 'All';
}

const CONTENT_COURSE_IDS = [
  'foundation',
  'adventure_a2',
  'everyday',
  'pronunciation',
  'minigame',
  'other',
];

function mergeCourseSlices(a, b) {
  if (!a) return b || {};
  if (!b) return a;
  const ratingCount = (a.ratings || 0) + (b.ratings || 0);
  const avgStars =
    ratingCount > 0
      ? Math.round(
          (((a.avgStars || 0) * (a.ratings || 0) +
            (b.avgStars || 0) * (b.ratings || 0)) /
            ratingCount) *
            100,
        ) / 100
      : null;
  const byCompletions = (x, y) => (y.completions || 0) - (x.completions || 0);
  const lessons = [...(a.topLessons || []), ...(b.topLessons || [])].sort(
    byCompletions,
  );
  return {
    completions: (a.completions || 0) + (b.completions || 0),
    ratings: ratingCount,
    avgStars,
    withFeedback: (a.withFeedback || 0) + (b.withFeedback || 0),
    topLessons: lessons.slice(0, 15),
    bottomLessons: [...lessons]
      .sort((x, y) => (x.completions || 0) - (y.completions || 0))
      .slice(0, 10),
    topMissions: [...(a.topMissions || []), ...(b.topMissions || [])]
      .sort(byCompletions)
      .slice(0, 20),
    lowRatedLessons: [
      ...(a.lowRatedLessons || []),
      ...(b.lowRatedLessons || []),
    ]
      .sort((x, y) => (x.avgStars || 0) - (y.avgStars || 0))
      .slice(0, 10),
    writtenFeedback: [
      ...(a.writtenFeedback || []),
      ...(b.writtenFeedback || []),
    ].slice(0, 80),
  };
}

function ratingCell(rating) {
  return rating ? `${rating.avgStars}★ (${fmt(rating.count)})` : '—';
}

function stageScoreKindLabel(kind) {
  const labels = {
    lesson: 'Lesson',
    conversation: 'Conversation',
    say_it: 'Say It',
    describe_it: 'Describe It',
    emoji_speak: 'Emoji Speak',
    new_words: 'New Words',
    pronunciation: 'Pronunciation',
    interactive_scenario: 'Scenario',
    skip_quiz: 'Skip Quiz',
    word_cards: 'Word Cards',
    listen_drill: 'Listen Up',
    listen_up: 'Listen Up',
    speak_challenge: 'Speak Challenge',
    word_choice: 'Word Choice',
    story_builder: 'Story Builder',
    whats_happen: "What's Happen",
  };
  return labels[kind] || kind || '—';
}

function stageChapterOf(row) {
  if (Number.isInteger(row.chapterNumber)) return row.chapterNumber;
  if (row.pathCode) {
    const n = Number(String(row.pathCode).split('.')[0]);
    if (Number.isInteger(n)) return n;
  }
  return null;
}

function stageNodeNumber(row) {
  if (Number.isInteger(row.nodeOrder)) return row.nodeOrder;
  if (row.pathCode) {
    const part = Number(String(row.pathCode).split('.')[1]);
    if (Number.isInteger(part) && part > 0) return part;
  }
  return null;
}

function stageScoreRowsHtml(rows) {
  return table(
    ['#', 'Stage', 'Kind', 'Attempts', 'Players', 'Avg ★', 'Avg score', 'Avg %', 'Pass %'],
    rows.map((s) => {
      const played = (s.scoredAttempts ?? s.attempts) > 0;
      const nodeNumber = stageNodeNumber(s);
      return [
        nodeNumber == null ? '—' : fmt(nodeNumber),
        `<div><strong>${s.pathCode ? `<span class="mono">${escapeHtml(s.pathCode)}</span> · ` : ''}${escapeHtml(s.titleEn || s.nodeId || s.gameId)}</strong><div class="dim mono">${escapeHtml(s.nodeId || s.gameId)}</div>${s.nodeId && s.gameId && s.nodeId !== s.gameId ? `<div class="dim mono" style="opacity:.65">${escapeHtml(s.gameId)}</div>` : ''}</div>`,
        stageScoreKindLabel(s.kind),
        fmt(s.attempts),
        fmt(s.users),
        ratingCell(s.rating),
        played ? `${fmt(s.avgCorrect)} / ${fmt(s.avgTotal)}` : '—',
        played ? `${s.avgPct}%` : '—',
        s.passRate == null ? '—' : `${s.passRate}%`,
      ];
    }),
  );
}

/**
 * The API tags every row that has a path position as `foundation`, A2 ones
 * too. A2 stage ids are `a2_…` (or `kind:a2_…`), same rule as the API's
 * classifyContentCourse.
 */
function stageCourseOf(row) {
  const id = String(row.gameId || '');
  const bare = id.includes(':') ? id.slice(id.indexOf(':') + 1) : id;
  if (bare.startsWith('a2_') || bare.startsWith('adventure_a2_')) return 'adventure_a2';
  return row.course;
}

/**
 * Hardest nodes first: Pass % when the game reports pass/fail, otherwise Avg %
 * (share of items right). Only nodes with enough players to trust.
 */
function lowPassNodesHtml(rows, minPlayers = 10, limit = 20) {
  const scored = rows
    .map((s) => {
      const played = (s.scoredAttempts ?? s.attempts) > 0;
      const pass = s.passRate != null ? s.passRate : played && s.avgPct != null ? s.avgPct : null;
      return { s, pass, basis: s.passRate != null ? 'pass' : 'avg' };
    })
    .filter((r) => r.pass != null && (r.s.users || 0) >= minPlayers)
    .sort((a, b) => a.pass - b.pass)
    .slice(0, limit);
  if (!scored.length) return '';
  const tone = (v) =>
    v < 60
      ? 'background:#FDE7E7;color:#A1281F;font-weight:700'
      : v < 75
        ? 'background:#FFF3C4;color:#8A5A00;font-weight:700'
        : '';
  return `<div class="stage-chapter">
    <h3>Lowest pass rate</h3>
    <p class="chart-note dim">${scored.length} nodes with the lowest Pass % (or Avg % when the game has no pass/fail) · players ≥ ${minPlayers} · red &lt; 60%, yellow &lt; 75% · aim for ~80–85%</p>
    ${table(
      ['Chapter', 'Stage', 'Kind', 'Players', 'Attempts', 'Avg ★', 'Rate'],
      scored.map(({ s, pass, basis }) => {
        const chapter = stageChapterOf(s);
        const a2 = stageCourseOf(s) === 'adventure_a2';
        return [
          chapter == null ? '—' : `${a2 ? 'A2 · ' : ''}Ch ${chapter}`,
          `<div><strong>${s.pathCode ? `<span class="mono">${escapeHtml(s.pathCode)}</span> · ` : ''}${escapeHtml(s.titleEn || s.nodeId || s.gameId)}</strong><div class="dim mono">${escapeHtml(s.nodeId || s.gameId)}</div></div>`,
          stageScoreKindLabel(s.kind),
          fmt(s.users),
          fmt(s.attempts),
          ratingCell(s.rating),
          `<span style="${tone(pass)};padding:2px 6px;border-radius:6px">${pass}%</span> <span class="dim">${basis === 'pass' ? 'pass' : 'avg'}</span>`,
        ];
      }),
    )}
  </div>`;
}

function stageScoresHtml(stageScores, courseFilter) {
  const rows = (stageScores || []).filter((row) => {
    const course = stageCourseOf(row);
    return !courseFilter || courseFilter === 'all'
      ? true
      : course === courseFilter ||
          (courseFilter === 'foundation' && course === 'basic');
  });
  const groups = new Map();
  const loose = [];
  for (const row of rows) {
    const chapter = stageChapterOf(row);
    if (chapter == null) {
      loose.push(row);
      continue;
    }
    // Foundation and A2 both have a Chapter 1: keep them apart.
    const a2 = stageCourseOf(row) === 'adventure_a2';
    const key = `${a2 ? 'a2' : 'fnd'}:${chapter}`;
    let group = groups.get(key);
    if (!group) {
      group = { chapter, a2, title: '', rows: [] };
      groups.set(key, group);
    }
    if (!group.title && row.chapterTitleEn) group.title = row.chapterTitleEn;
    group.rows.push(row);
  }
  const sections = [...groups.values()]
    .sort((a, b) => Number(a.a2) - Number(b.a2) || a.chapter - b.chapter)
    .map((group) => {
      const label = `${group.a2 ? 'A2 · ' : ''}Chapter ${group.chapter}`;
      const title = group.title
        ? `${label} · ${escapeHtml(group.title)}`
        : label;
      return `<div class="stage-chapter"><h3>${title}</h3>${stageScoreRowsHtml(group.rows)}</div>`;
    });
  if (loose.length) {
    sections.push(
      `<div class="stage-chapter"><h3>Other</h3>${stageScoreRowsHtml(loose)}</div>`,
    );
  }
  return `<section class="panel">
    <h2>Stage scores</h2>
    <p class="chart-note dim">ทุกโหนดบนแผนที่ของบทนั้น เรียงเหมือนในแอป · # คือลำดับในบท ไม่ใช่ลำดับทั้งเส้นทาง · Skip Quiz ไม่ได้อยู่บนแผนที่ · บทเรียนกับ conversation ไม่มีคะแนนด่านจึงขึ้น — · Avg ★ คือดาวที่ user ให้ในช่วงวันที่ที่เลือก</p>
    ${lowPassNodesHtml(rows)}
    ${sections.join('') || '<p class="empty">No stage scores in this range</p>'}
  </section>`;
}

function lessonTablesHtml(topLessons, bottomLessons) {
  return `<div class="grid-2">
    <section class="panel">
      <h2>Top lessons</h2>
      ${table(
        ['Lesson', 'Completions', 'Rating'],
        (topLessons || []).map((l) => [
          lessonCell(l),
          fmt(l.completions),
          ratingCell(l.rating),
        ]),
      )}
    </section>
    <section class="panel">
      <h2>Bottom lessons (by completions)</h2>
      ${table(
        ['Lesson', 'Completions', 'Rating'],
        (bottomLessons || []).map((l) => [
          lessonCell(l),
          fmt(l.completions),
          ratingCell(l.rating),
        ]),
      )}
    </section>
  </div>`;
}

function missionTablesHtml(topMissions, lowRated) {
  return `<div class="grid-2">
    <section class="panel">
      <h2>Top missions</h2>
      ${table(
        ['Mission', 'Completions'],
        (topMissions || []).map((m) => [lessonCell(m), fmt(m.completions)]),
      )}
    </section>
    <section class="panel">
      <h2>Low-rated lessons (≤2★, ≥2 reviews)</h2>
      ${table(
        ['Lesson', 'Avg ★', 'Reviews'],
        (lowRated || []).map((l) => [lessonCell(l), l.avgStars, fmt(l.count)]),
      )}
    </section>
  </div>`;
}

function feedbackListHtml(rows, emptyText) {
  if (!rows?.length) return `<p class="empty">${emptyText}</p>`;
  return `<div class="feedback-list">${rows
    .map((row) => {
      const when = row.createdAt ? new Date(row.createdAt).toLocaleString() : '';
      return `<article class="feedback-card">
        <div class="feedback-meta">
          <strong>${escapeHtml(row.titleEn || row.lessonId)}</strong>
          ${starsHtml(row.stars)}
          <span class="muted">${courseLabel(row.course)}${when ? ` · ${escapeHtml(when)}` : ''}</span>
        </div>
        <p class="feedback-text">${escapeHtml(row.feedback)}</p>
        <div class="cell-id">${escapeHtml(row.lessonId)}</div>
      </article>`;
    })
    .join('')}</div>`;
}

function courseKpiCard(id, slice) {
  return kpiCard(
    `${courseLabel(id)} avg ★`,
    slice?.avgStars != null ? `${slice.avgStars}★` : '—',
    null,
    `${fmt(slice?.ratings)} ratings · ${fmt(slice?.completions)} done · ${fmt(slice?.withFeedback)} comments`,
  );
}

async function loadPage() {
  if (!state.user) return;
  els.status.textContent = 'Loading…';
  els.page.innerHTML = '';
  try {
    const health = await healthCheck();
    const healthHtml = `<span class="health-pill ${health.ok ? '' : 'bad'}">API ${health.label}</span>`;
    let body = '';
    if (state.page === 'overview') body = await renderOverview();
    else if (state.page === 'acquisition') body = await renderAcquisition();
    else if (state.page === 'marketing') body = await renderMarketing();
    else if (state.page === 'survey') body = await renderSurvey();
    else if (state.page === 'placement') body = await renderPlacement();
    else if (state.page === 'retention') body = await renderRetention();
    else if (state.page === 'content') body = await renderContent();
    else if (state.page === 'economy') body = await renderEconomy();
    else if (state.page === 'gemshop') body = await renderGemShop();
    else if (state.page === 'invite') body = await renderInvite();
    else if (state.page === 'users') body = await renderUsers();
    else if (state.page === 'userinfo') body = await renderUserInfo();
    else if (state.page === 'subscriptions') body = await renderSubscriptions();
    else if (state.page === 'presale') body = await renderPresale();
    else if (state.page === 'bugs') body = await renderBugs();
    else if (state.page === 'articles') body = await renderArticles();
    else if (state.page === 'events') body = await renderEvents();
    else if (state.page === 'livetalk') body = await renderLiveTalk();
    else if (state.page === 'videos') body = await renderVideos();
    else if (state.page === 'ledger') body = await renderLedger();
    else if (state.page === 'tts') body = await renderLiveTts();
    else if (state.page === 'cost' || state.page === 'accounting') body = await renderCost();
    else if (state.page === 'errors') body = await renderErrors();
    else if (state.page === 'sttwords') body = await renderSttWords();
    else if (state.page === 'latency') body = await renderLatency();
    else if (state.page === 'llmusage') body = await renderLlmUsage();
    else if (state.page === 'ab') body = await renderAbTests();
    else if (state.page === 'cohorts') body = await renderCohorts();
    else if (state.page === 'onboarding') body = await renderOnboardingFunnel();
    else if (state.page === 'cfo') body = await renderCfo();
    els.page.innerHTML = body;
    document.getElementById('presale-q')?.addEventListener('keydown', (event) => {
      if (event.key !== 'Enter') return;
      event.preventDefault();
      state.presaleQuery = event.target.value.trim();
      state.presalePage = 1;
      loadPage();
    });
    document.getElementById('user-info-q')?.addEventListener('keydown', (event) => {
      if (event.key !== 'Enter') return;
      event.preventDefault();
      state.userInfoQuery = event.target.value.trim();
      state.userInfoUserId = '';
      loadPage();
    });
    els.status.innerHTML = `${healthHtml} · signed in as ${state.user.email} · range ${els.fromDate.value} → ${els.toDate.value}`;
  } catch (err) {
    els.status.textContent = '';
    els.page.innerHTML = `<div class="panel"><h2>Could not load</h2><p class="error">${err.message}</p><p class="muted">Ensure your email is in ADMIN_EMAILS on the API and Firebase Auth is enabled for this web app.</p></div>`;
  }
}

function liveTtsSearch() {
  const source = state.ttsSource || 'all';
  const hours = TTS_WINDOW_HOURS[state.ttsWindow];
  if (hours) {
    const since = new Date(Date.now() - hours * 3_600_000).toISOString();
    return { search: { since, source }, label: `last ${hours}h` };
  }
  if (state.ttsWindow === 'custom' && state.ttsSince) {
    const since = new Date(state.ttsSince).toISOString();
    const search = { since, source };
    if (state.ttsUntil) search.until = new Date(state.ttsUntil).toISOString();
    const until = state.ttsUntil ? state.ttsUntil.replace('T', ' ') : 'now';
    return { search, label: `${state.ttsSince.replace('T', ' ')} → ${until}` };
  }
  const from = els.fromDate.value;
  const to = els.toDate.value;
  return { search: { from, to, source }, label: `${from} → ${to} (ช่วงวันที่ด้านบน)` };
}

function liveTtsWindowControls() {
  const presets = [
    ['1h', '1 ชม.'],
    ['6h', '6 ชม.'],
    ['24h', '24 ชม.'],
  ]
    .map(
      ([id, label]) =>
        `<button type="button" class="chip ${state.ttsWindow === id ? 'active' : ''}" data-tts-window="${id}">${label}</button>`,
    )
    .join('');
  return `<div class="tts-window">
    <div class="presets">${presets}${
      state.ttsWindow === 'range'
        ? ''
        : '<button type="button" class="chip" data-tts-window="range">ล้าง → ใช้ช่วงวันที่ด้านบน</button>'
    }</div>
    <label class="field">ตั้งแต่<input type="datetime-local" id="tts-since" value="${escapeHtml(state.ttsSince)}" /></label>
    <label class="field">ถึง (ว่าง = ตอนนี้)<input type="datetime-local" id="tts-until" value="${escapeHtml(state.ttsUntil)}" /></label>
    <button type="button" class="chip ${state.ttsWindow === 'custom' ? 'active' : ''}" data-tts-apply>ใช้ช่วงเวลานี้</button>
  </div>`;
}

const TTS_KNOWN_NAMES = new Set([
  'Bogy', 'John', 'Mali', 'Max', 'May', 'Minnie', 'Nina', 'Teacher',
  'Banana', 'English', 'Thai', 'Thailand', 'Bangkok', 'I',
]);

/** Best guess only: the admin API has no user list to match against. */
function ttsNameGuess(text) {
  const hasLatin = /[A-Za-z]/.test(text);
  if (hasLatin && /[\u0E00-\u0E7F]/.test(text)) return 'thai-in-english';
  const patterns = [
    /,\s*([A-Z][\p{L}'-]+)\s*[!.?,]/u,
    /\b(?:Hi|Hello|Hey|Bye|Thanks|Thank you|Good job|Well done|Great job),?\s+([A-Z][\p{L}'-]+)/u,
    /\b(?:name is|I am|I'm|call me)\s+([A-Z][\p{L}'-]+)/u,
  ];
  for (const re of patterns) {
    const m = re.exec(text);
    if (m && !TTS_KNOWN_NAMES.has(m[1])) return m[1];
  }
  return '';
}

function csvCell(value) {
  const s = String(value ?? '');
  return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
}

async function exportLiveTtsCsv(button) {
  const label = button.textContent;
  button.disabled = true;
  button.textContent = 'Exporting…';
  try {
    const { search } = liveTtsSearch();
    const overview = await apiSend('/admin/tts-live-lines', {
      search: { ...search, source: 'all' },
    });
    // The API caps each response at 200 lines, so fetch per source.
    const sources = (overview.sources || []).map((row) => row.source);
    const results = await Promise.all(
      sources.map((source) =>
        apiSend('/admin/tts-live-lines', { search: { ...search, source } }),
      ),
    );
    const rows = results
      .flatMap((data) => data.lines || [])
      .map((row) => ({ ...row, nameGuess: ttsNameGuess(row.text) }))
      .sort(
        (a, b) =>
          Number(Boolean(a.nameGuess)) - Number(Boolean(b.nameGuess)) ||
          b.hitCount - a.hitCount,
      );
    const header = ['bank', 'hits', 'source', 'text', 'name_guess', 'first_seen', 'last_seen'];
    const lines = rows.map((row) =>
      [
        row.nameGuess ? '' : 'yes',
        row.hitCount,
        row.source,
        row.text,
        row.nameGuess,
        row.firstSeenAt,
        row.lastSeenAt,
      ]
        .map(csvCell)
        .join(','),
    );
    const csv = `\uFEFF${[header.join(','), ...lines].join('\n')}\n`;
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `live-tts-${new Date().toISOString().slice(0, 16).replace(/[:T]/g, '-')}.csv`;
    link.click();
    URL.revokeObjectURL(link.href);
  } catch (err) {
    alert(`Export failed: ${err.message}`);
  } finally {
    button.disabled = false;
    button.textContent = label;
  }
}

function liveTtsClipPanel(clips) {
  if (!clips) {
    return `<section class="panel"><h2>ไฟล์ที่สร้าง</h2><p class="empty">ยังโหลดรายการไฟล์ไม่ได้</p></section>`;
  }
  const counts = clips.counts || {};
  const chips = [
    ['all', 'ทั้งหมด', clips.total],
    ['ready', 'พร้อมใช้', counts.ready],
    ['pending', 'กำลังสร้าง', counts.pending],
    ['failed', 'ไม่สำเร็จ', counts.failed],
  ]
    .map(
      ([id, label, count]) =>
        `<button type="button" class="chip ${state.ttsClipStatus === id ? 'active' : ''}" data-tts-clip-status="${id}">${label} ${fmt(count)}</button>`,
    )
    .join('');
  const rows = clips.clips || [];
  const body = rows.length
    ? `<div class="table-scroll"><table class="data">
        <thead><tr>
          <th>สถานะ</th>
          <th>เสียง</th>
          <th>ประโยค</th>
          <th>สร้างเมื่อ</th>
          <th>อัปเดต</th>
          <th></th>
        </tr></thead>
        <tbody>${rows
          .map((row) => {
            const file = row.audioUrl
              ? `<a href="${escapeHtml(row.audioUrl)}" target="_blank" rel="noopener">เปิด</a>`
              : '';
            const reason = row.error
              ? `<div class="muted">${escapeHtml(row.error)}</div>`
              : '';
            return `<tr>
              <td>${escapeHtml(row.status)}</td>
              <td title="${escapeHtml(row.prompt || '')}">${escapeHtml(row.voice)}</td>
              <td class="tts-text">${escapeHtml(row.text)}${reason}</td>
              <td class="cell-id">${escapeHtml(fmtWhen(row.createdAt))}</td>
              <td class="cell-id">${escapeHtml(fmtWhen(row.updatedAt))}</td>
              <td>${file}</td>
            </tr>`;
          })
          .join('')}</tbody>
      </table></div>`
    : '<p class="empty">ยังไม่มีไฟล์ที่สร้างในช่วงนี้</p>';
  return `
    <section class="panel">
      <div class="panel-head">
        <h2>ไฟล์ที่สร้าง</h2>
        <div class="seg">${chips}</div>
      </div>
      <p class="chart-note dim">คลิปที่เซิร์ฟเวอร์สร้างหลังหา bank ไม่เจอ เทิร์นไม่รอไฟล์ แถว pending ที่ค้างเกิน 2 นาทีจะถูกลบแล้วสร้างใหม่ แสดงไม่เกิน 200 แถวล่าสุด</p>
      ${body}
    </section>
  `;
}


function liveTtsDailyCharts(daily) {
  if (!daily) {
    return '<section class="panel"><h2>Daily Live TTS</h2><p class="empty">Need API deploy (admin/tts-live-lines/daily)</p></section>';
  }
  const days = daily.daily || [];
  const newLines = days.map((d) => ({ day: d.day, value: d.newLines ?? 0 }));
  const clips = days.map((d) => ({ day: d.day, value: d.clips ?? 0 }));
  const hitDays = days.filter((d) => d.hits != null);
  const hits = hitDays.map((d) => ({ day: d.day, value: d.hits ?? 0 }));
  const hitsNote = daily.hitsFrom
    ? `Hits per UTC day, recorded from ${daily.hitsFrom}. Earlier lifetime hits cannot be split by day.`
    : 'Hits per UTC day start after this API deploy. Lifetime table hits stay as they are.';
  return `
    <div class="grid-2">
      <section class="panel"><h2>New sentences per day</h2>
        <p class="chart-note dim">UTC days. First time the server saw a live sentence.</p>
        <div class="chart-wrap">${sparkline(newLines)}</div>
      </section>
      <section class="panel"><h2>Clips created per day</h2>
        <p class="chart-note dim">UTC days. Files generated after a bank miss. Not split by source.</p>
        <div class="chart-wrap">${sparkline(clips, '#2e86c1')}</div>
      </section>
      <section class="panel"><h2>Hits per day</h2>
        <p class="chart-note dim">${hitsNote}</p>
        <div class="chart-wrap">${hits.length ? sparkline(hits, '#7d3c98') : '<p class="empty">No daily hits recorded yet</p>'}</div>
      </section>
    </div>
  `;
}

async function renderLiveTts() {
  const { search, label: windowLabel } = liveTtsSearch();
  const clipSearch = { ...search };
  delete clipSearch.source;
  if (state.ttsClipStatus && state.ttsClipStatus !== 'all') {
    clipSearch.status = state.ttsClipStatus;
  }
  const [data, clips, daily] = await Promise.all([
    apiSend('/admin/tts-live-lines', { search }),
    apiSend('/admin/tts-clips', { search: clipSearch }).catch(() => null),
    apiSend('/admin/tts-live-lines/daily', { search }).catch(() => null),
  ]);
  const sources = data.sources || [];
  const chips = [['all', 'All', data.totalLines, data.totalHits]]
    .concat(sources.map((row) => [row.source, row.source, row.lines, row.hits]))
    .map(
      ([id, label, lines, hits]) =>
        `<button type="button" class="chip ${state.ttsSource === id ? 'active' : ''}" data-tts-source="${escapeHtml(id)}">${escapeHtml(label)} ${fmt(lines)} · ${fmt(hits)}</button>`,
    )
    .join('');
  const rows = data.lines || [];
  const body = rows.length
    ? `<div class="table-scroll"><table class="data">
        <thead><tr>
          <th>Hits</th>
          <th>Source</th>
          <th>Sentence</th>
          <th>First</th>
          <th>Last</th>
        </tr></thead>
        <tbody>${rows
          .map(
            (row) => `<tr>
              <td>${fmt(row.hitCount)}</td>
              <td>${escapeHtml(row.source)}</td>
              <td class="tts-text">${escapeHtml(row.text)}</td>
              <td class="cell-id">${escapeHtml(fmtWhen(row.firstSeenAt))}</td>
              <td class="cell-id">${escapeHtml(fmtWhen(row.lastSeenAt))}</td>
            </tr>`,
          )
          .join('')}</tbody>
      </table></div>`
    : '<p class="empty">No live TTS lines in this range yet</p>';

  return `
    <p class="chart-note dim">Sentences the server sent without a banked clip, so the app still calls live TTS. One row per sentence. Hits are the lifetime count. The time window keeps lines last spoken in that window. Say It is not included.</p>
    <section class="panel">
      <div class="panel-head">
        <h2>Live TTS</h2>
        <div class="seg">${chips}</div>
      </div>
      ${liveTtsWindowControls()}
      <p class="muted">Window: ${escapeHtml(windowLabel)}
        <button type="button" class="chip" data-tts-export>Export CSV</button></p>
      <div class="kpis">
        ${kpiCard('Lines', fmt(data.totalLines), null, 'distinct sentences in range')}
        ${kpiCard('Hits', fmt(data.totalHits), null, 'lifetime plays of those lines')}
      </div>
      ${liveTtsDailyCharts(daily)}
      ${body}
    </section>
    ${liveTtsClipPanel(clips)}
  `;
}

async function renderOverview() {
  const [data, errors] = await Promise.all([
    apiGet('/admin/metrics/overview'),
    // GA errors are optional here: a GA hiccup must not break Overview.
    apiGet('/admin/metrics/errors').catch((err) => ({ failed: String(err.message || err) })),
  ]);
  const k = data.kpis;
  const installs = k.newUsers.installs ?? k.newUsers.rawUnfiltered;
  const newSub =
    installs != null
      ? `onboarded · installs ${fmt(installs)}`
      : 'onboardingCompleted only';
  return `
    <div class="kpi-row">
      ${kpiCard(
        'Total users',
        fmt(k.totalUsers?.value),
        null,
        k.totalUsers?.all != null && k.totalUsers.all !== k.totalUsers.value
          ? `filtered · all ${fmt(k.totalUsers.all)}`
          : 'lifetime (filters apply)',
      )}
      ${kpiCard(
        'DAU',
        fmt(k.dau.value),
        k.dau.deltaPct,
        k.dau.asOf ? `yesterday ${k.dau.asOf} UTC` : 'yesterday (complete day)',
      )}
      ${kpiCard(
        'WAU',
        fmt(k.wau.value),
        k.wau.deltaPct,
        k.wau.asOf ? `7d ending ${k.wau.asOf}` : '7d through yesterday',
      )}
      ${kpiCard(
        'MAU',
        fmt(k.mau.value),
        k.mau.deltaPct,
        k.mau.asOf ? `30d ending ${k.mau.asOf}` : '30d through yesterday',
      )}
      ${kpiCard('New users', fmt(k.newUsers.value), k.newUsers.deltaPct, newSub)}
      ${kpiCard('Activation %', `${k.activationRate.value}%`, k.activationRate.deltaPct, 'onboarded ÷ installs')}
      ${kpiCard('Lessons done', fmt(k.lessonCompletions.value), k.lessonCompletions.deltaPct)}
      ${kpiCard('Missions done', fmt(k.missionCompletions.value), k.missionCompletions.deltaPct)}
      ${kpiCard(
        'Est. revenue',
        fmtThb(k.estRevenueThb.value),
        k.estRevenueThb.deltaPct,
        [
          k.estRevenueThb.allTime != null
            ? `all-time ${fmtThb(k.estRevenueThb.allTime)}`
            : null,
          `${fmt(k.estRevenueThb.packs ?? 0)} packs + ${fmt(k.estRevenueThb.subscriptions ?? 0)} subs + ${fmt(k.estRevenueThb.beam ?? 0)} beam`,
          k.estRevenueThb.sandboxExcluded
            ? `excl. ${fmt(k.estRevenueThb.sandboxExcluded)} sandbox/test`
            : 'excl. sandbox/test',
          'admin comps out · ignores Filters',
        ]
          .filter(Boolean)
          .join(' · '),
      )}
      ${kpiCard('Paying / conv.', `${fmt(k.payingUsers.value)} · ${k.payingUsers.conversionRate}%`, null)}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Daily active users</h2>
        <p class="chart-note dim">${(() => {
          const pts = data.charts.activeUsersProxyByDay || [];
          const first = pts.find((d) => d.exact);
          if (!first) return 'Users by last open day (UTC) — each user counted once on their most recent open, so older days look lower.';
          if (pts[0]?.exact) return 'Users who opened the app each UTC day.';
          return `Real DAU from ${first.day} · earlier days = users by last open day (undercounts).`;
        })()}</p>
        <div class="chart-wrap">${sparkline(
          (data.charts.activeUsersProxyByDay || []).map((d) => ({
            day: d.day,
            value: d.value,
          })),
        )}</div>
      </section>
      <section class="panel">
        <h2>iOS / Android mix</h2>
        <p class="chart-note dim">From latest FCM token platform · no token: ${fmt(data.charts.platformMix?.withoutToken ?? 0)}</p>
        ${
          data.charts.platformMix
            ? donutChart(
                (data.charts.platformMix.slices || []).map((s) => ({
                  label: s.platform,
                  count: s.count,
                })),
              )
            : '<p class="empty">Need API deploy</p>'
        }
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Completions by day</h2>
        <div class="chart-wrap">${sparkline(
          (data.charts.completionsByDay || []).map((d) => ({
            day: d.day,
            value: (d.lessons || 0) + (d.missions || 0),
          })),
          '#8b5a2b',
        )}</div>
      </section>
      <section class="panel">
        <h2>Revenue by product (est.)</h2>
        ${barChart(
          (data.charts.revenueByProduct || []).map((p) => ({
            label: p.productId
              .replace('banana_tickets_', 'pack ')
              .replace('promax_yearly_earlybird', 'early bird')
              .replace('beam_presale', 'beam presale')
              .replace(/_/g, ' '),
            count: p.thb,
          })),
          'count',
          'label',
        )}
      </section>
    </div>
    <section class="panel">
      <h2>Daily activity</h2>
      <p class="chart-note dim">UTC days · <b>count (people)</b> · Speakers = unique users who spoke in any lesson, mission, chat, mini-game or Daily Speak · Times spoken = every spoken turn (lessons, missions, chat, all sessions) + mini-game utterances from Sep 28; earlier days = turns in completed sessions only · Daily Speak = Speak Today finishes incl. replays (people; finishes tracked from Sep 28) · Tap Mode = answers via tap (people) from AnswerModeDaily</p>
      ${
        (data.charts.completionsByDay || []).some((d) => d.dailySpeak != null)
          ? `<div class="table-scroll">${table(
              ['Day', 'Speakers', 'Times spoken', 'Tap Mode', 'Daily Speak', 'Lessons', 'Missions', 'Mini-games'],
              (data.charts.completionsByDay || [])
                .slice()
                .reverse()
                .map((d) => {
                  const withUsers = (count, users) =>
                    users == null ? fmt(count) : `${fmt(count)} (${fmt(users)})`;
                  const tapCell =
                    d.tapUsers == null && d.tapAnswers == null
                      ? '—'
                      : withUsers(d.tapAnswers || 0, d.tapUsers);
                  return [
                    d.day,
                    d.speakers == null ? '—' : fmt(d.speakers),
                    d.timesSpoken != null
                      ? fmt(d.timesSpoken)
                      : d.spokenSessions == null
                        ? '—'
                        : fmt(d.spokenSessions),
                    tapCell,
                    d.dailySpeakCompletions == null
                      ? fmt(d.dailySpeak)
                      : `${fmt(Math.max(d.dailySpeakCompletions, d.dailySpeak || 0))} (${fmt(d.dailySpeak)})`,
                    withUsers(d.lessons, d.lessonUsers),
                    withUsers(d.missions, d.missionUsers),
                    withUsers(d.miniGames, d.miniGameUsers),
                  ];
                }),
            )}</div>`
          : '<p class="empty">Need API deploy</p>'
      }
    </section>
    <section class="panel">
      <h2>Recent purchases</h2>
      ${table(
        ['When', 'Product', 'Platform', 'Est. ฿'],
        (data.recentPurchases || []).map((p) => [
          new Date(p.createdAt).toLocaleString(),
          p.productId,
          p.platform || '—',
          fmt(p.thb),
        ]),
      )}
    </section>
    ${errorsOverviewHtml(errors)}
  `;
}

const ERROR_EVENT_LABELS = {
  app_error: 'App errors',
  api_error: 'API errors',
  stt_error: 'Speech (STT) errors',
  error_shown: 'Error shown to user',
};

/** GA error responses the API maps to a setup step. */
function gaErrorsSetupHtml(message) {
  const m = String(message || '');
  if (m.includes('ga_no_access')) {
    return `<p class="empty">The API's service account can't read GA yet. In GA → Admin → Property access management, add the service account email (FIREBASE_CLIENT_EMAIL, or GA_SERVICE_ACCOUNT_JSON) as <b>Viewer</b>. Also enable "Google Analytics Data API" in the GCP project.</p>`;
  }
  if (m.includes('ga_not_configured')) {
    return '<p class="empty">Set GA_SERVICE_ACCOUNT_JSON (or FIREBASE_CLIENT_EMAIL + FIREBASE_PRIVATE_KEY) on the API.</p>';
  }
  if (m.includes('404')) return '<p class="empty">Need API deploy (admin/metrics/errors)</p>';
  return `<p class="empty">GA error: ${escapeHtml(m.slice(0, 200))}</p>`;
}

/** Overview: one panel with the share of users hitting each error kind. */
function errorsOverviewHtml(data) {
  const head = `<h2>Errors (GA) <a class="dim" href="#" data-goto-page="errors" style="font-size:13px;font-weight:600">open Errors →</a></h2>`;
  if (!data || data.failed) {
    return `<section class="panel">${head}${gaErrorsSetupHtml(data?.failed)}</section>`;
  }
  const topApp = data.top?.find((t) => t.event === 'app_error')?.rows?.[0];
  return `<section class="panel">${head}
    <p class="chart-note dim">${escapeHtml(data.from)} → ${escapeHtml(data.to)} · % of ${fmt(data.activeUsers)} active users (GA)</p>
    <div class="kpi-row">${(data.totals || [])
      .map((t) =>
        kpiCard(
          ERROR_EVENT_LABELS[t.event] || t.event,
          `${t.usersPct == null ? '—' : `${t.usersPct}%`}`,
          false,
          `${fmt(t.users)} users · ${fmt(t.events)} events`,
        ),
      )
      .join('')}</div>
    ${
      topApp
        ? `<p class="dim">Top app error: <b>${escapeHtml(topApp.values[0] || '(not set)').slice(0, 160)}</b> · ${fmt(topApp.users)} users</p>`
        : ''
    }
  </section>`;
}

/** Admin → Errors: what breaks for users, from GA error events. */
function fmtUsd(n, currency = 'USD') {
  if (n == null || Number.isNaN(Number(n))) return '—';
  const value = Number(n);
  const digits = Math.abs(value) > 0 && Math.abs(value) < 0.01 ? 4 : 2;
  try {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: currency || 'USD',
      minimumFractionDigits: 2,
      maximumFractionDigits: digits,
    }).format(value);
  } catch {
    return `${value.toFixed(digits)} ${currency || ''}`.trim();
  }
}

function costSetupHtml(data) {
  const reason = data?.reason || data?.message || 'billing export is not set';
  return `<section class="panel"><h2>Accounting</h2>
    <p>ยังไม่ได้ต่อ Cloud Billing export</p>
    <p class="dim">เปิด Billing → Billing export → BigQuery (standard usage cost) แล้วตั้ง <code>BILLING_BQ_TABLE</code> เป็น <code>project.dataset.gcp_billing_export_v1_...</code> บัญชีที่ใช้เรียกต้องมี bigquery.jobUser บนโปรเจกต์ และ bigquery.dataViewer บน dataset</p>
    <p class="dim">${escapeHtml(String(reason))}</p>
  </section>`;
}

function baht(value) {
  return new Intl.NumberFormat('th-TH', {
    style: 'currency',
    currency: 'THB',
    minimumFractionDigits: 0,
    maximumFractionDigits: 0,
  }).format(value || 0);
}

/** Monthly Facebook ads in baht. Null when the monthly-costs API omitted adsThb. */
function monthAdsThb(row) {
  if (row?.adsThb == null || row.adsThb === '') return null;
  const value = Number(row.adsThb);
  return Number.isFinite(value) ? value : null;
}

/** Monthly AdMob earnings in baht. Null when the monthly-costs API omitted adRevenueThb. */
function monthAdRevenueThb(row) {
  if (row?.adRevenueThb == null || row.adRevenueThb === '') return null;
  const value = Number(row.adRevenueThb);
  return Number.isFinite(value) ? value : null;
}

/** Profit after Facebook ads and AdMob earnings. API netThb stays without those lines. */
function monthProfitThb(row) {
  if (row?.netThb == null) return null;
  const net = Number(row.netThb);
  if (!Number.isFinite(net)) return null;
  const ads = monthAdsThb(row);
  const adRevenue = monthAdRevenueThb(row);
  return net - (ads ?? 0) + (adRevenue ?? 0);
}

function facebookAdsNote(note, adsComplete) {
  if (note === 'Facebook spend is from the last successful pull') return ' · ค่าแอดจากรอบดึงล่าสุด';
  if (adsComplete) return '';
  if (note === 'Facebook spend pull failed') return ' · ดึงค่าแอด Facebook ไม่สำเร็จ';
  return ' · ยังไม่ได้ต่อ Facebook';
}

function admobRevenueNote(note, adRevenueComplete) {
  if (note === 'AdMob earnings are from the last successful pull') return ' · รายได้โฆษณาจากรอบดึงล่าสุด';
  if (typeof note === 'string' && note.startsWith('AdMob earnings are from the last successful pull.')) {
    return ` · รายได้โฆษณาจากรอบดึงล่าสุด · ${note.replace('AdMob earnings are from the last successful pull. ', '')}`;
  }
  if (typeof note === 'string' && note.startsWith('AdMob dates use ')) {
    return ` · ${note.replace('AdMob dates use ', 'วันที่ AdMob ใช้เขตเวลา ')}`;
  }
  if (adRevenueComplete) return '';
  if (note === 'AdMob earnings pull failed') return ' · ดึงรายได้โฆษณา AdMob ไม่สำเร็จ';
  return ' · ยังไม่ได้ต่อ AdMob';
}

async function renderMonthlyCosts() {
  let data;
  try {
    data = await apiGet('/admin/metrics/monthly-costs');
  } catch (err) {
    return `<section class="panel"><h2>รายจ่ายรายเดือน</h2><p class="empty">${escapeHtml(err.message || 'โหลดสรุปไม่สำเร็จ')}</p></section>`;
  }
  const rows = data.months || [];
  const tokenCurrency = data.tokenCurrency || 'USD';
  const tokenComplete = rows.length > 0 && rows.every((row) => row.tokenUsd != null);
  const togetherComplete = rows.length > 0 && rows.every((row) => row.togetherUsd != null);
  const profitComplete = rows.length > 0 && rows.every((row) => monthProfitThb(row) != null);
  const adsComplete = rows.length > 0 && rows.every((row) => monthAdsThb(row) != null);
  const adRevenueComplete = rows.length > 0 && rows.every((row) => monthAdRevenueThb(row) != null);
  const total = rows.reduce(
    (sum, row) => ({
      revenueThb: sum.revenueThb + (Number(row.revenueThb) || 0),
      storeFeeThb: sum.storeFeeThb + (Number(row.storeFeeThb) || 0),
      railwayUsd: sum.railwayUsd + (Number(row.railwayUsd) || 0),
      railwayThb: sum.railwayThb + (Number(row.railwayThb) || 0),
      devAiUsd: sum.devAiUsd + (Number(row.devAiUsd) || 0),
      devAiThb: sum.devAiThb + (Number(row.devAiThb) || 0),
      sessions: sum.sessions + (Number(row.sessions) || 0),
      liveTalkThb: sum.liveTalkThb + (Number(row.liveTalkThb) || 0),
      tokenUsd: sum.tokenUsd + (Number(row.tokenUsd) || 0),
      togetherUsd: sum.togetherUsd + (Number(row.togetherUsd) || 0),
      adsThb: sum.adsThb + (monthAdsThb(row) || 0),
      adRevenueThb: sum.adRevenueThb + (monthAdRevenueThb(row) || 0),
      netThb: sum.netThb + (monthProfitThb(row) || 0),
    }),
    { revenueThb: 0, storeFeeThb: 0, railwayUsd: 0, railwayThb: 0, devAiUsd: 0, devAiThb: 0, sessions: 0, liveTalkThb: 0, tokenUsd: 0, togetherUsd: 0, adsThb: 0, adRevenueThb: 0, netThb: 0 },
  );
  const body = rows.map((row) => [
    escapeHtml(row.label || row.month),
    baht(row.revenueThb),
    row.storeFeeThb == null ? '—' : baht(row.storeFeeThb),
    row.railwayThb == null ? fmtUsd(row.railwayUsd, 'USD') : baht(row.railwayThb),
    row.devAiThb == null ? (row.devAiUsd == null ? '—' : fmtUsd(row.devAiUsd, 'USD')) : baht(row.devAiThb),
    `${fmt(row.sessions)} ครั้ง`,
    baht(row.liveTalkThb),
    row.tokenUsd == null ? '—' : fmtUsd(row.tokenUsd, tokenCurrency),
    row.togetherUsd == null ? '—' : fmtUsd(row.togetherUsd, 'USD'),
    monthAdsThb(row) == null ? '' : baht(monthAdsThb(row)),
    monthAdRevenueThb(row) == null ? '' : baht(monthAdRevenueThb(row)),
    monthProfitThb(row) == null ? '—' : baht(monthProfitThb(row)),
  ]);
  if (rows.length) {
    body.push([
      '<strong>รวม</strong>',
      `<strong>${baht(total.revenueThb)}</strong>`,
      `<strong>${rows.every((row) => row.storeFeeThb != null) ? baht(total.storeFeeThb) : '—'}</strong>`,
      `<strong>${rows.every((row) => row.railwayThb != null) ? baht(total.railwayThb) : fmtUsd(total.railwayUsd, 'USD')}</strong>`,
      `<strong>${rows.every((row) => row.devAiThb != null) ? baht(total.devAiThb) : (rows.every((row) => row.devAiUsd != null) ? fmtUsd(total.devAiUsd, 'USD') : '—')}</strong>`,
      `<strong>${fmt(total.sessions)} ครั้ง</strong>`,
      `<strong>${baht(total.liveTalkThb)}</strong>`,
      `<strong>${tokenComplete ? fmtUsd(total.tokenUsd, tokenCurrency) : '—'}</strong>`,
      `<strong>${togetherComplete ? fmtUsd(total.togetherUsd, 'USD') : '—'}</strong>`,
      adsComplete ? `<strong>${baht(total.adsThb)}</strong>` : '',
      adRevenueComplete ? `<strong>${baht(total.adRevenueThb)}</strong>` : '',
      `<strong>${profitComplete ? baht(total.netThb) : '—'}</strong>`,
    ]);
  }
  const usdThb = Number(data.usdThb);
  const converted = Number.isFinite(usdThb) && usdThb > 0 && rows.every((row) => row.railwayThb != null);
  const fxNote = converted
    ? `Railway เดือนละ ${fmtUsd(data.railwayUsdPerMonth, 'USD')} และค่า AI ของ dev ประมาณเดือนละ ${fmtUsd(data.devAiUsdPerMonth ?? 70, 'USD')} คูณ ${usdThb.toFixed(2)} บาทต่อดอลลาร์${data.usdThbSource === 'fallback' ? ' (เรทสำรอง)' : ''} แล้วหักในกำไรสุทธิ${data.tokenCurrency && data.tokenCurrency !== 'THB' ? ` · ค่า token ที่เป็น ${escapeHtml(data.tokenCurrency)} ใช้เรทเดียวกัน` : ''}`
    : `Railway เดือนละ ${fmtUsd(data.railwayUsdPerMonth, 'USD')} และค่า AI ของ dev ประมาณเดือนละ ${fmtUsd(data.devAiUsdPerMonth ?? 70, 'USD')} ยังเป็นดอลลาร์ จึงไม่ถูกหักในกำไรสุทธิ`;
  const adsProfit = adsComplete ? ' − ค่าแอด Facebook' : '';
  const adRevenueProfit = adRevenueComplete ? ' + รายได้โฆษณา' : '';
  const togetherShown = rows.some((row) => row.togetherUsd != null);
  const togetherProfit = togetherShown ? ' − ค่า Together' : '';
  const profitNote = converted
    ? `กำไรสุทธิ = รายรับ − ค่าสโตร์ − Railway − AI dev − ค่า Live Talk − ค่า token${togetherProfit}${adsProfit}${adRevenueProfit}`
    : `กำไรสุทธิ = รายรับ − ค่าสโตร์ − ค่า Live Talk − ค่า token${togetherProfit}${adsProfit}${adRevenueProfit}`;
  const facebookNote = facebookAdsNote(data.adsNote, adsComplete);
  const admobNote = admobRevenueNote(data.adRevenueNote, adRevenueComplete);
  return `<section class="panel"><h2>บัญชีรายเดือน</h2>
    <p class="dim">รายรับเป็นราคาป้าย รวมสมาชิก แพ็กกล้วย และพรีเซลที่จ่ายแล้ว · รายได้โฆษณาเป็นยอดประมาณการจาก AdMob ไม่หักค่าสโตร์ · ค่าสโตร์ ${Math.round((data.storeFeeRate ?? 0.15) * 100)}% ของราคาป้ายที่ขายผ่าน App Store และ Play พรีเซลไม่ผ่านสโตร์ · ${fxNote} · Live Talk ครั้งละ ${baht(data.liveTalkThbPerSession)} นับรอบที่จองและเปิดห้องแล้ว · ค่า token คือบิล Gemini ของแอปหลังหักเครดิต · ค่า Together คือยอดใช้ของโปรเจกต์แอป รวมถอดเสียงและโมเดล แม้จะหักจากเครดิตที่เติมไว้ · ${profitNote} เดือนตามเวลาไทย ยอด Together ของเดือนนี้อาจช้าประมาณ 1 ชั่วโมง Groq ไม่อยู่ในบิลนี้${facebookNote}${admobNote}${data.tokenNote ? ` · บิล token ยังโหลดไม่ได้ (${escapeHtml(data.tokenNote)})` : ''}${data.togetherNote === 'together_billing_loading' ? ' · ยอด Together ของเดือนก่อนกำลังโหลด' : data.togetherNote ? ` · บิล Together ยังโหลดไม่ได้ (${escapeHtml(data.togetherNote)})` : ''}</p>
    <div class="table-wrap">${table(
      ['เดือน', 'รายรับ', 'ค่าสโตร์', 'Railway', 'AI Dev', 'Live Talk', 'ค่า Live Talk', 'ค่า Token', 'ค่า Together', 'ค่าแอด Facebook', 'รายได้โฆษณา', 'กำไรสุทธิ'],
      body,
    )}</div>
  </section>${hostLivePayHtml(data)}${hostLiveSessionHtml(data)}`;
}

function hostLivePayHtml(data) {
  const rate = Number(data.liveTalkThbPerSession) || 200;
  if (!Array.isArray(data.hostLives)) return '';
  const rows = data.hostLives;
  if (!rows.length) {
    return `<section class="panel"><h2>ค่าจ้าง Live Talk รายเดือน</h2>
      <p class="muted">ยังไม่มีรอบที่จองและเปิดห้อง</p></section>`;
  }
  const body = [];
  let month = '';
  let monthSessions = 0;
  let monthPay = 0;
  const flush = () => {
    if (!month) return;
    body.push([
      `<strong>${escapeHtml(month)}</strong>`,
      '<strong>รวม</strong>',
      '',
      '',
      `<strong>${fmt(monthSessions)} ครั้ง</strong>`,
      `<strong>${baht(monthPay)}</strong>`,
    ]);
  };
  for (const row of rows) {
    const label = row.label || row.month || '';
    if (label !== month) {
      flush();
      month = label;
      monthSessions = 0;
      monthPay = 0;
    }
    const sessions = Number(row.sessions) || 0;
    const pay = Number(row.payThb);
    monthSessions += sessions;
    monthPay += Number.isFinite(pay) ? pay : sessions * rate;
    body.push([
      escapeHtml(label),
      escapeHtml(row.displayName || 'เพื่อน'),
      escapeHtml(row.email || '—'),
      escapeHtml(row.hostLevel || '—'),
      `${fmt(sessions)} ครั้ง`,
      baht(Number.isFinite(pay) ? pay : sessions * rate),
    ]);
  }
  flush();
  return `<section class="panel"><h2>ค่าจ้าง Live Talk รายเดือน</h2>
    <p class="dim">จ่ายเมื่อ host จองรอบไว้ และเปิดห้องจริง ครั้งละ ${baht(rate)} เดือนตามเวลาไทย</p>
    <div class="table-wrap">${table(
      ['เดือน', 'Host', 'Email', 'ระดับ', 'จ่าย', 'ค่าจ้าง'],
      body,
    )}</div>
  </section>`;
}

function hostLiveResultLabel(result) {
  if (result === 'paid') return 'จ่าย';
  if (result === 'booked_not_opened') return 'จองแล้ว ยังไม่เปิดห้อง';
  if (result === 'opened_without_booking') return 'เปิดห้องโดยไม่จอง';
  if (result === 'cancelled') return 'ยกเลิก';
  return result || '—';
}

function hostLiveSessionHtml(data) {
  if (!Array.isArray(data.hostLiveSessions)) return '';
  const rows = data.hostLiveSessions;
  if (!rows.length) {
    return `<section class="panel"><h2>รายการ Live Talk แต่ละครั้ง</h2>
      <p class="muted">ยังไม่มีรายการ</p></section>`;
  }
  const body = rows.map((row) => {
    const when = row.at
      ? new Date(row.at).toLocaleString('th-TH', {
          timeZone: 'Asia/Bangkok',
          day: 'numeric',
          month: 'short',
          hour: '2-digit',
          minute: '2-digit',
        })
      : '—';
    const minutes = row.minutes == null ? '—' : `${fmt(row.minutes)} นาที`;
    return [
      escapeHtml(row.label || row.month || ''),
      escapeHtml(when),
      escapeHtml(row.displayName || 'เพื่อน'),
      escapeHtml(row.bookingTitle || '—'),
      escapeHtml(row.roomTitle || '—'),
      minutes,
      escapeHtml(hostLiveResultLabel(row.result)),
      baht(row.payThb),
    ];
  });
  return `<section class="panel"><h2>รายการ Live Talk แต่ละครั้ง</h2>
    <p class="dim">แต่ละแถวคือหนึ่งรอบจอง หรือห้องที่เปิดโดยไม่มีการจอง ยอดจ่ายนับเฉพาะรอบที่จองและเปิดห้องแล้ว</p>
    <div class="table-wrap">${table(
      ['เดือน', 'เวลา', 'Host', 'ที่จอง', 'ห้องที่เปิด', 'ระยะ', 'สถานะ', 'ค่าจ้าง'],
      body,
    )}</div>
  </section>`;
}

async function renderCost() {
  const monthly = await renderMonthlyCosts();
  let data;
  try {
    data = await apiGet('/admin/metrics/llm-cost');
  } catch (err) {
    return `${monthly}<section class="panel"><h2>Accounting</h2><p class="empty">${escapeHtml(err.message || 'Billing query failed')}</p>
      <p class="dim">ถ้าเป็น billing_no_access ให้สิทธิ์บัญชีอ่านตาราง export ถ้าเป็น billing_query_failed ตรวจชื่อตารางกับ BILLING_BQ_LOCATION (ค่าเริ่มต้น US)</p></section>`;
  }
  if (!data?.configured) return monthly + costSetupHtml(data);
  const currency = data.currency || 'USD';
  const money = (n) => fmtUsd(n, currency);
  const days = data.daily || [];
  return `${monthly}
    <p class="chart-note dim">บิลจริงจาก Cloud Billing เฉพาะ Gemini กับ Generative Language API วันเป็น UTC ตัวเลขอาจช้าประมาณหนึ่งวัน เครดิตในบิลเป็นจำนวนติดลบ Groq ไม่อยู่ในบิลนี้</p>
    <div class="kpi-row">
      ${kpiCard('Net', money(data.netCost), false, 'หลังหักเครดิต')}
      ${kpiCard('Gross', money(data.grossCost), false, 'ก่อนเครดิต')}
      ${kpiCard('Credits', money(data.credit), false)}
      ${kpiCard('SKUs', fmt((data.skus || []).length), false)}
    </div>
    <section class="panel">
      <h2>ต่อวัน (${escapeHtml(currency)} cents)</h2>
      <div class="chart-wrap">${sparkline(days.map((d) => ({ day: d.day, value: Math.round((d.netCost || 0) * 100) })))}</div>
    </section>
    <section class="panel">
      <h2>ตาม SKU</h2>
      <div class="table-wrap">${table(
        ['Service', 'SKU', 'Usage', 'Net'],
        (data.skus || []).map((row) => [
          escapeHtml(row.service || ''),
          escapeHtml(row.sku || ''),
          `${fmt(row.usageAmount, { maximumFractionDigits: 0 })} ${escapeHtml(row.usageUnit || '')}`.trim(),
          money(row.netCost),
        ]),
      )}</div>
    </section>
  `;
}

/** Why a take ended in "ไม่ได้ยินเสียง" (app: groq_stt_service.dart). */
const NO_SPEECH_REASONS = {
  hallucination: ['Filler dropped', 'Whisper text was a stock filler (Thank you, you, um…) and the filter threw it away'],
  prompt_echo: ['Hint echo', 'Text matched the STT hint and a no-hint pass heard nothing'],
  cleaned_empty: ['Empty after cleanup', 'Only prompt scraps or low-confidence words were left'],
  empty_text: ['Empty text', 'Whisper returned no text'],
  whisper_no_speech: ['Whisper: silence', 'Whisper marked every segment as no speech'],
  prompt_leak: ['Prompt leak', 'Whisper repeated our prompt wording'],
  gcp_empty: ['GCP: empty', 'GCP returned no text'],
  gcp_hallucination: ['GCP: filler', 'GCP text was a stock filler'],
  silent: ['Too quiet / flat', 'Not sent to STT: no level above the noise, a tiny file, or no level data'],
  too_short: ['Too short', 'Not sent to STT: shorter than the minimum take'],
  '(not set)': ['Reason not sent', 'Older app build without the reason param'],
  '(reason not registered)': ['Reason not in GA', 'Register reason as a custom dimension'],
};

function pctOf(part, whole) {
  if (!whole) return '—';
  const v = (part / whole) * 100;
  return `${v < 10 ? v.toFixed(1) : Math.round(v)}%`;
}

function perUser(events, users) {
  return users ? (events / users).toFixed(1) : '—';
}

function errorTopRows(event, data, limit = 8) {
  const t = (data.top || []).find((x) => x.event === event);
  if (!t) return '';
  if (!t.params.length) return '<p class="empty">Register a custom dimension for its params to see the breakdown.</p>';
  const cell = (v) => `<span title="${escapeHtml(v)}">${escapeHtml(v.length > 110 ? `${v.slice(0, 110)}…` : v)}</span>`;
  const rows = (r) => [...r.values.map(cell), fmt(r.events), fmt(r.users)];
  const head = [...t.params, 'Events', 'Users'];
  const first = t.rows.slice(0, limit);
  const rest = t.rows.slice(limit);
  return `<div class="table-wrap">${table(head, first.map(rows))}</div>${
    rest.length
      ? `<details><summary class="dim">${rest.length} more</summary><div class="table-wrap">${table(head, rest.map(rows))}</div></details>`
      : ''
  }`;
}

function foldedTable(headers, rows, limit = 8) {
  const first = rows.slice(0, limit);
  const rest = rows.slice(limit);
  return `<div class="table-wrap">${table(headers, first)}</div>${
    rest.length
      ? `<details><summary class="dim">${rest.length} more</summary><div class="table-wrap">${table(headers, rest)}</div></details>`
      : ''
  }`;
}

function speechPanelHtml(speech) {
  if (!speech) return '<section class="panel"><h2>Speech: "ไม่ได้ยินเสียง"</h2><p class="empty">Need API deploy (speech breakdown)</p></section>';
  const takes = speech.takes || 0;
  const parts = [
    { label: 'Heard', n: speech.ok.events, color: '#27ae60' },
    { label: 'Dropped after STT', n: speech.noSpeech.events, color: '#e67e22' },
    { label: 'Not sent (quiet/short)', n: speech.skipped.events, color: '#c0392b' },
    { label: 'Other STT errors', n: speech.otherErrors.events, color: '#7f8c8d' },
  ];
  const bar = takes
    ? `<div style="display:flex;height:22px;border-radius:6px;overflow:hidden;margin:8px 0">${parts
        .map((p) => (p.n ? `<div title="${p.label} ${fmt(p.n)}" style="width:${((p.n / takes) * 100).toFixed(1)}%;background:${p.color}"></div>` : ''))
        .join('')}</div><p class="chart-note">${parts
        .map((p) => `<span style="color:${p.color}">■</span> ${p.label} ${pctOf(p.n, takes)}`)
        .join(' · ')}</p>`
    : '';
  const reasonRows = [
    ...speech.noSpeech.byReason.map((r) => ({ ...r, stage: 'Dropped after STT' })),
    ...speech.skipped.byReason.map((r) => ({ ...r, stage: 'Not sent' })),
  ].sort((a, b) => b.events - a.events);
  const reasonTable = foldedTable(
    ['Reason', 'Stage', 'Events', '% of takes', 'Users', 'Per user'],
    reasonRows.map((r) => {
      const [label, help] = NO_SPEECH_REASONS[r.key] || [r.key, ''];
      return [
        `<b>${escapeHtml(label)}</b> <code class="dim">${escapeHtml(r.key)}</code><div class="dim" style="font-size:12px;max-width:440px">${escapeHtml(help)}</div>`,
        escapeHtml(r.stage),
        fmt(r.events),
        pctOf(r.events, takes),
        fmt(r.users),
        perUser(r.events, r.users),
      ];
    }),
  );
  const sources = new Map();
  for (const r of speech.noSpeech.bySource) sources.set(r.key, { key: r.key, dropped: r.events, droppedUsers: r.users, skipped: 0 });
  for (const r of speech.skipped.bySource) {
    const s = sources.get(r.key) || { key: r.key, dropped: 0, droppedUsers: 0, skipped: 0 };
    s.skipped = r.events;
    sources.set(r.key, s);
  }
  const sourceTable = foldedTable(
    ['Where (source)', 'Dropped after STT', 'Users', 'Not sent', 'Total'],
    [...sources.values()]
      .sort((a, b) => b.dropped + b.skipped - (a.dropped + a.skipped))
      .map((s) => [escapeHtml(s.key), fmt(s.dropped), fmt(s.droppedUsers), fmt(s.skipped), `<b>${fmt(s.dropped + s.skipped)}</b>`]),
  );
  const missed = speech.noSpeech.events + speech.skipped.events;
  return `<section class="panel"><h2>Speech: "ไม่ได้ยินเสียง — ลองพูดอีกครั้ง"</h2>
    <p class="chart-note dim">Takes = heard (stt_ok) + STT errors (stt_error) + not sent (stt_skipped). Builds that don't log a reason show as "Reason not sent".</p>
    <div class="kpi-row">
      ${kpiCard('Takes', fmt(takes), false, 'mic releases that reached STT logic')}
      ${kpiCard('Saw "ไม่ได้ยินเสียง"', pctOf(missed, takes), false, `${fmt(missed)} takes`)}
      ${kpiCard('Dropped after STT', pctOf(speech.noSpeech.events, takes), false, `${fmt(speech.noSpeech.events)} · stt_error no_speech`)}
      ${kpiCard('Not sent', pctOf(speech.skipped.events, takes), false, `${fmt(speech.skipped.events)} · ${fmt(speech.skipped.users)} users · stt_skipped`)}
    </div>
    ${bar}
    <h3>Why</h3>${reasonTable}
    <h3>Where</h3>${sourceTable}
    ${
      speech.otherErrors.byType.length
        ? `<h3>Other STT errors</h3>${foldedTable(
            ['Error type', 'Events', '% of takes', 'Users'],
            speech.otherErrors.byType.map((r) => [escapeHtml(r.key), fmt(r.events), pctOf(r.events, takes), fmt(r.users)]),
          )}`
        : ''
    }
  </section>`;
}

async function renderErrors() {
  let data;
  try {
    data = await apiGet('/admin/metrics/errors');
  } catch (err) {
    return `<section class="panel"><h2>Errors</h2>${gaErrorsSetupHtml(err.message)}</section>`;
  }
  const colors = { app_error: '#c0392b', api_error: '#d4a017', stt_error: '#2e86c1', error_shown: '#7d3c98' };
  const days = [...new Set((data.daily || []).map((d) => d.day))].sort();
  const series = (event) =>
    days.map((day) => ({
      day,
      value: (data.daily || []).find((d) => d.day === day && d.event === event)?.events ?? 0,
    }));
  const missing = data.missingDimensions || [];
  const total = (e) => (data.totals || []).find((t) => t.event === e) || { events: 0, users: 0, usersPct: null };
  const section = (event, note, extra = '') => {
    const t = total(event);
    return `<section class="panel"><h2>${ERROR_EVENT_LABELS[event]} <span class="dim" style="font-size:13px;font-weight:600">${fmt(t.events)} events · ${fmt(t.users)} users · ${perUser(t.events, t.users)} per user</span></h2>
      <p class="chart-note dim">${note}</p>${errorTopRows(event, data)}${extra}</section>`;
  };
  return `
    <p class="chart-note dim">GA4 property ${escapeHtml(data.propertyId)} · ${escapeHtml(data.from)} → ${escapeHtml(data.to)} · cached 10 min · ${fmt(data.activeUsers)} active users</p>
    <div class="kpi-row">${(data.totals || [])
      .map((t) =>
        kpiCard(
          ERROR_EVENT_LABELS[t.event] || t.event,
          `${t.usersPct == null ? '—' : `${t.usersPct}%`}`,
          false,
          `of active users · ${fmt(t.users)} users · ${fmt(t.events)} events · ${perUser(t.events, t.users)}/user`,
        ),
      )
      .join('')}</div>
    ${speechPanelHtml(data.speech)}
    ${section('error_shown', 'Error messages the learner actually saw.')}
    ${section(
      'app_error',
      'Crashes and caught exceptions in the app.',
      `<details><summary class="dim">By app version</summary>${foldedTable(
        ['App version', 'Platform', 'Events', 'Users'],
        (data.byVersion || []).map((v) => [escapeHtml(v.appVersion || '(not set)'), escapeHtml(v.platform), fmt(v.events), fmt(v.users)]),
      )}</details>`,
    )}
    ${section('api_error', 'Failed API calls from the app (path and status).')}
    <section class="panel"><h2>Per day</h2>
      <div class="grid-2">${['stt_error', 'error_shown', 'app_error', 'api_error']
        .map((e) => `<div><h3>${ERROR_EVENT_LABELS[e]}</h3><div class="chart-wrap">${sparkline(series(e), colors[e])}</div></div>`)
        .join('')}</div>
    </section>
    ${
      missing.length
        ? `<section class="panel"><h2>Not in GA reports yet</h2><p class="dim">Register these event params as <b>event-scoped custom dimensions</b> (GA → Admin → Custom definitions) to see them above: ${missing
            .map((m) => `<code>${escapeHtml(m)}</code>`)
            .join(', ')}. Data shows from the day they are registered.</p></section>`
        : ''
    }
  `;
}

function fmtMs(n) {
  if (n == null || Number.isNaN(Number(n))) return '—';
  return `${fmt(Math.round(Number(n)))} ms`;
}

function gaLatencySetupHtml(message) {
  const m = String(message || '');
  if (m.includes('404')) return '<p class="empty">Need API deploy (admin/metrics/latency)</p>';
  return gaErrorsSetupHtml(message);
}

/** Admin → Latency: user wait from mic release to the first teacher audio. */
function audioResultDailyChart(rows, flow, codec = 'all') {
  const grouped = new Map();
  for (const r of rows.filter(r => r.flow === flow && (codec === 'all' || r.codec === codec))) {
    const key = r.day + ':' + r.route;
    const g = grouped.get(key) || { day: r.day, route: r.route, calls: 0, errors: 0, successCalls: 0, sum: 0 };
    g.calls += r.calls; g.errors += r.errors; g.successCalls += r.successCalls;
    g.sum += r.successLatencySum ?? 0;
    grouped.set(key, g);
  }
  const selected = [...grouped.values()].map(g => ({ ...g, avgMs: g.successCalls ? Math.round(g.sum / g.successCalls) : null }));
  if (!selected.length) return '<p class="empty">No audio results yet.</p>';
  const days = [...new Set(selected.map(r => r.day))].sort();
  const routes = ['railway', 'direct_fallback'];
  const colors = ['#218b65', '#d07819'];
  const max = niceCeil(Math.max(1, ...selected.map(r => r.avgMs ?? 0)));
  const w = 600, h = 160, step = days.length > 1 ? w / (days.length - 1) : w;
  const y = v => h - v / max * h;
  const ticks = [max, max*.75, max*.5, max*.25, 0];
  const grid = ticks.map(t => `<line x1="0" x2="${w}" y1="${y(t)}" y2="${y(t)}" stroke="#e8e0d4" vector-effect="non-scaling-stroke"/>`).join('');
  const lookup = new Map(selected.map(r => [r.day + ':' + r.route, r]));
  const lines = routes.map((route, ri) => {
    let segments = [], segment = [], dots = [];
    days.forEach((day, i) => {
      const r = lookup.get(day + ':' + route);
      if (!r || r.avgMs == null) {
        if (segment.length) segments.push(segment);
        segment = []; return;
      }
      const x = i * step, yy = y(r.avgMs);
      segment.push(x + ',' + yy);
      dots.push(`<circle cx="${x}" cy="${yy}" r="3" fill="${colors[ri]}"><title>${escapeHtml(day)} · ${route} · ${fmtMs(r.avgMs)} · ${fmt(r.calls)} calls · ${fmt(r.errors)} errors</title></circle>`);
    });
    if (segment.length) segments.push(segment);
    return segments.map(s => `<polyline points="${s.join(' ')}" fill="none" stroke="${colors[ri]}" stroke-width="3" vector-effect="non-scaling-stroke"/>`).join('') + dots.join('');
  }).join('');
  const labels = ticks.map(t => `<span style="top:${(1-t/max)*100}%">${fmt(Math.round(t))}</span>`).join('');
  const calls = route => selected.filter(r => r.route === route).reduce((n,r) => n + r.calls, 0);
  return `<div class="spark-chart"><div class="spark-y">${labels}</div><div class="spark-plot">
    <svg class="sparkline" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" role="img" aria-label="Audio result latency per day in milliseconds">${grid}${lines}</svg>
    <div class="spark-x"><span>${escapeHtml(days[0])}</span><span>${escapeHtml(days[days.length-1])}</span></div></div></div>
    <p class="chart-note"><span style="color:${colors[0]}">●</span> Railway · ${fmt(calls('railway'))} calls
    &nbsp; <span style="color:${colors[1]}">●</span> Direct fallback · ${fmt(calls('direct_fallback'))} calls</p>`;
}

let audioResultDailyRows = [];
els.page.addEventListener('change', (event) => {
  if (!['audio-result-flow', 'audio-result-codec'].includes(event.target.id)) return;
  const target = document.getElementById('audio-result-daily');
  const flow = document.getElementById('audio-result-flow')?.value;
  const codec = document.getElementById('audio-result-codec')?.value || 'all';
  if (target && flow) target.innerHTML = audioResultDailyChart(audioResultDailyRows, flow, codec);
});

async function renderAudioFlow() {
  try {
    const data = await apiGet('/admin/metrics/audio-flow');
    const rows = (data.rows || []).map((r) => [
      escapeHtml(r.flow), escapeHtml(r.route), escapeHtml(r.codec),
      fmt(r.calls), fmt(r.errors), fmtMs(r.avgMs), fmtMs(r.p50Ms), fmtMs(r.p95Ms),
      fmtMs(r.avgServerSttMs), fmtMs(r.avgServerTurnMs),
    ]);
    audioResultDailyRows = data.dailyByFlowRouteCodec || [];
    const flows = [...new Set(audioResultDailyRows.map(r => r.flow))].sort();
    const initial = flows.includes('conversation') ? 'conversation' : flows[0];
    const codecs = [...new Set(audioResultDailyRows.map(r => r.codec))].sort();
    return `<section class="panel"><h2>Audio flow · Production</h2>
      <p class="chart-note dim">Mic release to result. Successful turns for latency percentiles. Game results include transcription only.</p>
      ${flows.length ? `<h3>Audio result per day</h3><label>Flow <select id="audio-result-flow">${flows.map(f => `<option value="${escapeHtml(f)}" ${f === initial ? 'selected' : ''}>${escapeHtml(f)}</option>`).join('')}</select></label>
      <label>Codec <select id="audio-result-codec"><option value="all">All codecs</option>${codecs.map(c => `<option value="${escapeHtml(c)}">${escapeHtml(c)}</option>`).join('')}</select></label>
      <p class="chart-note dim">UTC days · average successful turns, in ms. Direct fallback includes the failed Railway attempt and direct retry. This measures result time, not first teacher audio.</p>
      <div id="audio-result-daily" class="chart-wrap">${audioResultDailyChart(audioResultDailyRows, initial)}</div>` : ''}
      <div class="table-wrap">${table(['Flow', 'Route', 'Codec', 'Calls', 'Errors', 'Avg', 'P50', 'P95', 'Server STT', 'Server turn'], rows)}</div></section>`;
  } catch (err) {
    return `<section class="panel"><h2>Audio flow</h2><p class="empty">${escapeHtml(String(err.message || err).slice(0, 200))}</p></section>`;
  }
}

// Speak wait uses the same mic-release-to-first-audio metric for both routes.
function speakRouteChart(days, routeRows) {
  if (!days.length || !routeRows.length) return '<p class="empty">No routed speak-wait data yet.</p>';
  const routes = ['direct', 'railway'];
  const byKey = new Map(routeRows.map(r => [r.day + ':' + r.route, r]));
  const values = routeRows.filter(r => routes.includes(r.route) && r.latencyMs != null).map(r => r.latencyMs);
  if (!values.length) return '<p class="empty">No Direct or Railway samples yet.</p>';
  const max = niceCeil(Math.max(1, ...values));
  const w = 600, h = 160, step = days.length > 1 ? w / (days.length - 1) : w;
  const y = v => h - v / max * h;
  const ticks = [max, max*.75, max*.5, max*.25, 0];
  const grid = ticks.map(t => `<line x1="0" x2="${w}" y1="${y(t)}" y2="${y(t)}" stroke="#e8e0d4" vector-effect="non-scaling-stroke"/>`).join('');
  const colors = ['#2e86c1', '#218b65'];
  const lines = routes.map((route, ri) => {
    let segments = [], current = [], dots = [];
    days.forEach((d, i) => {
      const r = byKey.get(d.day + ':' + route);
      if (!r || r.latencyMs == null || !r.events) {
        if (current.length) segments.push(current);
        current = []; return;
      }
      const x = i * step, yy = y(r.latencyMs);
      current.push(x + ',' + yy);
      dots.push(`<circle cx="${x}" cy="${yy}" r="3" fill="${colors[ri]}"><title>${escapeHtml(d.day)} · ${route} · ${fmtMs(r.latencyMs)} · ${fmt(r.events)} turns</title></circle>`);
    });
    if (current.length) segments.push(current);
    return segments.map(c => `<polyline points="${c.join(' ')}" fill="none" stroke="${colors[ri]}" stroke-width="3" vector-effect="non-scaling-stroke"/>`).join('') + dots.join('');
  }).join('');
  const labels = ticks.map(t => `<span style="top:${(1-t/max)*100}%">${fmt(Math.round(t))}</span>`).join('');
  const count = route => routeRows.filter(r => r.route === route).reduce((n,r) => n + r.events, 0);
  return `<div class="spark-chart"><div class="spark-y">${labels}</div><div class="spark-plot">
    <svg class="sparkline" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" role="img" aria-label="Daily speak wait in milliseconds">${grid}${lines}</svg>
    <div class="spark-x"><span>${escapeHtml(days[0].day)}</span><span>${escapeHtml(days[days.length-1].day)}</span></div></div></div>
    <p class="chart-note"><span style="color:${colors[0]}">●</span> Direct · ${fmt(count('direct'))} turns
    &nbsp; <span style="color:${colors[1]}">●</span> Railway · ${fmt(count('railway'))} turns</p>
    <p class="chart-note dim">Fallback (${fmt(count('direct_fallback'))}) and unknown routes are excluded.</p>`;
}

async function renderLatency() {
  const audioFlow = await renderAudioFlow();
  let data;
  try {
    data = await apiGet('/admin/metrics/latency');
  } catch (err) {
    return audioFlow + `<section class="panel"><h2>Latency</h2>${gaLatencySetupHtml(err.message)}</section>`;
  }
  const totals = data.totals || {};
  const days = data.daily || [];
  const missingMetrics = data.missingMetrics || [];
  const missingDimensions = data.missingDimensions || [];
  const latencySeries = days.map((d) => ({ day: d.day, value: d.latencyMs ?? 0 }));
  const sttSeries = days.map((d) => ({ day: d.day, value: d.sttMs ?? 0 }));
  const responseSeries = days.map((d) => ({ day: d.day, value: d.responseMs ?? 0 }));
  const row = (label, item) => [
    escapeHtml(label),
    fmt(item.events),
    fmt(item.users),
    fmtMs(item.latencyMs),
    fmtMs(item.sttMs),
    fmtMs(item.responseMs),
  ];
  return audioFlow + `
    <p class="chart-note dim">GA4 property ${escapeHtml(data.propertyId)} · ${escapeHtml(data.from)} → ${escapeHtml(data.to)} · cached 10 min · event <code>${escapeHtml(data.event || 'ai_speak_latency')}</code></p>
    <p class="chart-note dim">Speak wait is mic release until the first teacher audio. STT is speech-to-text. After transcript is the lesson/chat API plus TTS.</p>
    <div class="kpi-row">
      ${kpiCard('Speak wait', fmtMs(totals.latencyMs), false, `${fmt(totals.events)} turns · ${fmt(totals.users)} users`)}
      ${kpiCard('STT', fmtMs(totals.sttMs), false, 'Mic release → transcript')}
      ${kpiCard('After transcript', fmtMs(totals.responseMs), false, 'API + TTS until audio starts')}
      ${kpiCard('STT ok', fmt(data.companions?.sttOk?.events), false, `${fmt(data.companions?.sttError?.events)} errors · ${fmt(data.companions?.sttFallback?.events)} fallbacks`)}
    </div>
    <div class="grid-2">
      <section class="panel"><h2>Speak wait per day · Audio flow</h2>
        ${data.routeDimensionReady
          ? speakRouteChart(days, data.dailyByRoute || [])
          : `<div class="chart-wrap">${sparkline(latencySeries)}</div><p class="chart-note dim">Overall only. Register <code>audio_route</code> as an event-scoped GA4 custom dimension to compare Direct and Railway.</p>`}
      </section>
      <section class="panel"><h2>STT per day</h2><div class="chart-wrap">${sparkline(sttSeries, '#2e86c1')}</div></section>
      <section class="panel"><h2>After transcript per day</h2><div class="chart-wrap">${sparkline(responseSeries, '#7d3c98')}</div></section>
    </div>
    <section class="panel"><h2>By platform</h2>
      ${table(
        ['Platform', 'Turns', 'Users', 'Speak wait', 'STT', 'After transcript'],
        (data.byPlatform || []).map((item) => row(item.platform || '(not set)', item)),
      )}
    </section>
    <section class="panel"><h2>By session type</h2>
      ${
        missingDimensions.includes('session_type')
          ? '<p class="empty">Register <code>session_type</code> as an event-scoped custom dimension to split lesson, conversation, and mission.</p>'
          : table(
              ['Session', 'Turns', 'Users', 'Speak wait', 'STT', 'After transcript'],
              (data.bySession || []).map((item) => row(item.sessionType || '(not set)', item)),
            )
      }
    </section>
    <section class="panel"><h2>By app version</h2>
      <div class="table-wrap">${table(
        ['App version', 'Platform', 'Turns', 'Users', 'Speak wait', 'STT', 'After transcript'],
        (data.byVersion || []).map((item) => [
          escapeHtml(item.appVersion || '(not set)'),
          escapeHtml(item.platform || ''),
          fmt(item.events),
          fmt(item.users),
          fmtMs(item.latencyMs),
          fmtMs(item.sttMs),
          fmtMs(item.responseMs),
        ]),
      )}</div>
    </section>
    ${
      missingMetrics.length || missingDimensions.length
        ? `<section class="panel"><h2>Not in GA reports yet</h2>
            <p class="dim">Averages stay blank until these are registered in GA → Admin → Custom definitions. New data shows from the day they are registered, and GA can take 24–48 hours.</p>
            ${
              missingMetrics.length
                ? `<p class="dim">Event-scoped custom metrics, unit milliseconds: ${missingMetrics
                    .map((m) => `<code>${escapeHtml(m)}</code>`)
                    .join(', ')}.</p>`
                : ''
            }
            ${
              missingDimensions.length
                ? `<p class="dim">Event-scoped custom dimensions: ${missingDimensions
                    .map((m) => `<code>${escapeHtml(m)}</code>`)
                    .join(', ')}.</p>`
                : ''
            }
          </section>`
        : ''
    }
  `;
}

async function renderLlmUsage() {
  if (!cfg.apiBaseUrl) {
    return '<section class="panel"><h2>LLM Usage · Production</h2><p class="empty">Production API URL is not configured.</p></section>';
  }
  let data;
  try {
    data = await apiGet('/admin/metrics/llm-usage');
  } catch (err) {
    return `<section class="panel"><h2>LLM Usage · Production</h2><p class="empty">${escapeHtml(String(err.message || err).slice(0, 240))}</p></section>`;
  }
  const totals = data.totals || {};
  const rows = data.byProvider || [];
  const daily = data.daily || [];
  const timeoutRows = data.timeoutFallback || [];
  const hedge = data.hedge || {};
  const hedgeStat = (key) => {
    const stat = hedge[key];
    if (!stat || !stat.calls) return { calls: 0, avgMs: 0 };
    return { calls: stat.calls, avgMs: Math.round((stat.totalMs || 0) / stat.calls) };
  };
  const race = data.hedgeRace || {
    started: hedgeStat('hedge_delay'),
    thaillm: hedgeStat('hedge_winner_thaillm'),
    together: hedgeStat('hedge_winner_together'),
    raceThaillm: hedgeStat('hedge_race_thaillm'),
    raceTogether: hedgeStat('hedge_race_together'),
    earlyThaillm: hedgeStat('hedge_early_thaillm'),
    earlyTogether: hedgeStat('hedge_early_together'),
    byMode: [],
    daily: [],
  };
  const raceCalls = (stat) => (stat && stat.calls) || 0;
  const raceAvg = (stat) => (stat && stat.calls ? fmtMs(stat.avgMs) : '—');
  const share = (part, whole) => (whole ? `${((100 * part) / whole).toFixed(1)}%` : '—');
  const modeLabel = (mode) => ({
    assessment: 'Assessment',
    conversation: 'Conversation',
    lesson: 'Lesson',
    hints: 'Hints',
    chat: 'Chat',
    free_talk: 'Free talk',
    intro: 'Intro',
    clips: 'Clips',
    daily_speak: 'Daily speak',
    thai_mix: 'Thai mix',
  }[mode] || mode);
  const answered = raceCalls(race.thaillm) + raceCalls(race.together);
  const raceDecided = raceCalls(race.raceThaillm) + raceCalls(race.raceTogether);
  const earlyDecided = raceCalls(race.earlyThaillm) + raceCalls(race.earlyTogether);
  const modeRows = race.byMode || [];
  const dailyRaceRows = race.daily || [];
  const racePanel = `
    <section class="panel"><h2>THaLLE vs Together race</h2>
      <p class="chart-note dim">THaLLE starts first. Together joins only when THaLLE is still waiting at 1,200 ms. The first valid reply wins. Days follow the UTC usage buckets.</p>
      <div class="kpi-row">
        ${kpiCard('Race started', fmt(raceCalls(race.started)), false, 'Still waiting at 1,200 ms')}
        ${kpiCard('THaLLE answered', fmt(raceCalls(race.thaillm)), false, `${share(raceCalls(race.thaillm), answered)} of answered turns · avg ${raceAvg(race.thaillm)}`)}
        ${kpiCard('Together answered', fmt(raceCalls(race.together)), false, `${share(raceCalls(race.together), answered)} of answered turns · avg ${raceAvg(race.together)}`)}
        ${kpiCard('Race winner Together', raceDecided ? share(raceCalls(race.raceTogether), raceDecided) : '—', false, raceDecided ? `${fmt(raceCalls(race.raceTogether))} of ${fmt(raceDecided)} races` : 'Split starts after this update')}
      </div>
      ${raceDecided ? `<p class="chart-note dim">After the race started: THaLLE won ${fmt(raceCalls(race.raceThaillm))} (${share(raceCalls(race.raceThaillm), raceDecided)}, avg ${raceAvg(race.raceThaillm)}). Together won ${fmt(raceCalls(race.raceTogether))} (${share(raceCalls(race.raceTogether), raceDecided)}, avg ${raceAvg(race.raceTogether)}).</p>` : '<p class="chart-note dim">Until the split counters fill in, THaLLE answered includes replies that finished before 1,200 ms. Together answered includes turns where THaLLE failed before the race started. Race started is the delayed-race count.</p>'}
      ${earlyDecided ? `<p class="chart-note dim">Before 1,200 ms: THaLLE finished ${fmt(raceCalls(race.earlyThaillm))} turns. Together answered ${fmt(raceCalls(race.earlyTogether))} turns after THaLLE failed early.</p>` : ''}
      <h3>By mode</h3>
      ${modeRows.length ? table(
        ['Mode', 'Race started', 'THaLLE answered', 'Together answered', 'Together share', 'THaLLE avg', 'Together avg', 'Early THaLLE', 'Race THaLLE', 'Race Together'],
        modeRows.map((row) => [
          escapeHtml(modeLabel(row.mode)),
          fmt(row.started || 0),
          fmt(row.thaillm || 0),
          fmt(row.together || 0),
          share(row.together || 0, (row.thaillm || 0) + (row.together || 0)),
          row.thaillm ? fmtMs(row.thaillmAvgMs) : '—',
          row.together ? fmtMs(row.togetherAvgMs) : '—',
          fmt(row.earlyThaillm || 0),
          fmt(row.raceThaillm || 0),
          fmt(row.raceTogether || 0),
        ]),
      ) : '<p class="empty">No THaLLE vs Together race recorded in this range.</p>'}
      <h3>By day</h3>
      ${dailyRaceRows.length ? table(
        ['Day', 'Race started', 'THaLLE answered', 'Together answered', 'Together share', 'Race THaLLE', 'Race Together'],
        dailyRaceRows.map((row) => [
          escapeHtml(row.day),
          fmt(row.started || 0),
          fmt(row.thaillm || 0),
          fmt(row.together || 0),
          share(row.together || 0, (row.thaillm || 0) + (row.together || 0)),
          fmt(row.raceThaillm || 0),
          fmt(row.raceTogether || 0),
        ]),
      ) : '<p class="empty">No daily race counts in this range.</p>'}
    </section>`;
  const fallbackStat = (key) => hedge[key] || { calls: 0, errors: 0, totalMs: 0 };
  const togetherFallback = fallbackStat('hedge_fallback_together');
  const geminiFallback = fallbackStat('hedge_fallback_gemini');
  const fallbackStep = (name, stat) => {
    const calls = stat.calls || 0;
    const failed = stat.errors || 0;
    return [name, Math.max(0, calls - failed), failed, calls, stat.totalMs || 0];
  };
  const fallbackRows = [
    fallbackStep('Together', togetherFallback),
    fallbackStep('Gemini after Together failed', geminiFallback),
  ].filter((row) => row[3]);
  const schemaIssues = Object.entries(hedge).filter(([key]) => key.startsWith('hedge_schema_'));
  const reasonLabels = {
    hedge_reason_timeout: 'Timeout', hedge_reason_schema: 'Schema mismatch',
    hedge_both_failed: 'Both failed',
    hedge_schema_missing_required: 'Missing required field', hedge_schema_type: 'Wrong type',
    hedge_schema_enum: 'Invalid enum', hedge_schema_empty_text: 'Empty text',
    hedge_schema_null: 'Null value', hedge_schema_invalid_json: 'Invalid JSON',
  };
  const hedgeReasons = ['hedge_reason_timeout', 'hedge_reason_schema', 'hedge_both_failed']
    .filter((key) => hedge[key]?.calls).map((key) => [reasonLabels[key], fmt(hedge[key].calls)]);
  const schemaRows = schemaIssues.map(([key, value]) => [
    escapeHtml(reasonLabels[key] || key), fmt(value.calls),
  ]);
  const diagnosticRows = data.diagnostics || [];
  const label = (provider) => ({
    thaillm: 'ThaiLLM',
    together: 'Together',
    gemini: 'Gemini',
    groq: 'Groq',
  }[provider] || provider);
  const dateSeries = daily.map((item) => ({ day: item.day, value: item.calls || 0 }));
  return `
    <p class="chart-note dim">Production API · ${escapeHtml(data.from || '')} → ${escapeHtml(data.to || '')} · counts start from the usage tracking deploy. A failed primary call and its fallback are counted separately.</p>
    <div class="kpi-row">
      ${kpiCard('Provider calls', fmt(totals.calls), false, 'All tracked LLM generations')}
      ${kpiCard('Failed calls', fmt(totals.errors), false, 'Includes failed calls before fallback')}
      ${kpiCard('Average latency', fmtMs(totals.avgMs), false, 'Across provider calls')}
    </div>
    ${racePanel}
    <section class="panel"><h2>THaLLE fallback · Production</h2>
      <p class="chart-note dim">After THaLLE fails, Together answers first. Gemini runs only when Together fails. Counts start from this fallback update. Older race winners stay out of this table.</p>
      ${fallbackRows.length ? table(
        ['Step', 'Answered', 'Failed', 'Avg time'],
        fallbackRows.map(([name, answered, failed, calls, totalMs]) => [
          escapeHtml(name),
          fmt(answered),
          fmt(failed),
          calls ? fmtMs(Math.round(totalMs / calls)) : '—',
        ]),
      ) : '<p class="empty">No Together-then-Gemini fallback recorded yet.</p>'}
      ${hedgeReasons.length ? table(['Fallback reason', 'Count'], hedgeReasons.filter(([name]) => name !== 'Both failed').map(([name, count]) => [escapeHtml(name), count])) : ''}
    </section>
    <section class="panel"><h2>THaLLE schema issues</h2>
      <p class="chart-note dim">Categories recorded after the schema diagnostics update. No learner text is stored here.</p>
      ${schemaRows.length ? table(['Issue', 'Count'], schemaRows) : '<p class="empty">No detailed schema issues recorded yet.</p>'}
    </section>
    <section class="panel"><h2>THaLLE timeout A/B</h2>
      <p class="chart-note dim">Only requests exceeding 1,200 ms. Response time measures the fallback call. Total time includes the THaLLE wait.</p>
      ${timeoutRows.length ? table(
        ['Fallback', 'Calls', 'Errors', 'Avg response', 'Avg total'],
        timeoutRows.map((item) => [
          escapeHtml(label(item.provider)),
          fmt(item.calls),
          fmt(item.errors),
          fmtMs(item.avgResponseMs),
          fmtMs(item.avgTotalMs),
        ]),
      ) : '<p class="empty">No timeout fallback samples recorded yet.</p>'}
    </section>
    <section class="panel"><h2>LLM request diagnostics</h2>
      <p class="chart-note dim">Grouped by mode, provider and HTTP attempts. Prompt size counts serialized characters. Latency includes retries.</p>
      ${diagnosticRows.length ? table(
        ['Mode', 'Provider', 'Model', 'Calls', 'Retries', 'Avg prompt chars', 'Avg latency', 'Errors'],
        diagnosticRows.map((item) => [
          escapeHtml(item.mode),
          escapeHtml(label(item.provider)),
          escapeHtml(item.model || ''),
          fmt(item.calls),
          fmt(Math.max(0, item.attempts - 1)),
          fmt(item.avgPromptChars),
          fmtMs(item.avgLatencyMs),
          fmt(item.errors),
        ]),
      ) : '<p class="empty">No diagnostic samples recorded yet.</p>'}
    </section>
    <section class="panel"><h2>By provider</h2>
      ${rows.length ? table(
        ['Provider', 'Model', 'Calls', 'Errors', 'Average latency'],
        rows.map((item) => [
          escapeHtml(label(item.provider)),
          escapeHtml(item.model || ''),
          fmt(item.calls),
          fmt(item.errors),
          fmtMs(item.avgMs),
        ]),
      ) : '<p class="empty">No provider calls recorded in this date range yet.</p>'}
    </section>
    <section class="panel"><h2>Calls per day</h2>
      ${dateSeries.length ? `<div class="chart-wrap">${sparkline(dateSeries, '#7d3c98')}</div>` : '<p class="empty">Daily counts will appear after the first LLM call.</p>'}
    </section>
    ${daily.length ? `<section class="panel"><h2>Daily totals</h2>${table(
      ['Day', 'Calls', 'Errors'],
      daily.slice().reverse().map((item) => [escapeHtml(item.day), fmt(item.calls), fmt(item.errors)]),
    )}</section>` : ''}
  `;
}

async function renderSttWords() {
  let data;
  try {
    data = await apiGet('/admin/metrics/stt-words');
  } catch (err) {
    const message = String(err.message || err);
    if (message.includes('404')) {
      return '<section class="panel"><h2>STT words</h2><p class="empty">Need API deploy (admin/metrics/stt-words)</p></section>';
    }
    return `<section class="panel"><h2>STT words</h2><p class="empty">${escapeHtml(message)}</p></section>`;
  }
  const attempts = data.attempts || 0;
  const misses = data.misses || 0;
  const rate = attempts ? `${((misses / attempts) * 100).toFixed(1)}%` : '—';
  const heard = (forms) =>
    (forms || [])
      .map((f) => `${escapeHtml(f.heard)} ×${fmt(f.count)}`)
      .join(', ') || '—';
  return `
    <p class="chart-note dim">Expected word versus what speech-to-text heard. A miss is a take the app did not accept, including silence. Rows start when a new app build sends them.</p>
    <div class="kpi-row">
      ${kpiCard('Takes', fmt(attempts), false, `${fmt(misses)} misses`)}
      ${kpiCard('Miss rate', rate, false, 'Rejected or not heard')}
      ${kpiCard('Words with misses', fmt((data.words || []).length), false, 'Top 40 by miss count')}
    </div>
    <section class="panel"><h2>Most missed words</h2>
      <div class="table-wrap">${table(
        ['Expected', 'Misses', 'Takes', 'Miss rate', 'Users', 'Heard on misses'],
        (data.words || []).map((row) => [
          escapeHtml(row.expected || ''),
          fmt(row.misses),
          fmt(row.attempts),
          `${((row.missRate || 0) * 100).toFixed(1)}%`,
          fmt(row.users),
          heard(row.heard),
        ]),
      )}</div>
    </section>
    <div class="grid-2">
      <section class="panel"><h2>By activity</h2>
        <div class="table-wrap">${table(
          ['Activity', 'Misses', 'Takes'],
          (data.byActivity || []).map((row) => [
            escapeHtml(row.activity || ''),
            fmt(row.misses),
            fmt(row.attempts),
          ]),
        )}</div>
      </section>
      <section class="panel"><h2>By provider</h2>
        <div class="table-wrap">${table(
          ['Provider', 'Misses', 'Takes'],
          (data.byProvider || []).map((row) => [
            escapeHtml(row.provider || ''),
            fmt(row.misses),
            fmt(row.attempts),
          ]),
        )}</div>
      </section>
    </div>
  `;
}

/** Onboarding v2/v3 screens in order (GA `onboarding_v2_step_viewed` → `step`). */
const ONBOARDING_STEPS = [
  ['landing', 'Landing'],
  ['name', 'Name'],
  ['about_you', 'About you'],
  ['source', 'How did you find us'],
  ['mic', 'Mic permission'],
  ['path', 'Choose path'],
  ['placement', 'Placement chat (Teacher Bee)', 'placement'],
  ['placement_result', 'Placement result', 'placement'],
  ['notify3_placement', 'Notification ask (after placement)', 'placement'],
  ['ready', 'Ready'],
];

const ONBOARDING_BRANCHES = [
  ['Choose path', [['path_placement', 'Take the level test'], ['path_basics', 'Start from basics']]],
  ['About you', [['about_you_skipped', 'Skipped']]],
  [
    'Notification ask (v3)',
    [
      ['notify3_placement', 'Asked after placement'],
      ['notify3_intro', 'Asked after hello chat (basics)'],
      ['notify3_lesson', 'Asked after 1st lesson'],
      ['notify3_lesson_again', 'Asked again (later day)'],
      ['notify3_granted', 'Allowed'],
      ['notify3_denied', 'Denied (system prompt)'],
      ['notify3_later', 'Later'],
      ['notify3_time_morning', 'Time: morning'],
      ['notify3_time_noon', 'Time: noon'],
      ['notify3_time_evening', 'Time: evening'],
    ],
  ],
  [
    'Notification ask (v2, older app versions)',
    [
      ['notify', 'Asked (time picker first)'],
      ['notify_granted_morning', 'Allowed · morning'],
      ['notify_granted_noon', 'Allowed · noon'],
      ['notify_granted_evening', 'Allowed · evening'],
      ['notify_denied', 'Denied (system prompt)'],
      ['notify_later', 'Later'],
    ],
  ],
];

async function renderOnboardingFunnel() {
  let ga;
  let acq = null;
  try {
    [ga, acq] = await Promise.all([
      apiGet('/admin/metrics/onboarding-funnel'),
      apiGet('/admin/metrics/acquisition').catch(() => null),
    ]);
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>Onboarding funnel</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/onboarding-funnel)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  if (ga.missingDimensions?.length) {
    return `<section class="panel"><h2>Onboarding funnel</h2><p class="empty">Register the event param <code>step</code> as an <b>event-scoped custom dimension</b> in GA (Admin → Custom definitions). Data shows from the day it is registered.</p></section>`;
  }
  const users = Object.fromEntries((ga.steps || []).map((r) => [r.step, r.users]));
  const plat = {};
  for (const r of ga.byPlatform || []) {
    (plat[r.step] ??= {})[r.platform] = (plat[r.step]?.[r.platform] || 0) + r.users;
  }
  const top = ga.firstOpen?.users || users.landing || 0;
  const rows = [['first_open', 'App opened (first_open)'], ...ONBOARDING_STEPS];
  const valueOf = (key) => (key === 'first_open' ? top : users[key] || 0);
  const placementBase = users.path_placement || 0;
  let prev = null;
  const lines = rows.map(([key, label, branch]) => {
    const n = valueOf(key);
    // Placement steps only see learners who chose the level test.
    const base = branch === 'placement' ? placementBase : prev;
    const fromPrev = base ? Math.round((n / base) * 1000) / 10 : null;
    const drop = base != null ? Math.max(0, base - n) : null;
    if (!branch) prev = n; // branch steps do not move the main line
    return { key, label, n, fromPrev, drop, branch, pctTop: top ? Math.round((n / top) * 1000) / 10 : null };
  });
  const biggest = lines
    .filter((l) => l.drop != null && l.fromPrev != null && l.key !== 'first_open')
    .sort((a, b) => a.fromPrev - b.fromPrev)
    .slice(0, 3)
    .map((l) => l.key);
  const bar = (l) => {
    const w = top ? Math.min(100, Math.round((l.n / top) * 100)) : 0;
    const red = biggest.includes(l.key);
    return `<div class="funnel-step">
      <div>${l.branch ? '&nbsp;&nbsp;↳ ' : ''}${escapeHtml(l.label)}</div>
      <div class="funnel-track"><div class="funnel-fill" style="width:${w}%;${red ? 'background:#E5534B' : ''}"></div></div>
      <div><strong>${fmt(l.n)}</strong></div>
    </div>`;
  };
  const p = (v) => (v == null ? '<span class="dim">—</span>' : `${v}%`);
  const onboarded = acq?.funnel?.onboardingCompleted;
  const branchTable = ONBOARDING_BRANCHES.map(
    ([title, items]) => `<h3 style="margin-top:14px">${escapeHtml(title)}</h3>${table(
      ['Choice', 'Users', 'iOS', 'Android'],
      items.map(([key, label]) => [
        escapeHtml(label),
        fmt(users[key] || 0),
        fmt(plat[key]?.ios || 0),
        fmt(plat[key]?.android || 0),
      ]),
    )}`,
  ).join('');
  return `
    <section class="panel">
      <h2>Onboarding funnel</h2>
      <p class="chart-note dim">GA <code>${escapeHtml(ga.event)}</code> by <code>step</code>, users who reached each screen ${escapeHtml(ga.from)} → ${escapeHtml(ga.to)}. Red = the 3 steps that lose the biggest share. Placement steps (↳) count only learners who chose the level test (${fmt(placementBase)}). GA counts can differ a little from the database.</p>
      <div class="funnel">${lines.map(bar).join('')}</div>
      ${table(
        ['Step', 'Users', '% of opened', '% from previous', 'Lost', 'iOS', 'Android'],
        lines.map((l) => [
          `${l.branch ? '↳ ' : ''}${biggest.includes(l.key) ? `<b style="color:#C0392B">${escapeHtml(l.label)}</b>` : escapeHtml(l.label)}`,
          fmt(l.n),
          p(l.pctTop),
          p(l.fromPrev),
          l.drop == null ? '—' : fmt(l.drop),
          fmt(l.key === 'first_open' ? ga.firstOpen?.byPlatform?.ios || 0 : plat[l.key]?.ios || 0),
          fmt(l.key === 'first_open' ? ga.firstOpen?.byPlatform?.android || 0 : plat[l.key]?.android || 0),
        ]),
      )}
      ${
        onboarded != null
          ? `<p class="chart-note dim">Database: <b>${fmt(acq.funnel.signedUp)}</b> signed up · <b>${fmt(onboarded)}</b> finished onboarding · <b>${fmt(acq.funnel.firstLessonCompleted)}</b> finished a first lesson (header filters apply).</p>`
          : ''
      }
    </section>
    <section class="panel">
      <h2>Choices along the way</h2>
      ${branchTable}
    </section>`;
}

const MARKETING_CHANNELS = ['facebook', 'instagram', 'tiktok', 'google'];
const marketingMoney = (n) => n == null ? '—' : '฿' + Number(n).toLocaleString('en-US', { maximumFractionDigits: 2 });
const marketingRatio = (n) => n == null ? '—' : Number(n).toFixed(2) + '×';

async function renderMarketing() {
  const data = await apiSend('/admin/marketing/funnel', { search: { from: els.fromDate.value, to: els.toDate.value } });
  const rows = (data.rows || []).map((r) => `<tr>
    <td>${escapeHtml(r.channel)}</td><td>${marketingMoney(r.spend)}</td>
    <td>${r.installs == null ? '—' : fmt(r.installs)}</td><td>${marketingMoney(r.cpi)}</td>
    <td>${fmt(r.signups)}</td><td>${marketingMoney(r.costPerSignup)}</td>
    <td>${fmt(r.onboarded)}</td><td>${fmt(r.trained)}</td><td>${fmt(r.payers)}</td>
    <td>${marketingMoney(r.revenue)}</td><td>${marketingRatio(r.revenueToSpend)}</td>
  </tr>`).join('');
  const allRows = data.rows || [];
  const paidRows = allRows.filter(r => r.spend != null);
  const sum = (key) => allRows.reduce((n, r) => n + (r[key] ?? 0), 0);
  const spend = paidRows.length ? sum('spend') : null;
  const installs = paidRows.length && paidRows.every(r => r.installs != null)
    ? paidRows.reduce((n, r) => n + r.installs, 0) : null;
  const signups = sum('signups');
  const total = `<tr class="marketing-total" style="font-weight:700;border-top:2px solid var(--border,#ddd)">
    <td>Total</td><td>${marketingMoney(spend)}</td>
    <td>${installs == null ? '—' : fmt(installs)}</td><td>${marketingMoney(spend != null && installs > 0 ? spend / installs : null)}</td>
    <td>${fmt(signups)}</td><td>${marketingMoney(spend != null && signups > 0 ? spend / signups : null)}</td>
    <td>${fmt(sum('onboarded'))}</td><td>${fmt(sum('trained'))}</td><td>${fmt(sum('payers'))}</td>
    <td>${marketingMoney(sum('revenue'))}</td><td>${marketingRatio(spend > 0 ? sum('revenue') / spend : null)}</td>
  </tr>`;
  const entries = (data.spendRows || []).map((r) => `<tr><td>${escapeHtml(r.day)}</td><td>${escapeHtml(r.channel)}</td><td>${marketingMoney(r.spendSatang / 100)}</td><td>${r.installs == null ? '—' : fmt(r.installs)}</td></tr>`).join('');
  const spendChannels = data.facebookSpendAuto ? MARKETING_CHANNELS.filter((channel) => channel !== 'facebook') : MARKETING_CHANNELS;
  const facebookSpendNote = data.facebookSpendAuto
    ? ' Facebook spend is pulled from the ad account. Saving Facebook here updates installs only.'
    : '';
  return `<section class="panel">
    <h2>Marketing Funnel</h2>
    <p class="chart-note">UTC dates · Signups use the onboarding survey. Revenue is estimated store revenue from these users through the end date. Channel revenue / spend is indicative, not attributed paid ROAS.</p>
    <div class="table-scroll"><table class="data"><thead><tr><th>Channel</th><th>Spend</th><th>Installs</th><th>CPI</th><th>Signups</th><th>Cost/signup</th><th>Onboarded</th><th>Lesson</th><th>Payers</th><th>Revenue</th><th>Rev/spend</th></tr></thead><tbody>${rows}${total}</tbody></table></div>
  </section>
  <section class="panel"><h3>Daily ad spend</h3>
    <p class="chart-note">Enter platform totals by day and channel. Saving the same day and channel replaces the previous entry. Installs are optional and come from the ad platform.${facebookSpendNote}</p>
    <form id="marketing-spend-form" class="filters">
      <label>Day <input name="day" type="date" required value="${escapeHtml(els.toDate.value)}"></label>
      <label>Channel <select name="channel">${spendChannels.map(c => `<option value="${c}">${c}</option>`).join('')}${data.facebookSpendAuto ? '<option value="facebook">facebook installs</option>' : ''}</select></label>
      <label>Spend (THB) <input name="spend" type="number" min="0" max="10000000" step="0.01" required></label>
      <label>Installs <input name="installs" type="number" min="0" step="1"></label>
      <button class="btn primary" type="submit">Save spend</button><span id="marketing-save-status" role="status"></span>
    </form>
    <div class="table-scroll"><table class="data"><thead><tr><th>Day</th><th>Channel</th><th>Spend</th><th>Installs</th></tr></thead><tbody>${entries || '<tr><td colspan="4">No spend entered in this range.</td></tr>'}</tbody></table></div>
  </section>`;
}

els.page.addEventListener('submit', async (event) => {
  if (event.target.id !== 'marketing-spend-form') return;
  event.preventDefault();
  const form = event.target, fields = new FormData(form);
  const status = document.getElementById('marketing-save-status');
  const button = form.querySelector('button[type="submit"]');
  button.disabled = true;
  try {
    await apiSend('/admin/marketing/spend', { method: 'PUT', body: {
      day: fields.get('day'), channel: fields.get('channel'), spend: Number(fields.get('spend')),
      installs: fields.get('installs') === '' ? null : Number(fields.get('installs')),
    } });
    state.cache.clear();
    await loadPage();
  } catch (error) {
    status.textContent = 'Save failed: ' + error.message;
    button.disabled = false;
  }
});

async function renderAcquisition() {
  const data = await apiGet('/admin/metrics/acquisition');
  const f = data.funnel;
  const max = Math.max(f.signedUp, 1);
  const steps = [
    ['Signed up', f.signedUp],
    ['Onboarded', f.onboardingCompleted],
    ['First lesson', f.firstLessonCompleted],
    ['First mission', f.firstMissionCompleted],
  ];

  const hideUnknown = currentFilters().excludeUnsetSource;
  const allSources = data.sources || [];
  const allLevels = data.levels || [];
  const unknownSourceCount =
    allSources.find((s) => s.source === 'unknown')?.count ?? 0;
  const unknownLevelCount =
    allLevels.find((s) => s.level === 'unknown')?.count ?? 0;
  const sourceBars = allSources
    .filter((s) => !(hideUnknown && s.source === 'unknown'))
    .map((s) => ({ label: s.source, count: s.count }));
  const levelBars = allLevels
    .filter((s) => !(hideUnknown && s.level === 'unknown'))
    .map((s) => ({ label: s.level, count: s.count }));
  const sourceTotal = sourceBars.reduce((sum, s) => sum + s.count, 0);
  const levelTotal = levelBars.reduce((sum, s) => sum + s.count, 0);
  const cohortTotal = allSources.reduce((sum, s) => sum + s.count, 0);

  const sourceCols = sourceBars.map((s) => s.label);
  const view = state.acqView;
  const seg = `
    <div class="seg">
      <button type="button" class="seg-btn ${view === 'total' ? 'active' : ''}" data-acq-view="total">Total</button>
      <button type="button" class="seg-btn ${view === 'day' ? 'active' : ''}" data-acq-view="day">By day</button>
      <button type="button" class="seg-btn ${view === 'week' ? 'active' : ''}" data-acq-view="week">By week</button>
    </div>`;

  let sourceBody = '';
  if (view === 'day' || view === 'week') {
    const rows = view === 'day' ? data.sourcesByDay : data.sourcesByWeek;
    if (!rows) {
      sourceBody = `<p class="empty">Need API deploy for day/week breakdown</p>`;
    } else {
      sourceBody = sourcesTrendTable(rows, sourceCols, hideUnknown);
    }
  } else {
    sourceBody = barChart(sourceBars);
  }

  const sourceNote = `<p class="chart-note">Total in chart: <strong>${fmt(sourceTotal)}</strong>${
    hideUnknown && unknownSourceCount > 0
      ? ` · excluded unknown: <strong>${fmt(unknownSourceCount)}</strong>`
      : ''
  } · cohort: <strong>${fmt(cohortTotal)}</strong></p>
  <p class="chart-note dim">Bucketed by user createdAt (UTC). Source survey may come later.</p>`;

  const levelNote = `<p class="chart-note">Total in chart: <strong>${fmt(levelTotal)}</strong>${
    hideUnknown && unknownLevelCount > 0
      ? ` · excluded unknown: <strong>${fmt(unknownLevelCount)}</strong>`
      : ''
  }</p>`;

  const crossTable = sourceLevelMatrixTable(
    data.sourceLevelMatrix,
    data.levelKeys,
    hideUnknown,
  );

  const detailBars = (data.details || []).map((d) => ({
    label: DETAIL_LABELS[d.detail] || d.detail,
    count: d.count,
  }));
  const detailTotal = detailBars.reduce((sum, s) => sum + s.count, 0);
  const sourceDetailRows = (data.sourceDetail || [])
    .map((row) => {
      const parts = Object.entries(row.details || {})
        .sort((a, b) => b[1] - a[1])
        .map(
          ([k, n]) =>
            `${escapeHtml(DETAIL_LABELS[k] || k)} ${fmt(n)}`,
        )
        .join(' · ');
      return `<tr><td>${escapeHtml(SOURCE_LABELS[row.source] || row.source)}</td><td>${fmt(row.total)}</td><td>${parts || '—'}</td></tr>`;
    })
    .join('');

  const avatarBars = (data.avatars || []).map((a) => ({
    label: avatarLabel(a.avatar),
    count: a.count,
  }));
  const avatarTotal = avatarBars.reduce((sum, s) => sum + s.count, 0);
  const avatarNote = data.avatars
    ? `<p class="chart-note">Total: <strong>${fmt(avatarTotal)}</strong> · นับตามตัวละครที่ user เลือกจริง (ยังไม่เลือก = unset)</p>`
    : '';

  const onboardedTotal = (data.onboardedByDay || []).reduce(
    (sum, d) => sum + (d.value || 0),
    0,
  );

  return `
    <section class="panel">
      <h2>New onboarded</h2>
      <p class="chart-note dim">${
        data.onboardedByDay
          ? `คนที่ onboard เสร็จ ต่อวัน (UTC) · นับวันที่สร้างบัญชี · รวม <strong>${fmt(onboardedTotal)}</strong>`
          : 'Need API deploy'
      }</p>
      <div class="chart-wrap">${
        data.onboardedByDay
          ? sparkline(
              data.onboardedByDay.map((d) => ({
                day: d.day,
                value: d.value,
              })),
              '#2f6f4e',
            )
          : '<p class="empty">Need API deploy</p>'
      }</div>
    </section>
    <div class="grid-2">
      <section class="panel">
        <div class="panel-head">
          <h2>Acquisition sources</h2>
          ${seg}
        </div>
        ${sourceNote}
        ${sourceBody}
      </section>
      <section class="panel">
        <h2>Self-reported level</h2>
        ${levelNote}
        ${barChart(levelBars)}
      </section>
    </div>
    <section class="panel">
      <h2>Source × platform</h2>
      <p class="chart-note dim">iOS / Android จาก header ตอนเปิดแอปล่าสุด ถ้ายังไม่มี ใช้ FCM token ล่าสุดแบบหน้า Overview คนที่ไม่มีทั้งคู่เป็น Unknown</p>
      ${
        allSources.some((s) => s.platforms)
          ? sourcePlatformTable(allSources, hideUnknown)
          : '<p class="empty">Need API deploy</p>'
      }
    </section>
    <section class="panel">
      <h2>Source × detail × platform</h2>
      <p class="chart-note dim">แยก Ad / Organic ตาม iOS / Android · เป็นคำตอบที่ผู้ใช้เลือกเอง ไม่ใช่ยอดจาก Meta · Not answered = เลือก source แล้วแต่ไม่ได้ตอบข้อย่อย</p>
      ${sourceDetailPlatformTable(data.sourceDetailPlatforms)}
    </section>
    <div class="grid-2">
      <section class="panel">
        <h2>Social detail</h2>
        <p class="chart-note dim">Follow-up for Facebook / TikTok / Instagram / Threads · รวม <strong>${fmt(detailTotal)}</strong></p>
        ${
          detailBars.length
            ? barChart(detailBars)
            : '<p class="empty">No social detail yet</p>'
        }
      </section>
      <section class="panel">
        <h2>Source × detail</h2>
        ${
          sourceDetailRows
            ? `<div class="table-wrap"><table class="data"><thead><tr><th>Source</th><th>Total</th><th>Breakdown</th></tr></thead><tbody>${sourceDetailRows}</tbody></table></div>`
            : '<p class="empty">No social detail yet</p>'
        }
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Source × level</h2>
        <p class="chart-note dim">แต่ละช่อง = คนจาก source นั้นที่เลือกระดับนั้น (cohort ในช่วงที่เลือก)</p>
        ${crossTable}
      </section>
      <section class="panel">
        <h2>Selected avatar</h2>
        ${avatarNote}
        ${
          data.avatars
            ? barChart(avatarBars)
            : '<p class="empty">Need API deploy for avatar mix</p>'
        }
      </section>
    </div>
    <section class="panel">
      <h2>Activation funnel (new cohort in range)</h2>
      <div class="funnel">
        ${steps
          .map(([label, value]) => {
            const pct = Math.round((value / max) * 100);
            return `<div class="funnel-step">
              <div>${label}</div>
              <div class="funnel-track"><div class="funnel-fill" style="width:${pct}%"></div></div>
              <div><strong>${fmt(value)}</strong></div>
            </div>`;
          })
          .join('')}
      </div>
    </section>
  `;
}

const SURVEY_GENDER_LABELS = {
  female: 'Female',
  male: 'Male',
  prefer_not_say: 'Prefer not to say',
  unknown: 'Unknown',
};

const SURVEY_AGE_LABELS = {
  under_18: 'Under 18',
  '18_24': '18–24',
  '25_34': '25–34',
  '35_44': '35–44',
  '45_plus': '45+',
  unknown: 'Unknown',
};

function surveyGenderLabel(id) {
  return SURVEY_GENDER_LABELS[id] || id;
}

function surveyAgeLabel(id) {
  return SURVEY_AGE_LABELS[id] || id;
}

async function renderSurvey() {
  const data = await apiGet('/admin/metrics/survey');
  const t = data.totals || {};
  const genderBars = (data.genders || []).map((g) => ({
    label: surveyGenderLabel(g.gender),
    count: g.count,
  }));
  const ageBars = (data.ages || []).map((a) => ({
    label: surveyAgeLabel(a.ageRange),
    count: a.count,
  }));
  const genderTotal = genderBars.reduce((sum, s) => sum + s.count, 0);
  const ageTotal = ageBars.reduce((sum, s) => sum + s.count, 0);

  const matrix = data.genderAgeMatrix || [];
  const ageKeys = data.ageKeys || [];
  const crossTable = genderAgeMatrixTable(matrix, ageKeys);

  return `
    <div class="kpi-row">
      ${kpiCard('Signed up', fmt(t.signedUp), null, 'new users in range')}
      ${kpiCard('Onboarded', fmt(t.onboardingCompleted), null, 'completed onboarding')}
      ${kpiCard('Answered', fmt(t.answered), null, 'picked gender or age')}
      ${kpiCard('Unset', fmt(t.unset), null, 'no survey yet')}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Gender</h2>
        <p class="chart-note">Total: <strong>${fmt(genderTotal)}</strong></p>
        ${barChart(genderBars)}
      </section>
      <section class="panel">
        <h2>Age range</h2>
        <p class="chart-note">Total: <strong>${fmt(ageTotal)}</strong></p>
        ${barChart(ageBars)}
      </section>
    </div>
    <section class="panel">
      <h2>Gender × age</h2>
      <p class="chart-note dim">แต่ละช่อง = คนใน cohort ที่เลือกเพศนั้นและช่วงอายุดังกล่าว</p>
      ${crossTable}
    </section>
  `;
}

const PLACEMENT_PROMPTS = {
  Q01: 'Where are you from?',
  Q02: 'Tell me about one person in your family or a friend.',
  Q03: 'My bag is blue. Is this my bag?',
  Q04: "What's inside the bag?",
  Q05: 'Tell me what you can see in this picture.',
  Q06: 'Look at the table. How many apples are there?',
  Q07: "This is May's morning. Tell me about it.",
  Q08: 'What is Max doing now?',
  Q09: 'You want this red shirt. Ask me the price.',
  Q10: 'I need to get to that door. Which way do I go?',
  Q11: "We're going to Old Town. What time is the next bus?",
  Q12: 'You ordered tea, but I brought you coffee. What would you say to me?',
  Q13: 'What did you do last weekend?',
  Q14: 'What are you going to do this weekend?',
  Q15: 'Invite me to do something with you this weekend.',
  Q16: "Tell me what's happening in this picture.",
  Q17: 'Would you prefer the beach or the mountains? Why?',
  Q18: "Our bus is late, and we're getting hungry. What should we do?",
  Q19: 'The bus costs twenty baht. The taxi costs one hundred baht. Tell me which is cheaper.',
  Q20: 'It might rain this afternoon. What will you do if it rains?',
  Q21: 'Tell me about a day you remember well.',
  Q22: 'Tell me about a time a plan changed and how you handled it.',
  Q23: 'Is it better to plan a day out or decide as you go? Explain your opinion.',
  Q24: "You booked a quiet hotel room, but it's very noisy. Explain the problem and ask for a solution.",
  Q25: 'You want a quiet day, but your friend wants lots of activities. How could you plan a day you both enjoy?',
};

const PLACEMENT_STOP_LABELS = {
  completed: 'Completed',
  early_zero_streak: 'Early exit · zeros',
  band_not_confirmed: 'Band not confirmed',
  skipped: 'Skipped',
};

const PLACEMENT_ENTRY_LABELS = {
  onboarding: 'Onboarding',
  profile_settings: 'Profile settings',
  growth: 'Growth',
  debug: 'Debug',
};

function rankedBars(rows, labels = {}) {
  return barChart(
    (rows || []).map((row) => ({
      label: labels[row.key] || row.key,
      count: row.count,
    })),
  );
}

async function renderPlacement() {
  const data = await apiGet('/admin/metrics/placement');
  const t = data.totals || {};
  const gates = data.gates || {};
  const questions = data.questions || [];
  const recent = data.recent || [];
  const questionRows = questions.map((q) => [
    q.questionId,
    escapeHtml(PLACEMENT_PROMPTS[q.questionId] || ''),
    fmt(q.asked),
    fmt(q.score2),
    fmt(q.score1),
    fmt(q.score0),
    fmt(q.skip),
    fmt(q.uneval),
    q.avgScore == null ? '—' : q.avgScore,
  ]);
  const recentRows = recent.map((row) => [
    `<div><strong>${escapeHtml(row.displayName || 'Guest')}</strong><div class="cell-id">${escapeHtml(row.userId)}</div></div>`,
    escapeHtml(row.publicResult || '—'),
    escapeHtml(PLACEMENT_STOP_LABELS[row.stopReason] || row.stopReason || '—'),
    escapeHtml(PLACEMENT_ENTRY_LABELS[row.entrySource] || row.entrySource || '—'),
    escapeHtml(row.startNode || '—'),
    `${fmt(row.scoreSum)} / ${fmt(row.asked)}`,
    escapeHtml(fmtDateTime(row.at)),
    `<button type="button" class="btn ghost" data-reset-placement="${escapeHtml(row.userId)}">ปลดล็อก</button>`,
  ]);

  return `
    <p class="chart-note dim">ผู้ใช้ที่ทำ Level Test ในช่วงวันที่ที่เลือก (ดูจาก lastPlacementTestAt). เก่าที่ยังไม่มี stamp ใช้วันสมัครแทนถ้ามีผลใน JSON.</p>
    <div class="kpi-row">
      ${kpiCard('In range', fmt(t.inRange), null, 'มี stamp หรือผลในช่วงนี้')}
      ${kpiCard('Completed', fmt(t.completed), null, 'มี placementResult')}
      ${kpiCard('Started only', fmt(t.startedOnly), null, 'เริ่มแล้วยังไม่มีผล')}
      ${kpiCard('No band', fmt(t.inconclusive), null, 'มีผลแต่ไม่มี publicResult')}
    </div>
    <section class="panel">
      <h2>Channel × level</h2>
      <p class="chart-note dim">คนที่ทำ Level Test จบในช่วงนี้ แยกตามช่องทางที่ตอบตอนสมัคร Instagram กับ Threads แยกกัน คนที่ไม่ได้ตอบช่องทางอยู่แถว (none)</p>
      ${placementSourceTable(data.sourceByBand)}
    </section>
    <section class="panel">
      <div class="panel-head">
        <h2>Platform × source detail × level</h2>
        ${placementPlatformSeg(state.placementPlatform)}
      </div>
      <p class="chart-note dim">คนที่ทำ Level Test จบในช่วงนี้ แยกตามแพลตฟอร์ม ช่องทาง และคำตอบย่อยตอนสมัคร ใช้เลือกกลุ่มเป้าหมาย โดยเฉพาะ iOS · iOS / Android จาก header ตอนเปิดแอปล่าสุด ถ้ายังไม่มี ใช้ FCM token ล่าสุด · Not answered = เลือกช่องทางแล้วแต่ไม่ได้ตอบข้อย่อย</p>
      ${placementPlatformDetailTable(data.platformDetailByBand, state.placementPlatform)}
    </section>
    <div class="grid-2">
      <section class="panel">
        <h2>Public band</h2>
        ${rankedBars(data.publicResults)}
      </section>
      <section class="panel">
        <h2>Entry source</h2>
        ${rankedBars(data.entrySources, PLACEMENT_ENTRY_LABELS)}
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Stop reason</h2>
        ${rankedBars(data.stopReasons, PLACEMENT_STOP_LABELS)}
      </section>
      <section class="panel">
        <h2>Gates passed</h2>
        ${barChart([
          { label: 'Entry', count: gates.entry || 0 },
          { label: 'A1', count: gates.a1 || 0 },
          { label: 'A1+', count: gates.a1Plus || 0 },
          { label: 'A2', count: gates.a2 || 0 },
          { label: 'A2+', count: gates.a2Plus || 0 },
          { label: 'B1', count: gates.b1 || 0 },
        ])}
      </section>
    </div>
    <section class="panel">
      <h2>Questions</h2>
      <p class="chart-note dim">2 = ผ่าน · 1 = บางส่วน · 0 = ไม่ผ่าน · skip / uneval ไม่นับเข้า avg</p>
      ${table(
        ['Q', 'Prompt', 'Asked', '2', '1', '0', 'Skip', 'Uneval', 'Avg'],
        questionRows,
      )}
    </section>
    <section class="panel">
      <h2>Recent 40</h2>
      ${table(
        ['User', 'Band', 'Stop', 'Source', 'Start node', 'Score', 'When', ''],
        recentRows,
      )}
    </section>
  `;
}

const PLACEMENT_PLATFORM_LABELS = {
  ios: 'iOS',
  android: 'Android',
  unknown: 'Unknown',
};

function placementPlatformSeg(view) {
  const current = ['all', 'ios', 'android', 'unknown'].includes(view)
    ? view
    : 'ios';
  return `<div class="seg">
    ${[
      ['ios', 'iOS'],
      ['android', 'Android'],
      ['unknown', 'Unknown'],
      ['all', 'All'],
    ]
      .map(
        ([key, label]) =>
          `<button type="button" class="seg-btn ${current === key ? 'active' : ''}" data-placement-platform="${key}">${label}</button>`,
      )
      .join('')}
  </div>`;
}

function placementDetailLabel(detail) {
  if (!detail || detail === 'none') return 'Not answered';
  return DETAIL_LABELS[detail] || detail;
}

function placementPlatformDetailTable(mix, platformView) {
  if (!mix) return '<p class="empty">Need API deploy</p>';
  const cols = mix.bands || [];
  const view = ['all', 'ios', 'android', 'unknown'].includes(platformView)
    ? platformView
    : 'ios';
  const rows = (mix.rows || []).filter(
    (row) => view === 'all' || row.platform === view,
  );
  if (!rows.length || !cols.length) {
    return '<p class="empty">No completed tests in this range</p>';
  }
  const body = rows
    .map((row) => {
      const cells = cols
        .map((band) => {
          const n = row.bands?.[band] ?? 0;
          const pct =
            row.total > 0 ? Math.round((n / row.total) * 1000) / 10 : 0;
          return `<td title="${pct}% of this row">${fmt(n)}</td>`;
        })
        .join('');
      return `<tr>
        <td>${escapeHtml(PLACEMENT_PLATFORM_LABELS[row.platform] || row.platform || 'Unknown')}</td>
        <td><strong>${escapeHtml(SOURCE_LABELS[row.source] || row.source)}</strong></td>
        <td>${escapeHtml(placementDetailLabel(row.detail))}</td>
        ${cells}
        <td><strong>${fmt(row.total)}</strong></td>
      </tr>`;
    })
    .join('');
  const totals = cols.map((band) =>
    rows.reduce((sum, row) => sum + (row.bands?.[band] ?? 0), 0),
  );
  const grand = rows.reduce((sum, row) => sum + (row.total || 0), 0);
  return `<div class="table-scroll"><table class="data">
    <thead><tr><th>Platform</th><th>Source</th><th>Detail</th>${cols
      .map((band) => `<th>${escapeHtml(band)}</th>`)
      .join('')}<th>Total</th></tr></thead>
    <tbody>${body}<tr class="total-row"><td colspan="3"><strong>Total</strong></td>${totals
      .map((n) => `<td><strong>${fmt(n)}</strong></td>`)
      .join('')}<td><strong>${fmt(grand)}</strong></td></tr></tbody>
  </table></div>`;
}

function placementSourceTable(mix) {
  const rows = mix?.rows || [];
  const cols = mix?.bands || [];
  if (!rows.length || !cols.length) return '<p class="empty">No completed tests in this range</p>';
  const body = rows
    .map((row) => {
      const cells = cols
        .map((band) => `<td>${fmt(row.bands?.[band] ?? 0)}</td>`)
        .join('');
      const label = SOURCE_LABELS[row.source] || row.source;
      return `<tr><td><strong>${escapeHtml(label)}</strong></td>${cells}<td><strong>${fmt(row.total)}</strong></td></tr>`;
    })
    .join('');
  const totals = cols.map((band) =>
    rows.reduce((sum, row) => sum + (row.bands?.[band] ?? 0), 0),
  );
  const grand = rows.reduce((sum, row) => sum + (row.total || 0), 0);
  return `<div class="table-scroll"><table class="data">
    <thead><tr><th>Channel</th>${cols.map((band) => `<th>${escapeHtml(band)}</th>`).join('')}<th>Total</th></tr></thead>
    <tbody>${body}<tr class="total-row"><td><strong>Total</strong></td>${totals
      .map((n) => `<td><strong>${fmt(n)}</strong></td>`)
      .join('')}<td><strong>${fmt(grand)}</strong></td></tr></tbody>
  </table></div>`;
}

function genderAgeMatrixTable(matrix, ageKeys) {
  if (!matrix) {
    return '<p class="empty">Need API deploy for gender × age</p>';
  }
  const rows = matrix || [];
  const cols = ageKeys || [];
  if (!rows.length || !cols.length) return '<p class="empty">No data</p>';

  const body = rows
    .map((r) => {
      const cells = cols.map((age) => {
        const n = r.ages?.[age] ?? 0;
        const pct = r.total > 0 ? Math.round((n / r.total) * 1000) / 10 : 0;
        return `<td title="${pct}% of ${surveyGenderLabel(r.gender)}">${fmt(n)}</td>`;
      });
      return `<tr><td><strong>${surveyGenderLabel(r.gender)}</strong></td>${cells.join(
        '',
      )}<td><strong>${fmt(r.total)}</strong></td></tr>`;
    })
    .join('');

  const colTotals = cols.map((age) =>
    rows.reduce((s, r) => s + (r.ages?.[age] ?? 0), 0),
  );
  const grand = rows.reduce((s, r) => s + (r.total || 0), 0);
  const footer = `<tr class="total-row"><td><strong>Total</strong></td>${colTotals
    .map((n) => `<td><strong>${fmt(n)}</strong></td>`)
    .join('')}<td><strong>${fmt(grand)}</strong></td></tr>`;

  return `<div class="table-wrap"><table class="data-table">
    <thead><tr><th>Gender</th>${cols
      .map((age) => `<th>${surveyAgeLabel(age)}</th>`)
      .join('')}<th>Total</th></tr></thead>
    <tbody>${body}</tbody>
    <tfoot>${footer}</tfoot>
  </table></div>`;
}

const AVATAR_LABELS = {
  bogy: 'Bogy',
  nana: 'Nana',
  kenji: 'Kenji',
  sky: 'Sky',
  ray: 'Ray',
  linda: 'Linda',
  captain_banana: 'Captain Banana',
  frog_chick: 'Frog Chick (Live Talk)',
  unset: 'ยังไม่เลือก',
};

function avatarLabel(id) {
  return AVATAR_LABELS[id] || id;
}

function sourceLevelMatrixTable(matrix, levelKeys, hideUnknown) {
  if (!matrix) {
    return '<p class="empty">Need API deploy for source × level</p>';
  }
  const rows = (matrix || []).filter(
    (r) => !(hideUnknown && r.source === 'unknown'),
  );
  const cols = (levelKeys || []).filter(
    (l) => !(hideUnknown && l === 'unknown'),
  );
  if (!rows.length || !cols.length) return '<p class="empty">No data</p>';

  const body = rows
    .map((r) => {
      const cells = cols.map((l) => {
        const n = r.levels?.[l] ?? 0;
        const pct =
          r.total > 0 ? Math.round((n / r.total) * 1000) / 10 : 0;
        return `<td title="${pct}% of ${r.source}">${fmt(n)}</td>`;
      });
      return `<tr><td><strong>${r.source}</strong></td>${cells.join(
        '',
      )}<td><strong>${fmt(r.total)}</strong></td></tr>`;
    })
    .join('');

  const colTotals = cols.map((l) =>
    rows.reduce((s, r) => s + (r.levels?.[l] ?? 0), 0),
  );
  const grand = rows.reduce((s, r) => s + (r.total || 0), 0);
  const footer = `<tr class="total-row"><td><strong>Total</strong></td>${colTotals
    .map((n) => `<td><strong>${fmt(n)}</strong></td>`)
    .join('')}<td><strong>${fmt(grand)}</strong></td></tr>`;

  return `<div class="table-scroll"><table class="data">
    <thead><tr><th>Source</th>${cols
      .map((l) => `<th>${l}</th>`)
      .join('')}<th>Total</th></tr></thead>
    <tbody>${body}${footer}</tbody>
  </table></div>`;
}

function sourcePlatformTable(sources, hideUnknown) {
  const rows = (sources || []).filter(
    (s) => !(hideUnknown && s.source === 'unknown'),
  );
  const extra = ['web', 'other'].filter((key) =>
    rows.some((s) => (s.platforms?.[key] || 0) > 0),
  );
  const keys = ['ios', 'android', ...extra, 'unknown'];
  const labels = {
    ios: 'iOS',
    android: 'Android',
    web: 'Web',
    other: 'Other',
    unknown: 'Unknown',
  };
  const totals = Object.fromEntries(keys.map((key) => [key, 0]));
  let grand = 0;
  const body = rows.map((s) => {
    grand += s.count || 0;
    return [
      escapeHtml(SOURCE_LABELS[s.source] || s.source || 'Unknown'),
      ...keys.map((key) => {
        const n = s.platforms?.[key] || 0;
        totals[key] += n;
        return fmt(n);
      }),
      `<strong>${fmt(s.count)}</strong>`,
    ];
  });
  body.push([
    '<strong>Total</strong>',
    ...keys.map((key) => `<strong>${fmt(totals[key])}</strong>`),
    `<strong>${fmt(grand)}</strong>`,
  ]);
  return `<div class="table-wrap">${table(
    ['Source', ...keys.map((key) => labels[key]), 'Total'],
    body,
  )}</div>`;
}

function sourceDetailPlatformTable(rows) {
  if (!Array.isArray(rows)) return '<p class="empty">Need API deploy</p>';
  if (!rows.length) return '<p class="empty">No social detail yet</p>';
  return `<div class="table-wrap">${table(
    ['Source', 'Detail', 'iOS', 'Android', 'Unknown', 'Total'],
    rows.map((r) => [
      escapeHtml(SOURCE_LABELS[r.source] || r.source),
      escapeHtml(
        r.detail === 'none' ? 'Not answered' : DETAIL_LABELS[r.detail] || r.detail,
      ),
      fmt(r.platforms?.ios || 0),
      fmt(r.platforms?.android || 0),
      fmt(r.platforms?.unknown || 0),
      `<strong>${fmt(r.total)}</strong>`,
    ]),
  )}</div>`;
}

function sourcesTrendTable(rows, sourceCols, hideUnknown) {
  const cols = sourceCols.length
    ? sourceCols
    : [
        ...new Set(
          rows.flatMap((r) =>
            Object.keys(r.sources || {}).filter(
              (s) => !(hideUnknown && s === 'unknown'),
            ),
          ),
        ),
      ];
  if (!rows.length) return '<p class="empty">No data</p>';
  const body = rows
    .map((r) => {
      const cells = cols.map((c) => fmt(r.sources?.[c] ?? 0));
      let total = 0;
      for (const c of cols) total += r.sources?.[c] ?? 0;
      return `<tr><td>${r.period}</td>${cells
        .map((c) => `<td>${c}</td>`)
        .join('')}<td><strong>${fmt(total)}</strong></td></tr>`;
    })
    .join('');
  return `<div class="table-scroll"><table class="data">
    <thead><tr><th>${rows[0]?.period?.length === 10 ? 'Day' : 'Week start'}</th>${cols
      .map((c) => `<th>${c}</th>`)
      .join('')}<th>Total</th></tr></thead>
    <tbody>${body}</tbody>
  </table></div>`;
}

const VIDEO_MODES = [
  ['all', 'All'],
  ['watch', 'Watch'],
  ['dictation', 'Dictation'],
  ['shadowing', 'Shadowing'],
];

/** Videos: which clips get played most, per mode — plays, players, played to the end. */
async function renderVideos() {
  let data;
  try {
    data = await apiGet('/admin/clips/top');
  } catch (err) {
    return `<section class="panel"><h2>Videos</h2><p class="empty">Couldn’t load — needs the API deploy with /admin/clips/top (${escapeHtml(err.message || err)})</p></section>`;
  }
  let dailyData = null;
  try {
    dailyData = await apiGet('/admin/clips/daily');
  } catch (_) {
    dailyData = null;
  }
  const mode = VIDEO_MODES.some(([id]) => id === state.videosMode)
    ? state.videosMode
    : 'all';
  const clips = data.clips || [];
  const daily = dailyData?.daily || [];
  const dayValue = (d, key) => {
    if (mode === 'all') return d[key] || 0;
    return d.byMode?.[mode]?.[key] || 0;
  };
  const dailyPlays = daily.map((d) => ({ day: d.day, value: dayValue(d, 'plays') }));
  const dailyDone = daily.map((d) => ({ day: d.day, value: dayValue(d, 'completed') }));
  const dailyPlayers = daily.map((d) => ({
    day: d.day,
    value: mode === 'all' ? d.players || 0 : d.byMode?.[mode]?.players || 0,
  }));
  const modeTrend = (m, color) =>
    sparkline(
      daily.map((d) => ({ day: d.day, value: d.byMode?.[m]?.plays || 0 })),
      color,
    );
  const statOf = (c) =>
    mode === 'all'
      ? {
          plays: c.totalPlays || 0,
          completed: c.totalCompleted || 0,
          players: null,
        }
      : c.byMode?.[mode] || { plays: 0, players: 0, completed: 0 };
  const rows = clips
    .map((c) => ({ c, s: statOf(c) }))
    .filter((r) => r.s.plays > 0)
    .sort((a, b) => b.s.plays - a.s.plays);
  const sum = (k) => rows.reduce((a, r) => a + (r.s[k] || 0), 0);
  const plays = sum('plays');
  const completed = sum('completed');
  const pct = (done, all) => (all > 0 ? `${Math.round((done * 100) / all)}%` : '—');
  const seg = `<div class="seg">${VIDEO_MODES.map(
    ([id, label]) =>
      `<button type="button" class="seg-btn ${mode === id ? 'active' : ''}" data-videos-mode="${id}">${label}</button>`,
  ).join('')}</div>`;
  const byModeCell = (c, m) => {
    const s = c.byMode?.[m] || { plays: 0, completed: 0 };
    return s.plays ? `${fmt(s.plays)} <span class="dim">/ ${fmt(s.completed)} ✓</span>` : '<span class="dim">—</span>';
  };
  const headers =
    mode === 'all'
      ? ['#', 'Clip', 'Level', 'Plays', 'Finished', 'Finish %', 'Watch', 'Dictation', 'Shadowing']
      : ['#', 'Clip', 'Level', 'Plays', 'Players', 'Finished', 'Finish %'];
  const body = rows.map(({ c, s }, i) => {
    const title = `${escapeHtml(c.title)}${c.titleTh ? `<br><span class="dim">${escapeHtml(c.titleTh)}</span>` : ''}${c.status !== 'published' ? ' <span class="dim">(draft)</span>' : ''}`;
    return mode === 'all'
      ? [
          i + 1,
          title,
          escapeHtml(c.level),
          fmt(s.plays),
          fmt(s.completed),
          pct(s.completed, s.plays),
          byModeCell(c, 'watch'),
          byModeCell(c, 'dictation'),
          byModeCell(c, 'shadowing'),
        ]
      : [
          i + 1,
          title,
          escapeHtml(c.level),
          fmt(s.plays),
          fmt(s.players),
          fmt(s.completed),
          pct(s.completed, s.plays),
        ];
  });
  const trendNote = dailyData
    ? `<p class="chart-note dim">Bangkok days in the selected range. Plays = mode opened on a clip page. Finished = Watch past the last line · Dictation / Shadowing reached the summary. Players = unique users that day${mode === 'all' ? '' : ' in this mode'}.</p>`
    : `<p class="empty">Daily trend needs API deploy with <code>/admin/clips/daily</code>.</p>`;
  const trendCharts = dailyData
    ? `<div class="grid-2">
        <section class="panel">
          <h2>Daily plays · ${VIDEO_MODES.find(([id]) => id === mode)[1]}</h2>
          ${sparkline(dailyPlays)}
        </section>
        <section class="panel">
          <h2>Daily finished</h2>
          ${sparkline(dailyDone, '#3ddc84')}
        </section>
      </div>
      <div class="grid-2">
        <section class="panel">
          <h2>Daily players</h2>
          ${sparkline(dailyPlayers, '#91CBFA')}
        </section>
        <section class="panel">
          <h2>Daily plays by mode</h2>
          ${mode === 'all'
            ? `<div class="stack" style="gap:12px">
                <div><span class="dim">Watch</span>${modeTrend('watch', '#d4a017')}</div>
                <div><span class="dim">Dictation</span>${modeTrend('dictation', '#91CBFA')}</div>
                <div><span class="dim">Shadowing</span>${modeTrend('shadowing', '#3ddc84')}</div>
              </div>`
            : sparkline(dailyPlays)}
        </section>
      </div>`
    : '';
  return `
    ${seg}
    <div class="kpi-row">
      ${kpiCard('Clips played', fmt(rows.length), null)}
      ${kpiCard('Plays', fmt(plays), null)}
      ${kpiCard('Played to the end', fmt(completed), null, pct(completed, plays))}
    </div>
    ${trendNote}
    ${trendCharts}
    <section class="panel">
      <h2>Most played clips · ${VIDEO_MODES.find(([id]) => id === mode)[1]}</h2>
      <p class="chart-note dim">Plays = mode opened on a clip page (one per visit; locked practice counts once unlocked). Finished = Watch played past the last line · Dictation / Shadowing reached the summary. Data starts from the API deploy with ClipSession.</p>
      ${table(headers, body)}
    </section>
  `;
}

async function renderRetention() {
  const data = await apiGet('/admin/metrics/content');
  const r = data.retention || {};
  // Videos: sessions per mode (separate endpoint; empty until the API is deployed).
  let videoRows = [];
  try {
    const v = await apiGet('/admin/clips/session-mix');
    videoRows = (v.rows || []).map((row) => ({ ...row, source: 'clip_session' }));
  } catch (_) {
    videoRows = [];
  }
  // Pronunciation nodes are lesson (training) sessions: split them out
  // (separate endpoint; the plain list stays until the API is deployed).
  let extraRows = [];
  try {
    const x = await apiGet('/admin/metrics/session-mix-extra');
    extraRows = x.rows || [];
  } catch (_) {
    extraRows = [];
  }
  const extraTypes = new Set(extraRows.map((row) => row.sessionType));
  // Tap Mode vs speaking (separate endpoint; hidden until the API is deployed).
  let answerModes = null;
  try {
    answerModes = await apiGet('/admin/metrics/answer-modes');
  } catch (_) {
    answerModes = null;
  }
  const mix = [
    ...(r.sessionMix || []).filter((row) => !extraTypes.has(row.sessionType)),
    ...extraRows,
    ...videoRows,
  ].sort((a, b) => (b.count || 0) - (a.count || 0));
  return `
    <div class="kpi-row">
      ${kpiCard('Active learners (7d)', fmt(r.activeLearners7d), null)}
      ${kpiCard('Daily Speak touched', fmt(r.dailySpeakTouchedUsers), null)}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Current streak</h2>
        <p class="chart-note dim">Users with streakDays &gt; 0 right now</p>
        ${barChart(
          (r.streakBuckets || []).map((b) => ({
            label: b.label,
            count: b.current,
          })),
        )}
      </section>
      <section class="panel">
        <h2>Longest streak (all-time)</h2>
        <p class="chart-note dim">Includes users whose streak later broke (bucket 14–29 covers 20)</p>
        ${barChart(
          (r.streakBuckets || []).map((b) => ({
            label: b.label,
            count: b.longest,
          })),
        )}
      </section>
    </div>
    <section class="panel">
      <h2>Session volume by type</h2>
      <p class="chart-note dim">Lessons/missions/free talk = UserSession. Daily Speak = reward claims. Say It / Explain It = banana starts. Emoji Speak / Word Cards / Listen Up = play pings (free hub or path replay included; older Listen Up data may only show charged starts as listen_drill). Videos = one per mode opened on a clip page (watch / dictation / shadowing; locked practice counts only once unlocked). Players = unique users in the selected range.</p>
      ${table(
        ['Type', 'Sessions', 'Players', 'Source'],
        mix.map((s) => [
          s.sessionType === 'listen_drill'
            ? 'Listen Up'
            : s.sessionType === 'listen_up'
              ? 'Listen Up (clip)'
              : s.sessionType,
          fmt(s.count),
          fmt(s.users ?? 0),
          s.source === 'clip_session'
            ? 'clip page'
            : s.source === 'economy_start'
            ? s.sessionType === 'daily_speak'
              ? 'daily reward'
              : s.sessionType === 'emoji_speak' ||
                  s.sessionType === 'word_cards' ||
                  s.sessionType === 'listen_drill'
                ? 'play ping'
                : 'minigame start'
            : 'session',
        ]),
      )}
    </section>
    ${answerModesHtml(answerModes)}
  `;
}

const ANSWER_KIND_LABELS = {
  all: 'All',
  lesson: 'Lesson',
  say_it: 'Say It',
  new_words: 'New Words',
  word_cards: 'Word Cards',
  see_and_say: 'See & Say',
  in_on_at: 'in · on · at',
};

function answerModeCell(m) {
  if (!m || !m.answers) return '—';
  const pct = m.correctPct == null ? '' : ` · ${m.correctPct}% ✓`;
  return `${fmt(m.answers)} <span class="dim">(${fmt(m.users)} คน${pct})</span>`;
}

/** Retention: answers spoken vs tapped (Tap Mode), totals then per day. */
function answerModesHtml(data) {
  if (!data) {
    return `<section class="panel"><h2>Speak vs Tap</h2><p class="empty">Need API deploy (answer-modes)</p></section>`;
  }
  const kinds = ['lesson', 'say_it', 'new_words', 'word_cards', 'see_and_say', 'in_on_at'];
  const totals = table(
    ['Node', 'Speak', 'Tap', 'Tap share'],
    (data.totals || []).map((t) => [
      ANSWER_KIND_LABELS[t.kind] || t.kind,
      answerModeCell(t.speak),
      answerModeCell(t.tap),
      t.tapSharePct == null ? '—' : `${t.tapSharePct}%`,
    ]),
  );
  const daily = table(
    ['Day', 'Speak', 'Tap', 'Tap share', ...kinds.map((k) => `${ANSWER_KIND_LABELS[k]} tap / speak`)],
    (data.days || []).map((d) => {
      const by = Object.fromEntries((d.kinds || []).map((k) => [k.kind, k]));
      const all = by.all || {};
      return [
        d.day,
        answerModeCell(all.speak),
        answerModeCell(all.tap),
        all.tapSharePct == null ? '—' : `${all.tapSharePct}%`,
        ...kinds.map((k) => {
          const row = by[k];
          if (!row) return '—';
          return `${fmt(row.tap?.answers || 0)} / ${fmt(row.speak?.answers || 0)}`;
        }),
      ];
    }),
  );
  return `<section class="panel">
    <h2>Speak vs Tap</h2>
    <p class="chart-note dim">ทุกคำตอบใน Lesson · Say It · New Words · Word Cards · See &amp; Say นับว่า "พูด" หรือ "แตะคำ" (Tap Mode, ปุ่ม ไม่สะดวกพูด) · ตัวเลข = ครั้งที่ตอบ (คน · % ตอบถูก) · Tap share = แตะ ÷ ทั้งหมด · วันตาม UTC</p>
    ${totals}
    <h3 style="margin-top:16px">รายวัน</h3>
    ${daily}
  </section>`;
}

async function renderContent() {
  const data = await apiGet('/admin/metrics/content');
  const hasCourses = Boolean(data.courses);
  const view = CONTENT_COURSE_IDS.includes(state.contentCourse)
    ? state.contentCourse
    : 'all';
  const summary = data.feedbackSummary;
  const courseKpis = {
    ...(data.courses || {}),
    foundation: mergeCourseSlices(
      data.courses?.foundation,
      data.courses?.basic,
    ),
  };

  const seg = `<div class="seg">
      ${['all', ...CONTENT_COURSE_IDS]
        .map(
          (id) =>
            `<button type="button" class="seg-btn ${view === id ? 'active' : ''}" data-content-course="${id}">${courseLabel(id)}</button>`,
        )
        .join('')}
    </div>`;

  const kpiRow = hasCourses
    ? `<div class="kpi-row">${
        view === 'all'
          ? CONTENT_COURSE_IDS.map((id) => courseKpiCard(id, courseKpis[id])).join('')
          : courseKpiCard(view, courseKpis[view])
      }</div>`
    : `<p class="chart-note dim">แยกคอร์สยังใช้ข้อมูล API ชุดเก่า — ตารางด้านล่างยังเป็น Top รวมทุกคอร์ส จนกว่าจะ deploy API</p>`;

  const starBars = summary?.byStars
    ? barChart(
        summary.byStars.map((b) => ({
          label: `${b.stars}★`,
          count: b.count,
        })),
      )
    : '';

  let body = '';
  if (!hasCourses && view !== 'all') {
    body = `<section class="panel"><h2>${courseLabel(view)}</h2><p class="empty">Need API deploy เพื่อแยกคอร์สนี้ — กด All จะเห็นตารางรวมแบบเดิม</p></section>`;
  } else if (view === 'all' && hasCourses) {
    body = CONTENT_COURSE_IDS.map((id) => {
      const slice = courseKpis[id] || {};
      return `<section class="course-block">
        <div class="panel-head">
          <h2>${courseLabel(id)}</h2>
          <p class="chart-note dim">${fmt(slice.completions)} completions · ${fmt(slice.ratings)} ratings · ${fmt(slice.withFeedback)} comments</p>
        </div>
        ${feedbackListHtml(slice.writtenFeedback, 'No written comments')}
        ${lessonTablesHtml(slice.topLessons, slice.bottomLessons)}
        ${missionTablesHtml(slice.topMissions, slice.lowRatedLessons)}
      </section>`;
    }).join('');
  } else {
    const slice =
      view !== 'all' && courseKpis[view] ? courseKpis[view] : null;
    const topLessons = slice ? slice.topLessons : data.topLessons || [];
    const bottomLessons = slice ? slice.bottomLessons : data.bottomLessons || [];
    const topMissions = slice ? slice.topMissions : data.topMissions || [];
    const lowRated = slice ? slice.lowRatedLessons : data.lowRatedLessons || [];
    const feedback = slice?.writtenFeedback
      ? slice.writtenFeedback
      : view === 'all'
        ? data.writtenFeedback || []
        : (data.writtenFeedback || []).filter((row) => row.course === view);
    body = `
      ${stageScoresHtml(data.stageScores, view)}
      <section class="panel">
        <h2>Written rating feedback</h2>
        <p class="chart-note dim">ข้อความที่คนพิมพ์ตอนให้ดาว (ปกติเมื่อต่ำกว่า 5★) · ล่าสุด 80 รายการ</p>
        ${starBars}
        ${feedbackListHtml(
          feedback,
          hasCourses || data.writtenFeedback
            ? 'No written comments in this range'
            : 'Need API deploy for written feedback',
        )}
      </section>
      ${lessonTablesHtml(topLessons, bottomLessons)}
      ${missionTablesHtml(topMissions, lowRated)}
    `;
  }

  if (view === 'all' && hasCourses) {
    body = `
      ${stageScoresHtml(data.stageScores, 'all')}
      <section class="panel">
        <h2>Written rating feedback</h2>
        <p class="chart-note dim">ข้อความที่คนพิมพ์ตอนให้ดาว (ปกติเมื่อต่ำกว่า 5★) · รวมทุกคอร์ส ล่าสุด 80 รายการ</p>
        ${starBars}
        ${feedbackListHtml(
          data.writtenFeedback || [],
          'No written comments in this range',
        )}
      </section>
      ${body}
    `;
  }

  return `
    <div class="panel-head content-head">
      <div>
        <h2 class="page-title">Content</h2>
        <p class="chart-note dim">All โชว์ทุกคอร์ส · Foundation = path พื้นฐาน · Adventure = English Adventure · Minigames = Say It / Explain It / Emoji Speak</p>
      </div>
      ${seg}
    </div>
    ${kpiRow}
    ${body}
  `;
}

async function renderGemShop() {
  const data = await apiGet('/admin/metrics/gem-shop');
  const s = data.summary || {};
  const inv = data.inventory || {};
  const kindLabel = {
    avatar: 'Avatar',
    streak_shield: 'Streak shield',
    streak_revival: 'Streak revival',
    app_icon: 'App icon',
    other: 'Other',
  };
  return `
    <p class="chart-note dim">Gem spends from shop unlocks in range (avatar unlock + gem_shop ledger). Inventory is a live snapshot. Filters apply.</p>
    <div class="kpi-row">
      ${kpiCard('Purchases', fmt(s.purchases), null)}
      ${kpiCard('Gems spent', fmt(s.gemsSpent), null)}
      ${kpiCard('Unique buyers', fmt(s.uniqueBuyers), null)}
      ${kpiCard('Avg gems / buyer', fmt(s.avgGemsPerBuyer), null)}
      ${kpiCard('Avg gems / buy', fmt(s.avgGemsPerPurchase), null)}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Spend by category</h2>
        ${barChart(
          (data.byKind || []).map((r) => ({
            label: kindLabel[r.kind] || r.kind,
            count: r.gemsSpent,
          })),
        )}
      </section>
      <section class="panel">
        <h2>Inventory snapshot</h2>
        ${table(
          ['Item', 'Holders', 'Units'],
          [
            ['Streak shields', fmt(inv.shieldHolders), fmt(inv.shieldsOwned)],
            ['Streak revivals', fmt(inv.revivalHolders), fmt(inv.revivalsOwned)],
            ['Sensei B icon owned', fmt(inv.senseiIconOwners), '—'],
            ['Sensei B icon active', fmt(inv.senseiIconActive), '—'],
          ],
        )}
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Top SKUs</h2>
        ${table(
          ['SKU', 'Kind', 'Buys', 'Gems', 'Buyers'],
          (data.bySku || []).slice(0, 25).map((r) => [
            r.sku,
            kindLabel[r.kind] || r.kind,
            fmt(r.purchases),
            fmt(r.gemsSpent),
            fmt(r.buyers),
          ]),
        )}
      </section>
      <section class="panel">
        <h2>Gems spent / day</h2>
        <div class="chart-wrap">${sparkline(
          (data.daily || []).map((d) => ({ day: d.day, value: d.gemsSpent })),
        )}</div>
        ${table(
          ['Day', 'Buys', 'Gems', 'Buyers'],
          (data.daily || [])
            .filter((d) => d.purchases > 0)
            .slice(-14)
            .map((d) => [d.day, fmt(d.purchases), fmt(d.gemsSpent), fmt(d.buyers)]),
        )}
      </section>
    </div>
  `;
}

async function renderEconomy() {
  const data = await apiGet('/admin/metrics/economy');
  const b = data.bananas;
  const i = data.iap;
  return `
    <p class="chart-note dim">Revenue counts banana packs, store subscriptions (RevenueCat), and paid Beam founder presale in the date range. Not cut by Onboarded / App open / Source. Banana spend still uses Filters. Admin comps stay out.</p>
    <div class="kpi-row">
      ${kpiCard('Bananas in', fmt(b.in), null)}
      ${kpiCard('Bananas out', fmt(b.out), null)}
      ${kpiCard('Net', fmt(b.net), null)}
      ${kpiCard('Est. revenue', fmtThb(i.estRevenueThb), null, `${fmt(i.packs ?? 0)} packs + ${fmt(i.subscriptions ?? 0)} subs + ${fmt(i.beam ?? 0)} beam`)}
      ${kpiCard('Buyers', fmt(i.buyerCount), null)}
      ${kpiCard('ARPU (buyers)', fmtThb(i.arpu), null)}
      ${kpiCard('Repeat rate', `${i.repeatRate}%`, null)}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Spend mix (bananas out)</h2>
        ${barChart(
          (b.spendMix || []).map((s) => ({
            label: s.source.replace(/_start$/, ''),
            count: s.bananas,
          })),
        )}
      </section>
      <section class="panel">
        <h2>IAP by product</h2>
        ${table(
          ['Product', 'Buys', 'Est. ฿', 'Bananas'],
          (i.byProduct || []).map((p) => [
            p.productId,
            fmt(p.count),
            fmt(p.thb),
            fmt(p.bananas),
          ]),
        )}
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Banana flows by source</h2>
        ${table(
          ['Source', 'In', 'Out', 'Net'],
          (b.bySource || [])
            .slice(0, 20)
            .map((s) => [s.source, fmt(s.in), fmt(s.out), fmt(s.net)]),
        )}
      </section>
      <section class="panel">
        <h2>IAP by platform</h2>
        ${donutChart(
          (i.byPlatform || []).map((p) => ({
            label: String(p.platform || 'unknown').toLowerCase(),
            count: p.count,
          })),
        )}
      </section>
    </div>
  `;
}

const REFERRAL_SOURCE_LABELS = {
  play_referrer: 'Play install referrer',
  clipboard: 'iOS clipboard',
  link: 'App / Universal link',
  manual: 'Typed manually',
};

const REFERRAL_STATUS_LABELS = {
  pending: 'Pending',
  rewarded: 'Rewarded',
  capped: 'Capped',
};

const INVITE_COUPON_LABELS = {
  active: 'Coupon active',
  used: 'Coupon used',
  expired: 'Coupon expired',
  none: '—',
};

function referralStatusCell(r, program) {
  if (program === 'invite_v3') {
    if (r.status === 'rewarded') return 'Rewarded (Pro / Gems)';
    if (r.status === 'capped') return 'Clawed back';
    if (r.inviteePurchasedAt) return 'Purchased';
    return r.qualifiedAt ? 'Learned · bananas paid' : 'Not started';
  }
  if (program === 'invite_v2') {
    if (r.status === 'rewarded') return 'Pro days granted';
    if (r.status === 'capped') return 'Clawed back';
    if (r.inviteePurchasedAt) return 'Purchased';
    return INVITE_COUPON_LABELS[r.couponState] || 'Waiting purchase';
  }
  const label = REFERRAL_STATUS_LABELS[r.status] || escapeHtml(r.status);
  if (r.status === 'pending') {
    return `${label}<div class="cell-id">${r.progress}/${r.requiredNodes} nodes</div>`;
  }
  return label;
}

function fmtDateTime(iso) {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('en-GB', {
    timeZone: 'Asia/Bangkok',
    day: '2-digit',
    month: 'short',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function inviteProgramNow() {
  return ['banana_v1', 'invite_v2'].includes(state.inviteProgram) ? state.inviteProgram : 'invite_v3';
}

function inviteProgramTabs() {
  const prog = inviteProgramNow();
  return `<div class="seg">
    <button type="button" class="chip ${prog === 'invite_v3' ? 'active' : ''}" data-invite-program="invite_v3">Invite V3 (bananas + buy)</button>
    <button type="button" class="chip ${prog === 'invite_v2' ? 'active' : ''}" data-invite-program="invite_v2">Invite V2 (coupon)</button>
    <button type="button" class="chip ${prog === 'banana_v1' ? 'active' : ''}" data-invite-program="banana_v1">Banana V1 (legacy)</button>
  </div>`;
}

async function renderInvite() {
  const program = inviteProgramNow();
  const data = await apiGet('/admin/metrics/referrals', { program });
  return program === 'banana_v1'
    ? renderInviteV1(data)
    : renderInviteV2(data);
}

function renderInviteV2(data) {
  const k = data.kpis;
  const a = data.allTime;
  const daily = data.daily || [];
  return `
    ${inviteProgramTabs()}
    <p class="chart-note dim">Invite V2 — friend claims code → 10% coupon → buys Pro/Pro Max → referrer gets Pro ${fmt(k.referrerRewardDays)} days. Filters above do not apply.</p>
    <div class="kpi-row">
      ${kpiCard('Code claims', fmt(k.claims), false, `${fmt(k.activeReferrers)} referrers`)}
      ${kpiCard('Purchased (cohort)', fmt(k.purchased), false, k.purchaseRate != null ? `${k.purchaseRate}% of claims` : '—')}
      ${kpiCard('Purchases in range', fmt(k.purchasedInRange), false)}
      ${kpiCard('Pro rewards in range', fmt(k.rewardedInRange), false, `${fmt(k.clawedInRange)} clawed back`)}
      ${kpiCard('Pro days (cohort)', fmt(k.referrerProDays), false, `${fmt(k.couponPercent)}% coupon`)}
      ${kpiCard('Codes issued', fmt(k.codesIssued), false, 'all time')}
    </div>
    <div class="kpi-row">
      ${kpiCard('Coupons active', fmt(k.couponActive), false, 'all time')}
      ${kpiCard('Coupons used', fmt(k.couponUsed), false, 'all time')}
      ${kpiCard('Coupons expired', fmt(k.couponExpired), false, 'all time')}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Daily code claims</h2>
        ${sparkline(daily.map((d) => ({ day: d.day, value: d.claims })))}
      </section>
      <section class="panel">
        <h2>Daily purchases</h2>
        ${sparkline(daily.map((d) => ({ day: d.day, value: d.purchased })), '#91CBFA')}
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Daily Pro rewards</h2>
        ${sparkline(daily.map((d) => ({ day: d.day, value: d.rewarded })), '#3ddc84')}
      </section>
      <section class="panel">
        <h2>Status (all time)</h2>
        ${donutChart([
          { label: 'Waiting', count: a.pending, color: '#d4a017' },
          { label: 'Pro granted', count: a.rewarded, color: '#3ddc84' },
          { label: 'Clawed back', count: a.capped, color: '#b0a48f' },
        ])}
      </section>
    </div>
    <section class="panel">
      <h2>Claims by attribution source</h2>
      ${table(
        ['Source', 'Claims', 'Rewarded', 'Clawed', 'Reward %'],
        (data.bySource || []).map((s) => [
          REFERRAL_SOURCE_LABELS[s.source] || escapeHtml(s.source),
          fmt(s.claims),
          fmt(s.rewarded),
          fmt(s.capped),
          s.claims ? `${Math.round((s.rewarded / s.claims) * 1000) / 10}%` : '—',
        ]),
      )}
    </section>
    <section class="panel">
      <h2>Top referrers</h2>
      ${table(
        ['Referrer', 'Code', 'Claims', 'Rewarded', 'Clawed', 'Pro days'],
        (data.topReferrers || []).map((r) => [
          userProfileCell(r),
          `<code>${escapeHtml(r.code)}</code>`,
          fmt(r.claims),
          fmt(r.rewarded),
          fmt(r.capped),
          fmt(r.proDaysEarned ?? r.rewarded * 30),
        ]),
      )}
    </section>
    <section class="panel">
      <h2>Recent claims</h2>
      ${table(
        ['Claimed', 'Invitee', 'Referrer', 'Source', 'Status', 'Purchased', 'Rewarded'],
        (data.recent || []).map((r) => [
          fmtDateTime(r.createdAt),
          userProfileCell(r.invitee),
          userProfileCell(r.referrer),
          REFERRAL_SOURCE_LABELS[r.source] || escapeHtml(r.source),
          referralStatusCell(r, data.program === 'invite_v3' ? 'invite_v3' : 'invite_v2'),
          fmtDateTime(r.inviteePurchasedAt),
          fmtDateTime(r.qualifiedAt),
        ]),
      )}
    </section>
  `;
}

function renderInviteV1(data) {
  const k = data.kpis;
  const a = data.allTime;
  const daily = data.daily || [];
  return `
    ${inviteProgramTabs()}
    <p class="chart-note dim">Banana V1 (legacy) — claims = friends who entered a code; qualified = that cohort reaching 3 nodes (rewarded or capped). Filters above do not apply.</p>
    <div class="kpi-row">
      ${kpiCard('Code claims', fmt(k.claims), false, `${fmt(k.activeReferrers)} referrers`)}
      ${kpiCard('Qualified (cohort)', fmt(k.qualified), false, k.qualifyRate != null ? `${k.qualifyRate}% of claims` : '—')}
      ${kpiCard('Rewarded in range', fmt(k.rewardedInRange), false, `${fmt(k.cappedInRange)} capped`)}
      ${kpiCard('Bananas → referrers', fmt(k.referrerBananas), false)}
      ${kpiCard('Bananas → invitees', fmt(k.inviteeBananas), false)}
      ${kpiCard('Codes issued', fmt(k.codesIssued), false, 'all time')}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Daily code claims</h2>
        ${sparkline(daily.map((d) => ({ day: d.day, value: d.claims })))}
      </section>
      <section class="panel">
        <h2>Daily referrer rewards</h2>
        ${sparkline(daily.map((d) => ({ day: d.day, value: d.rewarded })), '#3ddc84')}
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Claims by attribution source</h2>
        ${table(
          ['Source', 'Claims', 'Rewarded', 'Capped', 'Qualify %'],
          (data.bySource || []).map((s) => [
            REFERRAL_SOURCE_LABELS[s.source] || escapeHtml(s.source),
            fmt(s.claims),
            fmt(s.rewarded),
            fmt(s.capped),
            s.claims ? `${Math.round(((s.rewarded + s.capped) / s.claims) * 1000) / 10}%` : '—',
          ]),
        )}
      </section>
      <section class="panel">
        <h2>Status (all time)</h2>
        ${donutChart([
          { label: 'Pending', count: a.pending, color: '#d4a017' },
          { label: 'Rewarded', count: a.rewarded, color: '#3ddc84' },
          { label: 'Capped', count: a.capped, color: '#b0a48f' },
        ])}
      </section>
    </div>
    <section class="panel">
      <h2>Top referrers</h2>
      ${table(
        ['Referrer', 'Code', 'Claims', 'Rewarded', 'Capped', 'Bananas earned'],
        (data.topReferrers || []).map((r) => [
          userProfileCell(r),
          `<code>${escapeHtml(r.code)}</code>`,
          fmt(r.claims),
          fmt(r.rewarded),
          fmt(r.capped),
          fmt(r.rewarded * 10),
        ]),
      )}
    </section>
    <section class="panel">
      <h2>Recent claims</h2>
      ${table(
        ['Claimed', 'Invitee', 'Referrer', 'Source', 'Status', 'Qualified'],
        (data.recent || []).map((r) => [
          fmtDateTime(r.createdAt),
          userProfileCell(r.invitee),
          userProfileCell(r.referrer),
          REFERRAL_SOURCE_LABELS[r.source] || escapeHtml(r.source),
          referralStatusCell(r, 'banana_v1'),
          fmtDateTime(r.qualifiedAt),
        ]),
      )}
    </section>
  `;
}

function userLabelCell(u) {
  const name = escapeHtml(u.displayName || u.email || 'Guest');
  const sub = u.displayName && u.email
    ? escapeHtml(u.email)
    : escapeHtml(String(u.anonymousId || '').slice(0, 8));
  return `${name}${sub ? `<div class="cell-id">${sub}</div>` : ''}`;
}

const AVATAR_IDS = new Set(['bogy', 'nana', 'sunny', 'zig', 'bloo', 'kenji', 'sky', 'ray', 'linda', 'captain_banana', 'frog_chick']);
const GENDER_LABELS = { female: 'Female', male: 'Male', prefer_not_say: 'Not say' };
const AGE_LABELS = { under_18: '<18', '18_24': '18–24', '25_34': '25–34', '35_44': '35–44', '45_plus': '45+' };

function genderAgeCells(u) {
  return `<td>${escapeHtml(GENDER_LABELS[u?.gender] || '—')}</td>
      <td>${escapeHtml(AGE_LABELS[u?.ageRange] || '—')}</td>`;
}
const SOURCE_LABELS = {
  tiktok: 'TikTok',
  facebook: 'Facebook',
  instagram: 'Instagram',
  threads: 'Threads',
  friend_line: 'Friend / LINE',
  google: 'Google',
  app_store: 'App Store',
  other: 'Other',
  skipped: 'Skipped',
};
const DETAIL_LABELS = {
  ad: 'Ad',
  creator: 'Creator',
  friend_share: 'Friend share',
  organic: 'Organic / FYP',
  other: 'Other',
};

function communityAdminButton(userId, enabled) {
  // Legacy DB flag — Live Talk create/book now uses Official Host level instead.
  return `<button type="button" class="btn ghost" data-community-admin="${escapeHtml(userId)}" data-enabled="${enabled ? '1' : '0'}">${enabled ? 'Legacy communityAdmin ✓' : 'ตั้ง legacy communityAdmin'}</button>`;
}

function userProfileCell(u) {
  const id = AVATAR_IDS.has(u.avatarId) ? u.avatarId : 'bogy';
  return `<div class="user-profile"><img class="user-avatar" src="./avatars/${id}.png" alt="" loading="lazy"><div>${userLabelCell(u)}</div></div>`;
}

function userBioCell(u) {
  const level = u.englishLevel ? escapeHtml(u.englishLevel) : '';
  const memories = Array.isArray(u.memories) ? u.memories.filter(Boolean) : [];
  if (!level && !memories.length) return '—';
  const full = memories.map((m) => `• ${m}`).join('\n');
  const preview = memories.slice(0, 2).map((m) => escapeHtml(m)).join(' · ');
  return `<div class="user-bio" title="${escapeHtml(full)}">${level ? `<span class="bio-level">${level}</span>` : ''}${preview ? `<div class="cell-id">${preview}${memories.length > 2 ? ` +${memories.length - 2}` : ''}</div>` : ''}</div>`;
}

function lastOnlineDays(iso) {
  if (!iso) return null;
  const open = new Date(iso);
  if (Number.isNaN(open.getTime())) return null;
  const now = new Date();
  const a = Date.UTC(open.getUTCFullYear(), open.getUTCMonth(), open.getUTCDate());
  const b = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate());
  return Math.round((b - a) / 86_400_000);
}

function lastOnlineLabel(iso) {
  const days = lastOnlineDays(iso);
  if (days == null) return '—';
  if (days <= 0) return 'today';
  if (days === 1) return '1 day ago';
  return `${days} days ago`;
}

function usersSortHeader(key, label, numeric = false) {
  const active = state.usersSortKey === key;
  const arrow = active ? (state.usersSortDir === 'asc' ? ' ↑' : ' ↓') : '';
  return `<th class="${numeric ? 'num ' : ''}sortable${active ? ' sorted' : ''}" data-users-sort="${key}">${label}${arrow}</th>`;
}

function sortUserRows(rows) {
  const key = state.usersSortKey;
  const dir = state.usersSortDir === 'asc' ? 1 : -1;
  return [...rows].sort((a, b) => {
    if (key === 'user') {
      const an = String(a.displayName || a.email || a.anonymousId || '');
      const bn = String(b.displayName || b.email || b.anonymousId || '');
      return dir * an.localeCompare(bn, undefined, { sensitivity: 'base' });
    }
    if (key === 'lastOnline') {
      const at = a.lastAppOpenDate ? Date.parse(a.lastAppOpenDate) : null;
      const bt = b.lastAppOpenDate ? Date.parse(b.lastAppOpenDate) : null;
      if (at == null && bt == null) return 0;
      if (at == null) return 1;
      if (bt == null) return -1;
      return dir * (at - bt);
    }
    const av = Number(a[key] ?? 0);
    const bv = Number(b[key] ?? 0);
    return dir * (av - bv);
  });
}

async function renderUsers() {
  const data = await apiGet('/admin/metrics/users');
  const rows = sortUserRows(data.users || []);
  const hoursFmt = { minimumFractionDigits: 1, maximumFractionDigits: 1 };
  const body = rows.length
    ? `<div class="table-scroll table-scroll-tall"><table class="data">
    <thead><tr>
      <th class="num">#</th>
      ${usersSortHeader('user', 'User')}
      <th>Status</th>
      ${usersSortHeader('xp', 'XP', true)}
      ${usersSortHeader('bananas', 'Bananas', true)}
      ${usersSortHeader('perfectStars', 'Perfect ★', true)}
      ${usersSortHeader('gems', 'Gems', true)}
      ${usersSortHeader('hours', 'Hours', true)}
      ${usersSortHeader('sessions', 'Sessions', true)}
      ${usersSortHeader('spoken', 'Spoken', true)}
      ${usersSortHeader('longestStreakDays', 'Longest streak', true)}
      ${usersSortHeader('lastOnline', 'Last online', true)}
      <th></th>
      <th>Gender</th>
      <th>Age</th>
      <th>Level Test</th>
      <th>Source</th>
      <th>Bio</th>
    </tr></thead>
    <tbody>${rows
      .map(
        (u, i) => `<tr class="row-link" data-open-ledger="${escapeHtml(u.userId)}" title="Open ledger">
      <td class="num">${fmt(i + 1)}</td>
      <td>${userProfileCell(u)}</td>
      <td>${subscriptionCell(u)}</td>
      <td class="num">${fmt(u.xp)}</td>
      <td class="num">${fmt(u.bananas)}</td>
      <td class="num">${fmt(u.perfectStars)}</td>
      <td class="num">${fmt(u.gems)}</td>
      <td class="num">${fmt(u.hours, hoursFmt)}</td>
      <td class="num">${fmt(u.sessions)}</td>
      <td class="num">${fmt(u.spoken)}</td>
      <td class="num">${fmt(u.longestStreakDays)}</td>
      <td class="num" title="${escapeHtml(u.lastAppOpenDate || '')}">${lastOnlineLabel(u.lastAppOpenDate)}</td>
      <td><button type="button" class="btn ghost" data-open-user-info="${escapeHtml(u.userId)}">ข้อมูล</button> <button type="button" class="btn ghost" data-grant-user="${escapeHtml(u.userId)}" data-grant-label="${escapeHtml(u.displayName || u.email || u.userId)}">ให้สิทธิ์</button></td>
      <td>${escapeHtml(GENDER_LABELS[u.gender] || '—')}</td>
      <td>${escapeHtml(AGE_LABELS[u.ageRange] || '—')}</td>
      <td>${escapeHtml(u.placementResult || '—')}</td>
      <td>${escapeHtml(SOURCE_LABELS[u.acquisitionSource] || u.acquisitionSource || '—')}</td>
      <td>${userBioCell(u)}</td>
    </tr>`,
      )
      .join('')}</tbody>
  </table></div>`
    : '<p class="empty">No rows</p>';

  return `
    ${grantPanel()}
    <p class="chart-note dim">Top 100 by lifetime XP (date range ignored; Filters still apply). Click a header to sort this list. Spoken = new spoken turns only (lessons + minigames). Sessions = completed sessions. Last online uses last app-open date. Click a row to open Ledger.</p>
    <section class="panel">
      <h2>Top 100 learners</h2>
      ${body}
    </section>
  `;
}

function subscriptionCell(u) {
  const tier = u.subscriptionTier || 'FREE';
  const status = u.subscriptionStatus
    || (tier !== 'FREE' && u.subscriptionExpiresAt && new Date(u.subscriptionExpiresAt) > new Date()
      ? 'active'
      : tier !== 'FREE'
        ? 'expired'
        : 'free');
  const admin = u.communityAdmin
    ? '<span class="sub-status community">Community Admin</span>'
    : '';
  if (status === 'free' || tier === 'FREE') {
    return `<div class="status-badges"><span class="sub-status free">Free</span>${admin}</div>`;
  }
  const label = tier === 'PRO_MAX' ? 'Pro Max' : 'Pro';
  const until = u.subscriptionExpiresAt
    ? new Date(u.subscriptionExpiresAt).toLocaleDateString('en-GB', {
        day: 'numeric',
        month: 'short',
        year: 'numeric',
      })
    : '';
  const stateLabel = status === 'expired' ? 'Expired' : 'Active';
  return `<div class="status-badges"><span class="sub-status ${status}">${escapeHtml(label)}</span>${admin}</div><div class="cell-id">${stateLabel}${until ? ` · ${escapeHtml(until)}` : ''}</div>`;
}

function defaultGrantExpiry() {
  const date = new Date();
  date.setFullYear(date.getFullYear() + 1);
  const pad = (n) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

function grantPanel() {
  if (!state.grantUserId) return '';
  return `<section class="panel">
    <h2>ให้สิทธิ์ · ${escapeHtml(state.grantUserLabel)}</h2>
    <form class="ledger-form" onsubmit="return false">
      <label class="field">Tier
        <select id="grant-tier">
          <option value="PRO_MAX">Pro Max</option>
          <option value="PRO">Pro</option>
        </select>
      </label>
      <label class="field">หมดอายุ
        <input id="grant-expires" type="datetime-local" value="${defaultGrantExpiry()}" />
      </label>
      <label class="field">Source
        <select id="grant-source">
          <option value="admin">admin</option>
          <option value="founder_presale">founder_presale</option>
        </select>
      </label>
      <label class="field">ราคา (บาท)
        <input id="grant-price" type="number" min="0" step="1" placeholder="ว่างได้" />
      </label>
      <label class="field field-wide">หมายเหตุ
        <input id="grant-note" type="text" maxlength="200" />
      </label>
      <div class="field-wide">
        <button type="button" class="btn primary inline" data-grant-submit>บันทึก</button>
        <button type="button" class="btn ghost" data-grant-cancel>ยกเลิก</button>
      </div>
    </form>
  </section>`;
}

const LIVE_TALK_LEVEL_LABEL = {
  none: 'none',
  trainee: '🌱 Trainee',
  host: '🎙️ Host',
  official: '✅ Official',
};

function liveTalkLevelSelect(userId, current) {
  const opts = ['none', 'trainee', 'host', 'official']
    .map(
      (level) =>
        `<option value="${level}" ${level === current ? 'selected' : ''}>${LIVE_TALK_LEVEL_LABEL[level]}</option>`,
    )
    .join('');
  return `<select id="host-level-${escapeHtml(userId)}" aria-label="Live Talk host level">${opts}</select>`;
}

async function renderLiveTalk() {
  const data = await apiGet('/admin/live-talk/overview');
  const k = data.kpis || {};
  const hostRows = (data.hosts || [])
    .map((h) => {
      const when = h.hostLevelAt
        ? new Date(h.hostLevelAt).toLocaleString('th-TH', {
            timeZone: 'Asia/Bangkok',
          })
        : '—';
      return `<tr>
        <td><button type="button" class="btn ghost" data-open-user-info="${escapeHtml(h.userId)}">${escapeHtml(h.displayName)}</button></td>
        <td class="dim">${escapeHtml(h.email || '—')}</td>
        <td>${LIVE_TALK_LEVEL_LABEL[h.hostLevel] || escapeHtml(h.hostLevel)}</td>
        <td class="dim">${escapeHtml(when)}</td>
        <td class="nowrap">
          ${liveTalkLevelSelect(h.userId, h.hostLevel)}
          <button type="button" class="btn ghost" data-set-host-level="${escapeHtml(h.userId)}">ตั้ง</button>
        </td>
      </tr>`;
    })
    .join('');

  const liveRows = (data.liveRooms || [])
    .map((room) => {
      const since = new Date(room.createdAt).toLocaleString('th-TH', {
        timeZone: 'Asia/Bangkok',
      });
      return `<tr>
        <td>${escapeHtml(room.title)}</td>
        <td>${escapeHtml(room.host.displayName)} <span class="dim">${LIVE_TALK_LEVEL_LABEL[room.host.hostLevel] || ''}</span></td>
        <td>${fmt(room.speakerCount)} / ${fmt(room.listenerCount)}</td>
        <td class="dim">${escapeHtml(since)}</td>
      </tr>`;
    })
    .join('');

  const sessionRows = (data.upcomingSessions || [])
    .map((s) => {
      const start = new Date(s.startsAt).toLocaleString('th-TH', {
        timeZone: 'Asia/Bangkok',
        weekday: 'short',
        day: 'numeric',
        month: 'short',
        hour: '2-digit',
        minute: '2-digit',
      });
      return `<tr>
        <td>${escapeHtml(start)}</td>
        <td>${escapeHtml(s.title)} <span class="dim">${fmt(s.durationMin)} นาที</span></td>
        <td>${escapeHtml(s.host.displayName)} <span class="dim">${escapeHtml(s.host.email || '')}</span></td>
        <td>${s.interested == null ? '—' : fmt(s.interested)}</td>
      </tr>`;
    })
    .join('');

  const ratingRows = (data.recentRatings || [])
    .map((r) => {
      const when = new Date(r.createdAt).toLocaleString('th-TH', {
        timeZone: 'Asia/Bangkok',
      });
      return `<tr>
        <td>${r.rating === 'up' ? '👍' : '👎'}</td>
        <td>${escapeHtml(r.room?.title || '—')}</td>
        <td>${escapeHtml(r.user.displayName)}</td>
        <td class="dim">${escapeHtml(r.feedback || '—')}</td>
        <td class="dim">${escapeHtml(when)}</td>
      </tr>`;
    })
    .join('');

  return `
    <section class="panel">
      <div class="panel-head">
        <h2>Live Talk</h2>
        <a class="btn ghost" href="/host/" target="_blank" rel="noopener">เปิดหน้า /host</a>
      </div>
        <p class="muted">สร้างห้อง = Host / Official · จองตาราง <code>/host</code> = Official เท่านั้น (ไม่ใช้ Community Admin แล้ว) · Google บัญชีเดียวกับในแอป หรือ ADMIN_EMAILS</p>
      <div class="kpis">
        ${kpiCard('Hosts', fmt(k.hosts), null, `${fmt(k.official)} official · ${fmt(k.host)} host · ${fmt(k.trainee)} trainee`)}
        ${kpiCard('Live now', fmt(k.liveRooms), null, 'rooms open')}
        ${kpiCard('Booked (14d)', fmt(k.upcomingSessions), null, 'scheduled sessions')}
        ${kpiCard('Rooms 7d', fmt(k.roomsEnded7d), null, 'ended')}
        ${kpiCard('👍 7d', fmt(k.ratingUp7d), null, `👎 ${fmt(k.ratingDown7d)}`)}
      </div>
    </section>
    <div class="grid-2">
      <section class="panel">
        <div class="panel-head"><h2>Host roster</h2></div>
        ${
          hostRows
            ? `<div class="table-wrap"><table class="table">
          <thead><tr><th>Name</th><th>Email</th><th>Level</th><th>Since</th><th>Set</th></tr></thead>
          <tbody>${hostRows}</tbody>
        </table></div>`
            : '<p class="muted">ยังไม่มี host — ตั้งระดับจาก User info หรือตารางนี้หลังมีคน accept trainee</p>'
        }
      </section>
      <section class="panel">
        <div class="panel-head"><h2>Live rooms</h2></div>
        ${
          liveRows
            ? `<div class="table-wrap"><table class="table">
          <thead><tr><th>Title</th><th>Host</th><th>Speak / listen</th><th>Opened</th></tr></thead>
          <tbody>${liveRows}</tbody>
        </table></div>`
            : '<p class="muted">ไม่มีห้อง live ตอนนี้</p>'
        }
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <div class="panel-head"><h2>Upcoming sessions</h2></div>
        ${
          sessionRows
            ? `<div class="table-wrap"><table class="table">
          <thead><tr><th>When (Bangkok)</th><th>Session</th><th>Host</th><th>สนใจ</th></tr></thead>
          <tbody>${sessionRows}</tbody>
        </table></div>`
            : '<p class="muted">ยังไม่มีรอบจองใน 14 วันข้างหน้า</p>'
        }
      </section>
      <section class="panel">
        <div class="panel-head"><h2>Recent ratings</h2></div>
        ${
          ratingRows
            ? `<div class="table-wrap"><table class="table">
          <thead><tr><th></th><th>Room</th><th>Learner</th><th>Note</th><th>When</th></tr></thead>
          <tbody>${ratingRows}</tbody>
        </table></div>`
            : '<p class="muted">ยังไม่มี rating</p>'
        }
      </section>
    </div>
  `;
}

/** Live Talk host level (Official = paid / team host; logged in HostLevelEvent). */
async function setHostLevel(btn) {
  const userId = btn.dataset.setHostLevel;
  const rowSelect = document.getElementById(`host-level-${userId}`);
  const level =
    rowSelect?.value ||
    document.getElementById('host-level-select')?.value ||
    'none';
  btn.disabled = true;
  try {
    await apiSend(`/admin/live-talk/hosts/${encodeURIComponent(userId)}`, {
      method: 'POST',
      body: { level },
    });
    els.status.textContent = `ตั้งระดับ host เป็น ${level} แล้ว`;
    if (state.page === 'livetalk' || state.page === 'userinfo') loadPage();
  } catch (err) {
    els.status.textContent = err.message || 'ตั้งระดับ host ไม่สำเร็จ';
  }
  btn.disabled = false;
}

async function toggleCommunityAdmin(btn) {
  const userId = btn.dataset.communityAdmin;
  const enabled = btn.dataset.enabled !== '1';
  btn.disabled = true;
  try {
    await apiSend(`/admin/users/${encodeURIComponent(userId)}/community-admin`, {
      method: 'PATCH',
      body: { enabled },
    });
    loadPage();
  } catch (err) {
    els.status.textContent = err.message || 'ตั้ง Community Admin ไม่สำเร็จ';
    btn.disabled = false;
  }
}

async function submitSubscriptionGrant(btn) {
  const expiresRaw = document.getElementById('grant-expires')?.value;
  const expiresAt = expiresRaw ? new Date(expiresRaw) : null;
  if (!state.grantUserId || !expiresAt || Number.isNaN(expiresAt.getTime())) {
    els.status.textContent = 'เลือกวันหมดอายุก่อน';
    return;
  }
  const priceRaw = document.getElementById('grant-price')?.value?.trim();
  const priceThb = priceRaw ? Number(priceRaw) : undefined;
  btn.disabled = true;
  try {
    await apiSend('/admin/subscriptions/grant', {
      method: 'POST',
      body: {
        userId: state.grantUserId,
        tier: document.getElementById('grant-tier')?.value,
        expiresAt: expiresAt.toISOString(),
        source: document.getElementById('grant-source')?.value,
        note: document.getElementById('grant-note')?.value?.trim() || undefined,
        ...(Number.isFinite(priceThb) ? { priceThb } : {}),
      },
    });
    state.grantUserId = '';
    state.grantUserLabel = '';
    state.cache.clear();
    els.status.textContent = 'ให้สิทธิ์แล้ว';
    loadPage();
  } catch (err) {
    els.status.textContent = err?.message || 'ให้สิทธิ์ไม่สำเร็จ';
    btn.disabled = false;
  }
}

async function revokeSubscription(userId, btn) {
  if (!userId) return;
  if (!window.confirm('ยกเลิกสิทธิ์ปัจจุบันของผู้ใช้นี้?')) return;
  btn.disabled = true;
  try {
    await apiSend('/admin/subscriptions/revoke', {
      method: 'POST',
      body: { userId },
    });
    state.cache.clear();
    els.status.textContent = 'ยกเลิกสิทธิ์แล้ว';
    loadPage();
  } catch (err) {
    els.status.textContent = err?.message || 'ยกเลิกไม่สำเร็จ';
    btn.disabled = false;
  }
}

function placementLockLabel(user) {
  if (!user) return '—';
  if (user.placementRetestAvailable) {
    return user.lastPlacementTestAt
      ? 'สอบได้แล้ว (ครบคูลดาวน์)'
      : 'สอบได้';
  }
  const days = user.placementRetestDaysRemaining;
  const until = user.placementRetestNextDateKey;
  return `ล็อกอีก ${fmt(days)} วัน${until ? ` (ถึง ${escapeHtml(until)})` : ''}`;
}

async function resetPlacement(userId, btn) {
  if (!userId) return;
  if (!window.confirm('ล้างผล Level Test ของผู้ใช้นี้ แล้วปลดล็อกให้สอบใหม่?')) return;
  btn.disabled = true;
  try {
    await apiSend(`/admin/subscriptions/users/${encodeURIComponent(userId)}/reset-placement`, {
      method: 'POST',
    });
    state.cache.clear();
    els.status.textContent = 'ปลดล็อก Level Test แล้ว';
    loadPage();
  } catch (err) {
    els.status.textContent = err?.message || 'ปลดล็อกไม่สำเร็จ';
    btn.disabled = false;
  }
}

async function renderUserInfo() {
  const q = state.userInfoQuery;
  const search = q.length >= 2
    ? await apiSend('/admin/subscriptions/users', { search: { q } })
    : { users: [] };
  const detail = state.userInfoUserId
    ? await apiSend(`/admin/subscriptions/users/${state.userInfoUserId}`)
    : null;
  const results = search.users || [];
  const resultRows = results.length
    ? results.map((user) => `<tr>
        <td>${escapeHtml(user.displayName || user.email || 'Guest')}</td>
        <td class="cell-id">${escapeHtml(user.email || user.firebaseUid || '—')}</td>
        <td>${subscriptionCell(user)}</td>
        <td>${escapeHtml(user.placementResult || '—')}</td>
        ${genderAgeCells(user)}
        <td class="num">${fmt(user.bananaBalance)}</td>
        <td><button type="button" class="btn ghost" data-open-user-info="${escapeHtml(user.id)}">เปิด</button></td>
      </tr>`).join('')
    : `<tr><td colspan="8" class="empty">${q.length >= 2 ? 'ไม่พบผู้ใช้' : 'พิมพ์อย่างน้อย 2 ตัวอักษร'}</td></tr>`;
  const user = detail?.user;
  if (user) {
    state.grantUserId = user.id;
    state.grantUserLabel = user.displayName || user.email || user.id;
  }
  const grants = detail?.grants || [];
  const grantRows = grants.length
    ? grants.map((row) => `<tr>
        <td>${escapeHtml(row.tier)}</td>
        <td>${escapeHtml(row.source || '—')}</td>
        <td>${fmtWhen(row.expiresAt)}</td>
        <td>${escapeHtml(row.note || '—')}</td>
        <td>${fmtWhen(row.createdAt)}</td>
      </tr>`).join('')
    : '<tr><td colspan="5" class="empty">ยังไม่มีประวัติ</td></tr>';
  const detailHtml = user
    ? `<section class="panel">
        <h2>${escapeHtml(user.displayName || user.email || 'Guest')}</h2>
        <p class="chart-note dim">${escapeHtml(user.email || 'ไม่มีอีเมล')} · ${escapeHtml(user.firebaseUid || 'ยังไม่ผูก Google')}</p>
        <p>${subscriptionCell(user)}</p>
        <p class="chart-note">เพศ ${escapeHtml(GENDER_LABELS[user.gender] || '—')} · อายุ ${escapeHtml(AGE_LABELS[user.ageRange] || '—')}</p>
        <p class="chart-note">กล้วย ${fmt(user.bananaBalance)} · ฟรี ${fmt(user.freeBananaBalance)} · XP ${fmt(user.xpBalance)}</p>
        <p class="chart-note">Level Test ${escapeHtml(user.placementResult || 'ยังไม่มีผล')} · ${placementLockLabel(user)}${user.lastPlacementTestAt ? ` · ครั้งล่าสุด ${fmtWhen(user.lastPlacementTestAt)}` : ''}${user.placementEntryNodeId ? ` · เริ่มที่ ${escapeHtml(user.placementEntryNodeId)}` : ''}</p>
        <p class="chart-note">Live Talk: ตั้งระดับ Official Host ด้านล่าง (ไม่ใช้ Community Admin)</p>
        <p>
          ${user.subscriptionStatus === 'active' ? `<button type="button" class="btn ghost" data-revoke-user="${escapeHtml(user.id)}">ยกเลิกสิทธิ์</button> ` : ''}
          ${communityAdminButton(user.id, user.communityAdmin)}
          <select id="host-level-select" aria-label="Live Talk host level">
            <option value="none">Host: none</option>
            <option value="trainee">🌱 Trainee</option>
            <option value="host">🎙️ Host</option>
            <option value="official">✅ Official Host</option>
          </select>
          <button type="button" class="btn ghost" data-set-host-level="${escapeHtml(user.id)}">ตั้งระดับ host</button>
          <button type="button" class="btn ghost" data-reset-placement="${escapeHtml(user.id)}">ปลดล็อกสอบซ้ำ</button>
        </p>
        ${grantPanel()}
        <h2>ประวัติการให้สิทธิ์</h2>
        <div class="table-scroll"><table class="data">
          <thead><tr><th>Tier</th><th>Source</th><th>Expires</th><th>Note</th><th>Granted</th></tr></thead>
          <tbody>${grantRows}</tbody>
        </table></div>
      </section>`
    : '';
  return `
    <section class="panel">
      <h2>ค้นผู้ใช้</h2>
      <p class="chart-note dim">ชื่อ อีเมล Firebase UID หรือรหัสผู้ใช้ ตรวจให้ตรงคนก่อนให้สิทธิ์</p>
      <form class="ledger-search" onsubmit="return false">
        <input id="user-info-q" type="search" value="${escapeHtml(q)}" placeholder="Name, email, Firebase UID…" />
        <button type="button" class="btn primary inline" data-user-info-search>ค้นหา</button>
      </form>
      <div class="table-scroll"><table class="data">
        <thead><tr><th>User</th><th>Account</th><th>Status</th><th>Level</th><th>Gender</th><th>Age</th><th class="num">Bananas</th><th></th></tr></thead>
        <tbody>${resultRows}</tbody>
      </table></div>
    </section>
    ${detailHtml}
  `;
}

const PRESALE_STATUS_LABELS = {
  all: 'ทั้งหมด',
  reserved: 'จองแล้ว ยังไม่ซื้อ',
  purchased: 'จองแล้ว ซื้อแล้ว',
  walk_in: 'ซื้อโดยไม่ได้จอง',
};

function presaleSearch(extra = {}) {
  return {
    from: els.fromDate.value,
    to: els.toDate.value,
    status: state.presaleStatus,
    q: state.presaleQuery,
    page: String(state.presalePage),
    ...extra,
  };
}

function presaleSourceLabel(source) {
  if (!source) return '—';
  const day = /^offer_day_(\d+)$/.exec(source);
  if (day) return `Offer วันที่ ${day[1]}`;
  if (source === 'settings') return 'Settings';
  return source;
}

async function renderPresale() {
  const data = await apiSend('/admin/early-bird/reservations', { search: presaleSearch() });
  const k = data.kpis || {};
  const daily = data.daily || [];
  const rows = data.rows || [];
  const pages = Math.max(1, Math.ceil((data.total || 0) / (data.pageSize || 100)));
  const chips = Object.entries(PRESALE_STATUS_LABELS)
    .map(
      ([id, label]) =>
        `<button type="button" class="chip ${state.presaleStatus === id ? 'active' : ''}" data-presale-status="${id}">${label}</button>`,
    )
    .join('');
  const statusText = (row) =>
    row.status === 'purchased'
      ? '<span class="delta up">ซื้อแล้ว</span>'
      : row.status === 'walk_in'
        ? '<span class="delta flat">ซื้อ (ไม่ได้จอง)</span>'
        : '<span class="delta flat">จองแล้ว</span>';
  const tableRows = rows.length
    ? rows
        .map(
          (row) => `<tr>
      <td><a href="#" data-open-user-info="${escapeHtml(row.userId)}">${escapeHtml(row.displayName || row.email || row.userId)}</a></td>
      <td class="cell-id">${escapeHtml(row.email || '—')}</td>
      <td>${escapeHtml(row.placementResult || '—')}</td>
      <td>${fmtWhen(row.reservedAt)}</td>
      <td>${escapeHtml(presaleSourceLabel(row.source))}</td>
      <td>${statusText(row)}${row.isSandbox ? ' <span class="muted">sandbox</span>' : ''}</td>
      <td>${fmtWhen(row.purchasedAt)}</td>
      <td class="cell-id">${escapeHtml(row.productId || '—')}</td>
      <td>${escapeHtml(row.platform || '—')}</td>
    </tr>`,
        )
        .join('')
    : '<tr><td colspan="9" class="empty">ยังไม่มีการจองในช่วงนี้</td></tr>';
  const pager =
    pages > 1
      ? `<p class="muted">หน้า ${state.presalePage} / ${pages}
          ${state.presalePage > 1 ? `<button type="button" class="chip" data-presale-page="${state.presalePage - 1}">‹ ก่อนหน้า</button>` : ''}
          ${state.presalePage < pages ? `<button type="button" class="chip" data-presale-page="${state.presalePage + 1}">ถัดไป ›</button>` : ''}</p>`
      : '';
  return `
    <p class="chart-note dim">Pro Max Early Bird ฿280/ปี · การ์ดสรุปนับทั้งหมด กราฟและตารางตามช่วงวันที่ด้านบน (วันตามเวลาไทย) · รายได้ไม่รวม sandbox</p>
    <div class="kpi-row">
      ${kpiCard('จองทั้งหมด', fmt(k.reserved), false, `วันนี้ +${fmt(k.reservedToday)}`)}
      ${kpiCard('จองแล้วซื้อ', fmt(k.converted), false, k.conversionPct == null ? 'conversion —' : `conversion ${k.conversionPct}%`)}
      ${kpiCard('ผู้ซื้อ Early Bird', fmt(k.buyers), false, `ไม่ได้จอง ${fmt(k.walkIn)} · sandbox ${fmt(k.sandboxBuyers)}`)}
      ${kpiCard('รายได้ Early Bird', fmtThb(k.revenueThb), false, 'ก่อนหักค่าธรรมเนียมสโตร์')}
    </div>
    <section class="panel">
      <h2>การจองต่อวัน</h2>
      ${sparkline(daily.map((d) => ({ day: d.day, value: d.reservations })))}
      <h2>การซื้อต่อวัน</h2>
      ${sparkline(daily.map((d) => ({ day: d.day, value: d.purchases })), '#3ddc84')}
    </section>
    <section class="panel">
      <div class="panel-head">
        <h2>รายชื่อ (${fmt(data.total)})</h2>
        <div class="seg">${chips}</div>
      </div>
      <form class="ledger-search" onsubmit="return false">
        <input id="presale-q" type="search" value="${escapeHtml(state.presaleQuery)}" placeholder="ชื่อ อีเมล หรือ user id…" />
        <button type="button" class="btn primary inline" data-presale-search>ค้นหา</button>
        <button type="button" class="chip" data-presale-export>Export CSV</button>
      </form>
      <div class="table-scroll"><table class="data">
        <thead><tr><th>User</th><th>Email</th><th>Level</th><th>จองเมื่อ</th><th>จองจาก</th><th>สถานะ</th><th>ซื้อเมื่อ</th><th>Product</th><th>Store</th></tr></thead>
        <tbody>${tableRows}</tbody>
      </table></div>
      ${pager}
    </section>
  `;
}

async function exportPresaleCsv(button) {
  const label = button.textContent;
  button.disabled = true;
  button.textContent = 'Exporting…';
  try {
    const data = await apiSend('/admin/early-bird/reservations', {
      search: presaleSearch({ all: '1', page: '1' }),
    });
    const header = ['user_id', 'name', 'email', 'level', 'reserved_at', 'source', 'status', 'purchased_at', 'product', 'store', 'price_thb', 'sandbox'];
    const lines = (data.rows || []).map((row) =>
      [
        row.userId,
        row.displayName,
        row.email,
        row.placementResult,
        fmtWhen(row.reservedAt),
        row.source,
        row.status,
        fmtWhen(row.purchasedAt),
        row.productId,
        row.platform,
        row.priceThb,
        row.isSandbox ? 'yes' : '',
      ]
        .map(csvCell)
        .join(','),
    );
    const csv = `\uFEFF${[header.join(','), ...lines].join('\n')}\n`;
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `presale-${els.fromDate.value}-${els.toDate.value}.csv`;
    link.click();
    URL.revokeObjectURL(link.href);
  } catch (err) {
    alert(`Export failed: ${err.message}`);
  } finally {
    button.disabled = false;
    button.textContent = label;
  }
}

const DEVICE_LABELS = {
  ios: 'iOS (iPhone + iPad)',
  android: 'Android',
  web: 'Web',
  unknown: 'ไม่ทราบ',
};

function labeledMixRows(rows, labels) {
  return (rows || []).map((row) => [
    escapeHtml(labels[row.value] || row.value || '—'),
    fmt(row.n),
    `${row.pct}%`,
  ]);
}

function buyerMixSection(mix) {
  if (!mix) return '';
  const ageLabels = { ...AGE_LABELS, unknown: 'ไม่ระบุ' };
  const sourceLabels = { ...SOURCE_LABELS, unknown: 'ไม่ระบุ' };
  return `
    <section class="panel">
      <h2>คนที่จ่ายจริง</h2>
      <p class="chart-note dim">${fmt(mix.buyers)} คน · ไม่รวม sandbox และสิทธิ์ที่แอดมินให้ · ${escapeHtml(mix.note || '')}</p>
      <div class="grid-2">
        <div>
          <h3>เครื่อง</h3>
          ${table(['เครื่อง', 'คน', '%'], labeledMixRows(mix.device, DEVICE_LABELS))}
        </div>
        <div>
          <h3>อายุ</h3>
          ${table(['ช่วง', 'คน', '%'], labeledMixRows(mix.age, ageLabels))}
        </div>
      </div>
      <h3>เข้ามาจาก</h3>
      ${table(['ช่องทาง', 'คน', '%'], labeledMixRows(mix.source, sourceLabels))}
    </section>`;
}

async function renderSubscriptions() {
  const data = await apiSend('/admin/subscriptions', {
    search: { from: els.fromDate.value, to: els.toDate.value },
  });
  const k = data.kpis || {};
  const daily = Array.isArray(data.daily) ? data.daily : [];
  const grants = Array.isArray(data.grants) ? data.grants : [];
  const orders = Array.isArray(data.orders) ? data.orders : [];
  const rangePaid = daily.reduce((s, d) => s + (d.paidGrants || 0), 0);
  const rangeRevenue = daily.reduce((s, d) => s + (d.totalRevenueThb || 0), 0);
  const grantRows = grants.length
    ? grants
        .map(
          (row) => `<tr>
      <td>${escapeHtml(row.displayName || row.email || row.userId)}</td>
      <td>${escapeHtml(({ ios: 'iOS', android: 'Android', web: 'Web' })[row.os] || row.os || '—')}</td>
      <td>${escapeHtml(row.placementResult || '—')}</td>
      ${genderAgeCells(row)}
      <td>${escapeHtml(row.tier)}</td>
      <td>${escapeHtml(row.source || '—')}</td>
      <td class="num">${row.priceThb == null ? '—' : fmtThb(row.priceThb)}</td>
      <td>${fmtWhen(row.expiresAt)}</td>
      <td>${escapeHtml(row.note || '—')}</td>
      <td class="num">${row.playDaysBefore == null ? '—' : fmt(row.playDaysBefore)}</td>
      <td>${fmtWhen(row.createdAt)}</td>
      <td><button type="button" class="btn ghost" data-revoke-user="${escapeHtml(row.userId)}">ยกเลิก</button></td>
    </tr>`,
        )
        .join('')
    : '<tr><td colspan="13" class="empty">ยังไม่มีรายการ</td></tr>';
  const orderRows = orders.length
    ? orders
        .map(
          (row) => `<tr>
      <td class="cell-id">${escapeHtml(row.id)}</td>
      <td>${escapeHtml(row.email || '—')}</td>
      <td>${escapeHtml(row.displayName || row.userId || row.firebaseUid || '—')}</td>
      <td>${escapeHtml(row.placementResult || '—')}</td>
      ${genderAgeCells(row)}
      <td>${escapeHtml(row.status)}</td>
      <td class="num">${fmtThb(row.priceThb)}</td>
      <td class="cell-id">${escapeHtml(row.beamChargeId || '—')}</td>
      <td>${fmtWhen(row.createdAt)}</td>
      <td>${fmtWhen(row.paidAt)}</td>
    </tr>`,
        )
        .join('')
    : '<tr><td colspan="11" class="empty">ยังไม่มีออเดอร์</td></tr>';
  return `
    <p class="chart-note dim">การ์ดสรุป = สถานะปัจจุบัน · กราฟ daily ตามช่วงวันที่ด้านบน (วันไทย) · รายได้ store ไม่รวม sandbox · รวม Beam founder presale ที่จ่ายแล้ว</p>
    <div class="kpi-row">
      ${kpiCard('Pro', fmt(k.pro), false)}
      ${kpiCard('Pro Max', fmt(k.proMax), false)}
      ${kpiCard('หมดใน 7 วัน', fmt(k.expiringSoon), false)}
      ${kpiCard('Presale', fmt(k.presalePaid), false, `${fmt(k.seatsRemaining)} / ${fmt(k.seatCap)} ที่เหลือ · ${fmtThb(k.presaleRevenueThb)}`)}
      ${kpiCard('Early Bird', fmt(k.earlyBirdBuyers), false, `จอง ${fmt(k.earlyBirdReserved)} · ${fmtThb(k.earlyBirdRevenueThb)}`)}
      ${kpiCard('Paid grants (ช่วงนี้)', fmt(rangePaid), false, fmtThb(rangeRevenue))}
    </div>
    ${buyerMixSection(data.buyerMix)}
    <div class="grid-2">
      <section class="panel">
        <h2>Paid grants / day</h2>
        <div class="chart-wrap">${sparkline(
          daily.map((d) => ({ day: d.day, value: d.paidGrants || 0 })),
        )}</div>
      </section>
      <section class="panel">
        <h2>Revenue ฿ / day</h2>
        <div class="chart-wrap">${sparkline(
          daily.map((d) => ({ day: d.day, value: d.totalRevenueThb || 0 })),
          '#3ddc84',
        )}</div>
      </section>
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>Early Bird grants / day</h2>
        <div class="chart-wrap">${sparkline(
          daily.map((d) => ({ day: d.day, value: d.earlyBirdGrants || 0 })),
          '#91CBFA',
        )}</div>
      </section>
      <section class="panel">
        <h2>Admin comps / day</h2>
        <div class="chart-wrap">${sparkline(
          daily.map((d) => ({ day: d.day, value: d.adminGrants || 0 })),
          '#F59C8B',
        )}</div>
      </section>
    </div>
    <section class="panel">
      <h2>Daily breakdown</h2>
      ${table(
        ['Day', 'Paid', 'Early Bird', 'Admin', 'Presale', 'Revenue ฿'],
        daily
          .filter(
            (d) =>
              d.paidGrants ||
              d.earlyBirdGrants ||
              d.adminGrants ||
              d.presalePaid ||
              d.totalRevenueThb,
          )
          .map((d) => [
            d.day,
            fmt(d.paidGrants),
            fmt(d.earlyBirdGrants),
            fmt(d.adminGrants),
            fmt(d.presalePaid),
            fmt(d.totalRevenueThb),
          ]),
      )}
    </section>
    <section class="panel">
      <h2>สิทธิ์ล่าสุด</h2>
      <p class="chart-note dim">OS ใช้เครื่องที่ซื้อ ถ้าไม่มีใช้เครื่องที่เปิดแอปล่าสุด · วันเล่นก่อนซื้อ นับวันที่เปิดแอปจนถึงวันได้สิทธิ์</p>
      <div class="table-scroll"><table class="data">
        <thead><tr><th>User</th><th>OS</th><th>Level</th><th>Gender</th><th>Age</th><th>Tier</th><th>Source</th><th class="num">Price</th><th>Expires</th><th>Note</th><th class="num">วันเล่นก่อนซื้อ</th><th>Granted</th><th></th></tr></thead>
        <tbody>${grantRows}</tbody>
      </table></div>
    </section>
    <section class="panel">
      <h2>ออเดอร์ Presale</h2>
      <p class="chart-note dim">ใช้เทียบกับ Beam ถ้า webhook ไม่มา แล้วให้สิทธิ์จากหน้า Users ด้วย source founder_presale</p>
      <div class="table-scroll"><table class="data">
        <thead><tr><th>Order</th><th>Email</th><th>User</th><th>Level</th><th>Gender</th><th>Age</th><th>Status</th><th class="num">Price</th><th>Beam charge</th><th>Created</th><th>Paid</th></tr></thead>
        <tbody>${orderRows}</tbody>
      </table></div>
    </section>
  `;
}

async function updateBugStatus(id, status) {
  if (!id || !status) return;
  try {
    await apiSend(`/admin/bug-reports/${id}`, {
      method: 'PATCH',
      body: { status },
    });
    state.cache.clear();
    loadPage();
  } catch (err) {
    els.status.textContent = err?.message || 'Could not update bug';
  }
}

async function sendBugReply(id, btn) {
  const input = els.page.querySelector(`[data-bug-reply-input="${CSS.escape(id)}"]`);
  const body = input?.value.trim();
  if (!id || !body) return;
  btn.disabled = true;
  try {
    await apiSend(`/admin/bug-reports/${id}/messages`, {
      method: 'POST',
      body: { body },
    });
    state.cache.clear();
    loadPage();
  } catch (err) {
    btn.disabled = false;
    els.status.textContent = err?.message || 'Could not send reply';
  }
}

async function renderBugs() {
  const from = els.fromDate.value;
  const to = els.toDate.value;
  const data = await apiSend('/admin/bug-reports', {
    search: { from, to, status: state.bugStatus || 'open' },
  });
  const rows = data.reports || [];
  const counts = data.counts || { open: 0, done: 0, all: rows.length };
  const filters = [
    ['open', 'Open', counts.open],
    ['done', 'Done', counts.done],
    ['all', 'All', counts.all],
  ]
    .map(
      ([id, label, n]) =>
        `<button type="button" class="chip ${state.bugStatus === id ? 'active' : ''}" data-bug-filter="${id}">${label} ${fmt(n)}</button>`,
    )
    .join('');
  const body = rows.length
    ? `<div class="bug-list">${rows
        .map((row) => {
          const user = row.user || {};
          const name = escapeHtml(
            user.displayName || user.email || 'Guest',
          );
          const code = escapeHtml(row.ticketCode || `B-${row.ticketNumber || ''}`);
          const done = row.status === 'done';
          const meta = [
            row.platform,
            row.appVersion
              ? `v${row.appVersion}${row.buildNumber ? ` (${row.buildNumber})` : ''}`
              : null,
            row.locale,
            row.route,
          ]
            .filter(Boolean)
            .map(escapeHtml)
            .join(' · ');
          const shot = row.screenshotUrl
            ? `<a href="${escapeHtml(row.screenshotUrl)}" target="_blank" rel="noopener">
                <img class="bug-shot" src="${escapeHtml(row.screenshotUrl)}" alt="Screenshot" />
              </a>`
            : '<p class="muted">No screenshot</p>';
          const nextStatus = done ? 'open' : 'done';
          const statusLabel = done ? 'Reopen' : 'Mark done';
          return `<article class="bug-card ${done ? 'is-done' : ''}">
            <div class="bug-main">
              <div class="bug-meta">
                <strong>${code}</strong>
                <span class="status-pill ${done ? 'done' : 'open'}">${done ? 'done' : 'open'}</span>
                <strong class="row-link" data-open-ledger="${escapeHtml(user.id || '')}">${name}</strong>
                <span class="muted">${escapeHtml(fmtWhen(row.createdAt))}</span>
              </div>
              <p class="feedback-text">${escapeHtml(row.message)}</p>
              ${meta ? `<div class="cell-id">${meta}</div>` : ''}
              ${(row.messages || []).length
                ? `<div class="bug-thread">${row.messages
                    .map(
                      (m) => `<div class="bug-msg ${m.author === 'admin' ? 'admin' : 'user'}">
                        <span class="muted">${m.author === 'admin' ? 'Team' : name} · ${escapeHtml(fmtWhen(m.createdAt))}</span>
                        <p>${escapeHtml(m.body)}</p>
                      </div>`,
                    )
                    .join('')}</div>`
                : ''}
              <div class="bug-reply">
                <textarea rows="2" maxlength="2000" placeholder="Reply to user (sends a push notification)" data-bug-reply-input="${escapeHtml(row.id)}"></textarea>
                <button type="button" class="btn" data-bug-reply="${escapeHtml(row.id)}">Send reply</button>
              </div>
              <button type="button" class="btn ghost" data-bug-id="${escapeHtml(row.id)}" data-bug-status="${nextStatus}">${statusLabel}</button>
            </div>
            <div class="bug-shot-wrap">${shot}</div>
          </article>`;
        })
        .join('')}</div>`
    : '<p class="empty">No tickets in this filter</p>';

  return `
    <p class="chart-note dim">Tickets start <strong>open</strong>. Mark done when fixed. Replies notify the user; a user reply reopens the ticket. Click a name to open Ledger.</p>
    <section class="panel">
      <div class="panel-head">
        <h2>Tickets</h2>
        <div class="seg">${filters}</div>
      </div>
      ${body}
    </section>
  `;
}

function fmtWhen(iso) {
  if (!iso) return '—';
  return new Date(iso)
    .toLocaleString('sv-SE', { timeZone: 'Asia/Bangkok' })
    .replace('T', ' ');
}

function slugifyArticle(raw) {
  return String(raw ?? '')
    .trim()
    .toLowerCase()
    .replace(/[\s_]+/g, '-')
    .replace(/[^a-z0-9\u0e00-\u0e7f-]+/g, '')
    .replace(/-+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 80);
}

function toDatetimeLocal(iso) {
  if (!iso) return '';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

function articleFormValues(article) {
  return {
    title: article?.title || '',
    slug: article?.slug || '',
    category: article?.category || '',
    publishedAt: toDatetimeLocal(article?.publishedAt) || toDatetimeLocal(new Date().toISOString()),
    published: article?.published === true,
    bodyMarkdown: article?.bodyMarkdown || '',
    heroImageUrl: article?.heroImageUrl || '',
  };
}

async function renderArticles() {
  const data = await apiSend('/admin/articles');
  const articles = data.articles || [];
  const editing = state.articleEditId
    ? articles.find((row) => row.id === state.articleEditId)
    : null;
  if (state.articleEditId && !editing) {
    state.articleEditId = '';
  }
  const form = articleFormValues(editing);
  const rows = articles.length
    ? `<div class="table-scroll"><table class="data">
      <thead><tr>
        <th>Title</th>
        <th>Slug</th>
        <th>Category</th>
        <th>Views</th>
        <th>Claps</th>
        <th>Status</th>
        <th>Published</th>
        <th></th>
      </tr></thead>
      <tbody>${articles
        .map((row) => {
          const status = row.published
            ? '<span class="status-pill done">live</span>'
            : '<span class="status-pill open">draft</span>';
          return `<tr>
            <td>${escapeHtml(row.title)}</td>
            <td><span class="cell-id">${escapeHtml(row.slug)}</span></td>
            <td>${escapeHtml(row.category)}</td>
            <td>${fmt(row.viewCount ?? 0)}</td>
            <td>${fmt(row.clapCount ?? 0)}</td>
            <td>${status}</td>
            <td>${escapeHtml(fmtWhen(row.publishedAt))}</td>
            <td>
              <button type="button" class="btn ghost" data-article-edit="${escapeHtml(row.id)}">Edit</button>
              <button type="button" class="btn ghost" data-article-delete="${escapeHtml(row.id)}" data-article-title="${escapeHtml(row.title)}">Delete</button>
            </td>
          </tr>`;
        })
        .join('')}</tbody>
    </table></div>`
    : '<p class="empty">No articles yet</p>';

  const heroPreview = form.heroImageUrl
    ? `<img class="article-hero-preview" src="${escapeHtml(form.heroImageUrl)}" alt="Hero preview" />`
    : '<p class="muted">No hero yet</p>';

  return `
    <p class="chart-note dim">Public site shows only <strong>live</strong> articles at <a href="/articles/" target="_blank" rel="noopener">/articles</a>. Drafts stay here until you publish.</p>
    <section class="panel">
      <div class="panel-head">
        <h2>Articles</h2>
        <button type="button" class="btn primary inline" data-article-new>New article</button>
      </div>
      ${rows}
    </section>
    <section class="panel">
      <h2>${editing ? `Edit: ${escapeHtml(editing.title)}` : 'New article'}</h2>
      <form id="article-form" class="article-form" data-article-id="${escapeHtml(editing?.id || '')}">
        <label class="field">
          <span>Title</span>
          <input type="text" name="title" required maxlength="160" value="${escapeHtml(form.title)}" />
        </label>
        <label class="field">
          <span>Slug</span>
          <input type="text" name="slug" maxlength="80" value="${escapeHtml(form.slug)}" placeholder="hello-world" />
        </label>
        <label class="field">
          <span>Category</span>
          <input type="text" name="category" required maxlength="80" value="${escapeHtml(form.category)}" placeholder="เคล็ดลับ" />
        </label>
        <label class="field">
          <span>Published at</span>
          <input type="datetime-local" name="publishedAt" value="${escapeHtml(form.publishedAt)}" />
        </label>
        <label class="check article-publish">
          <input type="checkbox" name="published" ${form.published ? 'checked' : ''} />
          Publish on /articles
        </label>
        <label class="field field-wide">
          <span>Markdown</span>
          <textarea name="bodyMarkdown" required maxlength="80000" rows="14">${escapeHtml(form.bodyMarkdown)}</textarea>
        </label>
        <label class="field field-wide">
          <span>Hero image (jpeg / png / webp, max 5MB)</span>
          <input type="file" name="hero" accept="image/jpeg,image/png,image/webp" />
        </label>
        <div class="article-hero-wrap">${heroPreview}</div>
        <div class="article-form-actions">
          <button type="submit" class="btn primary inline">${editing ? 'Save article' : 'Create article'}</button>
        </div>
      </form>
    </section>
  `;
}

async function submitArticleForm(form) {
  const title = form.title.value.trim();
  const slug = form.slug.value.trim();
  const category = form.category.value.trim();
  const bodyMarkdown = form.bodyMarkdown.value.trim();
  const published = form.published.checked;
  const publishedAtRaw = form.publishedAt.value;
  const publishedAt = publishedAtRaw ? new Date(publishedAtRaw).toISOString() : undefined;
  const hero = form.hero.files?.[0];
  const id = form.dataset.articleId || state.articleEditId;
  const payload = { title, slug, category, bodyMarkdown, published, publishedAt };

  els.status.textContent = id ? 'Saving article…' : 'Creating article…';
  try {
    const result = id
      ? await apiSend(`/admin/articles/${id}`, { method: 'PATCH', body: payload })
      : await apiSend('/admin/articles', { method: 'POST', body: payload });
    const savedId = result.article?.id;
    if (hero && savedId) {
      els.status.textContent = 'Uploading hero…';
      await apiUpload(`/admin/articles/${savedId}/hero`, hero);
    }
    state.articleEditId = savedId || '';
    state.articleSlugDirty = true;
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not save article');
    els.status.textContent = '';
  }
}

async function deleteArticle(id, title) {
  if (!id) return;
  if (!window.confirm(`Delete “${title || 'this article'}”? This cannot be undone.`)) return;
  try {
    await apiSend(`/admin/articles/${id}`, { method: 'DELETE' });
    if (state.articleEditId === id) state.articleEditId = '';
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not delete article');
  }
}

function ledgerUserCell(u) {
  if (!u) return 'Unknown';
  const name = escapeHtml(u.displayName || u.email || u.firebaseUid || 'Guest');
  const sub = [u.email, u.firebaseUid].filter(Boolean).map(escapeHtml).join(' · ');
  return `${name}${sub ? `<div class="cell-id">${sub}</div>` : ''}`;
}

function ledgerStatusLabel(row) {
  if (row.status === 'store_paid') return 'Store paid';
  if (row.status === 'failed') return 'Failed';
  if (row.status === 'already_claimed') return 'Already claimed';
  if (row.status === 'claimed' || row.claimed) return 'Claimed';
  return escapeHtml(row.status || '—');
}

async function renderLedger() {
  const q = state.ledgerQuery;
  const [allPurchases, searchData, selected, avatarCatalog] = await Promise.all([
    apiSend('/admin/ledger/purchases'),
    q.length >= 2
      ? apiSend('/admin/ledger/users', { search: { q } })
      : Promise.resolve({ users: [] }),
    state.ledgerUserId
      ? apiSend(`/admin/ledger/users/${state.ledgerUserId}`)
      : Promise.resolve(null),
    apiSend('/admin/users/avatars').catch(() => ({ avatars: [] })),
  ]);
  const results = searchData.users || [];
  const purchases = allPurchases.purchases || [];
  const grantAvatars = (avatarCatalog.avatars || []).filter((a) => a.grantOnly);

  const allRows = purchases.length
    ? `<div class="table-scroll table-scroll-tall"><table class="data">
      <thead><tr>
        <th>Status</th>
        <th>When</th>
        <th>User</th>
        <th>Product</th>
        <th class="num">Bananas</th>
        <th>Store</th>
        <th>Source</th>
        <th>Transaction</th>
      </tr></thead>
      <tbody>${purchases
        .map((row) => {
          const userId = row.user?.id;
          const open = userId
            ? ` class="row-link" data-open-ledger="${escapeHtml(userId)}"`
            : '';
          const err = row.error
            ? `<div class="cell-id">${escapeHtml(row.error)}</div>`
            : '';
          return `<tr${open}>
        <td>${ledgerStatusLabel(row)}${err}</td>
        <td>${fmtWhen(row.createdAt)}</td>
        <td>${ledgerUserCell(row.user)}</td>
        <td>${escapeHtml(row.productId)}</td>
        <td class="num">${fmt(row.bananasGranted)}</td>
        <td>${escapeHtml(row.platform || '—')}</td>
        <td>${escapeHtml(row.source || '—')}</td>
        <td><span class="cell-id">${escapeHtml(row.storeTransactionId)}</span></td>
      </tr>`;
        })
        .join('')}</tbody>
    </table></div>`
    : '<p class="empty">No store-paid attempts yet. New Play / App Store buys are logged as soon as the store returns a transaction.</p>';

  const searchRows = results.length
    ? `<div class="table-scroll"><table class="data">
      <thead><tr>
        <th>User</th>
        <th class="num">Total</th>
        <th class="num">Free</th>
        <th class="num">Purchased</th>
      </tr></thead>
      <tbody>${results
        .map(
          (u) => `<tr class="row-link" data-open-ledger="${escapeHtml(u.id)}">
        <td>${ledgerUserCell(u)}</td>
        <td class="num">${fmt(u.bananaBalance)}</td>
        <td class="num">${fmt(u.freeBananaBalance)}</td>
        <td class="num">${fmt(u.purchasedBananas)}</td>
      </tr>`,
        )
        .join('')}</tbody>
    </table></div>`
    : q.length >= 2
      ? '<p class="empty">No users matched</p>'
      : '';

  const detail = selected
    ? renderLedgerDetail(selected, grantAvatars)
    : '<section class="panel"><h2>Credit a user</h2><p class="empty">Search or click a purchase row to open history and credit bananas.</p></section>';

  return `
    <p class="chart-note dim">Rows come from <code>PurchaseAttempt</code>, written when Play / App Store reports a paid transaction (app or webhook). <code>store_paid</code> / <code>failed</code> still need a credit. Older orders before this table will not appear.</p>
    <section class="panel">
      <h2>All purchases</h2>
      ${allRows}
    </section>
    <section class="panel">
      <h2>Find user</h2>
      <form id="ledger-search-form" class="ledger-search">
        <input type="search" name="q" value="${escapeHtml(q)}" placeholder="Name, email, Firebase UID…" />
        <button type="submit" class="btn primary inline">Search</button>
      </form>
      ${searchRows}
    </section>
    ${detail}
  `;
}

function renderLedgerDetail(data, grantAvatars = []) {
  const u = data.user;
  const txRows = (data.transactions || []).map((row) => [
    fmtWhen(row.createdAt),
    row.source,
    fmt(row.amount),
    escapeHtml(row.referenceId || '—'),
  ]);
  const buyRows = (data.purchases || []).map((row) => [
    fmtWhen(row.createdAt),
    escapeHtml(row.productId),
    fmt(row.bananasGranted),
    escapeHtml(row.platform || '—'),
    escapeHtml(row.storeTransactionId),
  ]);
  const attemptRows = (data.attempts || []).map((row) => [
    fmtWhen(row.createdAt),
    escapeHtml(row.status),
    escapeHtml(row.source),
    escapeHtml(row.productId),
    escapeHtml(row.storeTransactionId),
    escapeHtml(row.error || '—'),
  ]);
  const unlocked = Array.isArray(u.unlockedAvatarIds) ? u.unlockedAvatarIds : [];
  const unlockedNote = unlocked.length
    ? unlocked.map((id) => escapeHtml(avatarLabel(id))).join(', ')
    : '—';
  const wearing = u.avatarId ? escapeHtml(avatarLabel(u.avatarId)) : '—';
  const avatarOptions = (grantAvatars.length
    ? grantAvatars
    : [{ id: 'frog_chick', label: 'Frog Chick (Live Talk)' }]
  )
    .map((a) => {
      const owned = unlocked.includes(a.id) ? ' ✓ owned' : '';
      return `<option value="${escapeHtml(a.id)}">${escapeHtml(a.label || a.id)}${owned}</option>`;
    })
    .join('');

  return `
    <div class="kpi-row">
      ${kpiCard('Total bananas', fmt(u.bananaBalance), false)}
      ${kpiCard('Free pool', fmt(u.freeBananaBalance), false)}
      ${kpiCard('Purchased / saved', fmt(u.purchasedBananas), false)}
    </div>
    <div class="grid-2">
      <section class="panel">
        <h2>${ledgerUserCell(u)}</h2>
        <p class="chart-note dim">id <code>${escapeHtml(u.id)}</code></p>
        <form id="ledger-credit-form" class="ledger-form" data-user-id="${escapeHtml(u.id)}">
          <label class="field">
            <span>Bananas</span>
            <input type="number" name="bananas" min="1" max="500" value="80" />
          </label>
          <label class="field">
            <span>Product (IAP only)</span>
            <select name="productId">
              <option value="banana_tickets_28" selected>banana_tickets_28 (80)</option>
              <option value="banana_tickets_70">banana_tickets_70 (150)</option>
            </select>
          </label>
          <label class="field field-wide">
            <span>Play / RC transaction id</span>
            <input type="text" name="storeTransactionId" placeholder="Leave empty for goodwill credit" />
          </label>
          <label class="field field-wide">
            <span>Note</span>
            <input type="text" name="note" required minlength="3" placeholder="Paid ฿79, RC late, credit by hand" />
          </label>
          <button type="submit" class="btn primary inline">Credit bananas</button>
        </form>
        <p class="chart-note dim">Empty transaction id → <code>admin_credit</code> on saved bananas. With an id → same path as a verified IAP claim.</p>
        <h2 style="margin-top:20px">Assign avatar</h2>
        <p class="chart-note">Wearing <strong>${wearing}</strong> · unlocked: ${unlockedNote}</p>
        <form id="ledger-grant-avatar-form" class="ledger-form" data-user-id="${escapeHtml(u.id)}">
          <label class="field field-wide">
            <span>Avatar</span>
            <select name="avatarId">${avatarOptions}</select>
          </label>
          <label class="field field-wide">
            <span>Note</span>
            <input type="text" name="note" required minlength="3" placeholder="Joined Live Talk 23 Nov" />
          </label>
          <label class="field field-wide" style="flex-direction:row;align-items:center;gap:8px">
            <input type="checkbox" name="wear" checked />
            <span>Wear immediately</span>
          </label>
          <button type="submit" class="btn primary inline">Grant avatar</button>
        </form>
        <p class="chart-note dim">Unlocks without spending seeds. Grant-only avatars stay hidden in the shop until granted.</p>
      </section>
      <section class="panel">
        <h2>IAP records</h2>
        ${table(['When', 'Product', 'Bananas', 'Store', 'Transaction'], buyRows)}
        <h2 style="margin-top:16px">Store attempts</h2>
        ${table(['When', 'Status', 'Source', 'Product', 'Transaction', 'Error'], attemptRows)}
      </section>
    </div>
    <section class="panel">
      <h2>Banana transactions</h2>
      <div class="table-scroll table-scroll-tall">
        ${table(['When', 'Source', 'Amount', 'Reference'], txRows)}
      </div>
    </section>
  `;
}

async function submitLedgerCredit(form) {
  const userId = form.dataset.userId;
  const bananas = Number(form.bananas.value);
  const storeTransactionId = form.storeTransactionId.value.trim();
  const note = form.note.value.trim();
  const productId = form.productId.value;
  const summary = storeTransactionId
    ? `Credit IAP ${productId} / ${storeTransactionId} to this user?`
    : `Credit ${bananas} bananas as admin_credit?`;
  if (!window.confirm(summary)) return;

  els.status.textContent = 'Crediting…';
  try {
    const result = await apiSend(`/admin/ledger/users/${userId}/credit`, {
      method: 'POST',
      body: {
        bananas: storeTransactionId ? undefined : bananas,
        storeTransactionId: storeTransactionId || undefined,
        productId: storeTransactionId ? productId : undefined,
        note,
      },
    });
    const extra = result.alreadyClaimed ? ' (already claimed)' : '';
    window.alert(`Granted ${result.bananasGranted} bananas${extra}. Balance ${result.bananaBalance}.`);
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Credit failed');
    els.status.textContent = '';
  }
}

async function submitLedgerGrantAvatar(form) {
  const userId = form.dataset.userId;
  const avatarId = form.avatarId.value;
  const note = form.note.value.trim();
  const wear = !!form.wear.checked;
  const label = avatarLabel(avatarId);
  if (!window.confirm(`Grant ${label} to this user${wear ? ' and wear it' : ''}?`)) return;

  els.status.textContent = 'Granting avatar…';
  try {
    const result = await apiSend(`/admin/users/${encodeURIComponent(userId)}/avatars`, {
      method: 'POST',
      body: { avatarId, wear, note },
    });
    const extra = result.alreadyUnlocked ? ' (already owned)' : '';
    window.alert(`Granted ${avatarLabel(result.grantedAvatarId)}${extra}. Wearing ${avatarLabel(result.avatarId) || '—'}.`);
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Grant failed');
    els.status.textContent = '';
  }
}

const EVENT_GAME_OPTIONS = [
  ['emoji_speak_endless', 'Emoji Speak Endless'],
  ['word_cards_endless', 'Word Cards Endless'],
  ['explain_it_challenge', 'Explain It Challenge'],
];

function toBangkokInput(iso) {
  if (!iso) return '';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '';
  const local = new Date(date.getTime() + 7 * 60 * 60 * 1000);
  return local.toISOString().slice(0, 16);
}

function eventStatusPill(status) {
  const label = escapeHtml(status || 'DRAFT');
  if (status === 'ACTIVE') return `<span class="status-pill done">${label}</span>`;
  if (status === 'REWARDED' || status === 'ARCHIVED') {
    return `<span class="status-pill">${label}</span>`;
  }
  if (status === 'FINALIZING' || status === 'ENDED') {
    return `<span class="status-pill open">${label}</span>`;
  }
  return `<span class="status-pill open">${label}</span>`;
}

function defaultEventTiers() {
  return [
    { rankFrom: 1, rankTo: 1, nameTh: 'แชมป์', nameEn: 'Champion', avatarId: '', avatarImageUrl: '' },
    { rankFrom: 2, rankTo: 10, nameTh: 'ท็อป 10', nameEn: 'Top 10', avatarId: '', avatarImageUrl: '' },
  ];
}

// Same 7 mid-tone circles as the in-app catalog (AvatarPalette).
const EVENT_AVATAR_BG_PALETTE = [
  ['#6FB7EA', 'Sky'], ['#8F8DEB', 'Periwinkle'], ['#C38EDB', 'Orchid'], ['#5CC7AE', 'Mint'],
  ['#EE8FB6', 'Rose'], ['#F59C8B', 'Coral'], ['#F7C35C', 'Mango'],
];

function normalizeHexColor(raw) {
  const value = String(raw || '').trim().replace(/^#?/, '#').toUpperCase();
  return /^#[0-9A-F]{6}$/.test(value) ? value : '';
}

/** Hex text + native picker, kept in sync; empty text = app default. */
function eventColorFieldHtml(name, label, value, fallback) {
  const hex = normalizeHexColor(value);
  return `<label class="field event-color-field">
    <span>${escapeHtml(label)} — empty = default ${fallback}</span>
    <span class="event-color-row">
      <input type="color" data-color-for="${name}" value="${hex || fallback}" />
      <input type="text" name="${name}" value="${escapeHtml(hex)}" placeholder="${fallback}" maxlength="7" />
    </span>
  </label>`;
}

function eventTierRowHtml(tier, index) {
  const bg = normalizeHexColor(tier.avatarBgColor);
  const preview = tier.avatarImageUrl
    ? `<img class="event-avatar-preview" src="${escapeHtml(tier.avatarImageUrl)}" alt="" style="${bg ? `background:${bg}` : ''}" />`
    : '<span class="muted">No art</span>';
  const swatches = EVENT_AVATAR_BG_PALETTE.map(([hex, label]) =>
    `<button type="button" class="event-bg-swatch" style="background:${hex}" title="${label} ${hex}" data-event-bg="${hex}"></button>`,
  ).join('');
  return `<div class="event-tier" data-tier-index="${index}">
    <label class="field"><span>From</span><input type="number" min="1" name="rankFrom" value="${escapeHtml(String(tier.rankFrom ?? 1))}" /></label>
    <label class="field"><span>To</span><input type="number" min="1" name="rankTo" value="${escapeHtml(String(tier.rankTo ?? 1))}" /></label>
    <label class="field"><span>Name TH</span><input type="text" name="nameTh" value="${escapeHtml(tier.nameTh || '')}" /></label>
    <label class="field"><span>Name EN</span><input type="text" name="nameEn" value="${escapeHtml(tier.nameEn || '')}" /></label>
    <label class="field"><span>Avatar id</span><input type="text" name="avatarId" value="${escapeHtml(tier.avatarId || '')}" placeholder="auto" /></label>
    <label class="field"><span>Art</span><input type="file" name="avatarFile" accept="image/jpeg,image/png,image/webp" /></label>
    <input type="hidden" name="tierId" value="${escapeHtml(tier.id || '')}" />
    <input type="hidden" name="avatarImageUrl" value="${escapeHtml(tier.avatarImageUrl || '')}" />
    <label class="field"><span>Avatar BG (#RRGGBB, empty = none)</span><input type="text" name="avatarBgColor" value="${escapeHtml(bg)}" placeholder="#6FB7EA" maxlength="7" /></label>
    <div class="event-bg-swatches">${swatches}<button type="button" class="event-bg-swatch none" title="No background" data-event-bg="">×</button></div>
    <div class="event-tier-preview">${preview}</div>
    <div class="event-tier-remove">
      <button type="button" class="btn ghost" data-event-remove-tier>Remove</button>
    </div>
  </div>`;
}

function syncEventTierBg(row) {
  const bg = normalizeHexColor(row?.querySelector('[name="avatarBgColor"]')?.value);
  const img = row?.querySelector('.event-avatar-preview');
  if (img) img.style.background = bg || '#fff';
}

function addEventTierRow(form) {
  const wrap = form?.querySelector('#event-tiers');
  if (!wrap) return;
  wrap.insertAdjacentHTML('beforeend', eventTierRowHtml({ rankFrom: 1, rankTo: 1, nameTh: '', nameEn: '' }, wrap.children.length));
}

function readEventTiers(form) {
  return [...form.querySelectorAll('.event-tier')].map((row) => ({
    id: row.querySelector('[name="tierId"]')?.value || '',
    rankFrom: Number(row.querySelector('[name="rankFrom"]')?.value || 0),
    rankTo: Number(row.querySelector('[name="rankTo"]')?.value || 0),
    nameTh: row.querySelector('[name="nameTh"]')?.value.trim() || '',
    nameEn: row.querySelector('[name="nameEn"]')?.value.trim() || '',
    avatarId: row.querySelector('[name="avatarId"]')?.value.trim() || '',
    avatarImageUrl: row.querySelector('[name="avatarImageUrl"]')?.value.trim() || '',
    avatarBgColor: normalizeHexColor(row.querySelector('[name="avatarBgColor"]')?.value),
    file: row.querySelector('[name="avatarFile"]')?.files?.[0] || null,
  }));
}

function eventBoardRows(board) {
  const top = board?.top || [];
  if (!top.length) return '<p class="empty">Empty board</p>';
  return `<div class="table-scroll"><table class="data">
    <thead><tr><th>#</th><th>Player</th><th>Score</th></tr></thead>
    <tbody>${top.map((row) => `<tr>
      <td>${fmt(row.rank)}</td>
      <td>${escapeHtml(row.name || 'Player')}</td>
      <td>${fmt(row.score)}</td>
    </tr>`).join('')}</tbody>
  </table></div>`;
}

async function renderEvents() {
  const list = await apiSend('/admin/events');
  const events = list.events || [];
  const editingId = state.eventEditId;
  const editingMeta = editingId
    ? events.find((row) => row.id === editingId)
    : null;
  let detail = null;
  if (editingId) {
    try {
      detail = await apiSend(`/admin/events/${editingId}`);
    } catch {
      state.eventEditId = '';
    }
  }
  const event = detail?.event || editingMeta || null;
  const anomalies = event
    ? await apiSend(`/admin/events/${event.id}/anomalies`).catch(() => ({ highScores: [], attemptBursts: [] }))
    : { highScores: [], attemptBursts: [] };
  const tiers = event?.rewardTiers?.length ? event.rewardTiers : defaultEventTiers();
  const rows = events.length
    ? `<div class="table-scroll"><table class="data">
      <thead><tr>
        <th>Name</th>
        <th>Game</th>
        <th>Status</th>
        <th>Start</th>
        <th>End</th>
        <th>Players</th>
        <th></th>
      </tr></thead>
      <tbody>${events.map((row) => `<tr>
        <td>${escapeHtml(row.name)}</td>
        <td>${escapeHtml(row.gameLabel || row.gameKey)}</td>
        <td>${eventStatusPill(row.status)}</td>
        <td>${escapeHtml(fmtWhen(row.startsAt))}</td>
        <td>${escapeHtml(fmtWhen(row.endsAt))}</td>
        <td>${fmt(row.counts?.leaderboard ?? 0)}</td>
        <td>
          <button type="button" class="btn ghost" data-event-edit="${escapeHtml(row.id)}">Edit</button>
          <button type="button" class="btn ghost" data-event-delete="${escapeHtml(row.id)}" data-event-name="${escapeHtml(row.name)}">Delete</button>
        </td>
      </tr>`).join('')}</tbody>
    </table></div>`
    : '<p class="empty">No events yet</p>';

  const liveBoard = state.eventBoard === 'snapshot' ? detail?.snapshot : detail?.live;
  const bannerPreview = event?.bannerImageUrl
    ? `<img class="event-banner-preview" src="${escapeHtml(event.bannerImageUrl)}" alt="Banner preview" />`
    : '<p class="muted">No banner yet</p>';

  const actions = event
    ? `<div class="event-actions">
        <button type="button" class="btn ghost" data-event-snapshot="${escapeHtml(event.id)}">Snapshot now</button>
        <button type="button" class="btn ghost" data-event-hold="${escapeHtml(event.id)}" data-hold="${event.rewardHold ? 'false' : 'true'}">${event.rewardHold ? 'Release hold' : 'Hold rewards'}</button>
        <button type="button" class="btn primary inline" data-event-approve="${escapeHtml(event.id)}">Approve rewards</button>
      </div>`
    : '';

  const anomalyHtml = event
    ? `<section class="panel">
        <h2>Anomalies</h2>
        <p class="chart-note dim">Flags only — v1 does not auto-block. High score ≥ 90,000 or ≥ 20 submits in the last hour.</p>
        <div class="grid-2">
          <div>
            <h3>High scores</h3>
            ${(anomalies.highScores || []).length
              ? `<ul class="plain-list">${anomalies.highScores.map((row) => `<li>${escapeHtml(row.displayName || row.userId)} · ${fmt(row.bestScore)}</li>`).join('')}</ul>`
              : '<p class="empty">None</p>'}
          </div>
          <div>
            <h3>Attempt bursts</h3>
            ${(anomalies.attemptBursts || []).length
              ? `<ul class="plain-list">${anomalies.attemptBursts.map((row) => `<li>${escapeHtml(row.displayName || row.userId)} · ${fmt(row.attempts)} tries</li>`).join('')}</ul>`
              : '<p class="empty">None</p>'}
          </div>
        </div>
      </section>`
    : '';

  return `
    <p class="chart-note dim">Event layer on Emoji Speak / Word Cards / Explain It. Times are Asia/Bangkok. One Active event per game.</p>
    <section class="panel">
      <div class="panel-head">
        <h2>Events</h2>
        <button type="button" class="btn primary inline" data-event-new>New event</button>
      </div>
      ${rows}
    </section>
    <section class="panel">
      <h2>${event ? `Edit: ${escapeHtml(event.name)}` : 'New event'}</h2>
      ${actions}
      <form id="event-form" class="article-form event-form" data-event-id="${escapeHtml(event?.id || '')}">
        <label class="field">
          <span>Name</span>
          <input type="text" name="name" required maxlength="120" value="${escapeHtml(event?.name || '')}" />
        </label>
        <label class="field">
          <span>Game</span>
          <select name="gameKey">${EVENT_GAME_OPTIONS.map(([id, label]) =>
            `<option value="${id}" ${event?.gameKey === id ? 'selected' : ''}>${label}</option>`).join('')}</select>
        </label>
        <label class="field">
          <span>Topic / theme (optional · Explain It topic, or Emoji Speak theme: <code>christmas</code>)</span>
          <input type="text" name="topicId" value="${escapeHtml(event?.topicId || '')}" placeholder="challenge" />
        </label>
        <label class="field">
          <span>Starts (Bangkok)</span>
          <input type="datetime-local" name="startsAt" required value="${escapeHtml(toBangkokInput(event?.startsAt))}" />
        </label>
        <label class="field">
          <span>Ends (Bangkok)</span>
          <input type="datetime-local" name="endsAt" required value="${escapeHtml(toBangkokInput(event?.endsAt))}" />
        </label>
        <label class="field">
          <span>Headline TH</span>
          <input type="text" name="headlineTh" value="${escapeHtml(event?.headlineTh || '')}" />
        </label>
        <label class="field">
          <span>Headline EN</span>
          <input type="text" name="headlineEn" value="${escapeHtml(event?.headlineEn || '')}" />
        </label>
        ${eventColorFieldHtml('themeColor', 'Theme color (banner shade, in-game strip)', event?.themeColor, '#1E2550')}
        ${eventColorFieldHtml('accentColor', 'Accent color (event name, highlight, Play)', event?.accentColor, '#FFD84D')}
        <label class="check article-publish">
          <input type="checkbox" name="enabled" ${event?.enabled ? 'checked' : ''} />
          Enable (Scheduled / Active from dates)
        </label>
        <label class="check article-publish">
          <input type="checkbox" name="autoDistributeRewards" ${event?.autoDistributeRewards !== false ? 'checked' : ''} />
          Auto-distribute after Finalizing
        </label>
        <label class="field field-wide">
          <span>Banner (jpeg / png / webp, max 5MB)</span>
          <input type="file" name="banner" accept="image/jpeg,image/png,image/webp" />
          <p class="chart-note dim">Recommended 1200 × 400 px (3:1) for the Games tab. Uploads are resized and saved as WebP.</p>
        </label>
        <div class="article-hero-wrap">${bannerPreview}</div>
        <div class="field-wide">
          <div class="panel-head">
            <h3>Reward tiers</h3>
            <button type="button" class="btn ghost" data-event-add-tier>Add tier</button>
          </div>
          <div id="event-tiers">${tiers.map((tier, index) => eventTierRowHtml(tier, index)).join('')}</div>
        </div>
        <div class="article-form-actions">
          <button type="submit" class="btn primary inline">${event ? 'Save event' : 'Create event'}</button>
          <button type="button" class="btn ghost" data-event-copy>Copy JSON</button>
        </div>
      </form>
    </section>
    ${event ? `<section class="panel">
      <div class="panel-head">
        <h2>Leaderboard preview</h2>
        <div class="presets">
          <button type="button" class="chip ${state.eventBoard !== 'snapshot' ? 'active' : ''}" data-event-board="live">Live</button>
          <button type="button" class="chip ${state.eventBoard === 'snapshot' ? 'active' : ''}" data-event-board="snapshot">Snapshot</button>
        </div>
      </div>
      ${eventBoardRows(liveBoard)}
    </section>` : ''}
    ${anomalyHtml}
  `;
}

async function submitEventForm(form) {
  const payload = {
    name: form.name.value.trim(),
    gameKey: form.gameKey.value,
    topicId: form.topicId.value.trim() || undefined,
    startsAt: form.startsAt.value,
    endsAt: form.endsAt.value,
    enabled: form.enabled.checked,
    autoDistributeRewards: form.autoDistributeRewards.checked,
    headlineTh: form.headlineTh.value.trim() || undefined,
    headlineEn: form.headlineEn.value.trim() || undefined,
    // null clears a saved color back to the app default.
    themeColor: normalizeHexColor(form.themeColor.value) || null,
    accentColor: normalizeHexColor(form.accentColor.value) || null,
    rewardTiers: readEventTiers(form).map((tier) => ({
      rankFrom: tier.rankFrom,
      rankTo: tier.rankTo,
      nameTh: tier.nameTh,
      nameEn: tier.nameEn,
      avatarId: tier.avatarId || undefined,
      avatarImageUrl: tier.avatarImageUrl || undefined,
      avatarBgColor: tier.avatarBgColor || undefined,
    })),
  };
  const id = form.dataset.eventId || state.eventEditId;
  const banner = form.banner.files?.[0];
  const tierFiles = readEventTiers(form);
  els.status.textContent = id ? 'Saving event…' : 'Creating event…';
  try {
    const result = id
      ? await apiSend(`/admin/events/${id}`, { method: 'PATCH', body: payload })
      : await apiSend('/admin/events', { method: 'POST', body: payload });
    const savedId = result.event?.id;
    if (banner && savedId) {
      els.status.textContent = 'Uploading banner…';
      await apiUpload(`/admin/events/${savedId}/banner`, banner);
    }
    if (savedId) {
      const savedTiers = result.event?.rewardTiers || [];
      for (let i = 0; i < tierFiles.length; i += 1) {
        const file = tierFiles[i].file;
        const tierId = savedTiers[i]?.id;
        if (file && tierId) {
          els.status.textContent = 'Uploading avatar art…';
          await apiUpload(`/admin/events/${savedId}/tiers/${tierId}/avatar`, file);
        }
      }
    }
    state.eventEditId = savedId || '';
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not save event');
    els.status.textContent = '';
  }
}

async function deleteEvent(id, name) {
  if (!id) return;
  if (!window.confirm(`Delete “${name || 'this event'}”? Draft/scheduled only.`)) return;
  try {
    await apiSend(`/admin/events/${id}`, { method: 'DELETE' });
    if (state.eventEditId === id) state.eventEditId = '';
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not delete event');
  }
}

async function setEventHold(id, hold) {
  try {
    await apiSend(`/admin/events/${id}/hold`, { method: 'POST', body: { hold } });
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not update hold');
  }
}

async function approveEventRewards(id) {
  if (!window.confirm('Approve and distribute rewards now?')) return;
  try {
    await apiSend(`/admin/events/${id}/approve-rewards`, { method: 'POST' });
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not approve rewards');
  }
}

async function snapshotEvent(id) {
  try {
    await apiSend(`/admin/events/${id}/snapshot`, { method: 'POST' });
    state.cache.clear();
    loadPage();
  } catch (err) {
    window.alert(err.message || 'Could not snapshot');
  }
}

els.page.addEventListener('click', (e) => {
  const copy = e.target.closest('[data-event-copy]');
  if (!copy) return;
  const form = copy.closest('#event-form');
  if (!form) return;
  const payload = {
    name: form.name.value.trim(),
    gameKey: form.gameKey.value,
    topicId: form.topicId.value.trim() || null,
    startsAt: form.startsAt.value,
    endsAt: form.endsAt.value,
    enabled: form.enabled.checked,
    autoDistributeRewards: form.autoDistributeRewards.checked,
    headlineTh: form.headlineTh.value.trim() || null,
    headlineEn: form.headlineEn.value.trim() || null,
    themeColor: normalizeHexColor(form.themeColor.value) || null,
    accentColor: normalizeHexColor(form.accentColor.value) || null,
    rewardTiers: readEventTiers(form).map(({ file, ...tier }) => tier),
  };
  navigator.clipboard.writeText(JSON.stringify(payload, null, 2)).then(
    () => { els.status.textContent = 'Copied event JSON'; },
    () => window.alert(JSON.stringify(payload, null, 2)),
  );
});

/** Admin → A/B Tests: signup-day banana bonus (A = Day 0 +2, B = Day 0–2 schedule). */
const COHORT_DIMS = [
  ['placement', 'Placement band'],
  ['day0Sessions', 'Activities on signup day'],
  ['day0Mission', 'Daily mission on signup day'],
  ['reminder', 'Reminder'],
  ['signedIn', 'Account'],
  ['selfLevel', 'Self-reported level'],
  ['age', 'Age'],
  ['gender', 'Gender'],
  ['source', 'Acquisition source'],
  ['platform', 'Platform'],
  ['teaching', 'Teaching language'],
];

async function renderCohorts() {
  const tier = state.cohortTier || 'all';
  let d;
  try {
    d = await apiGet('/admin/metrics/cohort-segments', { tier });
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>Cohorts</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/cohort-segments)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const o = d.overall;
  const keys = ['d1', 'd2', 'd3', 'd7', 'dropAfterD1', 'comeback'];
  // Higher is better except drop-off.
  const cell = (r, k) => {
    const v = r[k];
    if (v == null) return '<span class="dim">—</span>';
    const base = o[k];
    let style = '';
    if (base != null && r !== o) {
      const diff = v - base;
      const good = k === 'dropAfterD1' ? diff <= -5 : diff >= 5;
      const bad = k === 'dropAfterD1' ? diff >= 5 : diff <= -5;
      if (good) style = 'background:#E3F6E8;color:#17663A;font-weight:700';
      else if (bad) style = 'background:#FDE7E7;color:#A1281F;font-weight:700';
    }
    return `<span style="${style};padding:2px 6px;border-radius:6px">${v}%</span>`;
  };
  const head = ['Group', 'Users', 'Paid', '฿ / user', 'D1', 'D2', 'D3', 'D7', 'Drop after D1', 'Comeback D3–7', 'Activities day 0', 'Activities D0–7', '🍌 used day 0', '🍌 ran out day 0'];
  const banana = (r) => [
    r.bananas0 == null ? '<span class="dim">—</span>' : String(r.bananas0),
    r.outOfBananas0 == null ? '<span class="dim">—</span>' : `${r.outOfBananas0}%`,
  ];
  const line = (label, r) => [
    label,
    fmt(r.n),
    r.paid ? `${fmt(r.paid)} <span class="dim">(${r.paidPct}%)</span>` : '<span class="dim">0</span>',
    r.revenuePerUser == null ? '<span class="dim">—</span>' : `฿${r.revenuePerUser}`,
    ...keys.map((k) => cell(r, k)),
    r.acts0 == null ? '<span class="dim">—</span>' : String(r.acts0),
    r.acts7 == null ? '<span class="dim">—</span>' : String(r.acts7),
    ...banana(r),
  ];
  const chip = (v, label) =>
    `<button type="button" class="chip${tier === v ? ' active' : ''}" data-cohort-tier="${v}">${label}</button>`;
  // Biggest gaps vs overall → quick read of who drops and who comes back.
  const flags = [];
  for (const [dim, title] of COHORT_DIMS) {
    for (const r of d.segments[dim] || []) {
      if (r.d1 != null && o.d1 != null && Math.abs(r.d1 - o.d1) >= 8) {
        flags.push({ gap: Math.abs(r.d1 - o.d1), text: `${title} = <b>${escapeHtml(r.value)}</b>: D1 ${r.d1}% (${r.d1 > o.d1 ? '+' : ''}${(r.d1 - o.d1).toFixed(1)} pts, n=${fmt(r.n)})` });
      }
      if (r.comeback != null && o.comeback != null && r.comeback - o.comeback >= 5) {
        flags.push({ gap: r.comeback - o.comeback, text: `${title} = <b>${escapeHtml(r.value)}</b>: comeback ${r.comeback}% vs ${o.comeback}%` });
      }
    }
  }
  flags.sort((a, b) => b.gap - a.gap);
  return `
    <section class="panel">
      <h2>Cohorts · first week</h2>
      <p class="chart-note dim">New users who finished onboarding, signup day ${escapeHtml(d.from)} → ${escapeHtml(d.to)} (Bangkok). Active = any learning activity (lesson, path mini-game, clip, event, Live Talk) on that calendar day; a day counts only once it is over.
        <b>Drop after D1</b> = came back on D1 but not D2 or D3. <b>Comeback</b> = away on D1 and D2, back on any day 3–7. Green/red = ±5 pts vs overall. Groups under ${fmt(d.minN)} users are hidden. <b>฿ / user</b> = average revenue per person (store + presale, renewals included, sandbox excluded). Activities = average lessons, mini-games, clips, events and Live Talk joins per user (D0–7: users whose day 7 is over). 🍌 = bananas spent on signup day, and share who ended that day with 0 bananas.</p>
      <div class="presets" style="margin:8px 0 12px">${chip('all', 'All')}${chip('paid', 'Paid')}${chip('free', 'Free')}</div>
      ${table(head, [line('<b>Overall</b>', o)])}
    </section>
    <section class="panel">
      <h2>Paid vs free</h2>
      <p class="chart-note dim">Paid = a non-sandbox store or presale subscription at any time.</p>
      ${table(head, (d.paidVsFree || []).map((r) => line(escapeHtml(r.value), r)))}
    </section>
    ${flags.length ? `<section class="panel"><h2>Stand-out groups</h2><ul>${flags.slice(0, 10).map((f) => `<li>${f.text}</li>`).join('')}</ul></section>` : ''}
    ${COHORT_DIMS.map(([dim, title]) => `
      <section class="panel">
        <h2>${escapeHtml(title)}</h2>
        ${table(head, (d.segments[dim] || []).map((r) => line(escapeHtml(r.value), r)))}
      </section>`).join('')}`;
}

function abRangeNote(d, label) {
  const from = d.range?.from || d.from || els.fromDate.value;
  const to = d.range?.to || d.to || els.toDate.value;
  return `showing ${escapeHtml(label)} ${escapeHtml(from)} → ${escapeHtml(to)} (Bangkok)`;
}

async function renderAbTests() {
  const [paywall, notify, banana, ads, day0] = await Promise.all([
    renderPaywallAb(),
    renderNotifyAskAb(),
    renderBananaAb(),
    renderAdsBananaAb(),
    renderDay0BananaAb(),
  ]);
  return paywall + notify + banana + ads + day0;
}

async function renderNotifyAskAb() {
  let d;
  try {
    d = await apiGet('/admin/metrics/ab/notify-ask');
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>Notification ask timing</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/ab/notify-ask)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const cell = (m) => (m ? `${m.pct == null ? '—' : `${m.pct}%`} <span class="dim">(${fmt(m.x)}/${fmt(m.n)})</span>` : '—');
  const lift = (m) => (m?.a?.pct != null && m?.b?.pct != null ? `${(m.b.pct - m.a.pct > 0 ? '+' : '')}${(m.b.pct - m.a.pct).toFixed(1)} pts` : '—');
  const verdict = (m) => {
    if (m?.pValue == null) return '<span class="dim">not enough data</span>';
    if (m.pValue < 0.05) return `<b>significant</b> <span class="dim">p=${m.pValue}</span>`;
    return `<span class="dim">no clear difference · p=${m.pValue}</span>`;
  };
  const a = d.users.A || 0;
  const b = d.users.B || 0;
  const progress = Math.min(100, Math.round((Math.min(a, b) / (d.targetPerArm || 1)) * 100));
  return `
    <section class="panel">
      <h2>${escapeHtml(d.title)} <span class="dim" style="font-size:13px">${escapeHtml(d.experiment)}</span></h2>
      <p class="chart-note dim">Status: <b>${d.enabled ? 'running' : 'stopped (everyone: after placement)'}</b> · new users from ${escapeHtml(new Date(d.start).toLocaleString('th-TH', { timeZone: 'Asia/Bangkok' }))} split 50/50 · same v3 screen, max 2 asks (2nd after a Lesson on a later day) · granted = push token saved within 3 days of signup</p>
      <div class="kpi-row">
        ${kpiCard('A · after placement', fmt(a), false, escapeHtml(d.arms.A))}
        ${kpiCard('B · after 1st lesson', fmt(b), false, escapeHtml(d.arms.B))}
        ${kpiCard('Sample progress', `${progress}%`, false, `target ~${fmt(d.targetPerArm)} users per arm (detects ±10 pts)`)}
      </div>
      ${table(
        ['Metric', 'A · after placement', 'B · after 1st lesson', 'B − A', 'Verdict'],
        [
          ['Notifications allowed ≤ 3 days', d.metrics.granted3d],
          ['D1 retention', d.metrics.d1],
          ['D3 retention', d.metrics.d3],
        ].map(([label, m]) => [label, cell(m?.a), cell(m?.b), lift(m), verdict(m)]),
      )}
      <p class="chart-note dim">Allowed ever (any time): A ${fmt(d.grantedEver.A)} · B ${fmt(d.grantedEver.B)}</p>
    </section>`;
}

async function renderPaywallAb() {
  let d;
  try {
    d = await apiGet('/admin/metrics/ab/paywall');
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>Paywall default plan</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/ab/paywall)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const keys = ['A', 'B', 'D'];
  const money = (v) => (v == null ? '—' : `฿${fmt(v)}`);
  const products = (r) =>
    Object.entries(r.byProduct || {})
      .map(([k, v]) => `${escapeHtml(k)} ×${v}`)
      .join(', ') || '<span class="dim">—</span>';
  const p = (v) => (v == null ? '<span class="dim">—</span>' : v < 0.05 ? `<b>${v}</b>` : `<span class="dim">${v}</span>`);
  const rows = keys.map((k) => {
    const r = d.results[k] || {};
    return [
      `<b>${k}</b> · ${escapeHtml(d.arms[k] || '')}`,
      fmt(r.users || 0),
      fmt(r.buyers || 0),
      r.conversion == null ? '—' : `${r.conversion}%`,
      money(r.revenueThb),
      r.revenuePerUser == null ? '—' : `฿${r.revenuePerUser}`,
      products(r),
      p(r.pValueVsA),
    ];
  });
  const segTable = (dim, title) => {
    const list = (d.segments?.[dim] || []).filter((s) => keys.reduce((n, k) => n + (s.arms[k]?.users || 0), 0) >= 10);
    if (!list.length) return '';
    return `<h3 style="margin-top:16px">${title}</h3>${table(
      ['Group', ...keys.map((k) => `${k} buyers / users`), ...keys.map((k) => `${k} ฿/user`)],
      list.map((s) => [
        escapeHtml(s.value),
        ...keys.map((k) => (s.arms[k] ? `${fmt(s.arms[k].buyers)} / ${fmt(s.arms[k].users)}` : '—')),
        ...keys.map((k) => (s.arms[k]?.revenuePerUser == null ? '—' : `฿${s.arms[k].revenuePerUser}`)),
      ]),
    )}`;
  };
  return `
    <section class="panel">
      <h2>${escapeHtml(d.title)} <span class="dim" style="font-size:13px">${escapeHtml(d.experiment)}</span></h2>
      <p class="chart-note dim">Status: <b>${d.enabled ? 'running' : 'stopped (app preselects Pro yearly)'}</b> · from ${escapeHtml(new Date(d.start).toLocaleString('th-TH', { timeZone: 'Asia/Bangkok' }))} · Android preselects A or D, iOS preselects A or B (all plans stay visible) · buyer = real store subscription after first exposure · checkout rate per arm: GA <code>membership_purchase_started</code> by <code>paywall_arm</code></p>
      ${table(['Arm', 'Users', 'Buyers', 'Conversion', 'Revenue', '฿ / user', 'Products bought', 'p vs A'], rows)}
      ${segTable('age', 'By age')}
      ${segTable('band', 'By placement band')}
      ${segTable('platform', 'By platform')}
    </section>`;
}

async function renderBananaAb() {
  let d;
  try {
    d = await apiGet('/admin/metrics/ab/banana-bonus');
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>A/B Tests</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/ab/banana-bonus)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const n = (v, digits = 1) => (v == null ? '—' : Number(v).toFixed(digits));
  const cell = (m) => (m ? `${m.pct == null ? '—' : `${m.pct}%`} <span class="dim">(${fmt(m.x)}/${fmt(m.n)})</span>` : '—');
  const lift = (m) => (m?.a?.pct != null && m?.b?.pct != null ? `${(m.b.pct - m.a.pct > 0 ? '+' : '')}${(m.b.pct - m.a.pct).toFixed(1)} pts` : '—');
  const verdict = (m) => {
    if (m?.pValue == null) return '<span class="dim">not enough data</span>';
    if (m.pValue < 0.05) return `<b>significant</b> <span class="dim">p=${m.pValue}</span>`;
    return `<span class="dim">no clear difference · p=${m.pValue}</span>`;
  };
  const rows = [
    ['D1 retention', d.metrics.d1],
    ['D3 retention', d.metrics.d3],
    ['D7 retention', d.metrics.d7],
    ['Subscribed within 7 days', d.metrics.subscribed7d],
  ];
  const a = d.users.A || 0;
  const b = d.users.B || 0;
  const progress = Math.min(100, Math.round((Math.min(a, b) / (d.targetPerArm || 1)) * 100));
  return `
    <section class="panel">
      <h2>${escapeHtml(d.title)} <span class="dim" style="font-size:13px">${escapeHtml(d.experiment)}</span></h2>
      <p class="chart-note dim">Status: <b>${d.enabled ? 'running' : 'stopped (no new users join)'}</b> · new users from ${escapeHtml(new Date(d.start).toLocaleString('th-TH', { timeZone: 'Asia/Bangkok' }))} are split 50/50 · retention = a learning session on that day (Bangkok), counted once the day is over</p>
      <div class="kpi-row">
        ${kpiCard('A · control', fmt(a), false, escapeHtml(d.arms.A))}
        ${kpiCard('B · bonus', fmt(b), false, escapeHtml(d.arms.B))}
        ${kpiCard('Sample progress', `${progress}%`, false, `target ~${fmt(d.targetPerArm)} users per arm (detects ±8 pts on D1)`)}
      </div>
    </section>
    <section class="panel">
      <h2>Results</h2>
      ${table(
        ['Metric', 'A · no bonus', 'B · bonus', 'B − A', 'Verdict'],
        [
          ...rows.map(([label, m]) => [label, cell(m.a), cell(m.b), lift(m), verdict(m)]),
          ['Sessions on day 0 (avg)', n(d.day0Sessions.A), n(d.day0Sessions.B), '—', ''],
          ['Bananas spent on day 0 (avg)', n(d.day0BananasSpent.A), n(d.day0BananasSpent.B), '—', ''],
        ],
      )}
      <p class="dim">Decide on D1 / D3 once both arms reach the target. Subscriptions are too few (~1–2%) to call from this test — read them as a direction only. To stop: set <code>BANANA_BONUS_AB=off</code> on the API (users already in a group keep it).</p>
    </section>
  `;
}

async function renderAdsBananaAb() {
  let d;
  try {
    d = await apiGet('/admin/metrics/ab/ads-banana');
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>Rewarded ads for bananas</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/ab/ads-banana)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const n = (v, digits = 1) => (v == null ? '—' : Number(v).toFixed(digits));
  const cell = (m) => (m ? `${m.pct == null ? '—' : `${m.pct}%`} <span class="dim">(${fmt(m.x)}/${fmt(m.n)})</span>` : '—');
  const lift = (m) => (m?.a?.pct != null && m?.b?.pct != null ? `${(m.b.pct - m.a.pct > 0 ? '+' : '')}${(m.b.pct - m.a.pct).toFixed(1)} pts` : '—');
  const verdict = (m) => {
    if (m?.pValue == null) return '<span class="dim">not enough data</span>';
    if (m.pValue < 0.05) return `<b>significant</b> <span class="dim">p=${m.pValue}</span>`;
    return `<span class="dim">no clear difference · p=${m.pValue}</span>`;
  };
  const rows = [
    ['D1 retention', d.metrics.d1],
    ['D3 retention', d.metrics.d3],
    ['D7 retention', d.metrics.d7],
    ['Subscribed within 7 days', d.metrics.subscribed7d],
  ];
  const a = d.users.A || 0;
  const b = d.users.B || 0;
  const progress = Math.min(100, Math.round((Math.min(a, b) / (d.targetPerArm || 1)) * 100));
  const subscriptionDays = new Map();
  for (const row of d.subscriptionDays || []) {
    const day = Number(row.day);
    const key = `${row.date}|${day}`;
    const entry = subscriptionDays.get(key) || { date: row.date, day, A: 0, B: 0 };
    if (row.arm === 'A' || row.arm === 'B') entry[row.arm] += Number(row.subscribers) || 0;
    subscriptionDays.set(key, entry);
  }
  const subscriptionDayRows = [...subscriptionDays.values()]
    .sort((x, y) => y.date.localeCompare(x.date) || x.day - y.day)
    .map((row) => [escapeHtml(row.date), `D${row.day}`, fmt(row.A), fmt(row.B)]);
  return `
    <section class="panel">
      <h2>${escapeHtml(d.title)} <span class="dim" style="font-size:13px">${escapeHtml(d.experiment)}</span></h2>
      <p class="chart-note dim">Status: <b>${d.enabled ? 'running' : 'stopped (no new users join)'}</b> · new free users from ${escapeHtml(new Date(d.start).toLocaleString('th-TH', { timeZone: 'Asia/Bangkok' }))} are split A 20% / B 80% · people already in a group keep it · A keeps free cap 5 and no ads · B uses free cap 3 and up to 3 rewarded ads a day · ${abRangeNote(d, 'arm day')}</p>
      <div class="kpi-row">
        ${kpiCard('A · control', fmt(a), false, escapeHtml(d.arms.A))}
        ${kpiCard('B · ads', fmt(b), false, escapeHtml(d.arms.B))}
        ${kpiCard('Sample progress', `${progress}%`, false, `target ~${fmt(d.targetPerArm)} users per arm`)}
      </div>
    </section>
    <section class="panel">
      <h2>Results</h2>
      ${table(
        ['Metric', 'A · cap 5', 'B · cap 3 + ads', 'B − A', 'Verdict'],
        [
          ...rows.map(([label, m]) => [label, cell(m.a), cell(m.b), lift(m), verdict(m)]),
          ['Sessions on day 0 (avg)', n(d.day0Sessions.A), n(d.day0Sessions.B), '—', ''],
          ['Bananas spent on day 0 (avg)', n(d.day0BananasSpent.A), n(d.day0BananasSpent.B), '—', ''],
          ['Rewarded watches', fmt(d.rewardedWatches?.A || 0), fmt(d.rewardedWatches?.B || 0), '—', ''],
          ['Users who watched', fmt(d.rewardedWatchers?.A || 0), fmt(d.rewardedWatchers?.B || 0), '—', ''],
        ],
      )}
      <h3 style="margin-top:20px">Subscription dates</h3>
      <p class="chart-note dim">First real store subscription per user, within 7 days after joining an arm. Dates use Bangkok time; D0 is the day the arm was assigned. Recent conversions appear here before the 7-day metric above matures.</p>
      ${!Array.isArray(d.subscriptionDays)
        ? '<p class="empty">Need API deploy for subscription dates.</p>'
        : subscriptionDayRows.length
          ? table(['Subscribed on (Bangkok)', 'Arm day', 'A · cap 5', 'B · cap 3 + ads'], subscriptionDayRows)
          : '<p class="empty">No subscriptions in this arm-date range yet.</p>'}
      <p class="dim">To stop assigning new users: set <code>ADS_BANANA_AB=off</code> on the API. Users already in a group keep it.</p>
    </section>
  `;
}

async function renderDay0BananaAb() {
  let d;
  try {
    d = await apiGet('/admin/metrics/ab/day0-banana');
  } catch (err) {
    const m = String(err.message || err);
    return `<section class="panel"><h2>First-day bananas</h2><p class="empty">${
      m.includes('404') ? 'Need API deploy (admin/metrics/ab/day0-banana)' : escapeHtml(m.slice(0, 200))
    }</p></section>`;
  }
  const n = (v, digits = 1) => (v == null ? '—' : Number(v).toFixed(digits));
  const cell = (m) => (m ? `${m.pct == null ? '—' : `${m.pct}%`} <span class="dim">(${fmt(m.x)}/${fmt(m.n)})</span>` : '—');
  const lift = (m) => (m?.a?.pct != null && m?.b?.pct != null ? `${(m.b.pct - m.a.pct > 0 ? '+' : '')}${(m.b.pct - m.a.pct).toFixed(1)} pts` : '—');
  const verdict = (m) => {
    if (m?.pValue == null) return '<span class="dim">not enough data</span>';
    if (m.pValue < 0.05) return `<b>significant</b> <span class="dim">p=${m.pValue}</span>`;
    return `<span class="dim">no clear difference · p=${m.pValue}</span>`;
  };
  const rows = [
    ['D1 retention', d.metrics.d1],
    ['D3 retention', d.metrics.d3],
    ['D7 retention', d.metrics.d7],
    ['Subscribed within 7 days', d.metrics.subscribed7d],
  ];
  const a = d.users.A || 0;
  const b = d.users.B || 0;
  const progress = Math.min(100, Math.round((Math.min(a, b) / (d.targetPerArm || 1)) * 100));
  return `
    <section class="panel">
      <h2>${escapeHtml(d.title)} <span class="dim" style="font-size:13px">${escapeHtml(d.experiment)}</span></h2>
      <p class="chart-note dim">Status: <b>${d.enabled ? 'running' : 'stopped (no new users join)'}</b> · new free users from ${escapeHtml(new Date(d.start).toLocaleString('th-TH', { timeZone: 'Asia/Bangkok' }))} are split 50/50 · A keeps 7 bananas on day 0 · B gets 6 · ads arm B stays out · ${abRangeNote(d, 'arm day')}</p>
      <div class="kpi-row">
        ${kpiCard('A · 7 bananas', fmt(a), false, escapeHtml(d.arms.A))}
        ${kpiCard('B · 6 bananas', fmt(b), false, escapeHtml(d.arms.B))}
        ${kpiCard('Sample progress', `${progress}%`, false, `target ~${fmt(d.targetPerArm)} users per arm`)}
      </div>
    </section>
    <section class="panel">
      <h2>Results</h2>
      ${table(
        ['Metric', 'A · 7 bananas', 'B · 6 bananas', 'B − A', 'Verdict'],
        [
          ...rows.map(([label, m]) => [label, cell(m.a), cell(m.b), lift(m), verdict(m)]),
          ['Sessions on day 0 (avg)', n(d.day0Sessions.A), n(d.day0Sessions.B), '—', ''],
          ['Bananas spent on day 0 (avg)', n(d.day0BananasSpent.A), n(d.day0BananasSpent.B), '—', ''],
        ],
      )}
      <p class="dim">To stop assigning new users: set <code>DAY0_BANANA_AB=off</code> on the API. Users already in a group keep it.</p>
    </section>
  `;
}

/** Bangkok calendar date as YYYY-MM-DD. */
function bangkokToday() {
  return new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Bangkok' });
}

function bangkokMonthStart(isoDay = bangkokToday()) {
  return `${isoDay.slice(0, 7)}-01`;
}

function ensureCfoCustomRange() {
  if (!state.cfoTo) state.cfoTo = bangkokToday();
  if (!state.cfoFrom) state.cfoFrom = bangkokMonthStart(state.cfoTo);
}

/**
 * CFO metrics. Query uses Bangkok period/compare, not the header UTC range.
 * Extra header filters still travel with apiGet; the CFO endpoint may ignore them.
 */
async function apiGetCfo() {
  ensureCfoCustomRange();
  const extra = {
    period: state.cfoPeriod,
    compare: state.cfoCompare,
  };
  if (state.cfoPeriod === 'custom') {
    extra.from = state.cfoFrom;
    extra.to = state.cfoTo;
  }
  return apiGet('/admin/metrics/cfo', extra);
}

const CFO_REASON_TEXT = {
  in_app_ads_are_bananas: 'Rewarded ads grant bananas, not cash',
  admob_earnings_unavailable: 'AdMob earnings unavailable',
  missing_api_cost: 'Gemini bill unreadable',
  gemini_bill_unread: 'Gemini bill unreadable',
  gemini_bill_monthly_only: 'Gemini bill is monthly only',
  missing_facebook_ads: 'Facebook ad spend missing',
  missing_other_ads: 'Other-channel ad spend missing',
  missing_ads_cost: 'Ad cost missing',
  missing_fx_rate: 'USD/THB rate missing',
  missing_fixed_cost: 'Fixed cost missing',
  missing_store_list_price: 'Store list price missing',
  missing_revenue: 'Revenue missing',
  missing_store_fee: 'Store fee missing',
  missing_net_revenue: 'Net revenue missing',
  missing_contribution: 'Contribution missing',
  missing_operating_profit: 'Operating profit missing',
  missing_live_talk_sessions: 'Live Talk sessions missing',
  missing_live_talk_cost: 'Live Talk cost missing',
  missing_previous_month_revenue: 'Previous month revenue missing',
  unattributed: 'Unattributed — Meta spend is not joined to users',
  not_in_system: 'Not in the system',
  tts_cost_unavailable: 'TTS billed cost unavailable',
  stt_cost_unavailable: 'STT billed cost unavailable',
  live_talk_billed_cost_unavailable: 'Live Talk billed cost unavailable',
  per_item_api_estimate_unavailable: 'Per-item API estimate unavailable',
  cohort_window_incomplete: 'Bangkok cohort window is not over',
  zero_denominator: 'Denominator is zero',
  channel_spend_or_installs_incomplete: 'Channel spend or installs incomplete for every day',
  ga_unavailable: 'GA unread',
  forecast_is_current_month_only: 'Forecast is current month only',
  self_reported_spend_unattributed: 'Self-reported source has no joined spend',
  spend_not_joined_to_segment: 'Spend is not joined to this segment',
  llm_usage_unavailable: 'LLM usage unavailable',
  invalid_input: 'Invalid input',
};

function cfoReasonText(reason) {
  if (!reason) return 'Unavailable';
  const short = CFO_REASON_TEXT[reason];
  return short ? `${short} (${reason})` : String(reason);
}

/** `{ status: 'ok', value }` or `{ status: 'na', reason }`. Zero stays a real value. */
function cfoFigure(raw, fallbackReason = 'Not in API response') {
  if (raw == null) return { na: true, reason: fallbackReason };
  if (typeof raw !== 'object') return { na: true, reason: fallbackReason };
  if (raw.status === 'na') return { na: true, reason: raw.reason || fallbackReason };
  if (raw.status === 'ok' && Number.isFinite(Number(raw.value))) {
    return { na: false, value: Number(raw.value) };
  }
  return { na: true, reason: raw.reason || fallbackReason };
}

function cfoCompared(raw, fallbackReason = 'Not in API response') {
  if (!raw || typeof raw !== 'object' || raw.current == null) {
    const missing = { na: true, reason: fallbackReason };
    return {
      current: missing,
      previous: missing,
      changePct: missing,
      unit: 'count',
      definition: '',
      label: '',
      partial: false,
      unknown: [],
    };
  }
  return {
    current: cfoFigure(raw.current, fallbackReason),
    previous: cfoFigure(raw.previous, 'Comparison missing'),
    changePct: cfoFigure(raw.changePct, 'Change missing'),
    unit: raw.unit || 'count',
    definition: raw.definition || '',
    label: raw.label || '',
    partial: raw.partial === true,
    unknown: Array.isArray(raw.unknown) ? raw.unknown : [],
  };
}

function cfoNaHtml(reason) {
  return `<span class="cfo-na">N/A</span><span class="cfo-reason">${escapeHtml(cfoReasonText(reason))}</span>`;
}

function cfoFormatUnit(value, unit) {
  if (unit === 'thb') return fmtThb(value);
  if (unit === 'ratio') return `${fmt(value * 100, { maximumFractionDigits: 1 })}%`;
  if (unit === 'percent') return `${fmt(value, { maximumFractionDigits: 1 })}%`;
  return fmt(value);
}

function cfoDisplayFigure(raw, unit, fallbackReason) {
  const fig = cfoFigure(raw, fallbackReason);
  if (fig.na) return cfoNaHtml(fig.reason);
  return cfoFormatUnit(fig.value, unit);
}

function cfoCsvFigure(raw, fallbackReason) {
  const fig = cfoFigure(raw, fallbackReason);
  if (fig.na) return `N/A: ${fig.reason || fallbackReason}`;
  return fig.value;
}

function cfoKpiCard(label, compared) {
  const m = cfoCompared(compared, `${label} missing`);
  const value = m.current.na ? cfoNaHtml(m.current.reason) : cfoFormatUnit(m.current.value, m.unit);
  const bits = [];
  if (m.definition) bits.push(escapeHtml(m.definition));
  if (m.label === 'utc_active_day') bits.push('utc_active_day');
  if (m.label === 'database_accounts') bits.push('database accounts, not store installs');
  if (m.partial && Array.isArray(m.unknown) && m.unknown.length) {
    bits.push(`known cost only · unknown ${m.unknown.map((item) => escapeHtml(item)).join(', ')}`);
  }
  if (!m.current.na) {
    bits.push(
      m.previous.na
        ? `compare ${cfoNaHtml(m.previous.reason)}`
        : `compare ${cfoFormatUnit(m.previous.value, m.unit)}`,
    );
  }
  const delta = m.current.na || m.changePct.na ? '' : deltaHtml(Math.round(m.changePct.value * 10) / 10);
  const changeNote =
    !m.current.na && m.changePct.na ? `change ${cfoNaHtml(m.changePct.reason)}` : '';
  const sub = [...bits, changeNote].filter(Boolean).join(' · ');
  return `<div class="kpi"><div class="label">${label}</div><div class="value">${value}</div>${delta}${
    sub ? `<div class="sub">${sub}</div>` : ''
  }</div>`;
}

function cfoToolbarHtml() {
  ensureCfoCustomRange();
  const periods = [
    ['daily', 'Daily'],
    ['weekly', 'Weekly'],
    ['monthly', 'Monthly'],
    ['custom', 'Custom'],
  ];
  const compares = [
    ['previous_period', 'Previous period'],
    ['previous_month', 'Previous month'],
  ];
  return `<div class="cfo-toolbar">
    <div>
      <div class="muted" style="font-size:0.75rem;margin-bottom:6px">Period · Asia/Bangkok</div>
      <div class="presets">${periods
        .map(
          ([id, label]) =>
            `<button type="button" class="chip ${state.cfoPeriod === id ? 'active' : ''}" data-cfo-period="${id}">${label}</button>`,
        )
        .join('')}</div>
    </div>
    <div>
      <div class="muted" style="font-size:0.75rem;margin-bottom:6px">Compare</div>
      <div class="presets">${compares
        .map(
          ([id, label]) =>
            `<button type="button" class="chip ${state.cfoCompare === id ? 'active' : ''}" data-cfo-compare="${id}">${label}</button>`,
        )
        .join('')}</div>
    </div>
    ${
      state.cfoPeriod === 'custom'
        ? `<label class="field">From<input type="date" id="cfo-from" value="${escapeHtml(state.cfoFrom)}" /></label>
           <label class="field">To<input type="date" id="cfo-to" value="${escapeHtml(state.cfoTo)}" /></label>
           <button type="button" class="chip" data-cfo-apply>Apply range</button>`
        : ''
    }
  </div>`;
}

function cfoFreshStamp(source, missingReason) {
  if (!source) return cfoNaHtml(missingReason || 'Timestamp not returned');
  if (source.asOf) {
    const shown = fmtDateTime(source.asOf);
    if (shown && shown !== '—') return escapeHtml(shown);
  }
  return cfoNaHtml(source.note || missingReason || 'Timestamp not returned');
}

function cfoFreshnessHtml(data) {
  const freshness = data?.freshness || {};
  const items = [
    ['Accounting', cfoFreshStamp(freshness.accounts, 'Account timestamp missing')],
    ['Facebook ads', cfoFreshStamp(freshness.facebookAds, 'Facebook ads timestamp missing')],
    ['AdMob earnings', cfoFreshStamp(freshness.admobRevenue, 'AdMob earnings timestamp missing')],
    [
      'Gemini bill',
      freshness.geminiBill?.available === false
        ? cfoNaHtml(freshness.geminiBill.note || 'gemini_bill_unread')
        : cfoFreshStamp(freshness.geminiBill, 'gemini_bill_unread'),
    ],
    [
      'GA',
      freshness.ga?.available === false
        ? cfoNaHtml(freshness.ga.note || 'ga_unavailable')
        : cfoFreshStamp(freshness.ga, 'ga_unavailable'),
    ],
  ];
  return `<div class="cfo-freshness">${items
    .map(
      ([label, value]) =>
        `<div class="cfo-fresh"><span class="label">${label}</span><span class="value">${value}</span></div>`,
    )
    .join('')}</div>`;
}

function cfoPanel(title, tableId, note, inner) {
  return `<section class="panel">
    <div class="panel-head">
      <h2>${title}</h2>
      <button type="button" class="btn ghost" data-cfo-export="${tableId}">Export CSV</button>
    </div>
    ${note ? `<p class="chart-note dim">${note}</p>` : ''}
    ${inner}
  </section>`;
}

const CFO_KPI_ORDER = [
  ['installs', 'Installs'],
  ['activated', 'Activated'],
  ['dau', 'DAU'],
  ['wau', 'WAU'],
  ['mau', 'MAU'],
  ['revenueThb', 'Revenue'],
  ['storeFeeThb', 'Store fee'],
  ['netRevenueThb', 'Net revenue'],
  ['adsCostThb', 'Ad spend'],
  ['apiCostThb', 'API cost'],
  ['fixedCostThb', 'Fixed cost'],
  ['liveTalkCostThb', 'Live Talk'],
  ['contributionThb', 'Contribution'],
  ['operatingProfitThb', 'Operating profit'],
  ['profitMargin', 'Margin'],
  ['monthEndRevenueForecastThb', 'Month-end forecast'],
  ['inAppAdRevenueThb', 'In-app ad revenue'],
];

function cfoSegmentTables(data) {
  const segments = data.segments || {};
  return [
    ['source', 'Survey source', segments.source],
    ['paidOrganic', 'Paid vs organic', segments.paidOrganic],
    ['gender', 'Gender', segments.gender],
    ['age', 'Age', segments.age],
    ['platform', 'OS', segments.platform],
  ];
}

function cfoUnavailableRows(data) {
  const rows = [];
  const unavailable = data.segments?.unavailable || {};
  for (const [key, fig] of Object.entries(unavailable)) {
    const parsed = cfoFigure(fig, 'not_in_system');
    rows.push([key, parsed.na ? parsed.reason : 'not_in_system']);
  }
  const apiMissing = data.apiCost?.unavailable || {};
  for (const [key, fig] of Object.entries(apiMissing)) {
    const parsed = cfoFigure(fig, `${key}_unavailable`);
    rows.push([key, parsed.na ? parsed.reason : `${key}_unavailable`]);
  }
  if (!rows.length) {
    return [
      ['campaign', 'not_in_system'],
      ['adSet', 'not_in_system'],
      ['creative', 'not_in_system'],
      ['country', 'not_in_system'],
      ['placement', 'not_in_system'],
    ];
  }
  return rows;
}

function cfoLlmUsageRows(llmUsage) {
  if (!llmUsage || llmUsage.status === 'na') {
    return [['LLM usage', cfoDisplayFigure(llmUsage, 'count', 'llm_usage_unavailable')]];
  }
  const rows = [
    ['Calls', fmt(llmUsage.calls)],
    ['Errors', fmt(llmUsage.errors)],
  ];
  for (const row of llmUsage.byProvider || []) {
    rows.push([
      `${row.provider || 'provider'} / ${row.model || 'model'}`,
      `${fmt(row.calls)} calls · ${fmt(row.errors)} errors`,
    ]);
  }
  for (const [name, row] of Object.entries(llmUsage.hedge || {})) {
    rows.push([`Hedge ${name}`, `${fmt(row.calls)} calls · ${fmt(row.errors)} errors`]);
  }
  for (const row of llmUsage.timeoutFallback || []) {
    rows.push([
      `Fallback ${row.provider || ''}`.trim(),
      `${fmt(row.calls)} calls · ${fmt(row.errors)} errors`,
    ]);
  }
  return rows;
}

function renderCfoBody(data) {
  const kpis = data.kpis || {};
  const target = data.target || {};
  const scorecard = Array.isArray(data.scorecard) ? data.scorecard : [];
  const funnel = data.funnel || {};
  const steps = Array.isArray(funnel.steps) ? funnel.steps : [];
  const period = data.period || {};
  const comparePeriod = data.comparePeriod || {};
  const notes = data.notes || {};
  const biggest = data.growth?.biggestFunnelDrop;
  const windowLabel = [period.from, period.to].filter(Boolean).join(' → ') || state.cfoPeriod;
  const compareLabel = [comparePeriod.from, comparePeriod.to].filter(Boolean).join(' → ') || state.cfoCompare;

  const kpiCards = CFO_KPI_ORDER.map(([key, label]) => cfoKpiCard(label, kpis[key])).join('');
  const kpiTable = table(
    ['KPI', 'Current', 'Compare', 'Change %', 'Unit', 'Definition'],
    CFO_KPI_ORDER.map(([key, label]) => {
      const m = cfoCompared(kpis[key], `${key} missing`);
      return [
        label,
        m.current.na ? cfoNaHtml(m.current.reason) : String(m.current.value),
        m.previous.na ? cfoNaHtml(m.previous.reason) : String(m.previous.value),
        m.changePct.na ? cfoNaHtml(m.changePct.reason) : String(m.changePct.value),
        escapeHtml(m.unit),
        escapeHtml(m.definition),
      ];
    }),
  );

  const targetHtml = `<div class="kpi-row">
    ${cfoKpiCard('This month revenue', {
      current: target.thisMonthRevenueThb,
      previous: target.previousMonthRevenueThb,
      changePct: target.monthOverMonthChange?.status === 'ok'
        ? { status: 'ok', value: target.monthOverMonthChange.value * 100 }
        : target.monthOverMonthChange,
      unit: 'thb',
      definition: `Bangkok month ${target.month || ''} · ${target.daysElapsed ?? '—'} / ${target.daysInMonth ?? '—'} days`,
    })}
    <div class="kpi"><div class="label">2× revenue target</div><div class="value">${cfoDisplayFigure(
      target.revenueTargetThb,
      'thb',
      'missing_previous_month_revenue',
    )}</div><div class="sub">Previous month × 2</div></div>
    <div class="kpi"><div class="label">Target progress</div><div class="value">${cfoDisplayFigure(
      target.progress,
      'ratio',
      'zero_denominator',
    )}</div><div class="sub">This month ÷ (previous month × 2)</div></div>
    <div class="kpi"><div class="label">Month-over-month</div><div class="value">${cfoDisplayFigure(
      target.monthOverMonthChange,
      'ratio',
      'zero_denominator',
    )}</div></div>
  </div>`;

  const scorecardTable = table(
    [
      'Month',
      'New users',
      'Onboarded',
      'Revenue',
      'Store fee',
      'Ad spend',
      'Ad revenue',
      'API cost',
      'Fixed cost',
      'Live Talk',
      'Operating profit',
      'Revenue vs prior',
      '2× target',
    ],
    scorecard.map((row) => [
      escapeHtml(row.month || ''),
      fmt(row.newUsers),
      fmt(row.onboarded),
      cfoDisplayFigure(row.revenueThb, 'thb', 'missing_revenue'),
      cfoDisplayFigure(row.storeFeeThb, 'thb', 'missing_store_fee'),
      `${cfoDisplayFigure(row.adsThb, 'thb', 'missing_ads_cost')}${
        Array.isArray(row.adsUnknown) && row.adsUnknown.length
          ? `<div class="cfo-reason">unknown ${escapeHtml(row.adsUnknown.join(', '))}</div>`
          : ''
      }`,
      cfoDisplayFigure(row.adRevenueThb, 'thb', 'admob_earnings_unavailable'),
      cfoDisplayFigure(row.apiCostThb, 'thb', 'missing_api_cost'),
      cfoDisplayFigure(row.fixedCostThb, 'thb', 'missing_fixed_cost'),
      cfoDisplayFigure(row.liveTalkThb, 'thb', 'missing_live_talk_cost'),
      `${cfoDisplayFigure(row.operatingProfitThb, 'thb', 'missing_operating_profit')}${
        row.profitPartial ? '<div class="cfo-reason">known costs only</div>' : ''
      }`,
      cfoDisplayFigure(row.revenueChange, 'ratio', 'missing_previous_month_revenue'),
      cfoDisplayFigure(row.revenueTargetThb, 'thb', 'missing_previous_month_revenue'),
    ]),
  );

  const funnelRows = steps.map((step) => {
    const drop = cfoFigure(step.dropOff, 'Drop missing');
    const highlight =
      biggest && step.key === biggest.to ? `<b>${escapeHtml(step.label || step.key || '')}</b>` : escapeHtml(step.label || step.key || '');
    const base = cfoFigure(step.baseCount, '');
    const windowNote =
      (step.key === 'd1' && funnel.d1WindowIncomplete) || (step.key === 'd7' && funnel.d7WindowIncomplete)
        ? '<div class="cfo-reason">newer accounts are outside this cohort window</div>'
        : '';
    const baseNote = !base.na && step.conversionOf
      ? `<div class="cfo-reason">${escapeHtml(String(step.conversionOf).replaceAll('_', ' '))} · base ${fmt(base.value)}</div>`
      : '';
    return [
      `${highlight}${windowNote}`,
      cfoDisplayFigure(step.count, 'count', 'Count missing'),
      `${cfoDisplayFigure(step.conversion, 'ratio', 'zero_denominator')}${baseNote}`,
      drop.na ? cfoNaHtml(drop.reason) : cfoFormatUnit(drop.value, 'ratio'),
      cfoDisplayFigure(step.costPerPersonThb, 'thb', 'missing_ads_cost'),
    ];
  });

  const gaUsers = cfoFigure(funnel.gaFirstOpen?.users, 'ga_unavailable');
  const gaNote = funnel.gaFirstOpen?.note || 'GA first_open is a separate source. Do not add it to database accounts.';

  const segmentHtml = cfoSegmentTables(data)
    .map(([id, title, rows]) => {
      const list = Array.isArray(rows) ? rows : [];
      return cfoPanel(
        title,
        `segment-${id}`,
        id === 'source'
          ? 'Survey source spend is labeled self-reported. ROAS stays unattributed. CPI and CAC need complete daily spend and installs.'
          : 'Spend is not joined to this segment. ROAS stays unattributed.',
        `<div class="table-wrap">${table(
          ['Group', 'Users', 'Onboarded', 'Payers', 'Revenue', 'Revenue / user', 'D1', 'D7', 'Spend', 'CPI', 'CAC', 'ROAS'],
          list.map((row) => [
            escapeHtml(row.value || ''),
            fmt(row.users),
            fmt(row.onboarded),
            fmt(row.payers),
            fmtThb(row.revenueThb),
            row.revenuePerUserThb == null ? cfoNaHtml('zero_denominator') : `฿${fmt(row.revenuePerUserThb, { maximumFractionDigits: 1 })}`,
            `${cfoDisplayFigure(row.d1, 'ratio', 'cohort_window_incomplete')}${
              row.d1WindowIncomplete ? '<div class="cfo-reason">cohort_window_incomplete</div>' : ''
            }`,
            `${cfoDisplayFigure(row.d7, 'ratio', 'cohort_window_incomplete')}${
              row.d7WindowIncomplete ? '<div class="cfo-reason">cohort_window_incomplete</div>' : ''
            }`,
            `${cfoDisplayFigure(row.spendThb, 'thb', 'spend_not_joined_to_segment')}${
              row.spendLabel ? `<div class="cfo-reason">${escapeHtml(row.spendLabel)}</div>` : ''
            }`,
            cfoDisplayFigure(row.cpiThb, 'thb', 'channel_spend_or_installs_incomplete'),
            cfoDisplayFigure(row.cacThb, 'thb', 'channel_spend_or_installs_incomplete'),
            cfoDisplayFigure(row.roas, 'ratio', 'unattributed'),
          ]),
        )}</div>`,
      );
    })
    .join('');

  const apiCost = data.apiCost || {};
  const growth = data.growth || {};
  const ranked = Array.isArray(growth.rankedByRevenuePerUser) ? growth.rankedByRevenuePerUser : [];
  const paid = growth.paidVsOrganic?.paid || {};
  const organic = growth.paidVsOrganic?.organic || {};
  const pacing = growth.adSpendPacing || {};

  return `
    <p class="chart-note dim">CFO uses Asia/Bangkok. Window ${escapeHtml(windowLabel)} · compare ${escapeHtml(compareLabel)}${
      data.fx?.usdThb != null ? ` · USD/THB ${escapeHtml(String(data.fx.usdThb))} (${escapeHtml(data.fx.source || '')})` : ''
    }. ${escapeHtml(notes.installs || '')}</p>
    ${cfoToolbarHtml()}
    ${cfoFreshnessHtml(data)}
    ${cfoPanel(
      'KPI summary',
      'kpis',
      `${escapeHtml(notes.activeUsers || '')} ${escapeHtml(notes.revenue || '')} ${escapeHtml(notes.inAppAds || '')}`,
      `<div class="kpi-row">${kpiCards}</div><div class="table-wrap">${kpiTable}</div>`,
    )}
    ${cfoPanel(
      'Revenue target',
      'target',
      'Target is 2× previous-month list-price revenue. Progress and month-over-month change come from the API.',
      `${targetHtml}<div class="table-wrap">${table(
        ['Field', 'Value'],
        [
          ['Month', escapeHtml(target.month || '')],
          ['Days elapsed', fmt(target.daysElapsed)],
          ['Days in month', fmt(target.daysInMonth)],
          ['This month revenue', cfoDisplayFigure(target.thisMonthRevenueThb, 'thb', 'missing_revenue')],
          ['Previous month revenue', cfoDisplayFigure(target.previousMonthRevenueThb, 'thb', 'missing_previous_month_revenue')],
          ['2× target', cfoDisplayFigure(target.revenueTargetThb, 'thb', 'missing_previous_month_revenue')],
          ['Progress', cfoDisplayFigure(target.progress, 'ratio', 'zero_denominator')],
          ['Month-over-month change', cfoDisplayFigure(target.monthOverMonthChange, 'ratio', 'zero_denominator')],
        ],
      )}</div>`,
    )}
    ${cfoPanel(
      'Monthly scorecard',
      'scorecard',
      'As far back as accounting has data. Known ad spend is shown even when another channel is unknown. A missing Gemini bill stays N/A, not zero.',
      `<div class="table-wrap">${scorecardTable}</div>`,
    )}
    ${cfoPanel(
      'Funnel',
      'funnel',
      `${escapeHtml(funnel.cohort || 'Signup cohort in the selected Bangkok window')}. Paid conversion is paid accounts divided by new accounts. D1 and D7 each divide by the accounts old enough for that day. GA first_open is separate and is not added to database accounts.`,
      `<div class="table-wrap">${table(
        ['Step', 'Count', 'Conversion', 'Drop', 'Cost / person'],
        funnelRows,
      )}</div>
      <p class="chart-note dim">GA first_open: ${
        gaUsers.na ? cfoNaHtml(gaUsers.reason) : `${fmt(gaUsers.value)}`
      } · ${escapeHtml(gaNote)}</p>`,
    )}
    ${segmentHtml}
    ${cfoPanel(
      'API cost',
      'api-cost',
      'Gemini bill when readable. TTS, STT, billed Live Talk, and per-item estimates stay N/A.',
      `<div class="table-wrap">${table(
        ['Item', 'Value'],
        [
          ['Gemini bill', cfoDisplayFigure(apiCost.geminiBillThb, 'thb', 'missing_api_cost')],
          ...cfoLlmUsageRows(apiCost.llmUsage),
          ['TTS billed', cfoDisplayFigure(apiCost.unavailable?.tts, 'thb', 'tts_cost_unavailable')],
          ['STT billed', cfoDisplayFigure(apiCost.unavailable?.stt, 'thb', 'stt_cost_unavailable')],
          ['Live Talk billed', cfoDisplayFigure(apiCost.unavailable?.liveTalkBilled, 'thb', 'live_talk_billed_cost_unavailable')],
          ['Per-item estimate', cfoDisplayFigure(apiCost.unavailable?.perItemEstimate, 'thb', 'per_item_api_estimate_unavailable')],
        ],
      )}</div>`,
    )}
    ${cfoPanel(
      'Growth · revenue per user',
      'growth-groups',
      'Survey groups ranked by revenue per user. This is not attributed ROAS.',
      `<div class="table-wrap">${table(
        ['Group', 'Users', 'Revenue / user', 'Revenue'],
        ranked.map((row) => [
          escapeHtml(row.value || ''),
          fmt(row.users),
          row.revenuePerUserThb == null ? cfoNaHtml('zero_denominator') : `฿${fmt(row.revenuePerUserThb, { maximumFractionDigits: 1 })}`,
          fmtThb(row.revenueThb),
        ]),
      )}</div>`,
    )}
    ${cfoPanel(
      'Paid vs organic',
      'growth-paid-organic',
      'Retention and revenue from acquisitionDetail. Do not raise budget from ROAS that cannot be joined.',
      `<div class="table-wrap">${table(
        ['Group', 'Users', 'D1', 'D7', 'Revenue'],
        [
          ['paid', fmt(paid.users), cfoDisplayFigure(paid.d1, 'ratio', 'cohort_window_incomplete'), cfoDisplayFigure(paid.d7, 'ratio', 'cohort_window_incomplete'), fmtThb(paid.revenueThb)],
          ['organic', fmt(organic.users), cfoDisplayFigure(organic.d1, 'ratio', 'cohort_window_incomplete'), cfoDisplayFigure(organic.d7, 'ratio', 'cohort_window_incomplete'), fmtThb(organic.revenueThb)],
        ],
      )}</div>`,
    )}
    ${cfoPanel(
      'Funnel drop and ad-spend pace',
      'growth-pace',
      escapeHtml(pacing.note || 'Do not raise spend from ROAS. Meta spend is not joined to users.'),
      `<div class="table-wrap">${table(
        ['Signal', 'Value'],
        [
          [
            'Largest funnel drop',
            biggest
              ? `${escapeHtml(biggest.from)} → ${escapeHtml(biggest.to)} · ${cfoFormatUnit(biggest.dropOff, 'ratio')}`
              : cfoNaHtml('Funnel drop not available'),
          ],
          ['Ad spend to date', cfoDisplayFigure(pacing.spendToDateThb, 'thb', 'missing_ads_cost')],
          ['Projected month spend', cfoDisplayFigure(pacing.projectedMonthSpendThb, 'thb', 'missing_ads_cost')],
          ['Days elapsed', `${fmt(pacing.daysElapsed)} / ${fmt(pacing.daysInMonth)}`],
        ],
      )}</div>`,
    )}
    ${cfoPanel(
      'Not available in Phase 1',
      'unavailable',
      'These cuts are not in the product yet, so the page does not invent them.',
      `<div class="table-wrap">${table(
        ['Item', 'Reason'],
        cfoUnavailableRows(data).map(([item, reason]) => [escapeHtml(item), cfoNaHtml(reason)]),
      )}</div>`,
    )}
  `;
}

async function renderCfo() {
  state.cfoPayload = null;
  const chrome = `${cfoToolbarHtml()}`;
  let data;
  try {
    data = await apiGetCfo();
  } catch (err) {
    const m = String(err.message || err);
    const detail = m.includes('404') ? `Need API deploy (admin/metrics/cfo). ${m}` : m;
    return `${chrome}<section class="panel"><h2>CFO</h2><p class="error">Could not load CFO metrics.</p><p class="muted">${escapeHtml(detail.slice(0, 400))}</p><p class="muted">No figures are shown because the endpoint did not return data.</p></section>`;
  }
  if (!data || typeof data !== 'object' || !data.kpis) {
    return `${chrome}<section class="panel"><h2>CFO</h2><p class="error">CFO metrics response was empty or did not match the API contract.</p></section>`;
  }
  state.cfoPayload = data;
  return renderCfoBody(data);
}

function downloadCfoCsv(filename, headers, rows) {
  const csv = `\uFEFF${[headers.map(csvCell).join(','), ...rows.map((row) => row.map(csvCell).join(','))].join('\n')}\n`;
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8' });
  const link = document.createElement('a');
  link.href = URL.createObjectURL(blob);
  link.download = filename;
  link.click();
  URL.revokeObjectURL(link.href);
}

function exportCfoCsv(tableId) {
  const data = state.cfoPayload;
  if (!data) {
    alert('Export failed: CFO metrics are not loaded.');
    return;
  }
  const stamp = `${state.cfoPeriod}-${state.cfoCompare}`;
  if (tableId === 'kpis') {
    downloadCfoCsv(
      `cfo-kpis-${stamp}.csv`,
      ['kpi', 'current', 'previous', 'change_pct', 'unit', 'definition', 'current_reason', 'previous_reason', 'change_reason'],
      CFO_KPI_ORDER.map(([key]) => {
        const m = cfoCompared(data.kpis?.[key], `${key} missing`);
        return [
          key,
          m.current.na ? '' : m.current.value,
          m.previous.na ? '' : m.previous.value,
          m.changePct.na ? '' : m.changePct.value,
          m.unit,
          m.definition,
          m.current.na ? m.current.reason : '',
          m.previous.na ? m.previous.reason : '',
          m.changePct.na ? m.changePct.reason : '',
        ];
      }),
    );
    return;
  }
  if (tableId === 'target') {
    const target = data.target || {};
    downloadCfoCsv(
      `cfo-target-${stamp}.csv`,
      ['field', 'value', 'reason'],
      [
        ['month', target.month || '', ''],
        ['days_elapsed', target.daysElapsed ?? '', ''],
        ['days_in_month', target.daysInMonth ?? '', ''],
        ['this_month_revenue_thb', cfoCsvFigure(target.thisMonthRevenueThb, 'missing_revenue'), cfoFigure(target.thisMonthRevenueThb).na ? cfoFigure(target.thisMonthRevenueThb).reason : ''],
        ['previous_month_revenue_thb', cfoCsvFigure(target.previousMonthRevenueThb, 'missing_previous_month_revenue'), cfoFigure(target.previousMonthRevenueThb).na ? cfoFigure(target.previousMonthRevenueThb).reason : ''],
        ['revenue_target_thb', cfoCsvFigure(target.revenueTargetThb, 'missing_previous_month_revenue'), cfoFigure(target.revenueTargetThb).na ? cfoFigure(target.revenueTargetThb).reason : ''],
        ['progress', cfoCsvFigure(target.progress, 'zero_denominator'), cfoFigure(target.progress).na ? cfoFigure(target.progress).reason : ''],
        ['month_over_month_change', cfoCsvFigure(target.monthOverMonthChange, 'zero_denominator'), cfoFigure(target.monthOverMonthChange).na ? cfoFigure(target.monthOverMonthChange).reason : ''],
      ],
    );
    return;
  }
  if (tableId === 'scorecard') {
    downloadCfoCsv(
      `cfo-scorecard-${stamp}.csv`,
      ['month', 'new_users', 'onboarded', 'revenue_thb', 'store_fee_thb', 'ads_thb', 'ad_revenue_thb', 'api_cost_thb', 'fixed_cost_thb', 'live_talk_thb', 'operating_profit_thb', 'revenue_change', 'revenue_target_thb'],
      (data.scorecard || []).map((row) => [
        row.month || '',
        row.newUsers,
        row.onboarded,
        cfoCsvFigure(row.revenueThb, 'missing_revenue'),
        cfoCsvFigure(row.storeFeeThb, 'missing_store_fee'),
        cfoCsvFigure(row.adsThb, 'missing_ads_cost'),
        cfoCsvFigure(row.adRevenueThb, 'admob_earnings_unavailable'),
        cfoCsvFigure(row.apiCostThb, 'missing_api_cost'),
        cfoCsvFigure(row.fixedCostThb, 'missing_fixed_cost'),
        cfoCsvFigure(row.liveTalkThb, 'missing_live_talk_cost'),
        cfoCsvFigure(row.operatingProfitThb, 'missing_operating_profit'),
        cfoCsvFigure(row.revenueChange, 'missing_previous_month_revenue'),
        cfoCsvFigure(row.revenueTargetThb, 'missing_previous_month_revenue'),
      ]),
    );
    return;
  }
  if (tableId === 'funnel') {
    const rows = (data.funnel?.steps || []).map((step) => [
      step.key || '',
      step.label || '',
      cfoCsvFigure(step.count, 'Count missing'),
      cfoCsvFigure(step.conversion, 'zero_denominator'),
      cfoCsvFigure(step.dropOff, 'zero_denominator'),
      cfoCsvFigure(step.costPerPersonThb, 'missing_ads_cost'),
    ]);
    rows.push([
      'ga_first_open',
      'GA first_open',
      cfoCsvFigure(data.funnel?.gaFirstOpen?.users, 'ga_unavailable'),
      '',
      '',
      'separate source',
    ]);
    downloadCfoCsv(`cfo-funnel-${stamp}.csv`, ['key', 'label', 'count', 'conversion', 'drop_off', 'cost_per_person_thb'], rows);
    return;
  }
  if (tableId.startsWith('segment-')) {
    const id = tableId.slice('segment-'.length);
    const group = cfoSegmentTables(data).find(([key]) => key === id);
    const rows = (group?.[2] || []).map((row) => [
      row.value || '',
      row.users,
      row.onboarded,
      row.payers,
      row.revenueThb,
      row.revenuePerUserThb,
      cfoCsvFigure(row.d1, 'cohort_window_incomplete'),
      cfoCsvFigure(row.d7, 'cohort_window_incomplete'),
      cfoCsvFigure(row.spendThb, 'spend_not_joined_to_segment'),
      row.spendLabel || '',
      cfoCsvFigure(row.cpiThb, 'channel_spend_or_installs_incomplete'),
      cfoCsvFigure(row.cacThb, 'channel_spend_or_installs_incomplete'),
      cfoCsvFigure(row.roas, 'unattributed'),
    ]);
    downloadCfoCsv(
      `cfo-${tableId}-${stamp}.csv`,
      ['group', 'users', 'onboarded', 'payers', 'revenue_thb', 'revenue_per_user_thb', 'd1', 'd7', 'spend_thb', 'spend_label', 'cpi_thb', 'cac_thb', 'roas'],
      rows,
    );
    return;
  }
  if (tableId === 'api-cost') {
    const apiCost = data.apiCost || {};
    const rows = [
      ['gemini_bill_thb', cfoCsvFigure(apiCost.geminiBillThb, 'missing_api_cost')],
      ...cfoLlmUsageRows(apiCost.llmUsage).map(([item, value]) => [item, String(value).replace(/<[^>]+>/g, ' ').trim()]),
      ['tts', cfoCsvFigure(apiCost.unavailable?.tts, 'tts_cost_unavailable')],
      ['stt', cfoCsvFigure(apiCost.unavailable?.stt, 'stt_cost_unavailable')],
      ['live_talk_billed', cfoCsvFigure(apiCost.unavailable?.liveTalkBilled, 'live_talk_billed_cost_unavailable')],
      ['per_item_estimate', cfoCsvFigure(apiCost.unavailable?.perItemEstimate, 'per_item_api_estimate_unavailable')],
    ];
    downloadCfoCsv(`cfo-api-cost-${stamp}.csv`, ['item', 'value'], rows);
    return;
  }
  if (tableId === 'growth-groups') {
    downloadCfoCsv(
      `cfo-growth-groups-${stamp}.csv`,
      ['group', 'users', 'revenue_per_user_thb', 'revenue_thb'],
      (data.growth?.rankedByRevenuePerUser || []).map((row) => [row.value || '', row.users, row.revenuePerUserThb, row.revenueThb]),
    );
    return;
  }
  if (tableId === 'growth-paid-organic') {
    const paid = data.growth?.paidVsOrganic?.paid || {};
    const organic = data.growth?.paidVsOrganic?.organic || {};
    downloadCfoCsv(
      `cfo-paid-organic-${stamp}.csv`,
      ['group', 'users', 'd1', 'd7', 'revenue_thb'],
      [
        ['paid', paid.users ?? '', cfoCsvFigure(paid.d1, 'cohort_window_incomplete'), cfoCsvFigure(paid.d7, 'cohort_window_incomplete'), paid.revenueThb ?? ''],
        ['organic', organic.users ?? '', cfoCsvFigure(organic.d1, 'cohort_window_incomplete'), cfoCsvFigure(organic.d7, 'cohort_window_incomplete'), organic.revenueThb ?? ''],
      ],
    );
    return;
  }
  if (tableId === 'growth-pace') {
    const pacing = data.growth?.adSpendPacing || {};
    const biggest = data.growth?.biggestFunnelDrop;
    downloadCfoCsv(
      `cfo-growth-pace-${stamp}.csv`,
      ['signal', 'value'],
      [
        ['largest_funnel_drop', biggest ? `${biggest.from}->${biggest.to}:${biggest.dropOff}` : 'N/A: Funnel drop not available'],
        ['spend_to_date_thb', cfoCsvFigure(pacing.spendToDateThb, 'missing_ads_cost')],
        ['projected_month_spend_thb', cfoCsvFigure(pacing.projectedMonthSpendThb, 'missing_ads_cost')],
        ['days_elapsed', pacing.daysElapsed ?? ''],
        ['days_in_month', pacing.daysInMonth ?? ''],
      ],
    );
    return;
  }
  if (tableId === 'unavailable') {
    downloadCfoCsv(`cfo-unavailable-${stamp}.csv`, ['item', 'reason'], cfoUnavailableRows(data));
  }
}
