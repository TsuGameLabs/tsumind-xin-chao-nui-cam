(function () {
  const hiddenClasses = ['hidden'];
  const modalSelectors = [
    '.overlay',
    '.modal-overlay',
    '#settings-modal',
    '#leaderboard-modal',
    '#game-over',
    '#leaderboardModal',
    '#saveScoreModal',
    '#reloadWarningModal',
    '#newGameConfirmModal',
    '#noScoreModal',
    '#helpModal',
    '#level7Modal',
    '#settingsModal'
  ];

  function isEditable(target) {
    if (!target) return false;
    const tag = target.tagName ? target.tagName.toLowerCase() : '';
    return tag === 'input' || tag === 'textarea' || tag === 'select' || target.isContentEditable;
  }

  function isVisible(el) {
    if (!el || el.classList.contains('hidden')) return false;
    const style = window.getComputedStyle(el);
    return style.display !== 'none' && style.visibility !== 'hidden' && style.opacity !== '0';
  }

  function hideModal(el) {
    if (!el) return false;
    if (el.classList.contains('show')) el.classList.remove('show');
    if (el.id === 'game-over') return false;
    if (el.classList.contains('overlay') || el.id.endsWith('Modal') || el.id.endsWith('-modal')) {
      el.classList.add('hidden');
      el.style.display = '';
      el.setAttribute('aria-hidden', 'true');
      return true;
    }
    return false;
  }

  function topVisibleModal() {
    const nodes = Array.from(document.querySelectorAll(modalSelectors.join(',')));
    return nodes.reverse().find(isVisible);
  }

  function toast(message, timeout) {
    let wrap = document.querySelector('.game-toast-wrap');
    if (!wrap) {
      wrap = document.createElement('div');
      wrap.className = 'game-toast-wrap';
      document.body.appendChild(wrap);
    }
    const item = document.createElement('div');
    item.className = 'game-toast';
    item.textContent = message;
    wrap.appendChild(item);
    requestAnimationFrame(() => item.classList.add('visible'));
    window.setTimeout(() => {
      item.classList.remove('visible');
      window.setTimeout(() => item.remove(), 220);
    }, timeout || 1800);
  }

  function decorateButtons() {
    document.querySelectorAll('button:not([type])').forEach((button) => {
      button.type = 'button';
    });
  }

  function closeOnBackdrop(event) {
    const target = event.target;
    if (!target || !(target instanceof Element)) return;
    if (!target.matches('.overlay, .modal-overlay, #leaderboardModal, #saveScoreModal, #reloadWarningModal, #newGameConfirmModal, #noScoreModal, #helpModal, #level7Modal, #settingsModal')) return;
    if (target.id === 'game-over') return;
    hideModal(target);
  }

  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape' && event.key !== 'Esc') return;
    if (isEditable(event.target)) return;
    const modal = topVisibleModal();
    if (modal && hideModal(modal)) {
      event.preventDefault();
      event.stopPropagation();
      toast('Đã đóng cửa sổ');
    }
  }, true);

  document.addEventListener('click', closeOnBackdrop, true);
  document.addEventListener('DOMContentLoaded', decorateButtons);
  window.GameGamePolish = { toast, hideModal, topVisibleModal };
})();
