(() => {
  const apiBase = window.SITE_CONFIG?.apiBaseUrl || "";
  const VISITOR_KEY = "be_article_visitor";
  const MAX_CLAPS = 50;

  const formatDate = (iso) => {
    if (!iso) return "";
    const date = new Date(iso);
    if (Number.isNaN(date.getTime())) return "";
    return date.toLocaleDateString("th-TH", {
      year: "numeric",
      month: "long",
      day: "numeric",
    });
  };

  const formatCount = (n) => {
    const value = Number(n) || 0;
    return value.toLocaleString("th-TH");
  };

  const escapeHtml = (value) =>
    String(value ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");

  const articleSlug = () => {
    const parts = window.location.pathname.replace(/\/+$/, "").split("/").filter(Boolean);
    return parts[0] === "articles" ? decodeURIComponent(parts[1] || "") : "";
  };

  const visitorId = () => {
    try {
      const existing = localStorage.getItem(VISITOR_KEY);
      if (existing && /^[A-Za-z0-9_-]{8,64}$/.test(existing)) return existing;
      const id =
        typeof crypto !== "undefined" && crypto.randomUUID
          ? crypto.randomUUID().replace(/-/g, "")
          : `v${Date.now().toString(36)}${Math.random().toString(36).slice(2, 10)}`;
      localStorage.setItem(VISITOR_KEY, id);
      return id;
    } catch {
      return `anon${Date.now().toString(36)}`;
    }
  };

  const renderMarkdown = (raw) => {
    const marked = window.marked;
    const parse =
      typeof marked?.parse === "function"
        ? marked.parse.bind(marked)
        : typeof marked === "function"
          ? marked
          : null;
    const html = parse ? parse(raw || "", { breaks: true }) : "";
    return window.DOMPurify?.sanitize?.(html) || "";
  };

  const storeButtons = () => `
    <div class="store-buttons">
      <a class="store-btn" href="https://apps.apple.com/th/app/banana-english/id6801801477">
        <svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><path fill="#fff" d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z"/></svg>
        <span><small>Download on the</small><strong>App Store</strong></span>
      </a>
      <a class="store-btn" href="https://play.google.com/store/apps/details?id=com.bananaenglish.app">
        <svg width="22" height="24" viewBox="0 0 24 24" aria-hidden="true"><path fill="#fff" d="M3.61 1.81 13.79 12 3.61 22.19a1 1 0 0 1-.61-.92V2.73a1 1 0 0 1 .61-.92zm10.89 10.9 2.3 2.3-10.94 6.33 8.64-8.63zm3.2-3.2 2.81 1.63a1 1 0 0 1 0 1.73l-2.81 1.63L15.21 12l2.49-2.49zM5.86 2.66 16.8 8.99l-2.3 2.3-8.64-8.63z"/></svg>
        <span><small>GET IT ON</small><strong>Google Play</strong></span>
      </a>
    </div>
  `;

  const clapHandSvg = `<span class="clap-emoji" aria-hidden="true">👏</span>`;

  const engagementHtml = (article, myClaps) => {
    const claps = Number(article.clapCount) || 0;
    const mine = Number(myClaps) || 0;
    const capped = mine >= MAX_CLAPS;
    return `
      <section class="article-engagement" data-article-engagement data-slug="${escapeHtml(article.slug)}">
        <button type="button" class="clap-btn${mine > 0 ? " is-active" : ""}${capped ? " is-capped" : ""}" data-clap-btn aria-label="Clap for this article" ${capped ? "disabled" : ""}>
          ${clapHandSvg}
          <span class="clap-burst" data-clap-burst hidden>+1</span>
        </button>
        <div class="engagement-stats">
          <p class="clap-total"><strong data-clap-total>${formatCount(claps)}</strong> claps</p>
          <p class="clap-mine" data-clap-mine${mine > 0 ? "" : " hidden"}>${mine > 0 ? `คุณให้ ${formatCount(mine)}` : ""}</p>
        </div>
      </section>
    `;
  };

  const fetchJson = async (path, options) => {
    const res = await fetch(`${apiBase}${path}`, options);
    if (!res.ok) {
      const error = new Error(res.status === 404 ? "not_found" : "request_failed");
      error.status = res.status;
      throw error;
    }
    return res.json();
  };

  const postJson = (path, body) =>
    fetchJson(path, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    });

  const updateEngagementUi = (root, { clapCount, myClaps }) => {
    const total = root.querySelector("[data-clap-total]");
    const mine = root.querySelector("[data-clap-mine]");
    const btn = root.querySelector("[data-clap-btn]");
    if (total && clapCount != null) total.textContent = formatCount(clapCount);
    if (mine && myClaps != null) {
      if (myClaps > 0) {
        mine.hidden = false;
        mine.textContent = `คุณให้ ${formatCount(myClaps)}`;
      } else {
        mine.hidden = true;
        mine.textContent = "";
      }
    }
    if (btn && myClaps != null) {
      btn.classList.toggle("is-active", myClaps > 0);
      const capped = myClaps >= MAX_CLAPS;
      btn.classList.toggle("is-capped", capped);
      btn.disabled = capped;
    }
  };

  const bindClap = (root, slug, initialMyClaps) => {
    const section = root.querySelector("[data-article-engagement]");
    const btn = root.querySelector("[data-clap-btn]");
    const burst = root.querySelector("[data-clap-burst]");
    if (!section || !btn) return;

    let myClaps = Number(initialMyClaps) || 0;
    let clapTotal =
      Number(section.querySelector("[data-clap-total]")?.textContent?.replace(/\D/g, "")) ||
      0;
    let holdDelay = null;
    let holdTimer = null;
    let usedHold = false;
    let queue = 0;
    let flushing = false;

    const flashBurst = (added) => {
      if (!burst || added <= 0) return;
      burst.textContent = `+${added}`;
      burst.hidden = false;
      burst.classList.remove("is-pop");
      void burst.offsetWidth;
      burst.classList.add("is-pop");
      window.setTimeout(() => {
        burst.hidden = true;
      }, 500);
    };

    const flushQueue = async () => {
      if (flushing || queue <= 0) return;
      flushing = true;
      const toSend = Math.min(queue, 10);
      queue -= toSend;
      try {
        const data = await postJson(`/articles/${encodeURIComponent(slug)}/clap`, {
          visitorId: visitorId(),
          amount: toSend,
        });
        myClaps = data.myClaps ?? myClaps;
        clapTotal = data.clapCount ?? clapTotal;
        updateEngagementUi(section, {
          clapCount: clapTotal,
          myClaps,
        });
      } catch {
        // Keep optimistic counts; visitor can refresh later.
      } finally {
        flushing = false;
        if (queue > 0) void flushQueue();
      }
    };

    const addClap = () => {
      if (myClaps >= MAX_CLAPS) return;
      myClaps += 1;
      clapTotal += 1;
      queue += 1;
      updateEngagementUi(section, {
        clapCount: clapTotal,
        myClaps,
      });
      flashBurst(1);
      void flushQueue();
    };

    const clearHold = () => {
      if (holdDelay) {
        window.clearTimeout(holdDelay);
        holdDelay = null;
      }
      if (holdTimer) {
        window.clearInterval(holdTimer);
        holdTimer = null;
      }
    };

    btn.addEventListener("pointerdown", (e) => {
      if (btn.disabled) return;
      e.preventDefault();
      usedHold = false;
      clearHold();
      holdDelay = window.setTimeout(() => {
        usedHold = true;
        holdTimer = window.setInterval(() => {
          if (myClaps >= MAX_CLAPS) {
            clearHold();
            return;
          }
          addClap();
        }, 90);
      }, 280);
    });

    const endPointer = () => {
      const wasHold = usedHold;
      clearHold();
      if (!wasHold && !btn.disabled) addClap();
    };

    btn.addEventListener("pointerup", endPointer);
    btn.addEventListener("pointercancel", clearHold);
    btn.addEventListener("pointerleave", clearHold);
  };

  const renderList = async (root) => {
    root.innerHTML = `<p class="articles-status">กำลังโหลดบทความ…</p>`;
    try {
      const data = await fetchJson("/articles");
      const articles = data.articles || [];
      if (!articles.length) {
        root.innerHTML = `<p class="articles-empty">ยังไม่มีบทความ</p>`;
        return;
      }
      root.innerHTML = `<div class="article-grid">${articles
        .map((article) => {
          const href = `/articles/${encodeURIComponent(article.slug)}`;
          const hero = article.heroImageUrl
            ? `<img class="article-card-hero" src="${escapeHtml(article.heroImageUrl)}" alt="">`
            : `<div class="article-card-hero is-empty" aria-hidden="true"></div>`;
          const claps = Number(article.clapCount) || 0;
          return `<a class="article-card" href="${href}">
            ${hero}
            <div class="article-card-body">
              <div class="article-meta">
                <span class="article-category">${escapeHtml(article.category)}</span>
                <time datetime="${escapeHtml(article.publishedAt)}">${escapeHtml(formatDate(article.publishedAt))}</time>
              </div>
              <h2>${escapeHtml(article.title)}</h2>
              <p class="article-card-stats">${formatCount(claps)} claps</p>
            </div>
          </a>`;
        })
        .join("")}</div>`;
    } catch {
      root.innerHTML = `<p class="articles-error">โหลดบทความไม่สำเร็จ ลองใหม่อีกครั้งนะ</p>`;
    }
  };

  const renderDetail = async (root) => {
    const slug = articleSlug();
    if (!slug) {
      root.innerHTML = `<p class="articles-error">ไม่พบบทความ</p>`;
      return;
    }
    root.innerHTML = `<p class="articles-status">กำลังโหลดบทความ…</p>`;
    try {
      const vid = visitorId();
      const data = await fetchJson(
        `/articles/${encodeURIComponent(slug)}?visitorId=${encodeURIComponent(vid)}`,
      );
      const article = data.article;
      if (!article) throw new Error("not_found");
      document.title = `${article.title} — Banana English`;
      const description = document.querySelector('meta[name="description"]');
      if (description) description.setAttribute("content", article.title);
      const hero = article.heroImageUrl
        ? `<div class="article-detail-hero"><img src="${escapeHtml(article.heroImageUrl)}" alt=""></div>`
        : "";
      root.innerHTML = `
        <a class="back-link" href="/articles/">← บทความทั้งหมด</a>
        ${hero}
        <div class="article-meta">
          <span class="article-category">${escapeHtml(article.category)}</span>
          <time datetime="${escapeHtml(article.publishedAt)}">${escapeHtml(formatDate(article.publishedAt))}</time>
        </div>
        <h1>${escapeHtml(article.title)}</h1>
        <div class="article-body">${renderMarkdown(article.bodyMarkdown)}</div>
        ${engagementHtml(article, data.myClaps || 0)}
        <section class="article-download" aria-label="ดาวน์โหลด Banana English">
          <h2>ดาวน์โหลด Banana English</h2>
          <p>ดาวน์โหลดวันนี้ คุยวันละ 5-15 นาที ค่อยๆ สร้างความมั่นใจ</p>
          ${storeButtons()}
        </section>
      `;

      bindClap(root, slug, data.myClaps || 0);

      void postJson(`/articles/${encodeURIComponent(slug)}/view`, {
        visitorId: vid,
      })
        .then((stats) => {
          const section = root.querySelector("[data-article-engagement]");
          if (section) updateEngagementUi(section, stats);
        })
        .catch(() => {});
    } catch (err) {
      const missing = err?.status === 404 || err?.message === "not_found";
      root.innerHTML = missing
        ? `<p class="articles-error">ไม่พบบทความนี้</p><p><a class="back-link" href="/articles/">← กลับไปรายการบทความ</a></p>`
        : `<p class="articles-error">โหลดบทความไม่สำเร็จ ลองใหม่อีกครั้งนะ</p>`;
    }
  };

  const listRoot = document.querySelector("[data-articles-list]");
  const detailRoot = document.querySelector("[data-article-detail]");
  if (listRoot) renderList(listRoot);
  if (detailRoot) renderDetail(detailRoot);
})();
