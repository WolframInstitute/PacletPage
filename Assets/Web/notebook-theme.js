// Darken the light HTML the Wolfram Cloud returns. The published shell and Studio have
// their own theme tokens. Preserve the colors of photos and color plots.
const notebookThemes = new WeakMap();
const w15Steps = [17 * 17 * 3, 17 * 3, 3];
let w15Samples;

function notebookDarkColor(css, cache) {
  if (cache.has(css)) return cache.get(css);
  let dark = '';
  const match = /^rgba?\(([\d.]+), ([\d.]+), ([\d.]+)(?:, ([\d.]+))?\)$/.exec(css);
  if (match && match[4] !== '0') {
    w15Samples ||= atob(w15Palette);
    const pos = match.slice(1, 4).map(channel => Number(channel) * 16 / 255);
    const cell = pos.map(channel => Math.min(15, Math.floor(channel)));
    const frac = pos.map((channel, axis) => channel - cell[axis]);
    // Follow the tetrahedron ordered by decreasing fractional parts, from its lower
    // vertex to its upper vertex. Neutral colors stay on the cube's diagonal.
    const axes = [0, 1, 2].sort((a, b) => frac[b] - frac[a]);
    let offset = cell.reduce((sum, index, axis) => sum + index * w15Steps[axis], 0);
    const rgb = [0, 0, 0];
    let remaining = 1;
    for (const axis of [...axes, -1]) {
      const next = axis === -1 ? 0 : frac[axis];
      for (let channel = 0; channel < 3; channel++) {
        rgb[channel] += (remaining - next) * w15Samples.charCodeAt(offset + channel);
      }
      remaining = next;
      offset += w15Steps[axis] || 0;
    }
    dark = 'rgb(' + rgb.map(Math.round).join(' ') + (match[4] ? ' / ' + match[4] : '') + ')';
  }
  cache.set(css, dark);
  return dark;
}

// The resource landing page embeds its own notebook outside #notebook-embed.
// Cloud rasterizes diagram wires and labels as black ink on transparent pixels.
function notebookLineArt(img) {
  if (!img.complete || img.naturalWidth < 48 || img.naturalHeight < 48) return false;
  try {
    const canvas = img.ownerDocument.createElement('canvas');
    canvas.width = canvas.height = 64;
    const context = canvas.getContext('2d');
    context.drawImage(img, 0, 0, 64, 64);
    const data = context.getImageData(0, 0, 64, 64).data;
    let clear = 0, ink = 0;
    for (let i = 0; i < data.length; i += 4) {
      if (data[i + 3] < 16) { clear++; continue; }
      const r = data[i], g = data[i + 1], b = data[i + 2];
      if (Math.max(r, g, b) - Math.min(r, g, b) > 24) return false;
      if (r < 96) ink++;
    }
    return clear >= 1024 && ink >= 8;
  } catch {
    // A cross-origin image may not allow pixel reads.
    return false;
  }
}

