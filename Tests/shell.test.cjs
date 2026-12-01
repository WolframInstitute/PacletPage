// Run with wolframscript, Chrome and playwright-core: node --test Tests/shell.test.cjs
// The shell's module, shell.js, mounted on the shell PacletPage writes in "Expression" mode (as a host
// such as Wolfram Studio shows it), with the host's callbacks: the filter, Enter, the active page,
// the layout buttons, the splitters, the Feedback panel's report, and destroy().
const test = require('node:test');
const assert = require('node:assert');
const { chromium } = require('playwright-core');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');

const assets = path.join(__dirname, '../Assets/Web');
const generated = execFileSync(process.env.WOLFRAMSCRIPT || 'wolframscript', ['-f', 'Tests/shell-fixture.wls'], {
  cwd: path.join(__dirname, '..'), encoding: 'utf8'
});
const fixtures = JSON.parse(generated.slice(generated.indexOf('{')));

function page(embedded = fixtures.defaults.embedded) {
  return '<!doctype html><html><head><meta charset="utf-8"><link rel="stylesheet" href="/shell.css"><style>html,body { height:100%; margin:0 }</style></head><body>' +
    embedded +
    '<script type="module">import { mountPacletShell } from "/shell.js"; window.mountPacletShell = mountPacletShell; window.shellReady = true;</script>' +
    '</body></html>';
}

async function withPage(body) {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const context = await browser.newContext({ viewport: { width: 1200, height: 800 }, permissions: ['clipboard-read', 'clipboard-write'] });
    const tab = await context.newPage();
    await tab.route('https://shell.test/**', (route) => {
      const name = new URL(route.request().url()).pathname;
      if (name === '/shell.css') return route.fulfill({ contentType: 'text/css', body: fs.readFileSync(path.join(assets, 'shell.css'), 'utf8') });
      if (name === '/shell.js') return route.fulfill({ contentType: 'text/javascript', body: fs.readFileSync(path.join(assets, 'shell.js'), 'utf8') });
      return route.fulfill({ contentType: 'text/html', body: page() });
    });
    await tab.goto('https://shell.test/');
    await tab.waitForFunction(() => window.shellReady === true);
    await body(tab);
  } finally { await browser.close(); }
}

test('The filter hides what does not match, Enter navigates to the best match, and clearing restores the rails', () => withPage(async (tab) => {
  const result = await tab.evaluate(() => {
    const root = document.querySelector('.pp-shell'), calls = [], store = {};
    // a guide tree with a closed group, as a host's rail may have
    const tree = document.createElement('ul');
    tree.innerHTML = '<li><details><summary><a class="link gd" data-id="guide/Group" href="#">Group</a></summary>' +
      '<ul><li><a class="link gd" data-id="guide/Inner" href="#">Inner Topic</a></li></ul></details></li>';
    document.querySelector('.pp-side').appendChild(tree);
    const shell = window.mountPacletShell(root, {
      onNavigate: (uri, link) => calls.push([uri, link.dataset.id]),
      getState: (key, fallback) => (key in store ? store[key] : fallback), setState: (key, value) => { store[key] = value; }
    });
    const q = root.querySelector('.pp-filter'), shown = (id) => root.querySelector('[data-id="' + id + '"]').closest('li').style.display !== 'none';
    const type = (value) => { q.value = value; q.dispatchEvent(new Event('input', { bubbles: true })); };
    type('alphab');
    const filtered = { alpha: shown('ref/Alpha'), alphaBeta: shown('ref/AlphaBeta'), steps: shown('tutorial/Steps'), saved: store.filter };
    type('inner');
    const opened = root.querySelector('details').open;
    q.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    type('zzz');
    const empty = !!root.querySelector('.pp-side .pp-nav-empty');
    type('');
    const restored = { closed: !root.querySelector('details').open, all: shown('ref/Gamma') && shown('tutorial/Steps'), empty: !!root.querySelector('.pp-nav-empty') };
    type('kwgamma');
    const byKeyword = shown('ref/Gamma') && !shown('ref/Beta');
    // an Escape the filter clears on goes no further, to a host's own Escape
    let hostEscapes = 0;
    const host = (e) => { if (e.key === 'Escape') hostEscapes++; };
    document.addEventListener('keydown', host);
    q.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    document.removeEventListener('keydown', host);
    const escaped = { cleared: q.value === '', hostEscapes };
    shell.destroy();
    return { filtered, opened, calls, empty, restored, byKeyword, escaped, same: window.mountPacletShell(root) === window.mountPacletShell(root) };
  });
  assert.deepStrictEqual(result.filtered, { alpha: false, alphaBeta: true, steps: false, saved: 'alphab' });
  assert.ok(result.opened, 'A match inside a closed guide opens it');
  assert.deepStrictEqual(result.calls, [['#', 'guide/Inner']], 'Enter hands the best match to onNavigate');
  assert.ok(result.empty, 'A rail with no match says so');
  assert.deepStrictEqual(result.restored, { closed: true, all: true, empty: false });
  assert.ok(result.byKeyword, 'A page matches on its keywords');
  assert.deepStrictEqual(result.escaped, { cleared: true, hostEscapes: 0 });
  assert.ok(result.same, 'Mounting a mounted root gives the same handle');
}));

