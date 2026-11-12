// Fallback: ensure splash button works even if main JS hasn't initialized yet.
(function () {
  try {
    var b = document.getElementById('splashPlay');
    if (!b) return;
    b.addEventListener('click', function (e) {
      try {
        var sp = document.getElementById('splash');
        if (sp) {
          sp.classList.add('hidden');
          setTimeout(function () {
            try {
              sp.parentNode && sp.parentNode.removeChild(sp);
            } catch (e) {}
          }, 40);
        }
      } catch (e) {}
      try {
        if (window.startGame) window.startGame();
      } catch (e) {}
    });
  } catch (e) {}
})();