function setNotebookDark(root, dark) {
  if (!root || notebookThemes.has(root) === !!dark) return;
  const doc = root.ownerDocument;
  const html = doc.documentElement;
  const view = doc.defaultView;
  if (!dark) {
    notebookThemes.get(root)();
    notebookThemes.delete(root);
    return;
  }

  const sheet = doc.createElement('style');
  const source = doc.createElement('style');
  source.textContent = '[data-pp-w15-source]{color-scheme:light}';
  sheet.textContent = 'html[data-pp-w15-dark]{background:#191919}';
  const cache = new Map();
  const lineArt = new WeakMap();
  const palette = new Map();
  const changed = new Set([root]);
  const sides = ['top', 'right', 'bottom', 'left'];
  let pending = 0;
  doc.head.append(source, sheet);
  root.setAttribute('data-pp-w15-source', '');
  function update() {
    pending = 0;
    html.removeAttribute('data-pp-w15-dark');
    const elements = new Set();
    for (const subtree of changed) {
      if (!root.contains(subtree)) continue;
      elements.add(subtree);
      for (const element of subtree.querySelectorAll('*')) elements.add(element);
    }
    changed.clear();
    const tones = [];
    const newRules = [];
    // Read every original color before applying the dark palette. Ancestor color changes
    // can affect any descendant through CSS inheritance or notebook stylesheet selectors.
    for (const element of elements) {
      if (element.matches('style, script, link, template')) continue;
      const style = view.getComputedStyle(element);
      const svg = element.namespaceURI === 'http://www.w3.org/2000/svg';
      const paint = [];
      function add(property, value) {
        const mapped = notebookDarkColor(value, cache);
        if (mapped) paint.push(property + ':' + mapped + '!important');
      }
      add('color', style.color);
      add('background-color', style.backgroundColor);
      if (element.matches('#example-notebook img') && element.complete) {
        if (!lineArt.has(element)) lineArt.set(element, notebookLineArt(element));
        if (lineArt.get(element)) paint.push('filter:invert(.9)!important');
      }
      for (const side of sides) {
        if (parseFloat(style.getPropertyValue('border-' + side + '-width'))) {
          add('border-' + side + '-color', style.getPropertyValue('border-' + side + '-color'));
        }
      }
      if (svg) {
        add('fill', style.fill);
        add('stroke', style.stroke);
        if (element.localName === 'stop') add('stop-color', style.stopColor);
      }
      const rule = paint.join(';');
      if (rule && !palette.has(rule)) {
        const tone = String(palette.size + 1);
        palette.set(rule, tone);
        newRules.push('html[data-pp-w15-dark] [data-pp-w15-tone="' + tone + '"]{' + rule + '}');
      }
      tones.push([element, palette.get(rule)]);
    }
    for (const rule of newRules) sheet.sheet.insertRule(rule);
    for (const [element, tone] of tones) {
      if (!tone) element.removeAttribute('data-pp-w15-tone');
      else if (element.getAttribute('data-pp-w15-tone') !== tone) element.setAttribute('data-pp-w15-tone', tone);
    }
    html.setAttribute('data-pp-w15-dark', '');
  }
  function schedule(element) {
    changed.add(element);
    if (!pending) pending = view.requestAnimationFrame(update);
  }
  const controls = 'a, button, input, select, summary, [role="button"]';
  const interactiveEvents = ['pointerover', 'pointerout', 'focusin', 'focusout'];
  function interaction(event) {
    const target = event.target.closest?.(controls);
    const other = event.relatedTarget?.closest?.(controls);
    if (target && target !== other) schedule(target);
  }
  function notebookAssetLoad(event) {
    if (event.target.localName === 'link') schedule(root);
    if (event.target.matches?.('#example-notebook img')) {
      lineArt.delete(event.target);
      schedule(event.target);
    }
  }
  const observer = new view.MutationObserver(records => {
    for (const record of records) {
      const target = record.target;
      const stylesheet = target.localName === 'style' || [...record.addedNodes, ...record.removedNodes].some(node =>
        node.matches?.('style, link') || node.querySelector?.('style, link'));
      schedule(stylesheet ? root : target);
    }
  });
  observer.observe(root, { subtree: true, childList: true, attributes: true,
    attributeFilter: ['class', 'style', 'fill', 'stroke', 'open', 'hidden', 'color', 'bgcolor'] });
  for (const event of interactiveEvents) root.addEventListener(event, interaction);
  doc.addEventListener('load', notebookAssetLoad, true);
  notebookThemes.set(root, () => {
    observer.disconnect();
    view.cancelAnimationFrame(pending);
    for (const event of interactiveEvents) root.removeEventListener(event, interaction);
    doc.removeEventListener('load', notebookAssetLoad, true);
    root.removeAttribute('data-pp-w15-source');
    root.removeAttribute('data-pp-w15-tone');
    for (const element of root.querySelectorAll('[data-pp-w15-tone]')) element.removeAttribute('data-pp-w15-tone');
    html.removeAttribute('data-pp-w15-dark');
    source.remove();
    sheet.remove();
  });
  // Supply light scheme defaults for the Cloud HTML while sampling its authored colors.
  // This attribute remains during updates while the document's dark overrides are disabled.
  update();
}