test('setActive marks one link and its row, a click goes to onNavigate, and the layout buttons keep their state', () => withPage(async (tab) => {
  const result = await tab.evaluate(() => {
    const root = document.querySelector('.pp-shell'), calls = [], store = {};
    const shell = window.mountPacletShell(root, {
      onNavigate: (uri) => calls.push(uri),
      getState: (key, fallback) => (key in store ? store[key] : fallback), setState: (key, value) => { store[key] = value; }
    });
    shell.setActive('ref/Beta');
    const active = Array.from(root.querySelectorAll('a.active'), (a) => a.dataset.id);
    const row = root.querySelector('[data-id="ref/Beta"]').closest('li').classList.contains('active');
    root.querySelector('[data-id="ref/Gamma"]').click();
    root.querySelector('[data-pp-layout="left"]').click();
    root.querySelector('[data-pp-layout="fullscreen"]').click();
    const layout = { hideLeft: root.classList.contains('pp-hide-left'), full: root.classList.contains('pp-fullscreen'), store: { ...store } };
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    const afterEscape = root.classList.contains('pp-fullscreen');
    // the rails' widths: the arrow keys move a splitter, a double-click resets it
    const split = root.querySelector('.pp-split-left'), rail = root.querySelector('.pp-side');
    root.classList.remove('pp-hide-left');
    const before = rail.getBoundingClientRect().width;
    split.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowRight', bubbles: true }));
    const moved = rail.getBoundingClientRect().width - before, stored = store['pp-side-w'];
    split.dispatchEvent(new MouseEvent('dblclick', { bubbles: true }));
    const reset = rail.style.width === '' && store['pp-side-w'] === '';
    shell.destroy();
    return { active, row, calls, layout, afterEscape, moved, stored, reset, activeAfter: Array.from(root.querySelectorAll('a.active'), (a) => a.dataset.id) };
  });
  assert.deepStrictEqual(result.active, ['ref/Beta']);
  assert.ok(result.row);
  assert.deepStrictEqual(result.calls, ['paclet:Test/Shell/ref/Gamma']);
  assert.deepStrictEqual(result.layout, { hideLeft: true, full: true, store: { hideLeft: true, fullscreen: true } });
  assert.strictEqual(result.afterEscape, false);
  assert.strictEqual(result.moved, 12);
  assert.ok(result.stored > 0);
  assert.ok(result.reset);
  assert.deepStrictEqual(result.activeAfter, ['ref/Gamma']);
}));

