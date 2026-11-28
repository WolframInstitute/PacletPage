// Run with Chrome and playwright-core: node --test Tests/symbol-index.test.cjs
const test = require('node:test');
const assert = require('node:assert/strict');
const { chromium } = require('playwright-core');
const { execFileSync } = require('node:child_process');
const path = require('node:path');



function checkRail() {
  const check = (condition, reason) => { if (!condition) throw Error(reason); };
  const rail = document.getElementById('side-right');
  const list = rail.querySelector('.nav-symbols');
  const active = () => list.querySelector('[aria-current="page"]')?.dataset.id;
  const prefix = rail.querySelector('.symbol-prefix select');
  const query = document.getElementById('q');
  const change = element => element.dispatchEvent(new Event('change'));
  const filter = value => { query.value = value; query.dispatchEvent(new Event('input', { bubbles: true })); };
  check(active() === 'ref/AzureTail', 'A late deep link must be mounted and selected');
  check(window.ppSite.has('ref/$Version'), 'The registry must retain off-screen links');
  const mobile = window.matchMedia('(max-width: 900px)').matches;
  if (mobile) document.getElementById('symToggle').click();
  const toggle = rail.querySelector('.symbol-index-toggle');
  check(toggle.getAttribute('aria-pressed') === 'false', 'The index starts off by default');
  toggle.click();
  check(rail.querySelector('.symbol-letters [aria-pressed="true"]').value === 'All', 'Enabling the index opens All');
  rail.querySelector('.symbol-letters button[value="A"]').click();
  const labels = Array.from(prefix.options, option => option.label);
  check(labels.includes('AbstractCategory… (28)') && labels.includes('AbundantQ (1)'),
    'Only a family with additional symbols gets a continuation mark');
  check(labels.includes('AdeleQ… (2)') && labels.includes('AdjointOperator… (2)') && labels.includes('ApproximateIdentity… (3)'),
    'Each family must use the complete name of its first link');
  const longName = 'AstronomicalObservationCatalogue';
  check(labels.includes(longName + ' (1)'), 'A long singleton keeps its full name');
  prefix.value = longName.toLowerCase(); change(prefix);
  const caption = rail.querySelector('.symbol-selection'), text = document.createRange();
  check(caption.textContent === longName + ' (1)' && list.firstElementChild.textContent === longName,
    'The selected singleton and its link must match');
  text.selectNodeContents(caption);
  let control = prefix.getBoundingClientRect();
  check(Array.from(text.getClientRects()).every(rect => rect.right <= control.right - 22 && rect.bottom <= control.bottom),
    'Even long names must stay inside the control and clear of the arrow');
  prefix.value = 'adjoint'; change(prefix);
  check(caption.textContent === 'AdjointOperator… (2)' && Array.from(list.querySelectorAll('a'), a => a.textContent).join(' ') ===
    'AdjointOperator AdjointRepresentation', 'A family must open its full symbol names');
  text.selectNodeContents(caption);
  control = prefix.getBoundingClientRect();
  const displayed = text.getBoundingClientRect();
  check(displayed.right <= control.right - 22 && displayed.bottom <= control.bottom,
    'The complete selected label must fit before the arrow');
  check(document.elementFromPoint(control.right - 15, control.top + control.height / 2) === prefix,
    'The arrow must activate the native picker');
  prefix.value = 'abstract'; change(prefix);
  check(list.children.length === 28, 'Abstract should contain all 28 family members');
  const category = list.querySelector('[data-id="ref/AbstractCategory"]');
  if (mobile) {
    const rect = category.getBoundingClientRect();
    check(category.contains(document.elementFromPoint(rect.x + 12, rect.y + rect.height / 2)),
      'The drawer backdrop must allow taps on symbol links');
  }
  category.click();
  check(location.hash === '#ref/AbstractCategory', 'The selected symbol must open in the shell');
  if (mobile) check(!rail.classList.contains('open'), 'Selecting a symbol must close the drawer');
  filter('no such symbol'); filter('');
  check(prefix.value === 'abstract' && list.children.length === 28, 'Clearing must restore the prefix');
  filter('package setting');
  query.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
  check(active() === 'ref/$Version', 'Enter must search keywords beyond the selected prefix');
  filter('');
  check(rail.querySelector('.symbol-letter-picker select').value === '$', 'The selected result must be revealed');
  const letter = rail.querySelector('.symbol-letter-picker select');
  letter.value = 'C'; change(letter);
  check(Array.from(prefix.options, option => option.label).includes('Other C names (48)'),
    'A crowded menu must keep its one-off names accessible together');
  prefix.value = ':other'; change(prefix);
  const more = rail.querySelector('.symbol-more');
  while (!more.hidden) more.click();
  check(list.children.length === 48 && !list.textContent.includes('Cauchy'), 'The remaining group must contain only the one-off names');
}

