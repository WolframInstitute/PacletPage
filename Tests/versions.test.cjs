const test = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { JSDOM } = require('jsdom');
const code = readFileSync(join(__dirname, '../Assets/Web/versions.js'), 'utf8');

test('an older site discovers newer releases and retains the addressed symbol', async () => {
  const { window } = new JSDOM('<select class="pp-versions"></select><button class="pp-current" hidden></button>');
  const site = 'https://example.org/Demo';
  const visited = [];
  const location = { hash: '#ref/Name', assign: url => visited.push(url) };
  const fetch = async url => {
    assert.equal(url, site + 'Versions/index.json');
    return { ok: true, json: async () => ({current: '1.10', versions: {
      '1.2': {date: '2026-01-03'}, '1.10': {date: '2026-02-01'}, '../other': {}
    }}) };
  };
  const mount = new Function('window', 'location', 'fetch', 'Option', code + '\nreturn mountVersions;');
  mount(window, location, fetch, window.Option)(window.document, {site, version: '1.2'});
  await new Promise(resolve => setImmediate(resolve));
  const select = window.document.querySelector('select');
  assert.equal(select.value, '1.2');
  assert.equal(select.length, 2);
  assert.match(select.options[0].text, /^v1.10 \(current\)/);
  select.value = '1.10';
  select.onchange();
  const current = window.document.querySelector('button');
  assert.equal(current.hidden, false);
  current.click();
  assert.deepEqual(visited, [site + 'Versions/1.10/Site#ref/Name', site + '#ref/Name']);
  window.close();
});

test('the release landing page frames the resource and reserves the notebook for View source', () => {
  const page = readFileSync(join(__dirname, '../Assets/Web/page.html'), 'utf8');
  const js = page.split('`shellJS`')[1].split('</script>')[0].replace('`detailsPreview`', '');
  const config = {release: {version:'0.4.0'}, resource:'https://example.org/resource/',
    definition:'https://example.org/obj/definition.nb', source:'https://example.org/obj/Source',
    routes:[], notebooks:'https://example.org/obj/Documentation/', title:'Test'};
  for (const [query, expected] of [['',config.resource], ['&v=source',config.source + '/resource/Test.nb']]) {
    const {window} = new JSDOM('<div class="pp-pagetools"><a data-pp-tool="viewtoggle"></a><a data-pp-tool="feedback"></a></div>' +
      '<div id="pp-config"></div><div id="notebook-embed"></div><iframe id="resource-frame"></iframe>',
      {url:'https://example.org/Page?p=resource/Test' + query, runScripts:'outside-only'});
    window.document.getElementById('pp-config').textContent = JSON.stringify(config);
    let shown, fetched;
    window.mountPacletShell = (_, opts) => { shown = opts.notebookURL; };
    window.setNotebookDark = () => {};
    window.themeIsDark = () => false;
    window.fetch = url => { fetched = url; return new Promise(() => {}); };
    window.eval(js);
    assert.equal(shown, expected);
    if (!query) {
      assert.equal(window.document.querySelector('iframe').src, config.resource);
      assert.equal(fetched, undefined);
    } else assert.match(fetched, /statichtml\/Source\/resource\/Test\.nb/);
    window.close();
  }
});
