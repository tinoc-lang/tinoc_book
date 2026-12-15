(function () {
  // 1. Light / dark theme toggle
  var toggleBtn = document.getElementById('theme-toggle');
  if (toggleBtn) {
    toggleBtn.addEventListener('click', function () {
      var cur = document.documentElement.getAttribute('data-theme') || 'light';
      var next = cur === 'dark' ? 'light' : 'dark';
      document.documentElement.setAttribute('data-theme', next);
      localStorage.setItem('tinoc-theme', next);
    });
  }

  // 2. Mobile sidebar drawer with scroll lock & auto-close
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
  }

  if (menuBtn) menuBtn.addEventListener('click', function () { setDrawer(true); });
  if (menuClose) menuClose.addEventListener('click', function () { setDrawer(false); });
  if (backdrop) backdrop.addEventListener('click', function () { setDrawer(false); });
  if (sidebar) {
    sidebar.querySelectorAll('a').forEach(function (a) {
      a.addEventListener('click', function () { setDrawer(false); });
    });
  }

  // 3. Copy button with crisp inline SVG on every code block
  var copyIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect width="14" height="14" x="8" y="8" rx="2" ry="2"/><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"/></svg><span>Copy</span>';
  var checkIcon = '<svg class="icon" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20 6 9 17l-5-5"/></svg><span>Copied</span>';
  document.querySelectorAll('.prose pre').forEach(function (pre) {
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'copy-btn';
    btn.innerHTML = copyIcon;
    btn.addEventListener('click', function () {
      var code = pre.querySelector('code');
      var text = code ? code.innerText : pre.innerText;
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(function () {
          btn.innerHTML = checkIcon;
          setTimeout(function () { btn.innerHTML = copyIcon; }, 1400);
        });
      }
    });
    pre.appendChild(btn);
  });

  // 4. Responsive Search Modal with lazy-loaded elasticlunr index
  var searchOpen = document.getElementById('search-open');
  var searchClose = document.getElementById('search-close');
  var searchModal = document.getElementById('search-modal');
  var searchBackdrop = document.getElementById('search-backdrop');
  var searchInput = document.getElementById('search-input');
  var resultsBox = document.getElementById('search-results');

  var idx = null;
  var loadingPromise = null;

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

  document.addEventListener('keydown', function (e) {
    if ((e.key === '/' || ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k')) &&
        !/INPUT|TEXTAREA/.test(document.activeElement.tagName)) {
      e.preventDefault();
      openSearch();
    } else if (e.key === 'Escape') {
      closeSearch();
      setDrawer(false);
    }
  });

  if (searchInput && resultsBox) {
    searchInput.addEventListener('input', function () {
      var q = searchInput.value.trim();
      if (!q) {
        resultsBox.innerHTML = '<div class="search-hint">Type to search across all 35 chapters and appendices.</div>';
        return;
      }
      resultsBox.innerHTML = '<div class="search-hint">Searching...</div>';
      ensureIndex().then(function (index) {
        if (!index) {
          resultsBox.innerHTML = '<div class="search-hint">Search index unavailable.</div>';
          return;
        }
        var hits = index.search(q, { expand: true }).slice(0, 10);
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
      });
    });
  }
})();
