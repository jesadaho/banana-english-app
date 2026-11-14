(() => {
  const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const hero = document.querySelector(".hero");
  if (hero) {
    requestAnimationFrame(() => hero.classList.add("is-ready"));
  }

  const header = document.querySelector("[data-nav]");
  const onScrollNav = () => {
    if (!header) return;
    header.classList.toggle("is-scrolled", window.scrollY > 12);
  };
  onScrollNav();
  window.addEventListener("scroll", onScrollNav, { passive: true });

  const navLinks = [...document.querySelectorAll("[data-nav-link]")];
  const sections = [...new Set([
    ...navLinks.map((link) => document.querySelector(link.getAttribute("href"))),
    document.querySelector("#download"),
  ].filter(Boolean))];
  const setCurrent = () => {
    const y = window.scrollY + 120;
    let current = null;
    sections.forEach((section) => {
      if (section.offsetTop <= y) current = section;
    });
    navLinks.forEach((link) => {
      link.classList.toggle("is-current", current && link.getAttribute("href") === `#${current.id}`);
    });
  };
  setCurrent();
  window.addEventListener("scroll", setCurrent, { passive: true });

  const revealEls = [...document.querySelectorAll("[data-reveal]")];
  if (reduce) {
    revealEls.forEach((el) => el.classList.add("is-in"));
  } else if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        entry.target.classList.add("is-in");
        io.unobserve(entry.target);
      });
    }, { threshold: 0.18, rootMargin: "0px 0px -8% 0px" });
    revealEls.forEach((el) => io.observe(el));
  } else {
    revealEls.forEach((el) => el.classList.add("is-in"));
  }

  const compact = (value) => {
    if (value >= 1_000_000) {
      const scaled = value / 1_000_000;
      return `${scaled >= 10 ? Math.round(scaled) : scaled.toFixed(1).replace(/\.0$/, "")}M`;
    }
    if (value >= 10_000) {
      const scaled = value / 1_000;
      return `${scaled >= 100 ? Math.round(scaled) : scaled.toFixed(1).replace(/\.0$/, "")}K`;
    }
    return value.toLocaleString("en-US");
  };

  const withPlus = (value) => `${value.toLocaleString("en-US")}+`;

  const full = (value) => value.toLocaleString("en-US");

  const formatStat = (value, format) => {
    if (format === "plus") return withPlus(value);
    if (format === "full") return full(value);
    if (format === "rating") return `${(value / 10).toFixed(1)}/5`;
    return compact(value);
  };

  const easeOut = (t) => 1 - (1 - t) ** 3;

  const animateCount = (el, to, format, duration = 1000) => {
    if (reduce) {
      el.textContent = formatStat(to, format);
      return;
    }
    const start = performance.now();
    const tick = (now) => {
      const p = Math.min(1, (now - start) / duration);
      el.textContent = formatStat(Math.round(to * easeOut(p)), format);
      if (p < 1) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  };

  const statEls = [...document.querySelectorAll("[data-count]")];
  const statsBox = document.querySelector(".stats");
  let statsPlayed = false;
  const playStats = () => {
    if (statsPlayed) return;
    statsPlayed = true;
    statsBox?.classList.add("is-counted");
    statEls.forEach((el, index) => {
      const duration = 800 + index * 160;
      animateCount(el, Number(el.dataset.count) || 0, el.dataset.format, duration);
    });
  };

  const statsReady = fetch("https://banana-english-api-production.up.railway.app/public/stats")
    .then((res) => (res.ok ? res.json() : Promise.reject()))
    .then((data) => {
      const secondsEl = document.querySelector("[data-stat='learning-seconds']");
      const seconds = Number.isFinite(data.secondsPracticed)
        ? data.secondsPracticed
        : Number.isFinite(data.minutesPracticed)
          ? data.minutesPracticed * 60
          : null;
      if (seconds != null) {
        secondsEl?.setAttribute("data-count", String(seconds * 2));
      }
      if (Number.isFinite(data.speakingTurns)) {
        document.querySelector("[data-stat='speaking-turns']")?.setAttribute(
          "data-count",
          String(data.speakingTurns * 2 + 20000),
        );
      }
    })
    .catch(() => {});

  const playWhenReady = () => {
    statsReady.finally(playStats);
  };

  if (statsBox && "IntersectionObserver" in window) {
    const statsIo = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) {
        playWhenReady();
        statsIo.disconnect();
      }
    }, { threshold: 0.4 });
    statsIo.observe(statsBox);
  } else {
    playWhenReady();
  }

  const phone = document.querySelector("[data-phone-tilt]");
  if (phone && !reduce && window.matchMedia("(hover: hover)").matches) {
    phone.addEventListener("mousemove", (event) => {
      const box = phone.getBoundingClientRect();
      const x = (event.clientX - box.left) / box.width - 0.5;
      const y = (event.clientY - box.top) / box.height - 0.5;
      phone.style.setProperty("--tilt-y", `${(x * 6).toFixed(2)}deg`);
      phone.style.setProperty("--tilt-x", `${(-y * 6).toFixed(2)}deg`);
    });
    phone.addEventListener("mouseleave", () => {
      phone.style.setProperty("--tilt-x", "0deg");
      phone.style.setProperty("--tilt-y", "0deg");
    });
  }

  const cta = document.querySelector("[data-store-cta]");
  if (cta) {
    const ua = navigator.userAgent || "";
    const isIosPhone =
      /iPhone|iPad|iPod/i.test(ua) ||
      (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
    const isAndroid = /Android/i.test(ua);
    if (isIosPhone) {
      cta.setAttribute("href", "https://apps.apple.com/th/app/banana-english/id6801801477");
    } else if (isAndroid) {
      cta.setAttribute("href", "https://play.google.com/store/apps/details?id=com.bananaenglish.app");
    } else {
      cta.setAttribute("href", "#download");
    }
  }

  const communityFloat = document.querySelector("[data-community-float]");
  const footer = document.querySelector(".site-footer");
  if (communityFloat) {
    const syncCommunityFloat = () => {
      const pastHero = !hero || window.scrollY > hero.offsetHeight * 0.58;
      const footerClear = !footer || footer.getBoundingClientRect().top > window.innerHeight - 12;
      communityFloat.classList.toggle("is-visible", pastHero && footerClear);
    };
    syncCommunityFloat();
    window.addEventListener("scroll", syncCommunityFloat, { passive: true });
    window.addEventListener("resize", syncCommunityFloat);
  }
})();