test('The Feedback panel hands its report, files included, to onFeedback, and destroy() takes away what mounting added', () => withPage(async (tab) => {
  const result = await tab.evaluate(async () => {
    const root = document.querySelector('.pp-shell'), reports = [];
    let shell = window.mountPacletShell(root, {
      defaultEmail: 'reader@example.org',
      onFeedback: async (payload) => { reports.push(payload); return { submitted: true }; }
    });
    const tool0 = root.querySelector('[data-pp-tool="feedback"]');
    // the form closes, out of sight, by its close button, its backdrop and Escape
    const shown = () => getComputedStyle(document.querySelector('.pp-fb-overlay')).display !== 'none';
    const closes = [];
    tool0.click(); closes.push(shown()); document.querySelector('.pp-fb-dismiss').click(); closes.push(shown());
    tool0.click(); closes.push(shown()); document.querySelector('.pp-fb-overlay').click(); closes.push(shown());
    tool0.click(); closes.push(shown());
    document.querySelector('.pp-fb-overlay textarea').dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    closes.push(shown());
    tool0.click();
    const overlay = document.querySelector('.pp-fb-overlay'), form = overlay.querySelector('form');
    const prefilled = form.querySelector('input[type="email"]').value;
    form.querySelector('textarea').value = 'The example is wrong.';
    const files = new DataTransfer();
    files.items.add(new File(['png-bytes'], 'image.png', { type: 'image/png' }));
    const paste = new Event('paste', { bubbles: true });
    paste.clipboardData = files;
    document.dispatchEvent(paste);
    const listed = overlay.querySelectorAll('.pp-fb-list li').length;
    form.requestSubmit();
    for (let i = 0; i < 50 && !reports.length; i++) await new Promise((r) => setTimeout(r, 20));
    const sent = form.classList.contains('sent');
    // and on its own, a moment after the report is sent
    await new Promise((r) => setTimeout(r, 2700));
    const autoClosed = !shown();
    shell.destroy();
    const gone = !document.querySelector('.pp-fb-overlay');
    // without onFeedback, a shell whose page names no feedback form and no email hides the button
    const tool = root.querySelector('[data-pp-tool="feedback"]');
    tool.removeAttribute('data-pp-feedback-url');
    tool.setAttribute('href', '#feedback');
    shell = window.mountPacletShell(root, {});
    const hidden = tool.hidden;
    shell.destroy();
    // after destroy(), nothing the shell bound answers
    const q = root.querySelector('.pp-filter');
    document.dispatchEvent(new KeyboardEvent('keydown', { key: '/' }));
    root.querySelector('[data-pp-layout="right"]').click();
    return { closes, autoClosed, prefilled, listed, report: reports[0], sent, gone, hidden, quiet: document.activeElement !== q && !root.classList.contains('pp-hide-right') };
  });
  assert.deepStrictEqual(result.closes, [true, false, true, false, true, false], 'The form opens, and closes out of sight by its close button, its backdrop and Escape');
  assert.ok(result.autoClosed, 'The form closes itself after the report is sent');
  assert.strictEqual(result.prefilled, 'reader@example.org');
  assert.strictEqual(result.listed, 1);
  const { attachments, ...rest } = result.report;
  assert.deepStrictEqual(rest, {
    feedback: 'The example is wrong.', where: '', expected: '', email: 'reader@example.org', title: 'Alpha',
    view: 'built page', page: 'ref/Alpha', paclet: 'Test/Shell', feedbackUrl: 'https://shell.test/feedback/Form'
  });
  assert.strictEqual(attachments.length, 1);
  assert.match(attachments[0].name, /^screenshot-\d{8}-\d{6}\.png$/);
  assert.match(attachments[0].base64, /^data:image\/png;base64,/);
  assert.ok(result.sent && result.gone && result.hidden && result.quiet);
}));

test('Copy link copies the address of the page shown, the host\'s where it gives one, and shows a check mark for a moment', () => withPage(async (tab) => {
  const result = await tab.evaluate(async () => {
    const root = document.querySelector('.pp-shell'), copies = [];
    const shell = window.mountPacletShell(root, {
      getPageUrl: (id) => 'https://studio.test/?paclet=Test/Shell&page=' + id,
      onCopyLink: (url, id, ok) => copies.push({ url, id, ok })
    });
    shell.setActive('ref/Beta');
    const button = root.querySelector('[data-pp-tool="copylink"]');
    button.click();
    for (let i = 0; i < 50 && !copies.length; i++) await new Promise((r) => setTimeout(r, 20));
    const marked = button.classList.contains('copied'), copied = await navigator.clipboard.readText();
    await new Promise((r) => setTimeout(r, 1500));
    const unmarked = !button.classList.contains('copied');
    shell.destroy();
    return { copies, marked, copied, unmarked, title: button.getAttribute('title') };
  });
  assert.deepStrictEqual(result.copies, [{ url: 'https://studio.test/?paclet=Test/Shell&page=ref/Beta', id: 'ref/Beta', ok: true }]);
  assert.strictEqual(result.copied, 'https://studio.test/?paclet=Test/Shell&page=ref/Beta');
  assert.ok(result.marked && result.unmarked);
  assert.strictEqual(result.title, 'Copy link to this page');
}));

