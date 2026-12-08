document.querySelectorAll('.copy').forEach((button) => {
  button.addEventListener('click', async () => {
    const status = document.querySelector('.status');
    try {
      await navigator.clipboard.writeText(button.dataset.cmd);
      status.textContent = 'Copied to the clipboard';
    } catch {
      status.textContent = 'Copy failed, select the command instead';
    }
    setTimeout(() => {
      status.textContent = '';
    }, 2000);
  });
});

const shot = document.getElementById('shot');
const motion = document.querySelector('.motion');
const now = shot?.querySelector('.now');
const head = shot?.querySelector('.head');
const LOOP_MS = 6000;

if (shot && motion && now && head) {
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const setRunning = (running) => {
    shot.classList.toggle('is-running', running);
    motion.textContent = running ? 'Pause preview' : 'Play preview';
  };

  const tick = () => {
    const animation = head.getAnimations()[0];
    if (animation && shot.classList.contains('is-running')) {
      const seconds = (Number(animation.currentTime) % LOOP_MS) / 1000;
      now.textContent = `0:0${seconds.toFixed(1)}`;
    }
    requestAnimationFrame(tick);
  };

  const toggle = () => {
    shot.classList.add('is-live');
    setRunning(!shot.classList.contains('is-running'));
  };

  motion.addEventListener('click', toggle);
  shot.querySelector('.video').addEventListener('click', toggle);
  shot.querySelector('.play').addEventListener('click', toggle);

  // Like the app, the preview starts paused under Reduce Motion.
  if (!reduced) {
    shot.classList.add('is-live');
  }
  setRunning(!reduced);
  requestAnimationFrame(tick);
}

const themeButton = document.querySelector('.theme');
if (themeButton) {
  const root = document.documentElement;
  const systemDark = window.matchMedia('(prefers-color-scheme: dark)');
  const apply = (theme) => {
    root.dataset.theme = theme;
    themeButton.setAttribute('aria-label', theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode');
  };

  apply(root.dataset.theme || (systemDark.matches ? 'dark' : 'light'));
  themeButton.addEventListener('click', () => {
    const next = root.dataset.theme === 'dark' ? 'light' : 'dark';
    apply(next);
    try {
      localStorage.setItem('theme', next);
    } catch {
      // The choice then only lasts for this visit.
    }
  });
}
