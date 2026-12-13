(function () {
  // 1. Light / dark theme toggle
  var toggleBtn = document.getElementById('theme-toggle');
  var lightSheet = document.getElementById('syntax-light');
  var darkSheet = document.getElementById('syntax-dark');

  function applyTheme(theme) {
    document.documentElement.setAttribute('data-theme', theme);
    localStorage.setItem('tinoc-theme', theme);
    if (lightSheet && darkSheet) {
      lightSheet.disabled = theme === 'dark';
      darkSheet.disabled = theme !== 'dark';
    }
  }

  if (toggleBtn) {
    toggleBtn.addEventListener('click', function () {
      var cur = document.documentElement.getAttribute('data-theme') || 'light';
      applyTheme(cur === 'dark' ? 'light' : 'dark');
    });
  }

  // 2. Mobile sidebar drawer
  var menuBtn = document.getElementById('menu-toggle');
  var sidebar = document.getElementById('sidebar');
  var backdrop = document.getElementById('sidebar-backdrop');

  function closeDrawer() {
    if (sidebar) sidebar.classList.remove('open');
    if (backdrop) backdrop.hidden = true;
  }
  if (menuBtn && sidebar && backdrop) {
    menuBtn.addEventListener('click', function () {
      var willOpen = !sidebar.classList.contains('open');
      sidebar.classList.toggle('open', willOpen);
      backdrop.hidden = !willOpen;
    });
    backdrop.addEventListener('click', closeDrawer);
  }

  // 3. Copy button on every code block
  document.querySelectorAll('.prose pre').forEach(function (pre) {
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'copy-btn';
    btn.textContent = 'Copy';
    btn.addEventListener('click', function () {
      var code = pre.querySelector('code');
      var text = code ? code.innerText : pre.innerText;
      navigator.clipboard.writeText(text).then(function () {
        btn.textContent = 'Copied';
        setTimeout(function () { btn.textContent = 'Copy'; }, 1400);
      });
    });
    pre.appendChild(btn);
  });

  // 4. Instant search using Zola's built-in elasticlunr index
  var input = document.getElementById('search-input');
  var resultsBox = document.getElementById('search-results');
  var idx = null;

  function ensureIndex() {
    if (!idx && window.elasticlunr && window.searchIndex) {
      idx = window.elasticlunr.Index.load(window.searchIndex);
    }
    return idx;
  }

  if (input && resultsBox) {
    document.addEventListener('keydown', function (e) {
      if (e.key === '/' && document.activeElement !== input &&
          !/INPUT|TEXTAREA/.test(document.activeElement.tagName)) {
        e.preventDefault();
        input.focus();
      } else if (e.key === 'Escape') {
        resultsBox.hidden = true;
        input.blur();
      }
    });

    input.addEventListener('input', function () {
      var q = input.value.trim();
      if (!q) {
        resultsBox.hidden = true;
        resultsBox.innerHTML = '';
        return;
      }
      var index = ensureIndex();
      if (!index) return;
      var hits = index.search(q, { expand: true }).slice(0, 8);
      if (hits.length === 0) {
        resultsBox.innerHTML = '<div class="search-item"><div class="search-item-desc">No matching chapters found.</div></div>';
      } else {
        resultsBox.innerHTML = hits.map(function (h) {
          var doc = index.documentStore.getDoc(h.ref);
          var title = (doc && doc.title) ? doc.title : h.ref;
          var desc = (doc && doc.description) ? doc.description : '';
          return '<a class="search-item" href="' + h.ref + '">' +
            '<div class="search-item-title">' + title + '</div>' +
            (desc ? '<div class="search-item-desc">' + desc + '</div>' : '') +
            '</a>';
        }).join('');
      }
      resultsBox.hidden = false;
    });

    document.addEventListener('click', function (e) {
      if (!resultsBox.contains(e.target) && e.target !== input) {
        resultsBox.hidden = true;
      }
    });
  }
})();