test('Fullscreen exit follows the page scrollport and clears the page tools', () => withPage(async (tab) => {
  await tab.evaluate(() => {
    const root = document.querySelector('.pp-shell');
    const stage = document.createElement('div');
    stage.id = 'stage';
    const toolbar = document.createElement('div');
    toolbar.id = 'nbtools';
    root.before(stage);
    stage.append(toolbar, root);
    window.mountPacletShell(root);
  });
  await tab.addStyleTag({ content: `
    body { margin: 0; }
    .pp-notebook { height: 1800px; }
    body.studio #stage { position: absolute; inset: 63px 200px 0 0; overflow: auto; --pp-sticky-top: 52px; }
    body.studio #nbtools { position: sticky; top: 0; height: 52px; z-index: 60; }
    body.full #stage { inset: 0; --pp-sticky-top: 0px; --pp-full-exit-right: 52px; }
    body.full #nbtools { display: none; }
  ` });
  for (const mode of ['', 'studio', 'studio full']) {
    await tab.evaluate(mode => { document.body.className = mode; }, mode);
    const exit = tab.locator('.pp-full-exit');
    await tab.getByRole('button', { name: 'Toggle fullscreen' }).click();
    for (const top of [0, 600]) {
      const box = await tab.evaluate(top => {
        const stage = document.querySelector('#stage'), shell = document.querySelector('.pp-shell');
        const scrollport = document.body.classList.contains('studio') ? stage : document.scrollingElement;
        scrollport.scrollTop = top;
        const rect = sel => shell.querySelector(sel).getBoundingClientRect();
        const exit = rect('.pp-full-exit'), tool = rect('.pp-pagetools > :last-child');
        return { top: exit.top, right: shell.getBoundingClientRect().right - exit.right, gap: exit.left - tool.right,
          offset: rect('.pp-main').top - shell.getBoundingClientRect().top, scroll: scrollport.scrollTop,
          hit: shell.querySelector('.pp-full-exit').contains(document.elementFromPoint(exit.x + 15, exit.y + 15)) };
      }, top);
      assert.deepStrictEqual(box, { top: mode === 'studio' ? 125 : 10, right: mode.endsWith('full') ? 52 : 12,
        gap: 8, offset: 0, scroll: top, hit: true });
    }
    await exit.click();
    assert.equal(await exit.isVisible(), false);
    await tab.evaluate(() => { document.scrollingElement.scrollTop = document.querySelector('#stage').scrollTop = 0; });
  }
}));

test('Cloud and embedded notebooks have equivalent chrome under default and configured site options', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    for (const [name, fixture] of Object.entries(fixtures)) {
      const context = await browser.newContext({ viewport: { width: 1200, height: 800 } });
      await context.route('**/*', route => {
        const { hostname, pathname } = new URL(route.request().url());
        if (hostname !== 'shell.test') return route.abort();
        const body = pathname === '/embed' ? page(fixture.embedded) :
          pathname === '/site' ? fixture.site['index.html'] : pathname === '/page.html' ? fixture.site['page.html'] : '';
        if (pathname === '/shell.css' || pathname === '/shell.js') {
          return route.fulfill({ path: path.join(assets, pathname.slice(1)), contentType: pathname.endsWith('js') ? 'text/javascript' : 'text/css' });
        }
        return route.fulfill({ contentType: 'text/html', body });
      });
      const embed = await context.newPage(), site = await context.newPage();
      await embed.goto('https://shell.test/embed');
      await embed.evaluate(() => window.mountPacletShell(document.querySelector('.pp-shell')));
      await site.goto('https://shell.test/site#ref/Alpha');
      await site.locator('.pp-content > .pp-pagetools').waitFor();
      for (const theme of ['light', 'dark']) {
        const snapshots = [];
        for (const tab of [site, embed]) {
          snapshots.push(await tab.evaluate(async theme => {
            document.documentElement.dataset.theme = theme;
            await document.fonts.ready;
            const root = document.querySelector('.pp-shell');
            function snapshot(node) {
              if (node.nodeType === Node.TEXT_NODE) return node.textContent;
              if (['SCRIPT', 'NOSCRIPT', 'TEMPLATE'].includes(node.tagName)) return null;
              // Destinations, generated id references and the host's theme choice belong to each document.
              const themeState = node.matches('.pp-theme-btn') ? ['aria-label', 'aria-pressed'] : [];
              const attrs = Object.fromEntries(Array.from(node.attributes)
                .filter(a => ['class','role','aria-label','aria-pressed','aria-expanded','aria-current','type','data-pp-tool','data-pp-layout','data-id','viewBox','d','value','disabled'].includes(a.name) && !themeState.includes(a.name))
                .map(a => [a.name, a.value]));
              return [node.localName, attrs, Array.from(node.childNodes, snapshot).filter(x => x !== null)];
            }
            const chrome = Array.from(root.children).filter(n => n.className !== 'pp-main').map(snapshot);
            const columns = [...root.querySelector('.pp-main').children].map(n => n.matches('.pp-content')
              ? ['content', snapshot(n.querySelector('.pp-pagetools'))] : snapshot(n));
            const style = ['.pp-hdr','.pp-name','.pp-filter','.pp-actions','.pp-side','.pp-side-right','.pp-pagetool','.pp-ftr'].map(sel => {
              const el = root.querySelector(sel);
              if (!el) return null;
              const s = getComputedStyle(el), box = el.getBoundingClientRect();
              return [el.className, box.x, box.y, box.width, box.height, s.fontFamily, s.fontSize, s.color, s.backgroundColor];
            });
            return { chrome, columns, style };
          }, theme));
        }
        assert.deepStrictEqual(snapshots[0], snapshots[1], name + ' ' + theme);
      }
      assert.equal(await embed.locator('.pp-ftr').count(), Number(name === 'configured'));
      assert.equal(await embed.locator('.pp-ver').count(), Number(name === 'configured'));
      for (const tab of [embed, site]) {
        await tab.setViewportSize({ width: 700, height: 800 });
        const trigger = tab.getByRole('button', { name: 'Symbols', exact: true });
        await trigger.click();
        await tab.getByRole('button', { name: 'Index by first letter' }).click();
        assert.ok(await tab.getByRole('combobox', { name: 'First letter' }).isVisible());
        await tab.keyboard.press('Escape');
        assert.equal(await trigger.getAttribute('aria-expanded'), 'false');
      }
      await context.close();
    }
  } finally { await browser.close(); }
});

