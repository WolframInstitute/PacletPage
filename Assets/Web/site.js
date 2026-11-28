(function () {
  // The site's shell: the navigation rails, the filter and one frame. Every documentation page
  // opens in the frame through the host page (page.html), which paints the cloud's static render
  // of the page's notebook and hydrates it with the notebook embedder. The configuration comes
  // from the #pp-config element PacletPageFiles writes.
  var C = JSON.parse(document.getElementById('pp-config').textContent),
      frame = document.getElementById('frame'),
      loading = document.getElementById('loading'),
      side = document.getElementById('side'),
      sideRight = document.getElementById('side-right'),
      resLink = document.getElementById('resourcelink'),
      PAGE = C.page ? new URL(C.page, location.href).href : '',
      current = '';

  // Stream the symbols first, then put the rail last for keyboard and reading order.
  if (sideRight) sideRight.parentNode.appendChild(sideRight);

  // Published sites share one origin. Keep the existing path-scoped index and width preferences.
  var indexKey = 'pp-symbol-index:' + location.pathname, railsKey = 'pp-rails:' + location.pathname;
  var widthFields = { 'pp-side-w': 'side', 'pp-side-right-w': 'sideRight' };
  var shell = mountPacletShell(document.body, {
    onNavigate: function (_, link) {
      load(link.dataset.id, true, link);
      closeDrawers();
      var filter = document.getElementById('q');
      if (filter && filter === document.activeElement && matchMedia('(max-width: 900px)').matches) filter.blur();
    },
    getPageUrl: function (id) {
      var url = new URL(location.href);
      url.hash = id || '';
      return url.href;
    },
    getState: function (key, fallback) {
      try {
        if (key === 'symbolIndex') return localStorage.getItem(indexKey) || fallback;
        if (widthFields[key]) return JSON.parse(localStorage.getItem(railsKey) || '{}')[widthFields[key]] || fallback;
      } catch (e) {}
      return fallback;
    },
    setState: function (key, value) {
      try {
        if (key === 'symbolIndex') localStorage.setItem(indexKey, value);
        if (widthFields[key]) {
          var widths = JSON.parse(localStorage.getItem(railsKey) || '{}');
          if (value) widths[widthFields[key]] = value; else delete widths[widthFields[key]];
          localStorage.setItem(railsKey, JSON.stringify(widths));
        }
      } catch (e) {}
    }
  });

  // routes given relative to the site, a local site's, resolve against it
  C.routes = C.routes.map(function (r) {
    return /^[a-z][a-z0-9+.-]*:/i.test(r) ? r : new URL(r, location.href).href;
  });

  function safeDecode(s) {
    try { return decodeURIComponent(s); } catch (e) { return s; }
  }

  // the id of a page of this paclet that a URL addresses, when the navigation lists it: a
  // published page, a notebook, a reference.wolfram.com documentation URL or a paclet: URI
  function pageID(href) {
    if (!href) return null;
    var s = href.split('#')[0].split('?')[0];
    for (var i = 0; i < C.routes.length; i++) {
      if (s.indexOf(C.routes[i]) !== 0) continue;
      // a reference page other than a symbol's has an id of more parts, such as ref/format/TTE
      var m = s.slice(C.routes[i].length).match(/^(guide|ref|tutorial)\/([^?#]+?)(?:\.(?:html|nb))?$/);
      if (!m) continue;
      var id = m[1] + '/' + safeDecode(m[2]);
      if (shell.linkFor(id)) return id;
    }
    return null;
  }

  function pagePath(id) {
    var k = id.indexOf('/');
    return id.slice(0, k + 1) + encodeURI(id.slice(k + 1));
  }

  // the published page of id, for the header's link and for framing without a host page; the
  // definition notebook's published page is the resource page
  function publishedURL(id) {
    return id.indexOf('resource/') === 0 ? C.resource : C.docBase + pagePath(id) + '.html';
  }

  // the notebook behind id, relative to C.notebooks: named on its navigation link when the
  // published name differs from the id (the Paclet Repository's storage names), else the id
  function notebookOf(id) {
    var a = shell.linkFor(id);
    return (a && a.getAttribute('data-nb')) || (pagePath(id) + '.nb');
  }

  function titleOf(id) {
    var a = shell.linkFor(id);
    return a ? a.textContent.trim() : id.slice(id.indexOf('/') + 1);
  }

  function setTwin(id) {
    if (resLink) resLink.href = id ? publishedURL(id) : C.resource;
  }

  // The host page asks for these: whether a page is part of the site, its title and its
  // notebook. Same origin, so a direct call.
  window.ppSite = {
    has: function (id) { return !!shell.linkFor(id); },
    title: titleOf,
    notebook: notebookOf,
    pageID: pageID
  };

  // A page the shell frames as it is published (the resource page as home, or every page when no
  // host page is deployed) carries the stock header, rail and footer; on the same origin they are
  // hidden by the stylesheet C.hide, injected into the frame.
  function injectHide() {
    try {
      var d = frame.contentDocument;
      if (!d || !d.head) return;
      if (!d.getElementById('pp-hide-chrome')) {
        var s = d.createElement('style');
        s.id = 'pp-hide-chrome';
        s.textContent = C.hide;
        d.head.appendChild(s);
      }
      hideEmptyExamples(d);
    } catch (e) {}
  }

  // The resource page always has an Examples section; one whose definition had no examples is
  // empty, and then hidden with its heading. A page that embeds its example notebook fills the
  // section as the notebook renders, so it is never hidden.
  function hideEmptyExamples(d) {
    var examples = d.getElementById('nbCollapseExampleNotebook');
    if (!examples) return;
    var embeds = d.documentElement.innerHTML.indexOf('ExampleNotebook_embed') >= 0;
    var empty = !embeds && !examples.textContent.replace(/\s+/g, '') && !examples.querySelector('img, svg, canvas, iframe');
    examples.style.display = empty ? 'none' : '';
    var heading = d.querySelector('[data-target="#nbCollapseExampleNotebook"]');
    if (heading) heading.style.display = empty ? 'none' : '';
  }

  // A link to a page of the site opens in the shell; a link elsewhere opens in a new tab, since
  // another site may refuse to be framed and the frame would go blank.
  function hookFrame() {
    try {
      var d = frame.contentDocument;
      if (!d) return;
      if (!d.__ppEsc) {
        d.__ppEsc = 1;
        d.addEventListener('keydown', function (e) {
          if (!e.defaultPrevented && e.key === 'Escape' && document.body.classList.contains('pp-fullscreen')) document.getElementById('ppFullExit').click();
        });
      }
      var as = d.querySelectorAll('a[href]');
      for (var i = 0; i < as.length; i++) {
        (function (a) {
          if (a.__pp) return;
          a.__pp = 1;
          var id = pageID(a.href);
          if (id) {
            a.addEventListener('click', function (e) { e.preventDefault(); load(id, true); });
          } else if (/^https?:$/.test(a.protocol) && a.origin + a.pathname !== location.origin + location.pathname) {
            a.target = '_blank';
            a.rel = 'noopener';
          }
        })(as[i]);
      }
    } catch (e) {}
  }

  // The frame is navigated with location.replace: setting its src would add an entry to the
  // window's history for every page, so Back would step through the frame instead of the pages.
  function show(url) {
    loading.classList.add('on');
    current = url;
    // The page being left may still be fetching the notebook renderer, dozens of scripts that hold
    // the browser's connections to the cloud; the next page would queue behind them, so they stop.
    try { frame.contentWindow.stop(); } catch (e) {}
    try { frame.contentWindow.location.replace(url); } catch (e) { frame.src = url; }
    watchFrame();
  }

  // A page framed without the host page (the resource page as home) builds its content as it
  // loads, and its load event can come many seconds later; so its chrome is hidden and its links
  // routed every quarter second from the moment it is framed until well after it has loaded.
  var watch = null;
  function watchFrame() {
    clearInterval(watch);
    if (hostPageQ()) return;
    var n = 0;
    watch = setInterval(function () {
      injectHide();
      hookFrame();
      if (++n >= 120) clearInterval(watch);
    }, 250);
  }

  function frameURL(id) {
    if (!PAGE) return publishedURL(id);
    var nb = notebookOf(id);
    return PAGE + '?p=' + encodeURIComponent(id) + (nb === pagePath(id) + '.nb' ? '' : '&nb=' + encodeURIComponent(nb));
  }

  // the host page hands link clicks up rather than navigating itself; only the framed page may
  window.addEventListener('message', function (e) {
    if (e.source !== frame.contentWindow || e.origin !== location.origin) return;
    if (e.data && typeof e.data.ppNav === 'string') load(e.data.ppNav, true);
  });

  function load(id, push, el) {
    if (!shell.linkFor(id)) return false;
    show(frameURL(id));
    if (!el) shell.setActive(id);
    setTwin(id);
    document.title = titleOf(id) + ' - ' + C.title;
    if (push && safeDecode(location.hash.slice(1)) !== id) history.pushState(null, '', '#' + id);
    return true;
  }
  function goHome(push) {
    if (C.home.type === 'page' && shell.linkFor(C.home.id)) {
      show(frameURL(C.home.id));
      shell.setActive(C.home.id);
    } else {
      show(C.home.url);
      shell.setActive(null);
    }
    setTwin(null);
    document.title = C.title;
    if (push && location.hash !== '') history.pushState(null, '', location.pathname + location.search);
  }

  function hostPageQ() {
    return PAGE && current.indexOf(PAGE) === 0;
  }

  // The page tools live in the frame; leave room for the exit button in the outer shell.
  function syncPageTools() {
    var d = frame.contentDocument;
    if (hostPageQ() && d && d.documentElement) {
      d.documentElement.toggleAttribute('data-pp-fullscreen', document.body.classList.contains('pp-fullscreen'));
    }
  }
  new MutationObserver(syncPageTools).observe(document.body, { attributes: true, attributeFilter: ['class'] });

  frame.addEventListener('load', function () {
    loading.classList.remove('on');
    syncPageTools();
    try {
      var d = frame.contentDocument;
      if (d && !d.__ppEsc) {
        d.__ppEsc = 1;
        d.addEventListener('keydown', function (e) {
          if (!e.defaultPrevented && e.key === 'Escape' && document.body.classList.contains('pp-fullscreen')) document.getElementById('ppFullExit').click();
        });
      }
    } catch (e) {}
    if (!hostPageQ()) { injectHide(); hookFrame(); watchFrame(); }
    syncTheme();
  });

  // ---- drawers (narrow screens) ----------------------------------------------------------------
  var scrim = document.getElementById('scrim'),
      navToggle = document.getElementById('navToggle'),
      symToggle = document.getElementById('symToggle');
  function closeDrawers() {
    if (navToggle && side && side.contains(document.activeElement) && side.classList.contains('open')) navToggle.focus();
    if (symToggle && sideRight && sideRight.contains(document.activeElement) && sideRight.classList.contains('open')) symToggle.focus();
    if (side) side.classList.remove('open');
    if (sideRight) sideRight.classList.remove('open');
    if (navToggle) navToggle.setAttribute('aria-expanded', 'false');
    if (symToggle) symToggle.setAttribute('aria-expanded', 'false');
    if (scrim) scrim.classList.remove('on');
  }
  function toggleDrawer(el) {
    if (!el) return;
    var open = el.classList.contains('open');
    closeDrawers();
    if (!open) {
      el.classList.add('open');
      var toggleBtn = el === side ? navToggle : symToggle;
      if (toggleBtn) toggleBtn.setAttribute('aria-expanded', 'true');
      if (scrim) scrim.classList.add('on');
    }
  }
  if (navToggle) navToggle.addEventListener('click', function () { toggleDrawer(side); });
  if (symToggle) symToggle.addEventListener('click', function () { toggleDrawer(sideRight); });
  if (scrim) scrim.addEventListener('click', closeDrawers);

  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') closeDrawers(); });
  document.body.addEventListener('click', function (e) {
    if (e.target.closest('[data-pp-layout="fullscreen"]')) closeDrawers();
  });

  // ---- theme -----------------------------------------------------------------------------------
  // The header's switch keeps the reader's choice for every site on the cloud (one origin, one
  // localStorage); the head script applies it to the shell, and the shell passes it to the page in
  // the frame: the host page follows it itself, and a page framed as published gets the dark
  // treatment injected, its content inverted and its pictures restored.
  var themeBtn = document.getElementById('themeToggle');
  function themeIsDark() { return document.documentElement.getAttribute('data-theme') === 'dark'; }
  function syncTheme() {
    var dark = themeIsDark();
    if (themeBtn) themeBtn.setAttribute('aria-pressed', String(dark));
    try {
      var d = frame.contentDocument, root = d && d.documentElement;
      if (!root) return;
      if (root.hasAttribute('data-theme-default')) {
        root.setAttribute('data-theme', dark ? 'dark' : 'light');
      } else if (d.head && themeBtn) {
        if (!d.getElementById('pp-dark')) {
          var s = d.createElement('style');
          s.id = 'pp-dark';
          s.textContent = 'html[data-pp-dark]{background:#141516}html[data-pp-dark] body{filter:invert(.92) hue-rotate(180deg)}' +
            'html[data-pp-dark] body img,html[data-pp-dark] body video,html[data-pp-dark] body canvas,html[data-pp-dark] body picture{filter:invert(1) hue-rotate(180deg)}';
          d.head.appendChild(s);
        }
        root.toggleAttribute('data-pp-dark', dark);
      }
    } catch (e) {}
  }
  if (themeBtn) {
    themeBtn.addEventListener('click', function () {
      var next = themeIsDark() ? 'light' : 'dark', kept = false;
      try { localStorage.setItem('pp-theme', next); kept = true; } catch (e) {}
      if (kept && window.ppApplyTheme) window.ppApplyTheme();
      else document.documentElement.setAttribute('data-theme', next);
      syncTheme();
    });
    window.addEventListener('storage', function (e) { if (e.key === 'pp-theme') syncTheme(); });
    if (window.matchMedia) {
      var themeQuery = matchMedia('(prefers-color-scheme: dark)');
      if (themeQuery.addEventListener) themeQuery.addEventListener('change', syncTheme);
    }
    syncTheme();
  }

  var brand = document.getElementById('homelink');
  if (brand) brand.addEventListener('click', function (e) { e.preventDefault(); goHome(true); });
  window.addEventListener('popstate', function () {
    var id = safeDecode(location.hash.slice(1));
    if (!(id && load(id, false))) goHome(false);
  });

  var start = safeDecode(location.hash.slice(1));
  if (!(start && load(start, false))) goHome(false);

  // The embedder's renderer bundle (about half a megabyte, cached for a year) is fetched ahead,
  // through the cloud's embedding resolver for the root guide's notebook, so the first page does
  // not wait for it.
  (function prefetchEmbedder() {
    try {
      var i = C.prefetch ? C.prefetch.indexOf('/obj/') : -1;
      if (i < 0) return;
      var origin = C.prefetch.slice(0, i), path = C.prefetch.slice(i + 5);
      if (origin !== location.origin) return;
      var x = new XMLHttpRequest();
      x.open('GET', origin + '/notebooks/embedding?path=' + encodeURIComponent(safeDecode(path)), true);
      x.onload = function () {
        if (x.status !== 200) return;
        try {
          var d = JSON.parse(x.responseText);
          [d.mainScript].concat(d.otherScripts || []).forEach(function (sc) {
            if (typeof sc !== 'string' || sc.charAt(0) !== '/') return;
            var l = document.createElement('link');
            l.rel = 'prefetch'; l.href = origin + sc;
            document.head.appendChild(l);
          });
        } catch (e) {}
      };
      x.send();
    } catch (e) {}
  })();
})();
