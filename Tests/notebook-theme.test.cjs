const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { chromium } = require('playwright-core');

test('resource diagrams gain contrast in dark mode, including after hydration', async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN ?
    { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    const page = await browser.newPage();
    await page.setContent('<img id="hero"><div id="example-notebook"><img id="wire"><img id="plot"><img id="paper"></div>');
    for (const name of ['w15-palette.js', 'notebook-theme.js']) {
      await page.addScriptTag({ path: path.join(__dirname, '../Assets/Web', name) });
    }
    await page.evaluate(async () => {
      const canvas = document.createElement('canvas');
      canvas.width = canvas.height = 96;
      const ctx = canvas.getContext('2d');
      ctx.fillRect(4, 45, 88, 3);
      window.drawing = canvas.toDataURL();
      ctx.fillStyle = 'red';
      ctx.fillRect(5, 5, 20, 20);
      window.plot = canvas.toDataURL();
      ctx.fillStyle = 'white';
      ctx.fillRect(0, 0, 96, 96);
      ctx.fillStyle = 'black';
      ctx.fillRect(4, 45, 88, 3);
      await Promise.all([drawing, drawing, plot, canvas.toDataURL()].map((src, i) => {
        document.images[i].src = src;
        return document.images[i].decode();
      }));
      setNotebookDark(document.body, true);
    });
    const filters = () => page.evaluate(() => Array.from(document.images, img => getComputedStyle(img).filter));
    assert.deepEqual(await filters(), ['none', 'invert(0.9)', 'none', 'none']);
    await page.evaluate(() => { document.querySelector('#plot').src = drawing; });
    await page.waitForFunction(() => getComputedStyle(document.querySelector('#plot')).filter !== 'none');
    await page.evaluate(() => setNotebookDark(document.body, false));
    assert.deepEqual(await filters(), Array(4).fill('none'));
  } finally { await browser.close(); }
});
