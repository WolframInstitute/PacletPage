// With jsdom installed, run node --test Tests/details-preview.test.cjs.
const test = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { JSDOM } = require('jsdom');

const preview = readFileSync(join(__dirname, '../Assets/Web/details-preview.js'), 'utf8');

test('flat cloud Details cells collapse, reopen intact and survive hydration', async () => {
  const { window } = new JSDOM('<div class="notebook-native"></div>', { runScripts: 'outside-only' });
  const doc = window.document;
  const root = doc.querySelector('.notebook-native');
  const html = ['Details and Options', '<a id="link" href="#ref/Foo">Foo</a>', 'Second note', 'Examples&nbsp;(3)']
    .map(content => '<div class="cell-native">' + content + '</div>');
  root.innerHTML = html.slice(0, 3).join('');
  window.eval(preview + '\nmountDetailsPreview(document.body)');
  assert.equal(doc.querySelector('button'), null);
  const original = doc.querySelector('#link');
  root.insertAdjacentHTML('beforeend', html[3]);
  await Promise.resolve();
  const button = doc.querySelector('button');
  assert.equal(button.getAttribute('aria-expanded'), 'false');
  assert.equal(button.querySelectorAll('.cell-native').length, 2);
  assert.equal(doc.querySelectorAll('#link').length, 1);
  assert.equal(original.parentNode.hidden, true);
  assert.equal(root.lastChild.hidden, false);
  button.click();
  assert.equal(original.parentNode.hidden, false);
  assert.equal(doc.querySelector('#link'), original);
  button.click();
  assert.equal(original.parentNode.hidden, true);
  root.className = 'cached-notebook-background';
  root.innerHTML = html.join('');
  await Promise.resolve();
  assert.equal(doc.querySelectorAll('button').length, 1);
  window.close();
});