test('View source keeps the published site shell and switches notebooks in its frame', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const tab = await browser.newPage();
    const files = fixtures.defaults.site;
    await tab.route('**/*', route => {
      const { hostname, pathname } = new URL(route.request().url());
      if (hostname !== 'shell.test') return route.abort();
      const body = pathname === '/site' ? files['index.html'] :
        pathname === '/page.html' ? files['page.html'] :
        pathname.endsWith('.nb') ? '<div class="notebook-html">' + pathname + '</div>' : '';
      return route.fulfill({ contentType: 'text/html', body });
    });
    const url = 'https://shell.test/site#ref/Alpha';
    await tab.goto(url);
    const frame = await (await tab.locator('#frame').elementHandle()).contentFrame();
    const notebook = path => frame.locator('#notebook-embed').getByText(path, { exact: true });
    await notebook('/ref/Alpha.nb').waitFor();
    const checkView = async (button, view, path) => {
      await tab.getByRole('button', { name: button, exact: true }).click();
      await frame.waitForURL(u => u.pathname === '/page.html' && u.searchParams.get('v') === view, { timeout: 5000 });
      await notebook(path).waitFor();
      assert.equal(new URL(frame.url()).searchParams.get('p'), 'ref/Alpha');
      assert.equal(tab.url(), url);
      assert.equal(await frame.locator('.pp-shell').count(), 0);
    };
    await checkView('View source', 'source', '/source/ref/Alpha.nb');
    await checkView('View built page', 'built', '/ref/Alpha.nb');
  } finally { await browser.close(); }
});