// Generate the published markup, configuration and inline module together.
const files = JSON.parse(execFileSync(process.env.WOLFRAMSCRIPT || 'wolframscript', ['-f', 'Tests/symbol-index-fixture.wls'], {
  cwd: path.join(__dirname, '..'), encoding: 'utf8'
}));

for (const width of [1200, 700]) {
  test('Alphabetical navigation at ' + width + ' pixels', async () => {
    const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
    try {
      const page = await browser.newPage({ viewport: { width, height: 850 } });
      await page.route('https://pacletpage.test/**', route => route.fulfill({ contentType: 'text/html',
        body: new URL(route.request().url()).pathname === '/' ? files['index.html'] : '<title>Reference page</title>' }));
      await page.addInitScript(() => {
        if (!localStorage.getItem('pp-rails:/')) localStorage.setItem('pp-rails:/', '{"side":510}');
      });
      await page.goto('https://pacletpage.test/#ref/AzureTail');
      await page.waitForFunction(() => !!window.ppSite);
      await page.addStyleTag({ content: '* { transition: none !important; }' });
      if (width === 1200) {
        const side = page.locator('#side');
        assert.equal((await side.boundingBox()).width, 510);
        await page.locator('#splitL').press('ArrowLeft');
        assert.equal(await page.evaluate(() => JSON.parse(localStorage.getItem('pp-rails:/')).side), 498);
      }
      await page.evaluate(checkRail);
      await page.goBack();
      await page.waitForFunction(() => location.hash === '#ref/AbstractCategory' &&
        document.querySelector('a[aria-current="page"]')?.dataset.id === 'ref/AbstractCategory');
      await page.reload();
      await page.waitForFunction(() => !!window.ppSite);
      const rail = page.locator('#side-right');
      assert.equal(await rail.locator('.symbol-index-toggle').getAttribute('aria-pressed'), 'true');
    } finally { await browser.close(); }
  });
}

test('The published notebook posts page context and attachments with the shared feedback form', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const context = await browser.newContext({ permissions: ['clipboard-read', 'clipboard-write'] });
    const tab = await context.newPage();
    let submission;
    await tab.route('**/*', async route => {
      const url = new URL(route.request().url());
      if (url.host !== 'pacletpage.test') return route.abort();
      if (url.pathname === '/feedback/Me') return route.fulfill({ json: { email: 'reader@example.org' } });
      if (url.pathname === '/feedback/Form') {
        const request = route.request();
        submission = await new Response(request.postDataBuffer(), { headers: request.headers() }).formData();
        return route.fulfill({ body: '<div id="pp-feedback-thanks"></div>' });
      }
      return route.fulfill({ contentType: 'text/html', body: files[url.pathname === '/' ? 'index.html' : url.pathname.slice(1)] || '<div>Notebook</div>' });
    });
    await tab.goto('https://pacletpage.test/#ref/AzureTail');
    await tab.getByRole('button', { name: 'Copy link to this page' }).click();
    assert.equal(await tab.evaluate(() => navigator.clipboard.readText()), tab.url());
    const frame = tab.frameLocator('#frame');
    await tab.locator('#toggleFull').click();
    const tool = frame.getByRole('link', { name: 'Feedback', exact: true });
    await tool.click();
    const dialog = frame.getByRole('dialog');
    await tab.frames().find(f => f.url().includes('/page.html?')).waitForFunction(() =>
      document.querySelector('.pp-fb-form input[name="Email"]')?.value === 'reader@example.org');
    assert.equal(await dialog.getByRole('link', { name: 'All feedback' }).getAttribute('href'), '/feedback/All');
    await dialog.getByRole('button', { name: 'Close' }).click();
    assert.equal(await dialog.isVisible(), false);
    await tool.click();
    await dialog.getByLabel('What is wrong, unclear or missing?').fill('Please clarify the example.');
    await dialog.locator('[type="file"]').setInputFiles({ name: 'example.txt', mimeType: 'text/plain', buffer: Buffer.from('example') });
    await dialog.getByRole('button', { name: 'Send feedback' }).click();
    await dialog.getByText('Our team received your report.').waitFor();
    assert.deepEqual(['Page', 'Title', 'Link', 'View', 'Notebook', 'AttachmentNames'].map(key => submission.get(key)),
      ['ref/AzureTail', 'AzureTail', tab.url(), 'built page', 'ref/AzureTail.nb', 'example.txt']);
    assert.equal(await submission.get('Attachment1').text(), 'example');
  } finally { await browser.close(); }
});
