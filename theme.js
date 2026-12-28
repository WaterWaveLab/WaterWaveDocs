// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
//
// Zero-dependency three-theme switcher (Light, Dark, Tokyo Night Moon) matching
// LibrePrints.org. Loaded synchronously in <head> to eliminate theme flash on reload.
(() => {
  const STORAGE_KEY = 'waterwavelab-theme';
  const THEMES = ['light', 'dark', 'tokyo-night-moon'];
  const FULL_NAMES = {
    light: 'Light',
    dark: 'Dark',
    'tokyo-night-moon': 'Tokyo Night Moon',
  };

  // Colour of the browser's own bar on phones: the top of the sky in each theme.
  const SKY = {
    light: '#c9dbe6',
    dark: '#07090d',
    'tokyo-night-moon': '#191a2a',
  };

  const root = document.documentElement;

  function resolveInitialTheme() {
    try {
      const q = new URLSearchParams(window.location.search).get('theme');
      if (q && THEMES.includes(q)) return q;
    } catch (_) {
      // Ignore URL parsing errors.
    }
    try {
      const saved = localStorage.getItem(STORAGE_KEY);
      if (saved && THEMES.includes(saved)) return saved;
    } catch (_) {
      // Ignore storage restrictions in private browsing.
    }
    if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
      return 'dark';
    }
    return 'light';
  }

  function applyTheme(theme, persist) {
    const valid = THEMES.includes(theme) ? theme : 'light';
    root.classList.remove('dark', 'tokyo-night-moon');
    if (valid === 'dark') root.classList.add('dark');
    else if (valid === 'tokyo-night-moon') root.classList.add('tokyo-night-moon');
    root.dataset.theme = valid;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', SKY[valid]);

    if (persist) {
      try {
        localStorage.setItem(STORAGE_KEY, valid);
      } catch (_) {
        // Ignore storage errors.
      }
    }
    syncButton(valid);
  }

  // The icon and the word on the button follow the class of <html> in the style sheet, so that
  // they are right from the first paint; only the spoken label is written here.
  function syncButton(theme) {
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;
    const next = THEMES[(THEMES.indexOf(theme) + 1) % THEMES.length];
    btn.title = `Theme: ${FULL_NAMES[theme]} (click for ${FULL_NAMES[next]})`;
    btn.setAttribute(
      'aria-label',
      `Theme: ${FULL_NAMES[theme]}. Click to switch to ${FULL_NAMES[next]}.`,
    );
  }

  // Apply immediately before first paint to prevent light/dark flash.
  let current = resolveInitialTheme();
  applyTheme(current, false);

  document.addEventListener('DOMContentLoaded', () => {
    syncButton(current);
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;
    btn.addEventListener('click', () => {
      current = THEMES[(THEMES.indexOf(current) + 1) % THEMES.length];
      applyTheme(current, true);
    });
  });
})();