test('A long title and the mobile drawers fit the published site viewport', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const files = fixtures.configured.site;
    const html = files['index.html'].replace(/(<span class="pp-name">)[^<]*/, '$1Wolfram Quantum Computation Framework');
    const context = await browser.newContext({ viewport: { width: 320, height: 780 }, isMobile: true, hasTouch: true });
    await context.route('**/*', route => {
      const { hostname, pathname } = new URL(route.request().url());
      if (hostname !== 'shell.test') return route.abort();
      const body = pathname === '/site' ? html : pathname === '/page.html' ? files['page.html'] : '<div class="notebook-html">Notebook</div>';
      return route.fulfill({ contentType: 'text/html', body });
    });
    const tab = await context.newPage();
    await tab.goto('https://shell.test/site#ref/Alpha');
    await tab.locator('.pp-content > .pp-pagetools').waitFor();
    await tab.locator('.pp-brand').getByText('Wolfram Quantum Computation Framework').waitFor();
    const box = selector => tab.locator(selector).boundingBox();
    for (const width of [320, 390, 561]) {
      await tab.setViewportSize({ width, height: 780 });
      assert.equal(await tab.evaluate(() => document.documentElement.scrollWidth), width);
      for (const selector of ['.pp-brand', '.pp-actions', '.pp-filter', '[data-pp-drawer="left"]', '[data-pp-drawer="right"]', '#frame']) {
        const bounds = await box(selector);
        assert.ok(bounds && bounds.x >= 0 && bounds.x + bounds.width <= width + 1, selector + ' fits');
      }
      if (width <= 560) {
        const filter = await box('.pp-filter'), tools = await box('.pp-pagetools'), frame = await box('#frame');
        assert.ok(filter.width >= 100, 'the filter has room for a query');
        assert.ok(frame.y >= tools.y + tools.height - 1, 'page tools stay above the frame');
      }
      // Desktop column settings can still be present after resizing to mobile.
      await tab.evaluate(() => {
        document.querySelector('.pp-shell').classList.add('pp-hide-left', 'pp-hide-right');
        document.querySelectorAll('.pp-side, .pp-side-right').forEach(rail => { rail.style.width = '500px'; });
      });
      for (const [side, selector] of [['left', '.pp-side'], ['right', '.pp-side-right']]) {
        const toggle = tab.locator('[data-pp-drawer="' + side + '"]');
        await toggle.tap();
        const drawer = await box(selector), header = await box('.pp-hdr');
        assert.ok(drawer && drawer.width <= width * 0.82 + 1, side + ' drawer width');
        assert.ok(drawer.y >= header.y + header.height - 1, side + ' drawer below the header');
        assert.ok(side === 'left' ? drawer.x < 1 : Math.abs(drawer.x + drawer.width - width) < 1, side + ' drawer at the viewport edge');
        assert.equal(await toggle.getAttribute('aria-expanded'), 'true');
        await toggle.tap();
        assert.equal(await tab.locator(selector).isVisible(), false);
      }
    }
  } finally { await browser.close(); }
});

test('Auto clears the published site theme override and follows system changes in the shell and frame', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const context = await browser.newContext({ colorScheme: 'light' });
    const files = fixtures.defaults.site;
    await context.route('**/*', route => {
      const { hostname, pathname } = new URL(route.request().url());
      if (hostname !== 'shell.test') return route.abort();
      return route.fulfill({ contentType: 'text/html', body: files[pathname === '/page.html' ? 'page.html' : 'index.html'] });
    });
    const tab = await context.newPage();
    const url = 'https://shell.test/site#ref/Alpha';
    await tab.goto(url);
    const theme = tab.locator('.pp-theme-btn');
    const frame = tab.frameLocator('#frame');
    const rendered = async color => {
      await tab.locator('html[data-theme="' + color + '"]').waitFor();
      await frame.locator('html[data-theme="' + color + '"]').waitFor();
    };
    const stored = () => tab.evaluate(() => localStorage.getItem('pp-theme'));
    await tab.getByRole('button', { name: 'Auto theme. Switch to light' }).waitFor();
    await rendered('light');
    assert.ok(await theme.locator('.pp-auto').isVisible());

    await theme.click();
    assert.equal(await stored(), 'light');
    await tab.emulateMedia({ colorScheme: 'dark' });
    await rendered('light');

    await theme.click();
    assert.equal(await stored(), 'dark');
    await rendered('dark');
    await tab.emulateMedia({ colorScheme: 'light' });
    await tab.reload();
    await rendered('dark');
    const other = await context.newPage();
    await other.goto(url);
    await other.locator('html[data-theme="dark"]').waitFor();

    await tab.getByRole('button', { name: 'Dark theme. Switch to auto' }).click();
    assert.equal(await stored(), null);
    await rendered('light');
    await other.locator('html[data-pp-theme-mode="auto"][data-theme="light"]').waitFor();
    await tab.emulateMedia({ colorScheme: 'dark' });
    await rendered('dark');
    await tab.reload();
    await tab.getByRole('button', { name: 'Auto theme. Switch to light' }).waitFor();
    assert.equal(await stored(), null);
    await rendered('dark');
    await tab.emulateMedia({ colorScheme: 'light' });
    await rendered('light');
  } finally { await browser.close(); }
});