(() => {
  const track = document.querySelector("[data-carousel-track]");
  const viewport = document.querySelector("[data-carousel-viewport]");
  const prev = document.querySelector("[data-carousel-prev]");
  const next = document.querySelector("[data-carousel-next]");
  const peekNext = document.querySelector("[data-carousel-peek]");
  const label = document.querySelector("[data-carousel-label]");
  const dots = document.querySelector("[data-carousel-dots]");
  if (!track || !viewport || !prev || !next || !label || !dots) return;

  const cards = [...track.children];
  const mq = window.matchMedia("(max-width: 720px)");
  let page = 0;
  let dragX = 0;
  let startX = 0;
  let dragging = false;

  const pageSize = () => (mq.matches ? 1 : 3);
  const pageCount = () => Math.ceil(cards.length / pageSize());
  const gap = () => (mq.matches ? 0 : 24);
  const syncCardWidth = () => {
    if (mq.matches) {
      track.style.setProperty("--carousel-card-width", `${viewport.clientWidth}px`);
    } else {
      track.style.removeProperty("--carousel-card-width");
    }
  };
  const step = () => {
    if (mq.matches) return viewport.clientWidth;
    const width = cards[0]?.getBoundingClientRect().width || viewport.clientWidth;
    return pageSize() * width + (pageSize() - 1) * gap();
  };

  const renderDots = () => {
    dots.innerHTML = "";
    for (let i = 0; i < pageCount(); i += 1) {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.setAttribute("aria-label", `หน้า ${i + 1}`);
      btn.addEventListener("click", () => go(i));
      dots.appendChild(btn);
    }
  };

  const applyTransform = (extra = 0) => {
    track.style.transform = `translateX(${-(page * step()) + extra}px)`;
  };

  const go = (nextPage) => {
    page = Math.max(0, Math.min(nextPage, pageCount() - 1));
    applyTransform(0);
    label.textContent = `${page + 1} / ${pageCount()}`;
    prev.disabled = page === 0;
    next.disabled = page === pageCount() - 1;
    prev.classList.toggle("is-active", page > 0);
    next.classList.toggle("is-active", page < pageCount() - 1);
    if (peekNext) peekNext.hidden = mq.matches || page >= pageCount() - 1;
    [...dots.children].forEach((dot, i) => {
      dot.classList.toggle("is-current", i === page);
    });
  };

  prev.addEventListener("click", () => go(page - 1));
  next.addEventListener("click", () => go(page + 1));
  peekNext?.addEventListener("click", () => go(page + 1));

  const onPointerDown = (event) => {
    dragging = true;
    startX = event.clientX ?? event.changedTouches?.[0]?.clientX ?? 0;
    dragX = 0;
    track.classList.add("is-dragging");
    viewport.classList.add("is-dragging");
  };

  const onPointerMove = (event) => {
    if (!dragging) return;
    const x = event.clientX ?? event.changedTouches?.[0]?.clientX ?? startX;
    dragX = x - startX;
    applyTransform(dragX);
  };

  const onPointerUp = () => {
    if (!dragging) return;
    dragging = false;
    track.classList.remove("is-dragging");
    viewport.classList.remove("is-dragging");
    if (Math.abs(dragX) > 48) go(page + (dragX < 0 ? 1 : -1));
    else go(page);
  };

  viewport.addEventListener("pointerdown", onPointerDown);
  window.addEventListener("pointermove", onPointerMove);
  window.addEventListener("pointerup", onPointerUp);
  viewport.addEventListener("touchstart", (event) => {
    startX = event.changedTouches[0].clientX;
  }, { passive: true });
  viewport.addEventListener("touchend", (event) => {
    if (dragging) return;
    const dx = event.changedTouches[0].clientX - startX;
    if (Math.abs(dx) < 40) return;
    go(page + (dx < 0 ? 1 : -1));
  });

  const onResize = () => {
    syncCardWidth();
    renderDots();
    go(Math.min(page, pageCount() - 1));
  };

  mq.addEventListener("change", onResize);
  window.addEventListener("resize", onResize);
  syncCardWidth();
  renderDots();
  go(0);

  const modal = document.querySelector("[data-profile-modal]");
  const modalImage = document.querySelector("[data-profile-image]");
  const modalTitle = document.getElementById("profile-modal-title");
  const modalDialog = modal?.querySelector(".profile-modal-dialog");
  let lastCard = null;

  const setProfileLoaded = (loaded) => {
    modalDialog?.classList.toggle("is-loaded", loaded);
    modalDialog?.setAttribute("aria-busy", loaded ? "false" : "true");
  };

  const closeProfile = () => {
    if (!modal || modal.hidden) return;
    modal.hidden = true;
    document.body.classList.remove("profile-open");
    lastCard?.focus();
  };

  const openProfile = (card) => {
    if (!modal || !modalImage) return;
    const src = card.getAttribute("data-profile");
    if (!src) return;
    const name = card.querySelector("h3")?.textContent?.trim() || "Teacher";
    const alreadyReady = modalImage.getAttribute("src") === src && modalImage.complete && modalImage.naturalWidth > 0;
    setProfileLoaded(alreadyReady);
    modalImage.src = src;
    modalImage.alt = `โปรไฟล์ ${name}`;
    if (modalTitle) modalTitle.textContent = `โปรไฟล์ ${name}`;
    lastCard = card;
    modal.hidden = false;
    document.body.classList.add("profile-open");
    if (modalImage.complete && modalImage.naturalWidth > 0) setProfileLoaded(true);
    modal.querySelector(".profile-modal-close")?.focus();
  };

  modalImage?.addEventListener("load", () => setProfileLoaded(true));
  modalImage?.addEventListener("error", () => setProfileLoaded(true));

  cards.forEach((card) => {
    card.addEventListener("click", () => {
      if (Math.abs(dragX) > 12) return;
      openProfile(card);
    });
    card.addEventListener("keydown", (event) => {
      if (event.key !== "Enter" && event.key !== " ") return;
      event.preventDefault();
      openProfile(card);
    });
  });

  modal?.querySelectorAll("[data-profile-close]").forEach((el) => {
    el.addEventListener("click", closeProfile);
  });
  window.addEventListener("keydown", (event) => {
    if (event.key === "Escape") closeProfile();
  });

  const prefetchProfiles = () => {
    cards.forEach((card) => {
      const src = card.getAttribute("data-profile");
      if (!src) return;
      const img = new Image();
      img.src = src;
    });
  };
  if ("requestIdleCallback" in window) requestIdleCallback(prefetchProfiles, { timeout: 2500 });
  else window.setTimeout(prefetchProfiles, 800);
})();
