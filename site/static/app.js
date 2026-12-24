(function () {
  var STORAGE_THEME = 'tinoc-theme';
  var STORAGE_READ = 'tinoc-book:read:v1';

  function safeGet(key) {
    try { return localStorage.getItem(key); } catch (e) { return null; }
  }
  function safeSet(key, val) {
    try { localStorage.setItem(key, val); } catch (e) {}
  }

  var announcer = document.getElementById('sr-announcer');
  function announce(msg) {
    if (!announcer) return;
    announcer.textContent = '';
    setTimeout(function () { announcer.textContent = msg; }, 20);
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

  // 1. Light / dark theme toggle + theme-color meta + OS preference listener
  var toggleBtn = document.getElementById('theme-toggle');
  var themeMeta = document.getElementById('theme-color-meta');

  function applyTheme(theme) {
    document.documentElement.setAttribute('data-theme', theme);
    if (themeMeta) themeMeta.setAttribute('content', theme === 'dark' ? '#0d100e' : '#fbfcfb');
    if (toggleBtn) {
      toggleBtn.setAttribute('aria-pressed', theme === 'dark' ? 'true' : 'false');
      toggleBtn.setAttribute('title', theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme');
      toggleBtn.setAttribute('aria-label', theme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme');
    }
  }

  applyTheme(document.documentElement.getAttribute('data-theme') || 'light');

  if (toggleBtn) {
    toggleBtn.addEventListener('click', function () {
      var cur = document.documentElement.getAttribute('data-theme') || 'light';
      var next = cur === 'dark' ? 'light' : 'dark';
      applyTheme(next);
      safeSet(STORAGE_THEME, next);
    });
  }

  if (window.matchMedia) {
    var mqDark = window.matchMedia('(prefers-color-scheme: dark)');
    var onMqChange = function (e) {
      if (!safeGet(STORAGE_THEME)) {
        applyTheme(e.matches ? 'dark' : 'light');
      }
    };
    if (mqDark.addEventListener) mqDark.addEventListener('change', onMqChange);
  }

  // 2. Mobile sidebar drawer with inert/visibility handling, focus return, and resize reset
  var menuBtn = document.getElementById('menu-toggle');
  var menuClose = document.getElementById('menu-close');
  var sidebar = document.getElementById('sidebar');
  var backdrop = document.getElementById('sidebar-backdrop');
  var drawerPrevFocus = null;

  function syncDrawerInert(open) {
    if (!sidebar) return;
    var isMobile = window.matchMedia('(max-width: 820px)').matches;
    if (isMobile && !open) {
      sidebar.setAttribute('inert', '');
    } else {
      sidebar.removeAttribute('inert');
    }
  }

  function setDrawer(open) {
    if (!sidebar || !backdrop) return;
    var wasOpen = sidebar.classList.contains('open');
    sidebar.classList.toggle('open', open);
    backdrop.hidden = !open;
    document.body.classList.toggle('no-scroll', open);
    if (menuBtn) menuBtn.setAttribute('aria-expanded', open ? 'true' : 'false');
    syncDrawerInert(open);
    if (open) {
      drawerPrevFocus = document.activeElement;
      var active = sidebar.querySelector('a.active');
      if (active && active.scrollIntoView) {
        active.scrollIntoView({ block: 'center' });
      }
      if (menuClose) menuClose.focus();
    } else if (wasOpen && drawerPrevFocus && drawerPrevFocus.focus) {
      drawerPrevFocus.focus();
      drawerPrevFocus = null;
    }
  }

  syncDrawerInert(false);
  window.addEventListener('resize', function () {
    if (window.innerWidth > 820) {
      if (sidebar && sidebar.classList.contains('open')) {
        sidebar.classList.remove('open');
        if (backdrop) backdrop.hidden = true;
        document.body.classList.remove('no-scroll');
        if (menuBtn) menuBtn.setAttribute('aria-expanded', 'false');
      }
    }
    syncDrawerInert(sidebar ? sidebar.classList.contains('open') : false);
  });

  if (menuBtn) menuBtn.addEventListener('click', function () { setDrawer(true); });
  if (menuClose) menuClose.addEventListener('click', function () { setDrawer(false); });
  if (backdrop) backdrop.addEventListener('click', function () { setDrawer(false); });
  if (sidebar) {
    sidebar.querySelectorAll('a').forEach(function (a) {
      a.addEventListener('click', function () { setDrawer(false); });
    });
  }

  // 3. Hero interactive terminal command switcher (with Arrow/Home/End keyboard navigation)
  var termCard = document.querySelector('[data-terminal-switcher]');
  if (termCard) {
    var tabs = Array.prototype.slice.call(termCard.querySelectorAll('[role="tab"]'));
    var panes = Array.prototype.slice.call(termCard.querySelectorAll('[role="tabpanel"]'));
    var termCopyBtn = document.getElementById('hero-term-copy');

    function activateTab(id, focusTab) {
      tabs.forEach(function (t) {
        var sel = t.getAttribute('data-tab') === id;
        t.setAttribute('aria-selected', sel ? 'true' : 'false');
        t.setAttribute('tabindex', sel ? '0' : '-1');
        if (sel && focusTab) t.focus();
      });
      panes.forEach(function (p) {
        p.hidden = p.getAttribute('data-pane') !== id;
      });
    }

    tabs.forEach(function (tab, idx) {
      tab.addEventListener('click', function () {
        activateTab(tab.getAttribute('data-tab'), false);
      });
      tab.addEventListener('keydown', function (e) {
        var nextIdx = -1;
        if (e.key === 'ArrowRight') nextIdx = (idx + 1) % tabs.length;
        else if (e.key === 'ArrowLeft') nextIdx = (idx - 1 + tabs.length) % tabs.length;
        else if (e.key === 'Home') nextIdx = 0;
        else if (e.key === 'End') nextIdx = tabs.length - 1;
        if (nextIdx >= 0) {
          e.preventDefault();
          activateTab(tabs[nextIdx].getAttribute('data-tab'), true);
        }
      });
    });

    if (termCopyBtn) {
      termCopyBtn.addEventListener('click', function () {
        var visible = panes.find(function (p) { return !p.hidden; });
        if (!visible) return;
        var cmd = visible.getAttribute('data-copy') || visible.innerText.trim();
        copyText(cmd, function (ok) {
          termCopyBtn.textContent = ok ? 'Copied' : 'Failed';
          termCopyBtn.classList.toggle('copied', ok);
          announce(ok ? 'Command copied to clipboard' : 'Failed to copy command');
          setTimeout(function () {
            termCopyBtn.textContent = 'Copy';
            termCopyBtn.classList.remove('copied');
          }, 1400);
        });
      });
    }
  }

  // 4. Code block header bar (fixes shellscript/plain detection + Copy failure feedback + aria-label)
  var copyIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="1"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg><span>Copy</span>';
  var checkIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg><span>Copied</span>';
  var failIcon = '<span>Failed</span>';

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
    var isShell = (lang === 'sh' || lang === 'bash' || lang === 'shell' || lang === 'shellscript' || lang === 'powershell' || lang === 'ps1');

    var prev = pre.previousElementSibling;
    if (prev && prev.tagName === 'P') {
      var txt = prev.textContent.trim();
      var mList = txt.match(/^Listing\s+[\w.]+:\s*(.+)$/);
      if (mList) {
        label = txt;
        prev.classList.add('listing-caption-merged');
      } else if (/^(exact\s+)?(terminal\s+)?output:?$/i.test(txt) || /^expected\s+output:?$/i.test(txt) || /^compiler\s+error:?$/i.test(txt)) {
        label = /error/i.test(txt) ? 'compiler error' : 'output';
        isOutput = true;
      }
    }

    if (!label) {
      if (isShell) {
        label = 'terminal';
      } else if (/tinoc\[(RUN|BUILD|TEST|CHECK)\]/i.test(rawText) || lang === 'text' || lang === 'plain' || lang === 'plaintext' || lang === 'txt' || lang === 'output') {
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
    btn.setAttribute('aria-label', 'Copy ' + label);
    btn.innerHTML = copyIcon;
    btn.addEventListener('click', function () {
      var raw = codeEl ? codeEl.innerText : pre.innerText;
      copyText(raw, function (ok) {
        btn.innerHTML = ok ? checkIcon : failIcon;
        btn.classList.toggle('copied', ok);
        announce(ok ? 'Code copied to clipboard' : 'Failed to copy code');
        setTimeout(function () {
          btn.innerHTML = copyIcon;
          btn.classList.remove('copied');
        }, 1400);
      });
    });

    head.appendChild(labelEl);
    head.appendChild(btn);

    pre.parentNode.insertBefore(wrap, pre);
    wrap.appendChild(head);
    wrap.appendChild(pre);
  });

  // 4b. Wrap .prose tables in .table-wrap with scroll-hint class
  document.querySelectorAll('.prose table').forEach(function (tbl) {
    if (tbl.parentElement && tbl.parentElement.classList.contains('table-wrap')) return;
    var wrap = document.createElement('div');
    wrap.className = 'table-wrap';
    tbl.parentNode.insertBefore(wrap, tbl);
    wrap.appendChild(tbl);
    var rowCount = tbl.querySelectorAll('tbody tr').length;
    if (rowCount >= 12) wrap.classList.add('table-wrap-tall');

    function updateScrollCue() {
      var canScroll = wrap.scrollWidth > wrap.clientWidth + 2;
      var atEnd = wrap.scrollLeft + wrap.clientWidth >= wrap.scrollWidth - 4;
      wrap.classList.toggle('is-scrollable', canScroll && !atEnd);
    }
    updateScrollCue();
    wrap.addEventListener('scroll', updateScrollCue, { passive: true });
    window.addEventListener('resize', updateScrollCue, { passive: true });
  });

  // 4c. Heading deep-link anchors (#) on h2/h3 inside .prose
  document.querySelectorAll('.prose h2[id], .prose h3[id]').forEach(function (h) {
    if (h.querySelector('.heading-anchor')) return;
    var a = document.createElement('a');
    a.className = 'heading-anchor';
    a.href = '#' + h.id;
    a.setAttribute('aria-label', 'Copy link to section ' + h.textContent.trim());
    a.textContent = '#';
    a.addEventListener('click', function (e) {
      e.preventDefault();
      var fullUrl = window.location.origin + window.location.pathname + '#' + h.id;
      if (window.history && window.history.replaceState) {
        window.history.replaceState(null, '', '#' + h.id);
      }
      copyText(fullUrl, function (ok) {
        if (ok) {
          a.classList.add('copied');
          announce('Section link copied');
          setTimeout(function () { a.classList.remove('copied'); }, 1200);
        }
      });
    });
    h.appendChild(a);
  });

  // 4d. Subtle reading progress bar on chapter pages
  var progressBar = document.getElementById('reading-progress');
  if (progressBar) {
    var updateProgress = function () {
      var doc = document.documentElement;
      var maxY = Math.max(1, doc.scrollHeight - window.innerHeight);
      var pct = Math.min(100, Math.max(0, (window.scrollY / maxY) * 100));
      progressBar.style.width = pct.toFixed(1) + '%';
    };
    updateProgress();
    window.addEventListener('scroll', updateProgress, { passive: true });
    window.addEventListener('resize', updateProgress, { passive: true });
  }

  // 5. Right TOC Scrollspy (with aria-current="location" + bottom-of-page handling)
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
          if (isMatch) a.setAttribute('aria-current', 'location');
          else a.removeAttribute('aria-current');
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

      window.addEventListener('scroll', function () {
        var nearBottom = window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 48;
        if (nearBottom) {
          setActiveToc(headings[headings.length - 1].id);
        }
      }, { passive: true });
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
      a.classList.toggle('is-read', !!map[p]);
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
      if (map[p]) delete map[p];
      else map[p] = 1;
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

  // 7. Search Modal (relative URLs, debounce, <mark> highlight, snippets, focus trap, error recovery)
  var searchOpen = document.getElementById('search-open');
  var searchClose = document.getElementById('search-close');
  var searchModal = document.getElementById('search-modal');
  var searchBackdrop = document.getElementById('search-backdrop');
  var searchInput = document.getElementById('search-input');
  var resultsBox = document.getElementById('search-results');

  var idx = null;
  var loadingPromise = null;
  var selectedIdx = -1;
  var searchPrevFocus = null;
  var debounceTimer = null;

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
        })
        .catch(function (err) {
          loadingPromise = null;
          throw err;
        });
    }
    return loadingPromise;
  }

  function openSearch() {
    if (!searchModal) return;
    searchPrevFocus = document.activeElement;
    setDrawer(false);
    searchModal.hidden = false;
    document.body.classList.add('no-scroll');
    selectedIdx = -1;
    if (searchInput) {
      searchInput.focus();
      searchInput.select();
    }
    ensureIndex().catch(function () {});
  }

  function closeSearch() {
    if (!searchModal) return;
    searchModal.hidden = true;
    document.body.classList.remove('no-scroll');
    if (searchPrevFocus && searchPrevFocus.focus) {
      searchPrevFocus.focus();
      searchPrevFocus = null;
    }
  }

  function updateSelectedResult() {
    if (!resultsBox || !searchInput) return;
    var items = resultsBox.querySelectorAll('.search-item');
    items.forEach(function (el, i) {
      var active = i === selectedIdx;
      el.classList.toggle('selected', active);
      el.setAttribute('aria-selected', active ? 'true' : 'false');
      if (active) {
        searchInput.setAttribute('aria-activedescendant', el.id);
        if (el.scrollIntoView) el.scrollIntoView({ block: 'nearest' });
      }
    });
    if (selectedIdx < 0) searchInput.removeAttribute('aria-activedescendant');
  }

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function highlightQuery(safeText, query) {
    var tokens = query.split(/\s+/).filter(function (t) { return t.length >= 2; });
    if (tokens.length === 0) return safeText;
    var escTokens = tokens.map(function (t) { return t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); });
    var re = new RegExp('(' + escTokens.join('|') + ')', 'gi');
    return safeText.replace(re, '<mark>$1</mark>');
  }

  function makeSnippet(body, query) {
    if (!body) return '';
    var clean = String(body).replace(/\s+/g, ' ').trim();
    if (!clean) return '';
    var lower = clean.toLowerCase();
    var firstTok = query.toLowerCase().split(/\s+/).find(function (t) { return t.length >= 2; });
    var pos = firstTok ? lower.indexOf(firstTok) : 0;
    if (pos < 0) pos = 0;
    var start = Math.max(0, pos - 48);
    var end = Math.min(clean.length, start + 140);
    var slice = clean.slice(start, end);
    return (start > 0 ? '…' : '') + highlightQuery(escapeHtml(slice), query) + (end < clean.length ? '…' : '');
  }

  function toRelativeHref(ref) {
    try {
      var u = new URL(ref, window.location.origin);
      return u.pathname + u.search + u.hash;
    } catch (e) {
      return ref;
    }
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
      } else if (e.key === 'Tab') {
        var focusables = Array.prototype.slice.call(searchModal.querySelectorAll('input, button, a[href]'));
        if (focusables.length > 0) {
          var first = focusables[0];
          var last = focusables[focusables.length - 1];
          if (e.shiftKey && document.activeElement === first) {
            e.preventDefault();
            last.focus();
          } else if (!e.shiftKey && document.activeElement === last) {
            e.preventDefault();
            first.focus();
          }
        }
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
      if (debounceTimer) clearTimeout(debounceTimer);
      if (!q) {
        resultsBox.innerHTML = '<div class="search-hint">Type to search across all 43 chapters and 4 appendices.</div>';
        return;
      }
      resultsBox.innerHTML = '<div class="search-hint">Searching…</div>';
      debounceTimer = setTimeout(function () {
        ensureIndex().then(function (index) {
          if (searchInput.value.trim() !== q) return;
          if (!index) {
            resultsBox.innerHTML = '<div class="search-hint">Search index unavailable.</div>';
            return;
          }
          var hits = index.search(q, { expand: true }).slice(0, 12);
          if (hits.length === 0) {
            resultsBox.innerHTML = '<div class="search-hint">No matching chapters found.</div>';
            return;
          }
          resultsBox.innerHTML = hits.map(function (h, i) {
            var doc = index.documentStore.getDoc(h.ref);
            var titleRaw = (doc && doc.title) ? doc.title : h.ref;
            var title = highlightQuery(escapeHtml(titleRaw), q);
            var desc = (doc && doc.description) ? highlightQuery(escapeHtml(doc.description), q) : makeSnippet(doc && doc.body, q);
            var href = toRelativeHref(h.ref);
            return '<a id="search-opt-' + i + '" class="search-item" role="option" aria-selected="false" href="' + escapeHtml(href) + '">' +
              '<div class="search-item-title">' + title + '</div>' +
              (desc ? '<div class="search-item-desc">' + desc + '</div>' : '') +
              '</a>';
          }).join('');
          selectedIdx = 0;
          updateSelectedResult();
        }).catch(function () {
          resultsBox.innerHTML = '<div class="search-hint">Could not load search index. Please refresh and try again.</div>';
        });
      }, 85);
    });
  }
})();
