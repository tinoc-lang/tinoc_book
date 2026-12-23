(function () {
  var STORAGE_THEME = 'tinoc-theme';
  var STORAGE_READ = 'tinoc-book:read:v1';

  function safeGet(key) {
    try { return localStorage.getItem(key); } catch (e) { return null; }
  }
  function safeSet(key, val) {
    try { localStorage.setItem(key, val); } catch (e) {}
  }

  // Offline & non-HTTPS clipboard helper (works on file:// and LAN HTTP in Termux)
  function copyText(text, onDone) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(function () {
        onDone(true);
      }).catch(function () {
        fallbackCopy(text, onDone);
      });
    } else {
      fallbackCopy(text, onDone);
    }
  }

  function fallbackCopy(text, onDone) {
    try {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed';
      ta.style.top = '-9999px';
      document.body.appendChild(ta);
      ta.select();
      var ok = document.execCommand('copy');
      document.body.removeChild(ta);
      onDone(!!ok);
    } catch (e) {
      onDone(false);
    }
  }

  // 1. Light / dark theme toggle
  var toggleBtn = document.getElementById('theme-toggle');
  if (toggleBtn) {
    toggleBtn.addEventListener('click', function () {
      var cur = document.documentElement.getAttribute('data-theme') || 'light';
      var next = cur === 'dark' ? 'light' : 'dark';
      document.documentElement.setAttribute('data-theme', next);
      safeSet(STORAGE_THEME, next);
    });
  }

  // 2. Mobile sidebar drawer with scroll lock & active-link scroll into view
  var menuBtn = document.getElementById('menu-toggle');
  var menuClose = document.getElementById('menu-close');
  var sidebar = document.getElementById('sidebar');
  var backdrop = document.getElementById('sidebar-backdrop');

  function setDrawer(open) {
    if (!sidebar || !backdrop) return;
    sidebar.classList.toggle('open', open);
    backdrop.hidden = !open;
    document.body.classList.toggle('no-scroll', open);
    if (menuBtn) menuBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    if (open) {
      var active = sidebar.querySelector('a.active');
      if (active && active.scrollIntoView) {
        active.scrollIntoView({ block: 'center' });
      }
    }
  }

  if (menuBtn) menuBtn.addEventListener('click', function () { setDrawer(true); });
  if (menuClose) menuClose.addEventListener('click', function () { setDrawer(false); });
  if (backdrop) backdrop.addEventListener('click', function () { setDrawer(false); });
  if (sidebar) {
    sidebar.querySelectorAll('a').forEach(function (a) {
      a.addEventListener('click', function () { setDrawer(false); });
    });
  }

  // 3. Hero interactive terminal command switcher
  var termCard = document.querySelector('[data-terminal-switcher]');
  if (termCard) {
    var tabs = Array.prototype.slice.call(termCard.querySelectorAll('[role="tab"]'));
    var panes = Array.prototype.slice.call(termCard.querySelectorAll('[role="tabpanel"]'));
    var termCopyBtn = document.getElementById('hero-term-copy');

    function activateTab(id) {
      tabs.forEach(function (t) {
        t.setAttribute('aria-selected', t.getAttribute('data-tab') === id ? 'true' : 'false');
      });
      panes.forEach(function (p) {
        p.hidden = p.getAttribute('data-pane') !== id;
      });
    }

    tabs.forEach(function (tab) {
      tab.addEventListener('click', function () {
        activateTab(tab.getAttribute('data-tab'));
      });
    });

    if (termCopyBtn) {
      termCopyBtn.addEventListener('click', function () {
        var visible = panes.find(function (p) { return !p.hidden; });
        if (!visible) return;
        var cmd = visible.getAttribute('data-copy') || visible.innerText.trim();
        copyText(cmd, function (ok) {
          termCopyBtn.textContent = ok ? 'Copied' : 'Copy';
          setTimeout(function () { termCopyBtn.textContent = 'Copy'; }, 1400);
        });
      });
    }
  }

  // 4. Code block header bar (smart filename/output/language detection + always-visible Copy button)
  var copyIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="1"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg><span>Copy</span>';
  var checkIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg><span>Copied</span>';

  document.querySelectorAll('.prose pre').forEach(function (pre) {
    if (pre.parentElement && pre.parentElement.classList.contains('code-block')) return;

    var codeEl = pre.querySelector('code');
    var rawText = (codeEl ? codeEl.textContent : pre.textContent) || '';
    var lang = (pre.getAttribute('data-lang') || '').toLowerCase();
    if (!lang && codeEl) {
      var cls = codeEl.className || '';
      var mLang = cls.match(/language-([a-z0-9_-]+)/i);
      if (mLang) lang = mLang[1].toLowerCase();
    }

    var label = '';
    var isOutput = false;
    var isShell = (lang === 'sh' || lang === 'bash' || lang === 'shell' || lang === 'powershell');

    var prev = pre.previousElementSibling;
    if (prev && prev.tagName === 'P') {
      var txt = prev.textContent.trim();
      var mList = txt.match(/^Listing\s+[\w.]+:\s*(.+)$/);
      if (mList) {
        label = txt;
        prev.classList.add('listing-caption-merged');
      } else if (/^(exact\s+)?(terminal\s+)?output:?$/i.test(txt) || /^expected\s+output:?$/i.test(txt)) {
        label = 'output';
        isOutput = true;
      }
    }

    if (!label) {
      if (isShell) {
        label = 'terminal';
      } else if (/tinoc\[(RUN|BUILD|TEST|CHECK)\]/i.test(rawText) || lang === 'text' || lang === 'plaintext' || lang === 'txt' || lang === 'output') {
        label = 'output';
        isOutput = true;
      } else if (lang) {
        label = lang;
      } else if (/^\s*(\$|tinoc\s)/m.test(rawText)) {
        label = 'terminal';
        isShell = true;
      } else if (/\b(proc|import\s+std|return\s+\d+;)\b/.test(rawText)) {
        label = 'tinoc';
      } else {
        label = 'code';
      }
    }

    var hasBoxDrawing = /[╭╮╰╯│├┤┬┴┼─]/.test(rawText);

    var wrap = document.createElement('div');
    wrap.className = 'code-block';
    if (isShell) wrap.classList.add('code-block-term');
    if (isOutput) wrap.classList.add('code-block-output');
    if (hasBoxDrawing) wrap.classList.add('code-block-boxdraw');

    var head = document.createElement('div');
    head.className = 'code-header';

    var labelEl = document.createElement('span');
    labelEl.className = 'code-label';
    labelEl.textContent = label;

    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'copy-btn';
    btn.innerHTML = copyIcon;
    btn.addEventListener('click', function () {
      var raw = codeEl ? codeEl.innerText : pre.innerText;
      copyText(raw, function (ok) {
        if (ok) {
          btn.innerHTML = checkIcon;
          btn.classList.add('copied');
          setTimeout(function () {
            btn.innerHTML = copyIcon;
            btn.classList.remove('copied');
          }, 1400);
        }
      });
    });

    head.appendChild(labelEl);
    head.appendChild(btn);

    pre.parentNode.insertBefore(wrap, pre);
    wrap.appendChild(head);
    wrap.appendChild(pre);
  });

  // 5. Right TOC Scrollspy
  var tocList = document.getElementById('toc-list');
  if (tocList && 'IntersectionObserver' in window) {
    var tocLinks = Array.prototype.slice.call(tocList.querySelectorAll('a[href^="#"]'));
    var headings = tocLinks
      .map(function (a) { return document.getElementById(a.getAttribute('href').slice(1)); })
      .filter(Boolean);

    if (headings.length > 0) {
      var setActiveToc = function (id) {
        tocLinks.forEach(function (a) {
          var isMatch = a.getAttribute('href') === '#' + id;
          a.classList.toggle('active', isMatch);
        });
      };

      var observer = new IntersectionObserver(function (entries) {
        for (var i = 0; i < entries.length; i++) {
          if (entries[i].isIntersecting) {
            setActiveToc(entries[i].target.id);
            break;
          }
        }
      }, { rootMargin: '-72px 0px -70% 0px', threshold: 0 });

      headings.forEach(function (h) { observer.observe(h); });
    }
  }

  // 6. Lightweight localStorage Chapter Read Progress
  function loadReadMap() {
    try {
      var raw = safeGet(STORAGE_READ);
      return raw ? JSON.parse(raw) : {};
    } catch (e) {
      return {};
    }
  }

  function saveReadMap(map) {
    safeSet(STORAGE_READ, JSON.stringify(map));
  }

  function renderReadState() {
    var map = loadReadMap();
    var allSidebarLinks = document.querySelectorAll('.sidebar a[data-ch-path]');
    var total = allSidebarLinks.length || 47;
    var done = 0;

    document.querySelectorAll('a[data-ch-path]').forEach(function (a) {
      var p = a.getAttribute('data-ch-path');
      var isRead = !!map[p];
      a.classList.toggle('is-read', isRead);
    });

    allSidebarLinks.forEach(function (a) {
      if (map[a.getAttribute('data-ch-path')]) done++;
    });

    var countEl = document.getElementById('read-progress-count');
    var resetBtn = document.getElementById('read-progress-reset');
    if (countEl) countEl.textContent = done + ' / ' + total + ' read';
    if (resetBtn) resetBtn.hidden = done === 0;

    var markBtn = document.getElementById('mark-chapter-read');
    if (markBtn) {
      var curP = markBtn.getAttribute('data-ch-path');
      var curRead = !!map[curP];
      markBtn.setAttribute('aria-pressed', curRead ? 'true' : 'false');
      markBtn.classList.toggle('is-read', curRead);
      var lbl = markBtn.querySelector('.mark-read-label');
      if (lbl) lbl.textContent = curRead ? 'Chapter read' : 'Mark chapter read';
    }
  }

  var markBtn = document.getElementById('mark-chapter-read');
  if (markBtn) {
    markBtn.addEventListener('click', function () {
      var map = loadReadMap();
      var p = markBtn.getAttribute('data-ch-path');
      if (map[p]) {
        delete map[p];
      } else {
        map[p] = 1;
      }
      saveReadMap(map);
      renderReadState();
    });
  }

  var resetBtn = document.getElementById('read-progress-reset');
  if (resetBtn) {
    resetBtn.addEventListener('click', function () {
      saveReadMap({});
      renderReadState();
    });
  }

  renderReadState();

  // 7. Search Modal with lazy-loaded elasticlunr + keyboard navigation
  var searchOpen = document.getElementById('search-open');
  var searchClose = document.getElementById('search-close');
  var searchModal = document.getElementById('search-modal');
  var searchBackdrop = document.getElementById('search-backdrop');
  var searchInput = document.getElementById('search-input');
  var resultsBox = document.getElementById('search-results');

  var idx = null;
  var loadingPromise = null;
  var selectedIdx = -1;

  function loadScript(src) {
    return new Promise(function (resolve, reject) {
      var s = document.createElement('script');
      s.src = src;
      s.onload = resolve;
      s.onerror = reject;
      document.head.appendChild(s);
    });
  }

  function ensureIndex() {
    if (idx) return Promise.resolve(idx);
    if (!loadingPromise) {
      var lunrUrl = document.body.getAttribute('data-lunr-url');
      var idxUrl = document.body.getAttribute('data-index-url');
      loadingPromise = loadScript(lunrUrl)
        .then(function () { return loadScript(idxUrl); })
        .then(function () {
          if (window.elasticlunr && window.searchIndex) {
            idx = window.elasticlunr.Index.load(window.searchIndex);
          }
          return idx;
        });
    }
    return loadingPromise;
  }

  function openSearch() {
    if (!searchModal) return;
    setDrawer(false);
    searchModal.hidden = false;
    document.body.classList.add('no-scroll');
    selectedIdx = -1;
    if (searchInput) {
      searchInput.focus();
      searchInput.select();
    }
    ensureIndex();
  }

  function closeSearch() {
    if (!searchModal) return;
    searchModal.hidden = true;
    document.body.classList.remove('no-scroll');
  }

  function updateSelectedResult() {
    if (!resultsBox) return;
    var items = resultsBox.querySelectorAll('.search-item');
    items.forEach(function (el, i) {
      var active = i === selectedIdx;
      el.classList.toggle('selected', active);
      if (active && el.scrollIntoView) el.scrollIntoView({ block: 'nearest' });
    });
  }

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  if (searchOpen) searchOpen.addEventListener('click', openSearch);
  if (searchClose) searchClose.addEventListener('click', closeSearch);
  if (searchBackdrop) searchBackdrop.addEventListener('click', closeSearch);

  function isEditable(el) {
    if (!el) return false;
    return /INPUT|TEXTAREA|SELECT/.test(el.tagName) || el.isContentEditable;
  }

  document.addEventListener('keydown', function (e) {
    var modalOpen = searchModal && !searchModal.hidden;

    if (modalOpen) {
      var items = resultsBox ? resultsBox.querySelectorAll('.search-item') : [];
      if (e.key === 'Escape') {
        e.preventDefault();
        closeSearch();
      } else if (e.key === 'ArrowDown' && items.length > 0) {
        e.preventDefault();
        selectedIdx = (selectedIdx + 1) % items.length;
        updateSelectedResult();
      } else if (e.key === 'ArrowUp' && items.length > 0) {
        e.preventDefault();
        selectedIdx = (selectedIdx - 1 + items.length) % items.length;
        updateSelectedResult();
      } else if (e.key === 'Enter' && selectedIdx >= 0 && items[selectedIdx]) {
        e.preventDefault();
        window.location.href = items[selectedIdx].getAttribute('href');
      }
      return;
    }

    if ((e.key === '/' || ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k')) && !isEditable(document.activeElement)) {
      e.preventDefault();
      openSearch();
    } else if (e.key === 'Escape') {
      setDrawer(false);
    } else if (!e.metaKey && !e.ctrlKey && !e.altKey && !isEditable(document.activeElement)) {
      if (e.key === '[') {
        var prevLink = document.querySelector('link[rel="prev"]');
        if (prevLink && prevLink.href) window.location.href = prevLink.href;
      } else if (e.key === ']') {
        var nextLink = document.querySelector('link[rel="next"]');
        if (nextLink && nextLink.href) window.location.href = nextLink.href;
      }
    }
  });

  if (searchInput && resultsBox) {
    searchInput.addEventListener('input', function () {
      var q = searchInput.value.trim();
      selectedIdx = -1;
      if (!q) {
        resultsBox.innerHTML = '<div class="search-hint">Use <kbd class="kbd">↑</kbd> <kbd class="kbd">↓</kbd> to move, <kbd class="kbd">↵</kbd> to open, <kbd class="kbd">Esc</kbd> to close.</div>';
        return;
      }
      resultsBox.innerHTML = '<div class="search-hint">Searching…</div>';
      ensureIndex().then(function (index) {
        if (!index) {
          resultsBox.innerHTML = '<div class="search-hint">Search index unavailable.</div>';
          return;
        }
        var hits = index.search(q, { expand: true }).slice(0, 12);
        if (hits.length === 0) {
          resultsBox.innerHTML = '<div class="search-hint">No matching chapters found.</div>';
          return;
        }
        resultsBox.innerHTML = hits.map(function (h) {
          var doc = index.documentStore.getDoc(h.ref);
          var title = (doc && doc.title) ? escapeHtml(doc.title) : escapeHtml(h.ref);
          var desc = (doc && doc.description) ? escapeHtml(doc.description) : '';
          return '<a class="search-item" href="' + escapeHtml(h.ref) + '">' +
            '<div class="search-item-title">' + title + '</div>' +
            (desc ? '<div class="search-item-desc">' + desc + '</div>' : '') +
            '</a>';
        }).join('');
        selectedIdx = 0;
        updateSelectedResult();
      });
    });
  }
})();