test('Published notebook colors use the W15 Desktop palette and restore their light values', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const tab = await browser.newPage({ colorScheme: 'dark' });
    const files = fixtures.defaults.site;
    const sample = '<div class="notebook-html" style="background:white;color:black">' +
      '<p id="sample" style="color:#808080;border:1px solid red">Text <span id="inherited">with inherited color</span></p>' +
      '<svg><path id="line" stroke="rgba(128,128,128,.5)" d="M0 0 L10 10"></path></svg></div>';
    await tab.route('**/*', route => {
      const { hostname, pathname } = new URL(route.request().url());
      if (hostname !== 'shell.test') return route.abort();
      const body = pathname === '/site' ? files['index.html'] :
        pathname === '/page.html' ? files['page.html'] : sample;
      return route.fulfill({ contentType: 'text/html', body });
    });
    await tab.goto('https://shell.test/site#ref/Alpha');
    const notebook = tab.frameLocator('#frame');
    const palette = () => notebook.locator('#sample').evaluate(node => {
      const style = getComputedStyle(node), doc = node.ownerDocument;
      return [getComputedStyle(node.parentElement).backgroundColor, getComputedStyle(node.parentElement).color,
        style.color, getComputedStyle(doc.getElementById('inherited')).color, style.borderTopColor,
        getComputedStyle(doc.getElementById('line')).stroke];
    });
    const dark = ['rgb(25, 25, 25)', 'rgb(255, 255, 255)', 'rgb(200, 200, 200)', 'rgb(200, 200, 200)',
      'rgb(255, 152, 134)', 'rgba(200, 200, 200, 0.5)'];
    const light = ['rgb(255, 255, 255)', 'rgb(0, 0, 0)', 'rgb(128, 128, 128)', 'rgb(128, 128, 128)',
      'rgb(255, 0, 0)', 'rgba(128, 128, 128, 0.5)'];
    await notebook.locator('#sample[data-pp-w15-tone]').waitFor();
    assert.deepStrictEqual(await palette(), dark);
    await notebook.locator('#sample').evaluate(node => {
      node.style.color = 'red';
      node.insertAdjacentHTML('beforeend', '<span id="hydrated" style="background:#efefef">Hydrated</span>');
    });
    await notebook.locator('#hydrated[data-pp-w15-tone]').waitFor();
    assert.equal(await notebook.locator('#hydrated').evaluate(node => getComputedStyle(node).backgroundColor), 'rgb(69, 69, 69)');
    assert.equal((await palette())[2], dark[4]);
    await notebook.locator('#sample').evaluate(node => { node.style.color = '#808080'; });
    await tab.emulateMedia({ colorScheme: 'light' });
    await notebook.locator('html[data-theme="light"]:not([data-pp-w15-dark])').waitFor();
    assert.deepStrictEqual(await palette(), light);
    await tab.emulateMedia({ colorScheme: 'dark' });
    await notebook.locator('html[data-pp-w15-dark]').waitFor();
    assert.deepStrictEqual(await palette(), dark);
  } finally { await browser.close(); }
});

test('Stock resource pages use the same W15 background when framed', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const tab = await browser.newPage({ colorScheme: 'dark' });
    const files = fixtures.defaults.site;
    const site = files['index.html'].replace(/(<script type="application\/json" id="pp-config">)(.*?)(<\/script>)/s,
      (_, start, json, end) => start + JSON.stringify({
        ...JSON.parse(json), home: { type: 'resource', url: '/stock' }
      }) + end);
    await tab.route('**/*', route => {
      const { hostname, pathname } = new URL(route.request().url());
      if (hostname !== 'shell.test') return route.abort();
      const body = pathname === '/site' ? site : '<body style="background:white;color:black">Stock resource</body>';
      return route.fulfill({ contentType: 'text/html', body });
    });
    await tab.goto('https://shell.test/site');
    const resource = tab.frameLocator('#frame');
    const colors = () => resource.locator('body').evaluate(body => [getComputedStyle(body).backgroundColor, getComputedStyle(body).color]);
    await resource.locator('html[data-pp-w15-dark] body[data-pp-w15-tone]').waitFor();
    assert.deepStrictEqual(await colors(), ['rgb(25, 25, 25)', 'rgb(255, 255, 255)']);
    await tab.emulateMedia({ colorScheme: 'light' });
    await resource.locator('html:not([data-pp-w15-dark])').waitFor();
    assert.deepStrictEqual(await colors(), ['rgb(255, 255, 255)', 'rgb(0, 0, 0)']);
  } finally { await browser.close(); }
});
