// a click on a picture copies the code that makes it; a small label says so
(() => {
  const tip = document.getElementById('tip');
  let timer;
  const hide = () => { clearTimeout(timer); tip.classList.remove('on'); };
  const show = (button, text) => {
    const r = button.getBoundingClientRect();
    tip.textContent = text;
    tip.classList.add('on');
    tip.style.left = Math.max(8, r.left + r.width / 2 - tip.offsetWidth / 2) + 'px';
    tip.style.top = Math.max(44, r.top - tip.offsetHeight - 6) + 'px';
  };
  const copy = async text => {
    try { await navigator.clipboard.writeText(text); return true; } catch {
      // no clipboard access, as on a page opened from a file: the old way
      const area = document.createElement('textarea');
      area.value = text; document.body.append(area); area.select();
      const done = document.execCommand('copy'); area.remove(); return done;
    }
  };
  document.querySelectorAll('.c2c').forEach(button => {
    button.addEventListener('mouseenter', () => show(button, 'Copy code to clipboard.'));
    button.addEventListener('mouseleave', hide);
    button.addEventListener('blur', hide);
    button.addEventListener('click', async () => {
      show(button, await copy(button.dataset.code) ? 'Copied!' : 'Unable to copy.');
      clearTimeout(timer); timer = setTimeout(hide, 1200);
    });
  });
  const menu = document.querySelector('nav details');
  document.querySelectorAll('nav li a').forEach(a => a.addEventListener('click', () => { menu.open = false; }));
  document.addEventListener('click', e => { if (!menu.contains(e.target)) menu.open = false; });
})();
