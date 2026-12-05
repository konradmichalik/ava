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
