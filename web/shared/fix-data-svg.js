(function () {
  if (window.__tsumind_data_svg_fix_installed) return;
  window.__tsumind_data_svg_fix_installed = true;

  function tryEncodeDataSvg(value) {
    try {
      if (typeof value !== 'string') return value;
      const low = value.toLowerCase();
      if (low.indexOf('data:image/svg+xml') !== 0 && low.indexOf('data:image/svg+xml;') !== 0)
        return value;
      const idx = value.indexOf(',');
      if (idx === -1) return value;
      const prefix = value.slice(0, idx);
      let svg = value.slice(idx + 1);
      // If it's already percent-encoded, skip
      if (svg.indexOf('%3C') !== -1 || svg.indexOf('%3c') !== -1) return value;
      // If it contains percent sequences but not %3C, try to decode them first to avoid double-encoding
      if (svg.indexOf('%') !== -1) {
        try {
          svg = decodeURIComponent(svg);
        } catch (e) {}
      }
      const enc = encodeURIComponent(svg);
      return prefix + ',' + enc;
    } catch (e) {
      return value;
    }
  }

  function applyToImage(img) {
    try {
      const s = (img.getAttribute && img.getAttribute('src')) || img.src;
      if (!s || s.indexOf('data:image/svg+xml') === -1) return;
      const newSrc = tryEncodeDataSvg(s);
      if (newSrc !== s) {
        const prev = img.onerror;
        const once = function (ev) {
          try {
            img.onerror = null;
          } catch (e) {}
          try {
            if (typeof prev === 'function') prev.call(this, ev);
          } catch (e) {}
        };
        try {
          img.onerror = once;
        } catch (e) {}
        try {
          img.src = newSrc;
        } catch (e) {
          try {
            img.setAttribute && img.setAttribute('src', newSrc);
          } catch (er) {}
        }
      }
    } catch (e) {}
  }

  function applyToLink(link) {
    try {
      if (!link || !link.getAttribute) return;
      const href = link.getAttribute('href');
      if (!href || href.indexOf('data:image/svg+xml') === -1) return;
      const newHref = tryEncodeDataSvg(href);
      if (newHref !== href) {
        try {
          link.setAttribute('href', newHref);
        } catch (e) {}
      }
    } catch (e) {}
  }

  // initial scan
  try {
    function initialScan() {
      try {
        Array.prototype.forEach.call(document.images || [], applyToImage);
      } catch (e) {}
      try {
        const icons = document.querySelectorAll(
          'link[rel~="icon"], link[rel="icon"], link[rel~="shortcut icon"]'
        );
        Array.prototype.forEach.call(icons, applyToLink);
        const allLinks = document.querySelectorAll('link[href*="data:image/svg+xml"]');
        Array.prototype.forEach.call(allLinks, applyToLink);
      } catch (e) {}
    }
    if (document.readyState === 'loading')
      document.addEventListener('DOMContentLoaded', initialScan);
    else initialScan();
  } catch (e) {}

  // intercept HTMLImageElement.src setter
  try {
    const desc = Object.getOwnPropertyDescriptor(HTMLImageElement.prototype, 'src');
    if (desc && desc.set) {
      const origSet = desc.set;
      Object.defineProperty(HTMLImageElement.prototype, 'src', {
        get: desc.get,
        set: function (v) {
          try {
            v = tryEncodeDataSvg(v);
          } catch (e) {}
          return origSet.call(this, v);
        },
        configurable: true,
        enumerable: true
      });
    }
  } catch (e) {}

  // observe attribute changes for src/href/style
  try {
    const mo = new MutationObserver(function (muts) {
      muts.forEach(function (m) {
        try {
          if (m.type === 'attributes') {
            const name = m.attributeName;
            if (name === 'src' && m.target && m.target instanceof HTMLImageElement)
              applyToImage(m.target);
            else if (
              name === 'href' &&
              m.target &&
              (m.target.nodeName === 'LINK' || m.target.nodeName === 'A')
            )
              applyToLink(m.target);
            else if (name === 'style' && m.target && m.target.style) {
              try {
                const bg = m.target.style.backgroundImage || m.target.style['background-image'];
                if (bg && typeof bg === 'string' && bg.indexOf('data:image/svg+xml') !== -1) {
                  const murl = bg.match(/url\((['"]?)(.*?)\1\)/);
                  if (murl && murl[2]) {
                    const fixed = tryEncodeDataSvg(murl[2]);
                    if (fixed !== murl[2]) {
                      const newBg = bg.replace(murl[2], fixed);
                      m.target.style.backgroundImage = newBg;
                    }
                  }
                }
              } catch (e) {}
            }
          }
        } catch (e) {}
      });
    });
    mo.observe(document.documentElement || document.body, {
      attributes: true,
      subtree: true,
      attributeFilter: ['src', 'href', 'style']
    });
  } catch (e) {}
})();
