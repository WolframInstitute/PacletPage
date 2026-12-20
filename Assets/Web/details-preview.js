// The cloud's static renderer flattens a closed NotesSection into sibling cells.
// Only enhance a recognizable, fully bounded section. Keep the original cells
// in place so their links and the embedder's event handlers survive expansion.
function mountDetailsPreview(root) {
  function refresh() {
    const cells = Array.from(root.querySelectorAll('.notebook-native > .cell-native, .cached-notebook-background > .cell-native'));
    const title = cells.find(cell => /^Details(?: and Options)?$/.test(cell.textContent.trim()));
    if (!title || title.querySelector('.pp-details-toggle')) return;
    const notes = [];
    let next = title.nextElementSibling;
    while (next && next.matches('.cell-native') && !/^Examples(?:\s|\(|$)/.test(next.textContent.trim())) {
      notes.push(next);
      next = next.nextElementSibling;
    }
    if (!next || !next.matches('.cell-native') || !notes.length) return;

    const toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'pp-details-toggle';
    const label = title.textContent.trim();
    const strip = document.createElement('div');
    strip.setAttribute('aria-hidden', 'true');
    strip.inert = true;
    strip.style.cssText = 'columns:4;column-gap:40px;zoom:.22;pointer-events:none;text-align:left';
    for (const note of notes) {
      const copy = note.cloneNode(true);
      copy.removeAttribute('id');
      copy.querySelectorAll('[id]').forEach(el => el.removeAttribute('id'));
      // A cloud options table can be taller than all the notes together.
      // Let its rows flow across columns instead of reserving one tall column.
      const table = copy.querySelector('table');
      if (table) {
        table.style.display = 'table';
        table.style.height = 'auto';
        const lines = table.closest('.lines');
        if (lines) lines.style.height = 'auto';
        table.querySelectorAll('tr').forEach(row => { row.style.breakInside = 'avoid'; });
      } else copy.style.breakInside = 'avoid';
      strip.appendChild(copy);
    }
    toggle.style.cssText = 'width:100%;display:block;background:transparent;color:inherit;border:0;text-align:left;cursor:pointer;overflow:hidden;font:inherit';
    function show(open) {
      toggle.setAttribute('aria-expanded', String(open));
      toggle.replaceChildren((open ? '▾ ' : '▸ ') + label);
      if (!open) toggle.appendChild(strip);
      notes.forEach(note => { note.hidden = !open; });
    }
    toggle.onclick = () => show(toggle.getAttribute('aria-expanded') !== 'true');
    show(false);
    title.replaceChildren(toggle);
  }
  refresh();
  // Hydration can replace the cached notebook with a fresh one.
  new MutationObserver(refresh).observe(root, { childList: true, subtree: true });
}
