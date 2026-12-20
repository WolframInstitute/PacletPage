// Each retained site has its own catalog, frame, notebooks and package.
// Read the shared index at view time so even the oldest site offers later versions.
function mountVersions(root, release) {
  const selector = root.querySelector('.pp-versions');
  const current = root.querySelector('.pp-current');
  const directory = release.site + 'Versions/';
  function refresh() {
    fetch(directory + 'index.json', { cache: 'no-store' }).then(response => {
      if (!response.ok) throw Error();
      return response.json();
    }).then(index => {
      const versions = Object.keys(index.versions).filter(v => /^\d+(?:\.\d+)*$/.test(v));
      if (!versions.includes(index.current) || !versions.includes(release.version)) throw Error();
      versions.sort((a, b) => b.localeCompare(a, 'en', { numeric: true }));
      selector.replaceChildren();
      for (const v of versions) {
        const label = 'v' + v + (v === index.current ? ' (current)' : '') + ' · ' + index.versions[v].date;
        selector.add(new Option(label, v, false, v === release.version));
      }
      selector.disabled = false;
      current.hidden = release.version === index.current;
      current.textContent = 'Current v' + index.current;
    }).catch(() => { selector.title = 'Version history is unavailable'; });
  }
  selector.onchange = () => {
    location.assign(directory + selector.value + '/Site' + location.hash);
  };
  current.onclick = () => location.assign(release.site + location.hash);
  window.addEventListener('pageshow', event => { if (event.persisted) refresh(); });
  refresh();
}
