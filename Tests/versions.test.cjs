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
