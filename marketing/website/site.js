const modal = document.querySelector('.lightbox');
if (modal && typeof modal.showModal === 'function') {
  const full = modal.querySelector('img');
  let origin;
  document.querySelectorAll('.shots a').forEach(link => link.addEventListener('click', event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    origin = link;
    full.src = link.href;
    full.alt = link.querySelector('img').alt;
    modal.showModal();
  }));
  modal.querySelector('button').addEventListener('click', () => modal.close());
  modal.addEventListener('click', event => { if (event.target === modal) modal.close(); });
  modal.addEventListener('close', () => { full.removeAttribute('src'); if (origin) origin.focus(); });
}
const playLink = document.querySelector('[data-play]');
if (playLink) playLink.addEventListener('click', () => {
  const video = document.querySelector('#trailer video');
  if (video) { video.play().catch(() => {}); video.focus({preventScroll:true}); }
});
