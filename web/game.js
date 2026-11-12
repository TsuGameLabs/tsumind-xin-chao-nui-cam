(() => {
  // settings (can be changed in UI)
  // Default to a 5x5 grid and require 2 adjacent tiles to merge.
  let GRID_SIZE = 5
  const MAX_LEVEL = 7 // level 7 -> Tượng Di Lặc
  let MERGE_THRESHOLD = 2 // require 2+ adjacent to merge (Suika-like)
  // physics tuning knobs (can be adjusted with debug UI)
  let PHYSICS_GRAVITY = 1.1 // px per frame^2 (approx)
  let PHYSICS_MAX_VY = 28
  let PHYSICS_CONSTRAINT_ITERS = 4
  // target physics tick rate (can be reduced on low-end devices)
  let PHYSICS_FPS = 60

  // Adjust physics/rendering complexity for low-powered devices (mobile/low cores)
  const adjustForDevicePerformance = async function adjustForDevicePerformance () {
    try {
      const hc = navigator.hardwareConcurrency || 4
      const dm = navigator.deviceMemory || 4
      const isMobile =
        typeof window !== 'undefined' &&
        window.matchMedia &&
        window.matchMedia('(max-width:720px)').matches
      if (hc <= 2 || (dm && dm <= 1) || isMobile) {
        PHYSICS_CONSTRAINT_ITERS = Math.max(1, Math.min(PHYSICS_CONSTRAINT_ITERS, 2))
        PHYSICS_MAX_VY = Math.min(PHYSICS_MAX_VY, 20)
        PHYSICS_FPS = 30
      }
    } catch (e) {
      /* ignore */
    }
  }

  // load persisted physics tuning if present
  try {
    const p = JSON.parse(localStorage.getItem('xinchaonui_physics') || 'null')
    if (p) {
      if (typeof p.gravity === 'number') PHYSICS_GRAVITY = p.gravity
      if (typeof p.maxVy === 'number') PHYSICS_MAX_VY = p.maxVy
      if (typeof p.constraints === 'number') PHYSICS_CONSTRAINT_ITERS = p.constraints
    }
  } catch (e) {
    /* ignore */
  }

  const _persistPhysicsSettings = async function _persistPhysicsSettings () {
    try {
      localStorage.setItem(
        'xinchaonui_physics',
        JSON.stringify({
          gravity: PHYSICS_GRAVITY,
          maxVy: PHYSICS_MAX_VY,
          constraints: PHYSICS_CONSTRAINT_ITERS
        })
      )
    } catch (e) {
      /* ignore */
    }
  }

  // debug visual toggles
  let DEBUG_SHOW_CONTACTS = false
  try {
    const d = JSON.parse(localStorage.getItem('xinchaonui_debug') || 'null')
    if (d && typeof d.showContacts === 'boolean') DEBUG_SHOW_CONTACTS = d.showContacts
  } catch (e) {
    /* ignore */
  }

  const _persistDebugSettings = async function _persistDebugSettings () {
    try {
      localStorage.setItem(
        'xinchaonui_debug',
        JSON.stringify({ showContacts: DEBUG_SHOW_CONTACTS })
      )
    } catch (e) {
      /* ignore */
    }
  }

  let __debugCanvas = null
  let __debugCtx = null

  const ensureDebugCanvas = async function ensureDebugCanvas () {
    try {
      if (!overlay) return
      if (!__debugCanvas) {
        const c = document.createElement('canvas')
        c.classList.add('debug-overlay-canvas')
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        const w = Math.max(1, Math.round(overlay.clientWidth * DPR))
        const h = Math.max(1, Math.round(overlay.clientHeight * DPR))
        c.width = w
        c.height = h
        c.style.width = overlay.clientWidth + 'px'
        c.style.height = overlay.clientHeight + 'px'
        c.style.position = 'absolute'
        c.style.left = '0'
        c.style.top = '0'
        overlay.appendChild(c)
        __debugCanvas = c
        __debugCtx = c.getContext('2d')
        try {
          __debugCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      } else {
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        __debugCanvas.width = Math.max(1, Math.round(overlay.clientWidth * DPR))
        __debugCanvas.height = Math.max(1, Math.round(overlay.clientHeight * DPR))
        __debugCanvas.style.width = overlay.clientWidth + 'px'
        __debugCanvas.style.height = overlay.clientHeight + 'px'
        try {
          __debugCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  const drawDebugOverlay = async function drawDebugOverlay () {
    try {
      if (!DEBUG_SHOW_CONTACTS || !__debugCtx) return
      const ctx = __debugCtx
      ctx.clearRect(0, 0, __debugCanvas.width, __debugCanvas.height)
      // draw static tiles
      for (let y = 0; y < GRID_SIZE; y++) {
        for (let x = 0; x < GRID_SIZE; x++) {
          const t = grid[idx(x, y)]
          if (!t) continue
          const cell = gridEl.children[idx(x, y)]
          const r = cell.getBoundingClientRect()
          const ov = overlay.getBoundingClientRect()
          const cx = r.left - ov.left + r.width / 2
          const cy = r.top - ov.top + r.height / 2
          const rad = (r.width * 0.45) | 0
          ctx.beginPath()
          ctx.strokeStyle = 'rgba(255,0,0,0.6)'
          ctx.lineWidth = 2
          ctx.arc(cx, cy, rad, 0, Math.PI * 2)
          ctx.stroke()
        }
      }
      // draw moving tiles
      for (const m of movingTiles) {
        const tileW = m.width || (m.img && (m.img.naturalWidth || m.img.width)) || 48
        const cx = m.posX + tileW / 2
        const cy = m.posY + tileW / 2
        ctx.beginPath()
        ctx.strokeStyle = 'rgba(0,150,255,0.8)'
        ctx.lineWidth = 2
        ctx.arc(cx, cy, tileW * 0.45, 0, Math.PI * 2)
        ctx.stroke()
        // draw velocity vector
        ctx.beginPath()
        ctx.strokeStyle = 'rgba(0,0,0,0.6)'
        ctx.moveTo(cx, cy)
        ctx.lineTo(cx, cy + (m.vy || 0) * 4)
        ctx.stroke()
      }
    } catch (e) {
      /* ignore */
    }
  }

  // Shared AudioContext to avoid creating many contexts (expensive)
  let __audioCtx = null

  const getSharedAudioContext = function getSharedAudioContext () {
    try {
      if (!__audioCtx) __audioCtx = new (window.AudioContext || window.webkitAudioContext)()
      return __audioCtx
    } catch (e) {
      return null
    }
  }

  // debug toggle (enable by adding ?debug=1 to the url)
  const DEBUG =
    typeof window !== 'undefined' && String(window.location.search || '').indexOf('debug=1') !== -1
  // scheduled render to batch DOM updates and prevent layout thrash
  let renderScheduled = false

  const scheduleRender = async function scheduleRender () {
    if (renderScheduled) return
    renderScheduled = true
    requestAnimationFrame(() => {
      renderScheduled = false
      try {
        render()
      } catch (e) {
        /* ignore */
      }
    })
  }

  // Enable canvas prototype via ?canvas=1 in the URL or persisted setting
  let CANVAS_PROTO = false
  try {
    const fromUrl =
      typeof window !== 'undefined' &&
      String(window.location.search || '').indexOf('canvas=1') !== -1
    const fromStorage =
      typeof window !== 'undefined' && localStorage.getItem('xinchaonui_use_canvas') === '1'
    CANVAS_PROTO = !!(fromUrl || fromStorage)
  } catch (e) {
    CANVAS_PROTO = false
  }
  const keyLeaderboard = 'xinchaonui_leaderboard_v1'

  const names = [
    'Lúa',
    'Rượu Cà Na',
    'Măng Mạnh Tông',
    'Hồ Thanh Long',
    'Hồ Thuỷ Liêm',
    'Chùa Phật Lớn',
    'Tượng Di Lặc'
  ]
  // Explicit listing of level asset files (webp) - prefer raster webp for visuals
  const levelAssetNames = [
    './assets/level-1.webp',
    './assets/level-2.761c95dc.webp',
    './assets/level-3.webp',
    './assets/level-4.webp',
    './assets/level-5.webp',
    './assets/level-6.webp',
    './assets/level-7.webp'
  ]
  const assetForLevel = (lvl) => {
    const n = Math.max(1, Math.min(MAX_LEVEL, Number(lvl) || 1))
    return levelAssetNames[n - 1] || `./assets/level-${n}.webp`
  }

  // Preload level images for canvas prototype rendering
  const levelImgs = [];
  (async function preloadLevelImages () {
    try {
      for (let L = 1; L <= MAX_LEVEL; L++) {
        const im = new Image()
        im.decoding = 'async'
        im.loading = 'eager'
        im.src = assetForLevel(L)
        levelImgs[L] = im
        try {
          if (im.decode) im.decode().catch(() => {})
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  })()

  // Board-canvas prototype variables and helpers
  let boardCanvas = null
  let boardCtx = null
  let physicsCanvas = null
  let physicsCtx = null
  const levelSprites = [];
  // prepare ImageBitmap sprites from preloaded images to avoid on-demand decoding
  (async function prepareLevelSprites () {
    try {
      for (let L = 1; L <= MAX_LEVEL; L++) {
        (async function (idx) {
          try {
            const im = levelImgs[idx]
            if (!im) return
            const doCreate = async () => {
              try {
                if (typeof createImageBitmap === 'function') {
                  createImageBitmap(im)
                    .then((bmp) => {
                      levelSprites[idx] = bmp
                    })
                    .catch(() => {
                      levelSprites[idx] = im
                    })
                } else {
                  levelSprites[idx] = im
                }
              } catch (e) {
                levelSprites[idx] = im
              }
            }
            if (im.decode) {
              im.decode().then(doCreate).catch(doCreate)
            } else if (im.complete) {
              doCreate()
            } else {
              im.addEventListener('load', doCreate)
              im.addEventListener('error', doCreate)
            }
          } catch (e) {
            /* ignore */
          }
        })(L)
      }
    } catch (e) {
      /* ignore */
    }
  })()
  let _cachedTileSize = 0

  const ensureBoardCanvas = async function ensureBoardCanvas () {
    try {
      if (!overlay) return
      if (!boardCanvas) {
        const c = document.createElement('canvas')
        c.classList.add('board-canvas')
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        const w = Math.max(1, Math.round(overlay.clientWidth * DPR))
        const h = Math.max(1, Math.round(overlay.clientHeight * DPR))
        c.width = w
        c.height = h
        c.style.width = overlay.clientWidth + 'px'
        c.style.height = overlay.clientHeight + 'px'
        c.style.position = 'absolute'
        c.style.left = '0'
        c.style.top = '0'
        c.style.pointerEvents = 'none'
        overlay.appendChild(c)
        boardCanvas = c
        boardCtx = c.getContext('2d')
        try {
          boardCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      } else {
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        boardCanvas.width = Math.max(1, Math.round(overlay.clientWidth * DPR))
        boardCanvas.height = Math.max(1, Math.round(overlay.clientHeight * DPR))
        boardCanvas.style.width = overlay.clientWidth + 'px'
        boardCanvas.style.height = overlay.clientHeight + 'px'
        try {
          boardCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  const buildLevelSprites = async function buildLevelSprites (tileSize) {
    try {
      if (!tileSize || !overlay) return
      if (_cachedTileSize === tileSize && levelSprites.length > 0) return
      _cachedTileSize = tileSize
      const DPR = Math.max(1, Math.round(window.devicePixelRatio || 1))
      for (let L = 1; L <= MAX_LEVEL; L++) {
        try {
          const c = document.createElement('canvas')
          // create high-DPI backing store for crisp sprites
          c.width = Math.max(1, Math.round(tileSize * DPR))
          c.height = Math.max(1, Math.round(tileSize * DPR))
          const ctx = c.getContext('2d')
          // scale drawing operations down so 1 CSS px = DPR canvas px
          try {
            ctx.setTransform(DPR, 0, 0, DPR, 0, 0)
          } catch (e) {
            /* ignore */
          }
          const img = levelImgs[L]
          // For final level, render full-bleed square (no circular mask or border)
          if (L === MAX_LEVEL) {
            if (img && img.complete) {
              try {
                const iw = img.naturalWidth || img.width || tileSize
                const ih = img.naturalHeight || img.height || tileSize
                const scale = Math.max(tileSize / iw, tileSize / ih)
                const sWidth = Math.max(1, Math.round(tileSize / scale))
                const sHeight = Math.max(1, Math.round(tileSize / scale))
                const sx = Math.max(0, Math.round((iw - sWidth) / 2))
                const sy = Math.max(0, Math.round((ih - sHeight) / 2))
                ctx.drawImage(img, sx, sy, sWidth, sHeight, 0, 0, tileSize, tileSize)
              } catch (e) {
                /* ignore */
              }
            }
          } else {
            // draw circular background
            ctx.beginPath()
            ctx.arc(tileSize / 2, tileSize / 2, tileSize / 2 - 6, 0, Math.PI * 2)
            ctx.closePath()
            ctx.fillStyle =
              getComputedStyle(document.documentElement).getPropertyValue('--tile-color') ||
              'var(--muted)'
            ctx.fill()
            // draw image clipped
            if (img && img.complete) {
              ctx.save()
              ctx.beginPath()
              ctx.arc(tileSize / 2, tileSize / 2, tileSize / 2 - 6, 0, Math.PI * 2)
              ctx.clip()
              try {
                const iw = img.naturalWidth || img.width || tileSize
                const ih = img.naturalHeight || img.height || tileSize
                const scale = Math.max(tileSize / iw, tileSize / ih)
                const sWidth = Math.max(1, Math.round(tileSize / scale))
                const sHeight = Math.max(1, Math.round(tileSize / scale))
                const sx = Math.max(0, Math.round((iw - sWidth) / 2))
                const sy = Math.max(0, Math.round((ih - sHeight) / 2))
                ctx.drawImage(img, sx, sy, sWidth, sHeight, 0, 0, tileSize, tileSize)
              } catch (e) {
                /* ignore */
              }
              ctx.restore()
            }
            // no border for DOM/canvas tiles - keep visuals flush with cell edges
            // (removed white stroke per UX request)
          }
          levelSprites[L] = c
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  const applyCanvasSetting = async function applyCanvasSetting (enabled) {
    try {
      CANVAS_PROTO = !!enabled
      const bw = document.querySelector('.board-wrap')
      if (!bw) return
      if (CANVAS_PROTO) {
        try {
          bw.classList.add('canvas-mode')
        } catch (e) {
          /* ignore */
        }
        try {
          ensureBoardCanvas()
        } catch (e) {
          /* ignore */
        }
      } else {
        try {
          bw.classList.remove('canvas-mode')
        } catch (e) {
          /* ignore */
        }
        try {
          if (boardCanvas && boardCanvas.parentNode) {
            boardCanvas.parentNode.removeChild(boardCanvas)
          }
          boardCanvas = null
          boardCtx = null
        } catch (e) {
          /* ignore */
        }
      }
      scheduleRender()
    } catch (e) {
      /* ignore */
    }
  }

  const ensurePhysicsCanvas = async function ensurePhysicsCanvas () {
    try {
      if (!overlay) return
      if (!physicsCanvas) {
        const c = document.createElement('canvas')
        c.classList.add('physics-canvas')
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        const w = Math.max(1, Math.round(overlay.clientWidth * DPR))
        const h = Math.max(1, Math.round(overlay.clientHeight * DPR))
        c.width = w
        c.height = h
        c.style.width = overlay.clientWidth + 'px'
        c.style.height = overlay.clientHeight + 'px'
        c.style.position = 'absolute'
        c.style.left = '0'
        c.style.top = '0'
        c.style.pointerEvents = 'none'
        c.style.zIndex = 2
        overlay.appendChild(c)
        physicsCanvas = c
        physicsCtx = c.getContext('2d')
        try {
          physicsCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      } else {
        const DPR = Math.min(2, window.devicePixelRatio || 1)
        physicsCanvas.width = Math.max(1, Math.round(overlay.clientWidth * DPR))
        physicsCanvas.height = Math.max(1, Math.round(overlay.clientHeight * DPR))
        physicsCanvas.style.width = overlay.clientWidth + 'px'
        physicsCanvas.style.height = overlay.clientHeight + 'px'
        try {
          physicsCtx.setTransform(DPR, 0, 0, DPR, 0, 0)
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  // Debounced resize observer to avoid frequent recalculations on mobile
  let _resizeTimer = null

  const scheduleRecomputeOnResize = async function scheduleRecomputeOnResize () {
    try {
      if (_resizeTimer) clearTimeout(_resizeTimer)
      _resizeTimer = setTimeout(() => {
        try {
          computeTileSize()
          adjustForDevicePerformance()
          scheduleRender()
        } catch (e) {
          /* ignore */
        }
      }, 120)
    } catch (e) {
      /* ignore */
    }
  }

  try {
    window.addEventListener('resize', scheduleRecomputeOnResize)
  } catch (e) {
    /* ignore */
  }

  const drawBoardCanvas = async function drawBoardCanvas () {
    if (!CANVAS_PROTO) return
    try {
      ensureBoardCanvas()
      if (!boardCtx || !gridEl || !overlay) return
      const ctx = boardCtx
      // clear using CSS-px dimensions (context is scaled by DPR)
      try {
        ctx.clearRect(0, 0, overlay.clientWidth, overlay.clientHeight)
      } catch (e) {
        ctx.clearRect(0, 0, boardCanvas.width, boardCanvas.height)
      }
      const ovRect = overlay.getBoundingClientRect()
      const count = GRID_SIZE * GRID_SIZE
      // compute first cell rect and use tile size/gap to compute positions efficiently
      let tileW = 0
      let tileH = 0
      const _gridRect = null
      if (gridEl.children && gridEl.children.length) {
        const crect0 = gridEl.children[0].getBoundingClientRect()
        tileW = crect0.width
        tileH = crect0.height
        gridRect = gridEl.getBoundingClientRect()
      }
      buildLevelSprites(Math.round(tileW))
      const gap =
        parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--gap')) || 10
      const pad =
        parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--grid-padding')) ||
        10
      for (let idxCell = 0; idxCell < count; idxCell++) {
        const t = grid[idxCell]
        if (!t) continue
        const x = idxCell % GRID_SIZE
        const _y = Math.floor(idxCell / GRID_SIZE)
        const cx =
          (gridRect ? gridRect.left - ovRect.left : 0) + pad + x * (tileW + gap) + tileW / 2
        const cy = (gridRect ? gridRect.top - ovRect.top : 0) + pad + y * (tileH + gap) + tileH / 2
        const lvl = Math.max(1, Math.min(MAX_LEVEL, t.level || 1))
        const spr = levelSprites[lvl]
        if (spr) {
          ctx.drawImage(spr, Math.round(cx - tileW / 2), Math.round(cy - tileH / 2), tileW, tileH)
        } else {
          // fallback: simple circle
          ctx.beginPath()
          ctx.fillStyle = 'var(--muted)'
          ctx.arc(cx, cy, Math.max(2, tileW / 2 - 6), 0, Math.PI * 2)
          ctx.fill()
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  // resize board canvas on window resize
  try {
    window.addEventListener('resize', () => {
      try {
        if (boardCanvas && overlay) {
          boardCanvas.width = overlay.clientWidth
          boardCanvas.height = overlay.clientHeight
          scheduleRender()
        }
        try {
          computeTileSize()
        } catch (e) {
          /* ignore */
        }
      } catch (e) {
        /* ignore */
      }
    })
  } catch (e) {
    /* ignore */
  }

  const computeTileSize = async function computeTileSize () {
    try {
      const gridWrap =
        document.getElementById('grid-wrap') || document.querySelector('.board-wrap')
      const sidePanel = document.querySelector('.side-panel')
      // Prefer the width of the grid container to compute available tile width
      let availableWidth = gridWrap ? gridWrap.clientWidth : window.innerWidth
      // subtract side-panel width if visible (sidePanel sits beside board-wrap)
      if (sidePanel && getComputedStyle(sidePanel).display !== 'none') {
        availableWidth = Math.max(160, availableWidth - sidePanel.offsetWidth - 24)
      }
      const gap =
        parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--gap')) || 10
      const pad =
        parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--grid-padding')) ||
        10
      const totalGap = (GRID_SIZE - 1) * gap + pad * 2
      // compute tile size based on available width
      const tileSizeWidth = Math.floor((availableWidth - totalGap) / GRID_SIZE) || 88

      // compute tile size based on available height so grid fits vertically
      let tileSizeHeight = tileSizeWidth
      try {
        const boardRect = boardWrap ? boardWrap.getBoundingClientRect() : { top: 0 }
        const footer = document.querySelector('.game-footer')
        const footerH = footer ? footer.getBoundingClientRect().height : 0
        // reserve some vertical space for controls/preview and breathing room
        const availableHeight = Math.max(
          240,
          window.innerHeight - (boardRect.top || 0) - footerH - 32
        )
        const tileSizeByHeight =
          Math.floor((availableHeight - totalGap) / GRID_SIZE) || tileSizeWidth
        tileSizeHeight = tileSizeByHeight
      } catch (e) {
        /* ignore */
      }

      const tileSize = Math.floor(Math.min(tileSizeWidth, tileSizeHeight))
      const clamped = Math.max(48, Math.min(tileSize || 88, 140))
      document.documentElement.style.setProperty('--tile-size', clamped + 'px')
      // rebuild canvas sprites for new tile size
      try {
        buildLevelSprites(Math.round(clamped))
      } catch (e) {
        /* ignore */
      }
      // ensure tile images are generated for device pixel ratio to keep them crisp
      try {
        buildLevelSprites(Math.round(clamped * (window.devicePixelRatio || 1)))
      } catch (e) {
        /* ignore */
      }
      scheduleRender()
    } catch (e) {
      /* ignore */
    }
  }

  let grid = []
  const history = []
  const MAX_HISTORY = 12
  const _nextLevel = null
  let nextQueue = []
  let holdSlot = null
  let controlsEnabled = true
  let score = 0

  const idx = function idx (x, y) {
    return y * GRID_SIZE + x
  }

  const $ = (id) => document.getElementById(id)
  const gridEl = $('grid')
  const scoreEl = $('score')
  const overlay = $('overlay')

  // Expose a lightweight toast helper early so other handlers (registered
  // during load) can call it before later fallback code executes.
  if (typeof window.showToast !== 'function') {
    window.showToast = async function (msg, duration) {
      try {
        duration = Number.isFinite(Number(duration)) ? Number(duration) : 3000
        let container = document.getElementById('toastContainer')
        if (!container) {
          container = document.createElement('div')
          container.id = 'toastContainer'
          container.setAttribute('aria-live', 'polite')
          container.setAttribute('aria-atomic', 'true')
          document.body.appendChild(container)
        }
        const t = document.createElement('div')
        t.className = 'game-toast'
        t.textContent = String(msg || '')
        container.appendChild(t)
        requestAnimationFrame(() => t.classList.add('visible'))
        setTimeout(() => {
          try {
            t.classList.remove('visible')
            setTimeout(() => {
              try {
                t.remove()
              } catch (e) {
                /* ignore */
              }
            }, 260)
          } catch (e) {
            /* ignore */
          }
        }, duration)
        return t
      } catch (e) {
        /* ignore */
      }
    }
  }

  // Relocate the next-preview into the play-panel on narrow screens so
  // it appears above the drop controls. Move it back to the side-panel
  // when on wider screens.
  const relocateNextPreviewForMobile = async function relocateNextPreviewForMobile () {
    try {
      if (typeof window === 'undefined') return
      const isMobile = window.matchMedia && window.matchMedia('(max-width:720px)').matches
      const nextPreview = document.querySelector('.next-preview')
      const playPanel = document.querySelector('.play-panel')
      const controlsTop = document.getElementById('controls-top')
      const sidePanel = document.querySelector('.side-panel')
      if (!nextPreview || !playPanel || !controlsTop || !sidePanel) return
      // find header elements inside preview
      const heading = nextPreview.querySelector('h4')
      const nextSlotsWrap = nextPreview.querySelector('.next-slots-wrap')
      const nextHeader = nextPreview.querySelector('.next-header')
      // Always show the preview above the drop-controls (play-panel) so desktop
      // mirrors the mobile layout. On narrow screens we hide the textual heading.
      try {
        if (nextPreview.parentNode !== playPanel) {
          playPanel.insertBefore(nextPreview, controlsTop)
        }
        if (isMobile) {
          try {
            if (heading) heading.style.display = 'none'
          } catch (e) {
            /* ignore */
          }
        } else {
          try {
            if (heading) heading.style.display = ''
          } catch (e) {
            /* ignore */
          }
        }
        try {
          if (nextHeader && nextSlotsWrap && nextHeader.parentNode !== nextPreview) {
            nextPreview.insertBefore(nextHeader, nextSlotsWrap || nextPreview.firstChild)
          }
        } catch (e) {
          /* ignore */
        }
      } catch (e) {
        /* ignore */
      }
      // Update preview rendering/arrow position immediately
      try {
        updateNextPreview()
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
  }

  const newGame = async function newGame () {
    grid = Array(GRID_SIZE * GRID_SIZE).fill(null)
    // remove any leftover floating tiles and reset physics state
    try {
      movingTiles.forEach((m) => {
        try {
          m.dom && m.dom.parentNode && m.dom.parentNode.removeChild(m.dom)
        } catch (e) {
          /* ignore */
        }
      })
      movingTiles.length = 0
      // clear any debug canvas if present
      try {
        if (typeof __debugCanvas !== 'undefined' && __debugCanvas && __debugCanvas.parentNode) {
          __debugCanvas.parentNode.removeChild(__debugCanvas)
        }
        __debugCanvas = null
        __debugCtx = null
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
    // ensure CSS grid columns follow GRID_SIZE (use class-based approach)
    try {
      gridEl.classList.remove('cols-4', 'cols-5', 'cols-6')
      gridEl.classList.add('cols-' + String(GRID_SIZE))
    } catch (e) {
      /* ignore */
    }
    score = 0
    generateNext()
    // rebuild grid DOM cells to match GRID_SIZE
    gridEl.replaceChildren()
    for (let i = 0; i < GRID_SIZE * GRID_SIZE; i++) {
      const d = document.createElement('div')
      d.className = 'cell'
      gridEl.appendChild(d)
    }
    // compute tile size to fit GRID_SIZE into available board width
    try {
      computeTileSize()
    } catch (e) {
      /* ignore */
    }
    createDropControls()
    scheduleRender()
    updateScore()
  }

  const setControlsEnabled = async function setControlsEnabled (enabled) {
    controlsEnabled = !!enabled
    try {
      // update hold button
      const hb = $('holdBtn')
      if (hb) hb.disabled = !controlsEnabled
      // update drop control buttons
      const ctrl = document.querySelectorAll('.drop-controls button')
      if (ctrl && ctrl.length) {
        ctrl.forEach((b) => {
          try {
            b.disabled = !controlsEnabled
          } catch (e) {
            /* ignore */
          }
        })
      }
    } catch (e) {
      /* ignore */
    }
  }

  const generateNext = async function generateNext () {
    // initialize queue to length 3 if needed
    while (nextQueue.length < 3) nextQueue.push(Math.random() < 0.8 ? 1 : 2)
    nextLevel = nextQueue[0]
    updateNextPreview()
  }

  const pushHistory = async function pushHistory () {
    try {
      const snapshot = { grid: JSON.parse(JSON.stringify(grid)), score }
      history.push(snapshot)
      if (history.length > MAX_HISTORY) history.shift()
    } catch (e) {
      /* ignore */
    }
  }

  // simple audio feedback
  const playDropSound = async function playDropSound () {
    try {
      const Ac = getSharedAudioContext()
      if (!Ac) return
      const o = Ac.createOscillator()
      const g = Ac.createGain()
      o.type = 'sine'
      o.frequency.value = 440
      o.connect(g)
      g.connect(Ac.destination)
      const now = Ac.currentTime
      g.gain.setValueAtTime(0.0001, now)
      g.gain.linearRampToValueAtTime(0.08, now + 0.01)
      o.start(now)
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.25)
      o.stop(now + 0.26)
    } catch (e) {
      /* ignore */
    }
  }

  const playMergeSound = async function playMergeSound () {
    try {
      const Ac = getSharedAudioContext()
      if (!Ac) return
      const o = Ac.createOscillator()
      const g = Ac.createGain()
      o.type = 'triangle'
      o.frequency.value = 960
      o.connect(g)
      g.connect(Ac.destination)
      const now = Ac.currentTime
      g.gain.setValueAtTime(0.0001, now)
      g.gain.linearRampToValueAtTime(0.12, now + 0.01)
      o.start(now)
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.18)
      o.stop(now + 0.19)
    } catch (e) {
      /* ignore */
    }
  }

  // lightweight animateDrop wrapper (deprecated) - delegate to spawnMovingTile for unified physics
  const _animateDrop = async function _animateDrop (x, landingY, tileObj) {
    return spawnMovingTile(tileObj, x, landingY)
  }

  // dropIntoColumn: orchestrate consuming nextQueue, triggering animateDrop and handling placement/merges
  const dropIntoColumn = async function dropIntoColumn (x) {
    if (!controlsEnabled) return
    setControlsEnabled(false)
    // Yield to next frame so the browser can paint the button press state
    await new Promise((r) => requestAnimationFrame(r))
    if (!nextQueue || nextQueue.length === 0) generateNext()
    pushHistory()
    const level = nextQueue.shift()
    while (nextQueue.length < 3) nextQueue.push(Math.random() < 0.8 ? 1 : 2)
    updateNextPreview()
    // find landingY (bottommost empty)
    let landingY = -1
    for (let y = GRID_SIZE - 1; y >= 0; y--) {
      if (!grid[idx(x, y)]) {
        landingY = y
        break
      }
    }
    if (landingY === -1) {
      // column full: shake control and re-enable
      const ctrl = document.querySelectorAll('.drop-controls button')
      if (ctrl && ctrl[x]) ctrl[x].classList.add('shake')
      setTimeout(() => {
        if (ctrl && ctrl[x]) ctrl[x].classList.remove('shake')
      }, 320)
      controlsEnabled = true
      return
    }
    const tileObj = { level, _justPlaced: true }
    try {
      playDropSound()
    } catch (e) {
      /* ignore */
    }
    // use per-tile physics spawn; returns same shape as previous animateDrop
    const res = await spawnMovingTile(tileObj, x, landingY)
    // if animateDrop signaled a mid-fall merge, apply it at the collided cell
    if (res && res.merged) {
      const mx = res.x
      const my = res.y
      grid[idx(mx, my)] = { level: res.newLevel, _anim: 'merge' }
      score += Math.pow(2, res.newLevel)
      try {
        if (DEBUG) console.log('PLACED_MERGE', { level: res.newLevel, x: mx, y: my })
      } catch (e) {
        /* ignore */
      }
      try {
        playDropSound()
      } catch (e) {
        /* ignore */
      }
      scheduleRender()
      updateScore()
      await processMerges()
    } else {
      const tx = res && typeof res.x === 'number' ? res.x : x
      const ty = res && typeof res.y === 'number' ? res.y : landingY
      tileObj._landed = true
      grid[idx(tx, ty)] = tileObj
      try {
        if (DEBUG) console.log('PLACED', { level: tileObj.level, x: tx, y: ty })
      } catch (e) {
        /* ignore */
      }
      try {
        playDropSound()
      } catch (e) {
        /* ignore */
      }
      await processMerges()
    }
    try {
      playMergeSound()
    } catch (e) {
      /* ignore */
    }
    scheduleRender()
    updateScore()
    setControlsEnabled(true)
    nextLevel = nextQueue[0]
    if (isGameOver()) onGameOver()
  }

  const _handleClick = async function _handleClick (x, y) {
    if (grid[idx(x, y)]) return // occupied
    // spawn new random low-level (1 or 2)
    const newLevel = Math.random() < 0.8 ? 1 : 2
    pushHistory()
    placeTile(x, y, { level: newLevel })
  }

  const createDropControls = async function createDropControls () {
    const container = $('controls-top')
    if (!container) return
    container.replaceChildren()
    for (let i = 0; i < GRID_SIZE; i++) {
      const btn = document.createElement('button')
      btn.type = 'button'
      btn.textContent = String(i + 1)
      btn.title = 'Thả vào cột ' + (i + 1)
      // quick visual feedback for touch/pointer down
      btn.addEventListener(
        'pointerdown',
        () => {
          try {
            btn.classList.add('pressed')
          } catch (e) {
            /* ignore */
          }
        },
        { passive: true }
      )
      btn.addEventListener('pointerup', () => {
        try {
          btn.classList.remove('pressed')
        } catch (e) {
          /* ignore */
        }
      })
      btn.addEventListener('pointercancel', () => {
        try {
          btn.classList.remove('pressed')
        } catch (e) {
          /* ignore */
        }
      })
      // handle activation; dropIntoColumn is async and yields to rAF internally
      btn.addEventListener('click', () => dropIntoColumn(i))
      container.appendChild(btn)
    }
  }

  const updateNextPreview = async function updateNextPreview () {
    try {
      const SLOTS = 3
      const nextPreviewEl = document.querySelector('.next-preview')
      const playPanelEl = document.querySelector('.play-panel')
      const isMobilePreview =
        (nextPreviewEl && nextPreviewEl.parentNode === playPanelEl) ||
        (typeof window !== 'undefined' &&
          window.matchMedia &&
          window.matchMedia('(max-width:720px)').matches)
      // Map the queue into slot indices so nextQueue[0] (upcoming) appears
      // at the rightmost slot on narrow screens (right-to-left ordering).
      for (let i = 0; i < SLOTS; i++) {
        const slotIndex = SLOTS - 1 - i // upcoming (i=0) -> rightmost (slot 2)
        const el = $('next' + slotIndex)
        if (!el) continue
        const lvl = nextQueue[i] || null
        let img = el.querySelector('img')
        if (!lvl) {
          if (img) img.remove()
          el.classList.remove('has-preview')
          continue
        }
        const src =
          levelImgs && levelImgs[lvl] && levelImgs[lvl].src
            ? levelImgs[lvl].src
            : assetForLevel(lvl)
        if (!img) {
          img = document.createElement('img')
          // allow the browser to decode images asynchronously
          try {
            img.decoding = 'async'
          } catch (e) {
            /* ignore */
          }
          // set intrinsic pixel size to match displayed slot (helps browser choose optimal decode)
          try {
            const dpr = Math.max(1, window.devicePixelRatio || 1)
            const r = el.getBoundingClientRect()
            if (r && r.width) {
              img.width = Math.round(r.width * dpr)
              img.height = Math.round(r.height * dpr)
            } else {
              const cssW =
                parseInt(getComputedStyle(el).width) ||
                parseInt(
                  getComputedStyle(document.documentElement).getPropertyValue('--tile-size')
                ) ||
                88
              img.width = Math.round(cssW * dpr)
              img.height = img.width
            }
          } catch (e) {
            /* ignore */
          }
          el.appendChild(img)
        }
        if (!img.src || img.src.indexOf(src) === -1) img.src = src
        img.alt = names[lvl - 1] || ''
        // partial-preview: fade progressively from upcoming -> later slots
        // Use left-to-right fade so the upcoming drop is visually emphasized.
        const fadeMap = [0.0, 0.45, 0.8]
        const opacity = fadeMap[i] || 0.0
        img.style.opacity = String(1 - opacity)
        img.classList.toggle('partial-preview', opacity > 0)
        el.classList.add('has-preview')
      }
      // Toggle arrow indicator and position it for mobile horizontal preview
      try {
        const arrow = $('nextArrow')
        if (arrow) {
          const hasNext = Array.isArray(nextQueue) && nextQueue.length > 0 && nextQueue[0]
          if (hasNext) {
            arrow.classList.remove('hidden')
            arrow.classList.add('show-block')
            arrow.classList.add('active')
            if (isMobilePreview) {
              const upcomingIndex = SLOTS - 1 // rightmost on mobile (nextQueue[0])
              const target = $('next' + upcomingIndex)
              const wrapper = document.querySelector('.next-slots-wrap')
              if (target && wrapper) {
                const slotRect = target.getBoundingClientRect()
                const wrapRect = wrapper.getBoundingClientRect()
                const leftPos = slotRect.left - wrapRect.left + slotRect.width / 2
                arrow.style.left = leftPos + 'px'
                arrow.style.bottom = '-8px'
                arrow.style.transform = 'translateX(-50%)'
                arrow.classList.add('mobile')
              } else {
                arrow.style.left = ''
                arrow.style.transform = ''
                arrow.classList.remove('mobile')
              }
            } else {
              arrow.style.left = ''
              arrow.style.bottom = ''
              arrow.style.transform = ''
              arrow.classList.remove('mobile')
            }
          } else {
            arrow.classList.remove('active')
            arrow.classList.remove('show-block')
            arrow.classList.add('hidden')
            arrow.style.left = ''
            arrow.style.transform = ''
            arrow.classList.remove('mobile')
          }
        }
      } catch (e) {
        /* ignore */
      }
      const holdEl = $('holdSlot')
      if (holdEl) {
        holdEl.replaceChildren()
        if (holdSlot) {
          const img = document.createElement('img')
          try {
            img.decoding = 'async'
          } catch (e) {
            /* ignore */
          }
          try {
            const dpr = Math.max(1, window.devicePixelRatio || 1)
            const r = holdEl.getBoundingClientRect()
            if (r && r.width) {
              img.width = Math.round(r.width * dpr)
              img.height = Math.round(r.height * dpr)
            }
          } catch (e) {
            /* ignore */
          }
          img.src =
            levelImgs && levelImgs[holdSlot] && levelImgs[holdSlot].src
              ? levelImgs[holdSlot].src
              : assetForLevel(holdSlot)
          img.alt = names[holdSlot - 1] || ''
          holdEl.appendChild(img)
        }
      }
    } catch (e) {
      /* ignore */
    }
  }

  // Apply or remove the board background and set opacity (0..1)
  const applyBoardBackgroundSettings = async function applyBoardBackgroundSettings (
    enabled,
    opacity
  ) {
    try {
      // Show/hide page-specific wallpaper reliably by toggling `body.general-bg`
      // and by setting CSS variables on the root element. This ensures the
      // global theme background is overridden for this page.
      const ga = document.querySelector('.game-area') || document.querySelector('.board-wrap')
      if (!ga) return
      const html = document.documentElement
      const body = document.body

      // set opacity variable on root so theme/body pseudo-element can read it
      const o = Math.max(0, Math.min(1, Number(opacity) || 0))
      try {
        html.style.setProperty('--wallpaper-opacity', String(o))
      } catch (e) {
        /* ignore */
      }

      if (!enabled) {
        try {
          ga.classList.add('bg-off')
        } catch (e) {
          /* ignore */
        }
        try {
          body.classList.remove('general-bg')
        } catch (e) {
          /* ignore */
        }
        // remove any page-specific wallpaper so the global default isn't shown
        try {
          html.style.setProperty('--wallpaper-url', 'none')
        } catch (e) {
          /* ignore */
        }
        // remove any page-level wallpaper positioning/size overrides so theme defaults apply
        try {
          html.style.removeProperty('--wallpaper-size')
        } catch (e) {
          /* ignore */
        }
        try {
          html.style.removeProperty('--wallpaper-position')
        } catch (e) {
          /* ignore */
        }
      } else {
        try {
          ga.classList.remove('bg-off')
        } catch (e) {
          /* ignore */
        }
        try {
          body.classList.add('general-bg')
        } catch (e) {
          /* ignore */
        }
        // set this page's panoramic wallpaper explicitly on root (use optimized variant)
        try {
          html.style.setProperty(
            '--wallpaper-url',
            "url('./assets/toan-canh-nui-cam.opt.webp')"
          )
        } catch (e) {
          /* ignore */
        }
        // ensure wallpaper is sized to viewport height and aligned to top
        try {
          html.style.setProperty('--wallpaper-size', 'auto 100vh')
        } catch (e) {
          /* ignore */
        }
        try {
          html.style.setProperty('--wallpaper-position', 'center top')
        } catch (e) {
          /* ignore */
        }
      }
      // Also update any bg-opacity-* helper classes on the game area for
      // backwards compatibility with CSS rules that read --board-bg-opacity.
      const pct = Math.round(o * 100)
      try {
        for (let i = 0; i <= 100; i++) ga.classList.remove('bg-opacity-' + i)
      } catch (e) {
        /* ignore */
      }
      try {
        ga.classList.add('bg-opacity-' + String(pct))
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
  }

  const render = async function render () {
    try {
      if (CANVAS_PROTO) {
        try {
          updateNextPreview()
        } catch (e) {
          /* ignore */
        }
        try {
          drawBoardCanvas()
        } catch (e) {
          /* ignore */
        }
        return
      }
      const count = GRID_SIZE * GRID_SIZE
      for (let i = 0; i < count; i++) {
        const cell = gridEl.children[i]
        if (!cell) continue
        const t = grid[i]
        // empty cell
        if (!t) {
          if (cell._tileEl) {
            try {
              cell.removeChild(cell._tileEl)
            } catch (e) {
              /* ignore */
            }
            cell._tileEl = null
            cell.dataset.level = ''
          } else {
            // ensure base class present
            try {
              cell.replaceChildren()
            } catch (e) {
              while (cell.firstChild) cell.removeChild(cell.firstChild)
            }
          }
          cell.className = 'cell'
          cell.classList.remove('has-tile')
          continue
        }
        // have a tile to show
        if (cell._tileEl) {
          const tile = cell._tileEl
          const prev = cell.dataset.level
          if (String(prev) !== String(t.level)) {
            tile.className = 'tile lvl-' + t.level
            const img = tile.querySelector('img')
            const preloadSrc =
              levelImgs && levelImgs[t.level] && levelImgs[t.level].src
                ? levelImgs[t.level].src
                : assetForLevel(t.level)
            if (!img || (img.src && img.src.indexOf(preloadSrc) === -1)) {
              const newImg = document.createElement('img')
              try {
                newImg.decoding = 'async'
              } catch (e) {
                /* ignore */
              }
              try {
                const DPR = Math.max(1, window.devicePixelRatio || 1)
                const crect = cell.getBoundingClientRect()
                if (crect && crect.width) {
                  newImg.width = Math.round(crect.width * DPR)
                  newImg.height = Math.round(crect.height * DPR)
                }
              } catch (e) {
                /* ignore */
              }
              newImg.src = preloadSrc
              newImg.alt = names[t.level - 1] || ''
              if (img) tile.replaceChild(newImg, img)
              else tile.appendChild(newImg)
            }
            cell.dataset.level = String(t.level)
          }
          // sync animation classes
          tile.classList.remove('merge', 'to-remove', 'will-merge', 'landed')
          if (t._anim) tile.classList.add(t._anim)
          if (t._toRemove) tile.classList.add('to-remove')
          if (t._willMerge) tile.classList.add('will-merge')
        } else {
          const tile = document.createElement('div')
          tile.className = 'tile lvl-' + t.level
          if (t._anim) tile.classList.add(t._anim)
          if (t._toRemove) tile.classList.add('to-remove')
          if (t._willMerge) tile.classList.add('will-merge')
          const img = document.createElement('img')
          try {
            img.decoding = 'async'
          } catch (e) {
            /* ignore */
          }
          try {
            const DPR = Math.max(1, window.devicePixelRatio || 1)
            const crect = cell.getBoundingClientRect()
            if (crect && crect.width) {
              img.width = Math.round(crect.width * DPR)
              img.height = Math.round(crect.height * DPR)
            }
          } catch (e) {
            /* ignore */
          }
          const preloadSrc =
            levelImgs && levelImgs[t.level] && levelImgs[t.level].src
              ? levelImgs[t.level].src
              : assetForLevel(t.level)
          img.src = preloadSrc
          img.alt = names[t.level - 1] || ''
          tile.appendChild(img)
          cell.appendChild(tile)
          cell._tileEl = tile
          cell.dataset.level = String(t.level)
        }
        cell.classList.add('has-tile')
      }
      updateNextPreview()
      try {
        if (CANVAS_PROTO) drawBoardCanvas()
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
  }

  const placeTile = async function placeTile (x, y, tile) {
    grid[idx(x, y)] = tile
    await processMerges()
    scheduleRender()
    updateScore()
    if (isGameOver()) onGameOver()
  }

  // --- Per-tile physics scaffold ---
  const movingTiles = []
  const scorePops = []
  let physicsRunning = false

  const startPhysicsLoop = async function startPhysicsLoop () {
    if (physicsRunning) return
    physicsRunning = true
    let _lastPhysicsTime = 0

    const step = async function step (now) {
      if (movingTiles.length === 0) {
        physicsRunning = false
        try {
          if (physicsCtx && overlay) {
            physicsCtx.clearRect(0, 0, overlay.clientWidth, overlay.clientHeight)
          }
        } catch (e) {
          /* ignore */
        }
        return
      }
      now = now || performance.now()
      const minDt = 1000 / Math.max(8, Math.min(60, PHYSICS_FPS || 60))
      if (_lastPhysicsTime && now - _lastPhysicsTime < minDt) {
        requestAnimationFrame(step)
        return
      }
      _lastPhysicsTime = now
      const ovRect = overlay.getBoundingClientRect()
      // ensure canvases match overlay size
      try {
        ensureDebugCanvas()
      } catch (e) {
        /* ignore */
      }
      try {
        ensurePhysicsCanvas()
      } catch (e) {
        /* ignore */
      }

      // physics tuning (use global knobs so they can be changed at runtime)
      const GRAVITY = PHYSICS_GRAVITY
      const MAX_VY = PHYSICS_MAX_VY
      const CONSTRAINT_ITERS = PHYSICS_CONSTRAINT_ITERS
      // precompute column centers and top positions for stacking calculations
      const cols = []
      if (gridEl.children.length >= GRID_SIZE) {
        for (let xi = 0; xi < GRID_SIZE; xi++) {
          const cellRect = gridEl.children[idx(xi, 0)].getBoundingClientRect()
          cols.push({
            centerX: cellRect.left + cellRect.width / 2 - ovRect.left,
            topY: cellRect.top - ovRect.top,
            height: cellRect.height
          })
        }
      }

      // Precompute all cell bounding rects once per physics step to avoid
      // repeated layout calculations inside tight loops.
      const cellRects = new Array(GRID_SIZE * GRID_SIZE)
      try {
        if (gridEl.children.length >= GRID_SIZE * GRID_SIZE) {
          for (let yi = 0; yi < GRID_SIZE; yi++) {
            for (let xi = 0; xi < GRID_SIZE; xi++) {
              try {
                cellRects[idx(xi, yi)] = gridEl.children[idx(xi, yi)].getBoundingClientRect()
              } catch (e) {
                cellRects[idx(xi, yi)] = null
              }
            }
          }
        }
      } catch (e) {
        /* ignore */
      }

      // fallback tile width if moving tile doesn't have explicit size
      let defaultTileW = 48
      try {
        if (gridEl.children && gridEl.children.length) {
          defaultTileW = gridEl.children[0].getBoundingClientRect().width
        }
      } catch (e) {
        /* ignore */
      }

      // simple pairwise collision resolution between moving tiles
      for (let a = 0; a < movingTiles.length; a++) {
        for (let b = a + 1; b < movingTiles.length; b++) {
          const A = movingTiles[a]
          const B = movingTiles[b]
          try {
            const tileW = A.width || defaultTileW
            const ax = A.posX + ovRect.left + tileW / 2
            const ay = A.posY + ovRect.top + tileW / 2
            const bx = B.posX + ovRect.left + tileW / 2
            const by = B.posY + ovRect.top + tileW / 2
            const dx = bx - ax
            const dy = by - ay
            const dist = Math.sqrt(dx * dx + dy * dy) || 0.0001
            const minDist = tileW * 0.9
            if (dist < minDist) {
              // separate proportional to overlap
              const overlap = (minDist - dist) / 2
              const nx = dx / dist
              const ny = dy / dist
              A.posX -= nx * overlap
              A.posY -= ny * overlap
              B.posX += nx * overlap
              B.posY += ny * overlap
              // exchange a bit of vertical velocity and damp
              const vAvg = (A.vy + B.vy) / 2
              A.vy = vAvg * 0.68
              B.vy = vAvg * 0.68
            }
          } catch (e) {
            /* ignore */
          }
        }
      }

      // positional constraint iterations to settle stacks
      for (let iter = 0; iter < CONSTRAINT_ITERS; iter++) {
        for (let i = 0; i < movingTiles.length; i++) {
          const t = movingTiles[i]
          try {
            // keep tiles within overlay bounds horizontally
            const tileW = t.width || defaultTileW
            t.posX = Math.max(0, Math.min(t.posX, overlay.clientWidth - tileW))
            // gently project toward integer column centers if available
            // (uses previously computed cols when available in outer scope)
            // Small nudge only to avoid teleporting
            // nothing else here; main settling done below during motion
          } catch (e) {
            /* ignore */
          }
        }
      }

      for (let i = movingTiles.length - 1; i >= 0; i--) {
        const t = movingTiles[i]
        try {
          t.vy = Math.min(MAX_VY, t.vy + GRAVITY)
          t.posY += t.vy
          // slide towards nearest column center for stacking behavior
          try {
            if (cols.length === GRID_SIZE) {
              // find nearest column by horizontal center distance
              let nearest = 0
              let best = Infinity
              const tileW = t.width || defaultTileW
              const centerX = t.posX + tileW / 2
              for (let ci = 0; ci < cols.length; ci++) {
                const d = Math.abs(centerX - cols[ci].centerX)
                if (d < best) {
                  best = d
                  nearest = ci
                }
              }
              t.targetCol = nearest
              // compute landing row as first empty from bottom, accounting for other moving tiles
              let baseLanding = -1
              for (let yy = GRID_SIZE - 1; yy >= 0; yy--) {
                if (!grid[idx(nearest, yy)]) {
                  baseLanding = yy
                  break
                }
              }
              if (baseLanding === -1) baseLanding = 0
              // count other moving tiles assigned to this column that are below this tile
              const otherMoving = movingTiles.filter((m) => m !== t && m.targetCol === nearest)
              // approximate order by posY (lower posY means higher on screen), so those with larger posY will occupy lower cells
              otherMoving.sort((a, b) => b.posY - a.posY)
              const occupiedOffset = otherMoving.length
              const finalLanding = Math.max(0, baseLanding - occupiedOffset)
              t.landingY = finalLanding
              // nudge horizontal position toward center
              const desiredX = cols[nearest].centerX - tileW / 2
              const dx = desiredX - t.posX
              t.posX += dx * 0.22 // easing toward column
              // if we've reached the vertical position for landing and vertical speed is small, settle
              const landingTop = cols[nearest].topY + cols[nearest].height * finalLanding
              if (t.posY + ovRect.top >= landingTop - 6 && Math.abs(t.vy) < 2) {
                movingTiles.splice(i, 1)
                t.resolve({ merged: false, x: nearest, y: finalLanding })
                continue
              }
            }
          } catch (e) {
            /* ignore */
          }
          // check collisions against grid cells
          const tileW = t.width || defaultTileW
          const fxCenter = t.posX + tileW / 2 + ovRect.left
          const fyCenter = t.posY + tileW / 2 + ovRect.top
          let collided = false
          for (let yi = 0; yi < GRID_SIZE; yi++) {
            for (let xi = 0; xi < GRID_SIZE; xi++) {
              const other = grid[idx(xi, yi)]
              if (!other) continue
              const crect = cellRects[idx(xi, yi)]
              const otherCenterX = crect
                ? crect.left + crect.width / 2
                : gridEl.children[idx(xi, yi)].getBoundingClientRect().left +
                  gridEl.children[idx(xi, yi)].getBoundingClientRect().width / 2
              const otherCenterY = crect
                ? crect.top + crect.height / 2
                : gridEl.children[idx(xi, yi)].getBoundingClientRect().top +
                  gridEl.children[idx(xi, yi)].getBoundingClientRect().height / 2
              const dx = fxCenter - otherCenterX
              const dy = fyCenter - otherCenterY
              const dist2 = dx * dx + dy * dy
              const r = tileW * 0.45
              if (dist2 <= (r + r) * (r + r) * 1.05) {
                collided = true
                // merge if same level and NOT already at MAX_LEVEL (statue should be permanent)
                if (other.level === t.level && other.level < MAX_LEVEL) {
                  movingTiles.splice(i, 1)
                  t.resolve({
                    merged: true,
                    x: xi,
                    y: yi,
                    newLevel: Math.min(MAX_LEVEL, t.level + 1)
                  })
                  break
                }
                // else attempt to land above if free
                const aboveY = yi - 1
                if (aboveY >= 0 && !grid[idx(xi, aboveY)]) {
                  movingTiles.splice(i, 1)
                  t.resolve({ merged: false, x: xi, y: aboveY })
                  break
                }
                // fallback: land at column xi at topmost empty
                for (let ty = 0; ty < GRID_SIZE; ty++) {
                  if (!grid[idx(xi, ty)]) {
                    movingTiles.splice(i, 1)
                    t.resolve({ merged: false, x: xi, y: ty })
                    break
                  }
                }
                if (i >= movingTiles.length) break
                break
              }
            }
            if (collided) break
          }
          // if not collided with static tiles, check if landed on another moving tile (below)
          if (!collided) {
            for (let j = 0; j < movingTiles.length; j++) {
              if (j === i) continue
              const other = movingTiles[j]
              // consider other as obstacle if it's near and below
              try {
                const tileW = t.width || defaultTileW
                const ax = t.posX + ovRect.left + tileW / 2
                const ay = t.posY + ovRect.top + tileW / 2
                const bx = other.posX + ovRect.left + tileW / 2
                const by = other.posY + ovRect.top + tileW / 2
                const dx = ax - bx
                const dy = ay - by
                const dist2 = dx * dx + dy * dy
                const r = tileW * 0.45
                if (dist2 <= (r + r) * (r + r) * 0.95 && other.posY > t.posY) {
                  // if our vertical speed is low, treat as landed on top
                  if (Math.abs(t.vy) < 1.5) {
                    movingTiles.splice(i, 1)
                    // fallback: map to nearest column by x position
                    let nearestX = 0
                    let minDx = Infinity
                    for (let xi = 0; xi < GRID_SIZE; xi++) {
                      const rect = gridEl.children[idx(xi, 0)].getBoundingClientRect()
                      const centerX = rect.left + rect.width / 2 - ovRect.left
                      const dxx = Math.abs(t.posX + tileW / 2 - centerX)
                      if (dxx < minDx) {
                        minDx = dxx
                        nearestX = xi
                      }
                    }
                    // find landing Y as first empty above other
                    let landingY = 0
                    for (let y = 0; y < GRID_SIZE; y++) {
                      if (!grid[idx(nearestX, y)]) {
                        landingY = y
                        break
                      }
                    }
                    t.resolve({ merged: false, x: nearestX, y: landingY })
                    collided = true
                    break
                  }
                }
              } catch (e) {
                /* ignore */
              }
            }
          }
          if (collided) continue
          // check reach bottom landingY target
          const bottomRect =
            cellRects[idx(t.targetCol, t.landingY)] ||
            gridEl.children[idx(t.targetCol, t.landingY)].getBoundingClientRect()
          if (t.posY + ovRect.top >= (bottomRect ? bottomRect.top : 0) - 8) {
            movingTiles.splice(i, 1)
            t.resolve({ merged: false, x: t.targetCol, y: t.landingY })
            continue
          }
        } catch (e) {
          try {
            movingTiles.splice(i, 1)
          } catch (e) {
            /* ignore */
          }
        }
      }

      // draw moving tiles onto physics canvas (sorted by vertical position for correct occlusion)
      try {
        if (physicsCtx && physicsCanvas && overlay) {
          physicsCtx.clearRect(0, 0, overlay.clientWidth, overlay.clientHeight)
          physicsCtx.save()
          physicsCtx.imageSmoothingEnabled = true
          physicsCtx.imageSmoothingQuality = 'high'
          // draw in order from top -> bottom so lower tiles render above
          const drawList = movingTiles.slice().sort((a, b) => a.posY - b.posY || a.posX - b.posX)
          for (const m of drawList) {
            try {
              const w = Math.round(m.width || defaultTileW)
              const h = Math.round(m.height || defaultTileW)
              const sprite = levelSprites[m.level] || m.img
              const dx = Math.round(m.posX)
              const dy = Math.round(m.posY)
              if (sprite && (sprite.getContext || sprite.complete)) {
                try {
                  physicsCtx.drawImage(sprite, dx, dy, w, h)
                } catch (e) {
                  /* ignore */
                }
              } else {
                physicsCtx.beginPath()
                physicsCtx.fillStyle = 'rgba(0,0,0,0.12)'
                physicsCtx.arc(dx + w / 2, dy + h / 2, w * 0.45, 0, Math.PI * 2)
                physicsCtx.fill()
              }
            } catch (e) {
              /* ignore */
            }
          }
          // draw transient score pop texts on top of moving tiles
          try {
            const now = performance.now()
            for (let i = scorePops.length - 1; i >= 0; i--) {
              const sp = scorePops[i]
              const age = now - (sp.t || 0)
              if (age > (sp.life || 900)) {
                scorePops.splice(i, 1)
                continue
              }
              const alpha = Math.max(0, 1 - age / (sp.life || 900))
              const rise = Math.round(age / 16)
              physicsCtx.save()
              physicsCtx.globalAlpha = alpha
              physicsCtx.fillStyle = 'rgba(255, 255, 200, 1)'
              physicsCtx.strokeStyle = 'rgba(0,0,0,0.6)'
              const fontSize = Math.max(12, Math.round(sp.fontSize || 18))
              physicsCtx.font = `bold ${fontSize}px sans-serif`
              physicsCtx.textAlign = 'center'
              physicsCtx.lineWidth = 2
              const tx = sp.x
              const ty = sp.y - rise
              // stroke then fill for contrast
              try {
                physicsCtx.strokeText('+' + sp.pts, tx, ty)
              } catch (e) {
                /* ignore */
              }
              try {
                physicsCtx.fillText('+' + sp.pts, tx, ty)
              } catch (e) {
                /* ignore */
              }
              physicsCtx.restore()
            }
          } catch (e) {
            /* ignore */
          }
          physicsCtx.restore()
        }
      } catch (e) {
        /* ignore */
      }

      try {
        drawDebugOverlay()
      } catch (e) {
        /* ignore */
      }
      requestAnimationFrame(step)
    }

    requestAnimationFrame(step)
  }

  const spawnMovingTile = async function spawnMovingTile (tileObj, startCol, landingY) {
    return new Promise((resolve) => {
      try {
        // ensure overlay knows grid offsets for CSS-based positioning
        const _gridRect = gridEl.getBoundingClientRect()
        const ov = overlay
        const ovRect = ov.getBoundingClientRect()
        // overlay is placed inside #grid-wrap so coordinates align with the grid;
        // no need to set --grid-offset-left/top at runtime anymore.

        const startCell = gridEl.children[idx(startCol, 0)]
        const startRect = startCell.getBoundingClientRect()
        const posX = startRect.left - ovRect.left
        const posY = startRect.top - ovRect.top
        // reuse preloaded image from `levelImgs` to avoid allocating/decoding per-drop
        const img = levelImgs && levelImgs[tileObj.level] ? levelImgs[tileObj.level] : null
        const mt = {
          img,
          dom: null,
          posX,
          posY,
          vy: 0,
          level: tileObj.level,
          width: startRect.width,
          height: startRect.height,
          targetCol: startCol,
          landingY,
          resolve
        }
        movingTiles.push(mt)
        startPhysicsLoop()
      } catch (e) {
        /* ignore */
      }
    })
  }

  // save/load game state
  const tenOLuu = 'xinchaonui_save_v1' // tên ô lưu localStorage (giữ nguyên chuỗi để không mất bản lưu cũ)

  const saveGame = async function saveGame () {
    try {
      localStorage.setItem(
        tenOLuu,
        JSON.stringify({
          grid,
          score,
          GRID_SIZE,
          MERGE_THRESHOLD,
          nextQueue,
          holdSlot
        })
      )
    } catch (e) {
      /* ignore */
    }
  }

  const loadGame = async function loadGame () {
    try {
      const raw = localStorage.getItem(tenOLuu)
      if (!raw) return false
      const obj = JSON.parse(raw)
      GRID_SIZE = obj.GRID_SIZE || GRID_SIZE
      MERGE_THRESHOLD = obj.MERGE_THRESHOLD || MERGE_THRESHOLD
      grid = obj.grid || Array(GRID_SIZE * GRID_SIZE).fill(null)
      score = obj.score || 0
      nextQueue = obj.nextQueue || []
      holdSlot = obj.holdSlot || null
      // rebuild grid DOM and controls to match GRID_SIZE
      try {
        gridEl.classList.remove('cols-4', 'cols-5', 'cols-6')
        gridEl.classList.add('cols-' + String(GRID_SIZE))
      } catch (e) {
        /* ignore */
      }
      gridEl.replaceChildren()
      for (let i = 0; i < GRID_SIZE * GRID_SIZE; i++) {
        const d = document.createElement('div')
        d.className = 'cell'
        gridEl.appendChild(d)
      }
      try {
        computeTileSize()
      } catch (e) {
        /* ignore */
      }
      createDropControls()
      generateNext()
      scheduleRender()
      updateScore()
      return true
    } catch (e) {
      return false
    }
  }

  // helper: whether the player has meaningful progress (score or any placed tile)
  const hasProgress = function hasProgress () {
    try {
      if (typeof score === 'number' && score > 0) return true
      if (grid && Array.isArray(grid) && grid.some((c) => c !== null)) return true
    } catch (e) {
      /* ignore */
    }
    return false
  }

  const neighbors = function neighbors (x, y) {
    return [
      [x - 1, y],
      [x + 1, y],
      [x, y - 1],
      [x, y + 1]
    ].filter(([nx, ny]) => nx >= 0 && ny >= 0 && nx < GRID_SIZE && ny < GRID_SIZE)
  }

  const floodFill = function floodFill (x, y, level, visited) {
    const key = x + ',' + y
    if (visited.has(key)) return
    const t = grid[idx(x, y)]
    if (!t || t.level !== level) return
    visited.add(key)
    neighbors(x, y).forEach(([nx, ny]) => floodFill(nx, ny, level, visited))
  }

  const sleep = async function sleep (ms) {
    return new Promise((r) => setTimeout(r, ms))
  }

  const processMerges = async function processMerges () {
    // iterative merge processing to detect chain rounds, with staged animations
    let rounds = 0
    while (true) {
      const merges = []
      const processed = new Set()
      for (let cy = 0; cy < GRID_SIZE; cy++) {
        for (let cx = 0; cx < GRID_SIZE; cx++) {
          const key0 = cx + ',' + cy
          if (processed.has(key0)) continue
          const t = grid[idx(cx, cy)]
          if (!t) continue
          // Do not attempt to merge tiles that are already at MAX_LEVEL
          if (t.level >= MAX_LEVEL) continue
          const visited = new Set()
          floodFill(cx, cy, t.level, visited)
          if (visited.size >= MERGE_THRESHOLD) {
            visited.forEach((k) => processed.add(k))
            const arr = Array.from(visited).map((s) => s.split(',').map(Number))
            // sort so bottom-most (largest y) is first, then left-to-right
            arr.sort((a, b) => b[1] - a[1] || a[0] - b[0])
            let target = arr[0]
            for (const p of arr) {
              const [px, py] = p
              const tt = grid[idx(px, py)]
              if (tt && tt._justPlaced) {
                target = p
                break
              }
            }
            const [tx, ty] = target
            const newLevel = Math.min(MAX_LEVEL, t.level + 1)
            merges.push({
              arr,
              target: [tx, ty],
              newLevel,
              baseLevel: t.level
            })
          }
        }
      }
      if (merges.length === 0) break
      // mark visuals
      merges.forEach((m) => {
        m.arr.forEach(([sx, sy]) => {
          if (sx === m.target[0] && sy === m.target[1]) {
            const cur = grid[idx(sx, sy)]
            if (cur) cur._willMerge = true
          } else {
            const cur = grid[idx(sx, sy)]
            if (cur) cur._toRemove = true
          }
        })
      })
      scheduleRender()
      // allow animation time for to-remove and will-merge
      await sleep(260)
      // finalize merges
      merges.forEach((m) => {
        // log merge for debugging / playtest
        try {
          if (DEBUG) {
            console.log('MERGE', {
              newLevel: m.newLevel,
              target: m.target,
              tiles: m.arr
            })
          }
        } catch (e) {
          /* ignore */
        }
        const [tx, ty] = m.target
        m.arr.forEach(([sx, sy]) => {
          if (sx === tx && sy === ty) return
          grid[idx(sx, sy)] = null
          createScorePop(sx, sy, Math.pow(2, m.baseLevel + 1))
        })
        grid[idx(tx, ty)] = { level: m.newLevel, _anim: 'merge' }
        score += Math.pow(2, m.newLevel)
        if (m.newLevel === MAX_LEVEL) triggerFinalEffect(tx, ty)
      })
      rounds++
      applyGravity()
      scheduleRender()
      await sleep(140)
    }
    // clear markers
    for (let i = 0; i < grid.length; i++) {
      if (grid[i]) {
        delete grid[i]._toRemove
        delete grid[i]._willMerge
        delete grid[i]._justPlaced
      }
    }
    if (rounds > 0) showCombo(rounds)
  }

  const applyGravity = async function applyGravity () {
    // for each column, let tiles fall to bottom
    for (let x = 0; x < GRID_SIZE; x++) {
      const col = []
      for (let y = 0; y < GRID_SIZE; y++) {
        const t = grid[idx(x, y)]
        if (t) col.push(t)
      }
      // fill bottom
      let yptr = GRID_SIZE - 1
      for (let i = col.length - 1; i >= 0; i--) {
        grid[idx(x, yptr)] = col[i]
        yptr--
      }
      for (let y = yptr; y >= 0; y--) {
        grid[idx(x, y)] = null
      }
    }
  }

  const doHold = async function doHold () {
    if (nextQueue.length === 0) return
    // prevent hold while controls disabled
    if (!controlsEnabled) return
    // disable controls during hold swap
    setControlsEnabled(false)
    try {
      const first = nextQueue.shift()
      if (holdSlot == null) {
        holdSlot = first
      } else {
        const tmp = holdSlot
        holdSlot = first
        nextQueue.unshift(tmp)
      }
      while (nextQueue.length < 3) nextQueue.push(Math.random() < 0.8 ? 1 : 2)
      // remove any floating tiles that might linger near the hold UI
      try {
        movingTiles.forEach((m) => {
          try {
            m.dom && m.dom.parentNode && m.dom.parentNode.removeChild(m.dom)
          } catch (e) {
            /* ignore */
          }
        })
        movingTiles.length = 0
        if (typeof __debugCanvas !== 'undefined' && __debugCanvas && __debugCanvas.parentNode) {
          __debugCanvas.parentNode.removeChild(__debugCanvas)
        }
        __debugCanvas = null
        __debugCtx = null
      } catch (e) {
        /* ignore */
      }
      updateNextPreview()
    } finally {
      setControlsEnabled(true)
    }
  }

  const showCombo = async function showCombo (n) {
    try {
      const comboEl = $('combo')
      const slot = $('comboSlot')
      if (slot) slot.textContent = 'x' + String(n)
      if (!comboEl) return
      comboEl.textContent = 'Hợp nhất x' + n
      comboEl.classList.add('show')
      try {
        playComboSound(n)
      } catch (e) {
        /* ignore */
      }
      setTimeout(() => comboEl.classList.remove('show'), 1200)
    } catch (e) {
      /* ignore */
    }
  }

  const createScorePop = async function createScorePop (x, y, pts) {
    try {
      const cell = gridEl.children[idx(x, y)]
      if (!cell || !overlay) return
      const ovRect = overlay.getBoundingClientRect()
      const crect = cell.getBoundingClientRect()
      const cx = crect.left + crect.width / 2 - ovRect.left
      const cy = crect.top + crect.height / 2 - ovRect.top
      // push a transient score-pop to be drawn by the physics canvas
      scorePops.push({
        x: Math.round(cx),
        y: Math.round(cy),
        pts,
        t: performance.now(),
        life: 900
      })
    } catch (e) {
      /* ignore */
    }
  }

  const playComboSound = async function playComboSound (n) {
    try {
      const Ac = getSharedAudioContext()
      if (!Ac) return
      const o = Ac.createOscillator()
      const g = Ac.createGain()
      o.type = 'sawtooth'
      o.frequency.value = 520 + Math.min(400, n * 80)
      o.connect(g)
      g.connect(Ac.destination)
      const now = Ac.currentTime
      g.gain.setValueAtTime(0.0001, now)
      g.gain.linearRampToValueAtTime(0.14, now + 0.01)
      o.start(now)
      g.gain.exponentialRampToValueAtTime(0.0001, now + 0.4)
      o.stop(now + 0.42)
    } catch (e) {
      /* ignore */
    }
  }

  // Start a continuous, moderate celebration (confetti + fireworks) on a canvas.
  // This spawns effects periodically for `durationMs` and keeps animating
  // remaining particles until they expire. Designed to be moderate for performance.
  const startContinuousCelebrationOnCanvas = async function startContinuousCelebrationOnCanvas (
    canvas,
    cx,
    cy,
    durationMs = 6000
  ) {
    try {
      // Normalize client coordinates to canvas-local coordinates and support HiDPI
      const dpr = window.devicePixelRatio || 1
      // ensure canvas has correct backing store size for crisp rendering
      try {
        const rect = canvas.getBoundingClientRect()
        const desiredW = Math.max(1, Math.round(rect.width * dpr))
        const desiredH = Math.max(1, Math.round(rect.height * dpr))
        if (canvas.width !== desiredW || canvas.height !== desiredH) {
          canvas.width = desiredW
          canvas.height = desiredH
          canvas.style.width = rect.width + 'px'
          canvas.style.height = rect.height + 'px'
        }
      } catch (e) {
        /* ignore */
      }

      const ctx = canvas.getContext('2d')
      // scale drawing operations to account for devicePixelRatio
      try {
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
      } catch (e) {
        /* ignore */
      }

      // convert incoming coordinates (assumed viewport / client coords) to canvas-local coords
      try {
        const crect = canvas.getBoundingClientRect()
        const clientX = typeof cx === 'number' ? cx : 0
        const clientY = typeof cy === 'number' ? cy : 0
        cx = clientX - crect.left
        cy = clientY - crect.top
      } catch (e) {
        /* ignore */
      }

      const confetti = []
      const _fireworks = []
      let spawning = true
      let lastTime = performance.now()

      const gravityConfetti = 0.04
      const gravityFirework = 0.03

      const spawnConfettiBurst = async function spawnConfettiBurst () {
        for (let i = 0; i < 6; i++) {
          confetti.push({
            x: cx + (Math.random() - 0.5) * 160,
            y: cy - 10 + Math.random() * 20,
            vx: (Math.random() - 0.5) * 2.2,
            vy: 1 + Math.random() * 2,
            life: 1200 + Math.random() * 1600,
            maxLife: 0,
            w: 6 + Math.random() * 6,
            color: `hsl(${Math.random() * 360},70%,60%)`
          })
          confetti[confetti.length - 1].maxLife = confetti[confetti.length - 1].life
        }
      }

      const spawnFireworkBurst = async function spawnFireworkBurst () {
        const count = 12
        for (let i = 0; i < count; i++) {
          const angle = Math.random() * Math.PI * 2
          const speed = 1.8 + Math.random() * 2.2
          _fireworks.push({
            x: cx + (Math.random() - 0.5) * 30,
            y: cy + (Math.random() - 0.5) * 30,
            vx: Math.cos(angle) * speed,
            vy: Math.sin(angle) * speed - 0.8,
            life: 900 + Math.random() * 1400,
            maxLife: 0,
            r: 2 + Math.random() * 3,
            color: `hsl(${Math.random() * 360},90%,60%)`
          })
          _fireworks[_fireworks.length - 1].maxLife = _fireworks[_fireworks.length - 1].life
        }
        try {
          const Ac = getSharedAudioContext()
          if (Ac) {
            const o = Ac.createOscillator()
            const g = Ac.createGain()
            o.type = 'sine'
            o.frequency.value = 880 + Math.random() * 120
            o.connect(g)
            g.connect(Ac.destination)
            const now = Ac.currentTime
            g.gain.setValueAtTime(0.0001, now)
            g.gain.linearRampToValueAtTime(0.08, now + 0.01)
            o.start(now)
            g.gain.exponentialRampToValueAtTime(0.0001, now + 0.5 + Math.random() * 0.6)
            o.stop(now + 0.6 + Math.random() * 0.6)
          }
        } catch (e) {
          /* ignore */
        }
      }

      const confettiInterval = setInterval(spawnConfettiBurst, 200)
      const fireworkInterval = setInterval(spawnFireworkBurst, 700)

      const step = async function step () {
        const now = performance.now()
        const dt = Math.min(60, now - lastTime)
        lastTime = now
        try {
          ctx.clearRect(0, 0, canvas.width, canvas.height)
        } catch (e) {
          /* ignore */
        }

        for (let i = confetti.length - 1; i >= 0; i--) {
          const p = confetti[i]
          p.x += p.vx * (dt / 16)
          p.y += p.vy * (dt / 16)
          p.vy += gravityConfetti * (dt / 16)
          p.life -= dt
          const alpha = Math.max(0, p.life / p.maxLife)
          try {
            ctx.globalAlpha = alpha
            ctx.fillStyle = p.color
            ctx.fillRect(p.x, p.y, p.w, Math.max(2, p.w * 0.6))
          } catch (e) {
            /* ignore */
          }
          if (p.life <= 0 || p.y > canvas.height + 40) confetti.splice(i, 1)
        }

        for (let i = _fireworks.length - 1; i >= 0; i--) {
          const p = _fireworks[i]
          p.x += p.vx * (dt / 16)
          p.y += p.vy * (dt / 16)
          p.vy += gravityFirework * (dt / 16)
          p.life -= dt
          const alpha = Math.max(0, p.life / p.maxLife)
          try {
            ctx.globalAlpha = alpha
            ctx.fillStyle = p.color
            ctx.beginPath()
            ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2)
            ctx.fill()
          } catch (e) {
            /* ignore */
          }
          if (p.life <= 0 || p.y > canvas.height + 40) _fireworks.splice(i, 1)
        }

        try {
          ctx.globalAlpha = 1
        } catch (e) {
          /* ignore */
        }
        if (spawning || confetti.length > 0 || _fireworks.length > 0) {
          requestAnimationFrame(step)
        } else {
          try {
            canvas.parentNode && canvas.parentNode.removeChild(canvas)
          } catch (e) {
            /* ignore */
          }
        }
      }

      setTimeout(() => {
        spawning = false
        clearInterval(confettiInterval)
        clearInterval(fireworkInterval)
      }, durationMs)

      requestAnimationFrame(step)
    } catch (e) {
      /* ignore */
    }
  }

  // show final effect on overlay (default 6s)
  const showFinalEffectAt = async function showFinalEffectAt (cx, cy, durationMs = 6000) {
    try {
      const ov = overlay
      const c = document.createElement('canvas')
      c.width = overlay.clientWidth
      c.height = overlay.clientHeight
      c.classList.add('effect-canvas-absolute')
      ov.appendChild(c)
      startContinuousCelebrationOnCanvas(c, cx, cy, durationMs)
    } catch (e) {
      /* ignore */
    }
  }

  // show final effect in a top-level canvas above modals (useful for helpModal)
  const showFinalEffectAboveModalAt = async function showFinalEffectAboveModalAt (
    clientX,
    clientY,
    durationMs = 6000
  ) {
    try {
      const c = document.createElement('canvas')
      c.width = Math.max(window.innerWidth, document.documentElement.clientWidth)
      c.height = Math.max(window.innerHeight, document.documentElement.clientHeight)
      c.classList.add('effect-canvas-fixed')
      document.body.appendChild(c)
      startContinuousCelebrationOnCanvas(c, clientX, clientY, durationMs)
    } catch (e) {
      /* ignore */
    }
  }

  const triggerFinalEffect = async function triggerFinalEffect (x, y) {
    try {
      const rect = gridEl.children[idx(x, y)].getBoundingClientRect()
      // compute viewport (client) coordinates for the center
      const clientX = rect.left + rect.width / 2
      const clientY = rect.top + rect.height / 2
      // show 6s effect (startContinuousCelebrationOnCanvas will convert coords to canvas-local)
      showFinalEffectAt(clientX, clientY, 6000)
    } catch (e) {
      /* ignore */
    }
  }

  // confetti + sound helper used when final statue appears
  const _confettiAndSound = async function _confettiAndSound (ctx, cx, cy) {
    try {
      confettiAndSoundInner(ctx, cx, cy)
    } catch (e) {
      /* ignore */
    }
  }

  const confettiAndSoundInner = async function confettiAndSoundInner (ctx, cx, cy) {
    // more confetti pieces and longer life to support ~15s display
    const conf = []
    for (let i = 0; i < 220; i++) {
      const life = Math.random() * 360 + 840 // ~840..1200 frames (~14..20s at 60fps)
      conf.push({
        x: cx,
        y: cy,
        vx: (Math.random() - 0.5) * 10,
        vy: (Math.random() - 3.5) * 8,
        life,
        maxLife: life,
        color: `hsl(${Math.random() * 360},80%,60%)`,
        w: Math.random() * 10 + 6
      })
    }

    const step = async function step () {
      ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height)
      conf.forEach((p) => {
        p.x += p.vx
        p.y += p.vy
        p.vy += 0.08
        p.life--
        const alpha = Math.max(0, p.life / p.maxLife)
        ctx.globalAlpha = alpha
        ctx.fillStyle = p.color
        ctx.fillRect(p.x, p.y, p.w, Math.max(2, 6 * alpha))
      })
      ctx.globalAlpha = 1
      if (conf.some((p) => p.life > 0)) requestAnimationFrame(step)
      else ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height)
    }

    step()
    try {
      const Ac = getSharedAudioContext()
      if (Ac) {
        const o = Ac.createOscillator()
        const g = Ac.createGain()
        o.type = 'sine'
        o.frequency.value = 880
        o.connect(g)
        g.connect(Ac.destination)
        const now = Ac.currentTime
        g.gain.setValueAtTime(0.0001, now)
        g.gain.exponentialRampToValueAtTime(0.24, now + 0.01)
        o.start(now)
        g.gain.exponentialRampToValueAtTime(0.0001, now + 1.2)
        o.stop(now + 1.3)
      }
    } catch (e) {
      /* ignore */
    }
  }

  const _fireworks = async function _fireworks (ctx, cx, cy) {
    // heavier fireworks: more particles and longer life for ~15s display
    const particles = []
    for (let i = 0; i < 320; i++) {
      const life = Math.random() * 360 + 840 // ~14..20s
      particles.push({
        x: cx,
        y: cy,
        vx: (Math.random() - 0.5) * 8,
        vy: (Math.random() - 1.8) * 8,
        life,
        maxLife: life,
        color: `hsl(${Math.random() * 360},90%,60%)`
      })
    }

    const loop = async function loop () {
      ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height)
      particles.forEach((p) => {
        p.x += p.vx
        p.y += p.vy
        p.vy += 0.06
        p.life--
        const alpha = Math.max(0, p.life / p.maxLife)
        ctx.globalAlpha = alpha
        ctx.fillStyle = p.color
        const r = Math.max(1, 6 * alpha)
        ctx.beginPath()
        ctx.arc(p.x, p.y, r, 0, Math.PI * 2)
        ctx.fill()
      })
      ctx.globalAlpha = 1
      if (particles.some((p) => p.life > 0)) requestAnimationFrame(loop)
      else ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height)
    }

    loop()
  }

  const updateScore = async function updateScore () {
    scoreEl.textContent = score
  }

  const isGameOver = function isGameOver () {
    // game over if no empty cell
    return !grid.some((c) => c === null)
  }

  const onGameOver = async function onGameOver () {
    // ask to save score
    openSaveModal()
  }

  // leaderboard
  const loadLeaderboard = async function loadLeaderboard () {
    try {
      const raw = localStorage.getItem(keyLeaderboard)
      return raw ? JSON.parse(raw) : []
    } catch (e) {
      return []
    }
  }

  const saveLeaderboard = async function saveLeaderboard (list) {
    localStorage.setItem(keyLeaderboard, JSON.stringify(list))
  }

  const addScore = async function addScore (name, scoreVal) {
    const list = await loadLeaderboard()
    list.push({ name, score: scoreVal, ts: Date.now() })
    list.sort((a, b) => b.score - a.score)
    saveLeaderboard(list.slice(0, 20))
  }

  const showLeaderboard = async function showLeaderboard () {
    const list = await loadLeaderboard()
    const ol = $('leaderboardList')
    ol.replaceChildren()
    list.forEach((it) => {
      const li = document.createElement('li')
      li.textContent = `${it.name} - ${it.score}`
      ol.appendChild(li)
    })
    const lb = $('leaderboardModal')
    if (lb) {
      try {
        if (lb.parentNode !== document.body) document.body.appendChild(lb)
      } catch (e) {
        /* ignore */
      }
      try {
        lb.classList.remove('hidden')
        lb.classList.add('show-flex')
      } catch (e) {
        /* ignore */
      }
      try {
        lb.removeAttribute && lb.removeAttribute('style')
      } catch (e) {
        /* ignore */
      }
      try {
        console.debug &&
          console.debug(
            '[debug] leaderboardModal after show',
            lb && lb.classList && lb.classList.contains('hidden') ? 'hidden' : 'visible'
          )
      } catch (e) {
        /* ignore */
      }
      try {
        setTimeout(() => {
          if (lb && lb.classList && lb.classList.contains('hidden')) {
            lb.classList.remove('hidden')
            lb.classList.add('show-flex')
            console.debug && console.debug('[debug] leaderboardModal forced re-show')
          }
        }, 0)
      } catch (e) {
        /* ignore */
      }
    }
  }

  const undo = async function undo () {
    if (history.length === 0) return false
    const s = history.pop()
    grid = s.grid || grid
    score = typeof s.score === 'number' ? s.score : score
    scheduleRender()
    updateScore()
    return true
  }

  const openSaveModal = async function openSaveModal () {
    $('playerName').value = ''
    const sm = $('saveScoreModal')
    if (sm) {
      try {
        if (sm.parentNode !== document.body) document.body.appendChild(sm)
      } catch (e) {
        /* ignore */
      }
      try {
        sm.classList.remove('hidden')
        sm.classList.add('show-flex')
      } catch (e) {
        /* ignore */
      }
      try {
        sm.removeAttribute && sm.removeAttribute('style')
      } catch (e) {
        /* ignore */
      }
      try {
        console.debug &&
          console.debug(
            '[debug] saveScoreModal after show',
            sm && sm.classList && sm.classList.contains('hidden') ? 'hidden' : 'visible'
          )
      } catch (e) {
        /* ignore */
      }
      try {
        setTimeout(() => {
          if (sm && sm.classList && sm.classList.contains('hidden')) {
            sm.classList.remove('hidden')
            sm.classList.add('show-flex')
            console.debug && console.debug('[debug] saveScoreModal forced re-show')
          }
        }, 0)
      } catch (e) {
        /* ignore */
      }
    }
  }

  // close modal when clicking outside content
  const setupModalClose = async function setupModalClose (modalId) {
    const m = $(modalId)
    if (!m) return
    m.addEventListener('click', (ev) => {
      if (ev.target === m) {
        m.classList.add('hidden')
        m.classList.remove('show-flex')
      }
    })
  }

  // Generic show modal helper used by immediate pointer handlers
  const showModalId = async function showModalId (mid) {
    try {
      const m = $(mid)
      if (!m) return
      if (m.parentNode !== document.body) document.body.appendChild(m)
      m.classList.remove('hidden')
      m.classList.add('show-flex')
      try {
        m.removeAttribute && m.removeAttribute('style')
      } catch (e) {
        /* ignore */
      }
      try {
        setTimeout(() => {
          if (m && m.classList && m.classList.contains('hidden')) {
            m.classList.remove('hidden')
            m.classList.add('show-flex')
          }
        }, 0)
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
  }

  // Level-7 modal state
  let _level7SelectedIdx = null

  const showLevel7Modal = async function showLevel7Modal (cellIndex) {
    try {
      _level7SelectedIdx = cellIndex
      showModalId('level7Modal')
      try {
        $('keepLevel7') && $('keepLevel7').focus()
      } catch (e) {
        /* ignore */
      }
    } catch (e) {
      /* ignore */
    }
  }

  const hideLevel7Modal = async function hideLevel7Modal () {
    try {
      const m = $('level7Modal')
      if (m) {
        m.classList.add('hidden')
        m.classList.remove('show-flex')
      }
      _level7SelectedIdx = null
    } catch (e) {
      /* ignore */
    }
  }

  // attach events
  window.addEventListener('load', () => {
    // build grid DOM and ensure CSS column class
    try {
      gridEl.classList.remove('cols-4', 'cols-5', 'cols-6')
      gridEl.classList.add('cols-' + String(GRID_SIZE))
    } catch (e) {
      /* ignore */
    }
    for (let i = 0; i < GRID_SIZE * GRID_SIZE; i++) {
      const d = document.createElement('div')
      d.className = 'cell'
      gridEl.appendChild(d)
    }
    // if canvas prototype enabled, mark board-wrap to hide DOM tiles
    try {
      if (CANVAS_PROTO) {
        const bw = document.querySelector('.board-wrap')
        if (bw) bw.classList.add('canvas-mode')
      }
    } catch (e) {
      /* ignore */
    }
    // settings modal handlers
    $('cancelSettings')?.addEventListener('click', () => {
      const sm = $('settingsModal')
      if (sm) {
        sm.classList.add('hidden')
        sm.classList.remove('show-flex')
      }
    })
    $('saveSettings')?.addEventListener('click', () => {
      const gs = Number($('gridSizeSelect').value || GRID_SIZE)
      const mt = Number($('mergeThresholdInput').value || MERGE_THRESHOLD)
      const reset = !!$('resetToDefaults')?.checked
      let bgEnabled = !!$('bgToggle')?.checked
      // read slider value robustly: allow 0..100
      const rawRange = Number($('bgOpacityRange')?.value)
      const bgOpacity = Number.isFinite(rawRange) ? rawRange / 100 : 0.08

      let targetGridSize = gs
      let targetMergeThreshold = mt
      if (reset) {
        // Default grid size should be 5x5 when 'Đặt về mặc định' is checked
        targetGridSize = 5
        targetMergeThreshold = 2
        bgEnabled = true
        // default opacity 8%
        try {
          document.documentElement.style.setProperty('--wallpaper-opacity', '0.08')
        } catch (e) {
          /* ignore */
        }
      }

      // persist settings
      try {
        localStorage.setItem(
          'xinchaonui_settings',
          JSON.stringify({
            GRID_SIZE: targetGridSize,
            MERGE_THRESHOLD: targetMergeThreshold,
            BG_ENABLED: bgEnabled,
            BG_OPACITY: bgOpacity
          })
        )
        try {
          const cToggle = $('useCanvasToggle')
          if (cToggle) localStorage.setItem('xinchaonui_use_canvas', cToggle.checked ? '1' : '0')
        } catch (e) {
          /* ignore */
        }
      } catch (e) {
        /* ignore */
      }

      // Apply merge threshold and background settings without resetting placed tiles
      MERGE_THRESHOLD = targetMergeThreshold
      try {
        applyBoardBackgroundSettings(bgEnabled, bgOpacity)
      } catch (e) {
        /* ignore */
      }

      // Only rebuild the grid if the grid size changed
      if (targetGridSize !== GRID_SIZE) {
        GRID_SIZE = targetGridSize
        newGame()
      }

      // apply canvas setting immediately
      try {
        const cToggle = $('useCanvasToggle')
        if (cToggle) applyCanvasSetting(!!cToggle.checked)
      } catch (e) {
        /* ignore */
      }

      const sm = $('settingsModal')
      if (sm) {
        sm.classList.add('hidden')
        sm.classList.remove('show-flex')
      }
    })
    // When the "Đặt về mặc định" checkbox is toggled, immediately update the
    // settings UI (grid size, merge threshold, background controls) so the
    // user sees the defaults reflected without needing to press Lưu.
    const resetCb = $('resetToDefaults')
    if (resetCb) {
      resetCb.addEventListener('change', () => {
        try {
          if (resetCb.checked) {
            const gsEl = $('gridSizeSelect')
            const mtEl = $('mergeThresholdInput')
            const bToggle = $('bgToggle')
            const bRange = $('bgOpacityRange')
            const bLabel = $('bgOpacityLabel')
            if (gsEl) gsEl.value = '5'
            if (mtEl) mtEl.value = '2'
            if (bToggle) bToggle.checked = true
            if (bRange) {
              bRange.value = '8'
              if (bLabel) bLabel.textContent = bRange.value + '%'
            }
            // Reflect grid column changes visually (without destroying game state)
            try {
              gridEl.classList.remove('cols-4', 'cols-5', 'cols-6')
              gridEl.classList.add('cols-5')
              try {
                computeTileSize()
              } catch (e) {
                /* ignore */
              }
            } catch (e) {
              /* ignore */
            }
          } else {
            // Revert UI to the current runtime settings
            try {
              const gsEl = $('gridSizeSelect')
              if (gsEl) gsEl.value = String(GRID_SIZE)
              const mtEl = $('mergeThresholdInput')
              if (mtEl) mtEl.value = String(MERGE_THRESHOLD)
              const bToggle = $('bgToggle')
              if (bToggle) bToggle.checked = !!document.body.classList.contains('general-bg')
              const bRange = $('bgOpacityRange')
              const bLabel = $('bgOpacityLabel')
              if (bRange) {
                const computedOpacity =
                  parseFloat(
                    getComputedStyle(document.documentElement).getPropertyValue(
                      '--wallpaper-opacity'
                    )
                  ) || 0.08
                bRange.value = String(Math.round(computedOpacity * 100))
                if (bLabel) bLabel.textContent = bRange.value + '%'
              }
              gridEl.classList.remove('cols-4', 'cols-5', 'cols-6')
              gridEl.classList.add('cols-' + String(GRID_SIZE))
              try {
                computeTileSize()
              } catch (e) {
                /* ignore */
              }
            } catch (e) {
              /* ignore */
            }
          }
        } catch (e) {
          /* ignore */
        }
      })
    }
    // load saved settings and attempt to restore a saved game; only start fresh if no saved state
    (async function () {
      let bgEnabled = true
      let bgOpacity = 0.08
      try {
        const s = localStorage.getItem('xinchaonui_settings')
        if (s) {
          const obj = JSON.parse(s)
          if (obj.GRID_SIZE) GRID_SIZE = Number(obj.GRID_SIZE)
          if (obj.MERGE_THRESHOLD) MERGE_THRESHOLD = Number(obj.MERGE_THRESHOLD)
          if (typeof obj.BG_ENABLED === 'boolean') bgEnabled = obj.BG_ENABLED
          if (typeof obj.BG_OPACITY === 'number') bgOpacity = Number(obj.BG_OPACITY)
        }
      } catch (e) {
        /* ignore */
      }
      // set UI selects
      $('gridSizeSelect').value = String(GRID_SIZE)
      $('mergeThresholdInput').value = String(MERGE_THRESHOLD)
      try {
        const bToggle = $('bgToggle')
        const bRange = $('bgOpacityRange')
        const bLabel = $('bgOpacityLabel')
        if (bToggle) bToggle.checked = !!bgEnabled
        try {
          const cToggle = $('useCanvasToggle')
          if (cToggle) {
            cToggle.checked = !!(
              localStorage.getItem('xinchaonui_use_canvas') === '1' || CANVAS_PROTO
            )
          }
        } catch (e) {
          /* ignore */
        }
        if (bRange) {
          bRange.value = String(Math.round(bgOpacity * 100))
          if (bLabel) bLabel.textContent = bRange.value + '%'
        }
        applyBoardBackgroundSettings(!!bgEnabled, bgOpacity)
        try {
          applyCanvasSetting(
            !!(localStorage.getItem('xinchaonui_use_canvas') === '1' || CANVAS_PROTO)
          )
        } catch (e) {
          /* ignore */
        }
      } catch (e) {
        /* ignore */
      }
      const loaded = await loadGame()
      if (!loaded) newGame()
      else {
        // If this page load was a user reload and we restored a saved game,
        // warn the user that reloading may lose progress and offer options.
        try {
          let isReload = false
          try {
            const nav = performance.getEntriesByType
              ? performance.getEntriesByType('navigation')
              : null
            if (nav && nav.length > 0) {
              if (nav[0].type === 'reload') isReload = true
            } else if (performance.navigation && performance.navigation.type === 1) {
              isReload = true
            }
          } catch (e) {
            /* ignore */
          }

          // If this was a reload, show the reload warning and hide the splash.
          const modal = $('reloadWarningModal')
          try {
            const sp = $('splash')
            if (sp) {
              try {
                sp.classList.add('hidden')
                sp.classList.remove('show-flex')
              } catch (e) {
                /* ignore */
              }
            }
          } catch (e) {
            /* ignore */
          }

          if (isReload && modal) {
            try {
              modal.classList.remove('hidden')
              modal.classList.add('show-flex')
              const contBtn = $('reloadContinueBtn')
              const discBtn = $('reloadDiscardBtn')
              if (contBtn) {
                contBtn.addEventListener('click', () => {
                  try {
                    modal.classList.add('hidden')
                    modal.classList.remove('show-flex')
                    try {
                      scheduleRender()
                      updateScore()
                    } catch (e) {
                      /* ignore */
                    }
                    try {
                      gridEl && gridEl.focus && gridEl.focus()
                    } catch (e) {
                      /* ignore */
                    }
                  } catch (e) {
                    /* ignore */
                  }
                })
              }
              if (discBtn) {
                discBtn.addEventListener('click', () => {
                  try {
                    // remove saved state
                    localStorage.removeItem(tenOLuu)
                    // hide the reload warning
                    modal.classList.add('hidden')
                    modal.classList.remove('show-flex')
                    // show the splash/menu that contains the "Chơi game" button
                    try {
                      const sp2 = $('splash')
                      if (sp2) {
                        try {
                          sp2.classList.remove('hidden')
                          sp2.classList.add('show-flex')
                        } catch (e) {
                          /* ignore */
                        }
                        const splashPlay = $('splashPlay')
                        if (splashPlay && typeof splashPlay.focus === 'function') {
                          try {
                            splashPlay.focus()
                          } catch (e) {
                            /* ignore */
                          }
                        }
                        return
                      }
                    } catch (e) {
                      /* ignore */
                    }
                    // fallback: navigate to site root if splash not present
                    try {
                      window.location.href = '/'
                    } catch (e) {
                      /* ignore */
                    }
                  } catch (e) {
                    /* ignore */
                  }
                })
              }
              try {
                contBtn && contBtn.focus && contBtn.focus()
              } catch (e) {
                /* ignore */
              }
            } catch (e) {
              /* ignore */
            }
          }
        } catch (e) {
          /* ignore */
        }
      }
    })()
    // live preview for background controls in settings
    try {
      const bToggle = $('bgToggle')
      const bRange = $('bgOpacityRange')
      const bLabel = $('bgOpacityLabel')
      if (bToggle) {
        bToggle.addEventListener('change', () => {
          const enabled = !!bToggle.checked
          const raw = Number(bRange?.value)
          const opacity = Number.isFinite(raw) ? raw / 100 : 0.08
          try {
            applyBoardBackgroundSettings(enabled, opacity)
          } catch (e) {
            /* ignore */
          }
        })
      }
      if (bRange) {
        bRange.addEventListener('input', () => {
          const rawVal = Number(bRange.value)
          const val = Number.isFinite(rawVal) ? rawVal : 8
          try {
            if (bLabel) bLabel.textContent = val + '%'
          } catch (e) {
            /* ignore */
          }
          const enabled = !!bToggle?.checked
          try {
            applyBoardBackgroundSettings(enabled, val / 100)
          } catch (e) {
            /* ignore */
          }
        })
      }
    } catch (e) {
      /* ignore */
    }

    // persistent header toggle removed

    // Ensure splash Play is handled even if other listeners fail: capture clicks
    try {
      document.addEventListener(
        'click',
        async function (ev) {
          try {
            const sp = $('splash')
            if (!sp) return
            const target = ev.target
            if (target && target.closest && target.closest('#splashPlay')) {
              try {
                ev.preventDefault && ev.preventDefault()
              } catch (e) {
                /* ignore */
              }
              try {
                ev.stopPropagation && ev.stopPropagation()
              } catch (e) {
                /* ignore */
              }
              try {
                const handlerBtn = $('splashPlay')
                if (handlerBtn) handlerBtn.classList.remove('pulse')
              } catch (e) {
                /* ignore */
              }
              try {
                hideSplashAndStart()
              } catch (e) {
                /* ignore */
              }
            }
          } catch (e) {
            /* ignore */
          }
        },
        true
      )
    } catch (e) {
      /* ignore */
    }
    // wire immediate pointer handlers (capture) to improve perceived responsiveness
    try {
      document.addEventListener(
        'pointerdown',
        (ev) => {
          try {
            const btn = ev.target && ev.target.closest ? ev.target.closest('button') : null
            if (!btn || !btn.id) return
            const id = btn.id
            // map ids to actions that should respond immediately
            if (id === 'helpBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              showModalId('helpModal')
              return
            }
            if (id === 'settingsBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              showModalId('settingsModal')
              return
            }
            if (id === 'leaderboardBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              showModalId('leaderboardModal')
              return
            }
            if (id === 'newGameBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              showModalId('newGameConfirmModal')
              return
            }
            if (id === 'stopBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              openSaveModal()
              return
            }
            if (id === 'undoBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              try {
                if (!undo()) showToast('Không có vật phẩm để thu hồi')
              } catch (e) {
                /* ignore */
              }
              return
            }
            if (id === 'saveGameBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              try {
                saveGame()
                if (hasProgress()) showToast('Đã tạm lưu trò chơi thành công')
              } catch (e) {
                /* ignore */
              }
              return
            }
            if (id === 'loadGameBtn') {
              ev.preventDefault()
              ev.stopPropagation()
              try {
                if (loadGame()) showToast('Đã khôi phục dữ liệu tạm lưu')
                else showToast('Không có dữ liệu tạm lưu')
              } catch (e) {
                /* ignore */
              }
            }
          } catch (e) {
            /* ignore */
          }
        },
        { capture: true, passive: false }
      )
    } catch (e) {
      /* ignore */
    }
    $('newGameBtn').addEventListener('click', () => {
      const sp = $('splash')
      if (sp && !sp.classList.contains('hidden')) {
        // if splash present, hide and start immediately
        try {
          window.startGame && window.startGame()
        } catch (e) {
          newGame()
        }
        return
      }
      // if already in-game but no progress, start new game immediately
      try {
        if (!hasProgress()) {
          try {
            newGame()
          } catch (e) {
            /* ignore */
          }
          return
        }
      } catch (e) {
        /* ignore */
      }
      // otherwise ask for confirmation because current score won't be saved
      try {
        const ngc = $('newGameConfirmModal')
        if (ngc) {
          ngc.classList.remove('hidden')
          ngc.classList.add('show-flex')
        }
        try {
          $('newGameConfirmContinueBtn') && $('newGameConfirmContinueBtn').focus()
        } catch (e) {
          /* ignore */
        }
      } catch (e) {
        // fallback: start new game
        try {
          newGame()
        } catch (e) {
          /* ignore */
        }
      }
    })
    // wire Hold button
    try {
      const hb = $('holdBtn')
      if (hb) hb.addEventListener('click', () => doHold())
    } catch (e) {
      /* ignore */
    }
    $('stopBtn').addEventListener('click', () => {
      try {
        if (!hasProgress()) {
          // show no-score modal styled like reload warning
          const m = $('noScoreModal')
          if (m) {
            m.classList.remove('hidden')
            m.classList.add('show-flex')
            try {
              $('noScoreClose') && $('noScoreClose').focus()
            } catch (e) {
              /* ignore */
            }
            return
          }
        }
      } catch (e) {
        /* ignore */
      }
      openSaveModal()
    })
    $('undoBtn').addEventListener('click', () => {
      if (!undo()) showToast('Không có vật phẩm để thu hồi')
    })
    $('settingsBtn')?.addEventListener('click', () => {
      try {
        console.debug('[game] settingsBtn clicked')
      } catch (e) {
        /* ignore */
      }
      const sm2 = $('settingsModal')
      if (sm2) {
        try {
          // ensure modal is attached to body to avoid stacking/transform containment
          if (sm2.parentNode !== document.body) document.body.appendChild(sm2)
        } catch (e) {
          /* ignore */
        }
        try {
          sm2.classList.remove('hidden')
          sm2.classList.add('show-flex')
        } catch (e) {
          /* ignore */
        }
        try {
          sm2.removeAttribute && sm2.removeAttribute('style')
        } catch (e) {
          /* ignore */
        }
        try {
          console.debug(
            '[debug] settingsModal after show',
            sm2 && sm2.classList && sm2.classList.contains('hidden') ? 'hidden' : 'visible'
          )
        } catch (e) {
          /* ignore */
        }
        // re-check next tick in case another handler hides it synchronously
        try {
          setTimeout(() => {
            try {
              if (sm2 && sm2.classList && sm2.classList.contains('hidden')) {
                try {
                  sm2.classList.remove('hidden')
                  sm2.classList.add('show-flex')
                } catch (e) {
                  /* ignore */
                }
                try {
                  console.debug(
                    '[debug] settingsModal forced re-show',
                    sm2 && sm2.classList && sm2.classList.contains('hidden') ? 'hidden' : 'visible'
                  )
                } catch (e) {
                  /* ignore */
                }
              }
            } catch (e) {
              /* ignore */
            }
          }, 0)
        } catch (e) {
          /* ignore */
        }
      }
      try {
        setupModalClose('settingsModal')
      } catch (e) {
        /* ignore */
      }
    })
    $('saveGameBtn')?.addEventListener('click', () => {
      try {
        saveGame()
      } catch (e) {
        /* ignore */
      }
      try {
        if (hasProgress()) showToast('Đã tạm lưu trò chơi thành công')
      } catch (e) {
        /* ignore */
      }
    })
    $('loadGameBtn')?.addEventListener('click', () => {
      if (loadGame()) showToast('Đã khôi phục dữ liệu tạm lưu')
      else showToast('Không có dữ liệu tạm lưu')
    })
    $('leaderboardBtn').addEventListener('click', () => showLeaderboard())
    $('closeLeaderboard').addEventListener('click', () => {
      const lb = $('leaderboardModal')
      if (lb) {
        lb.classList.add('hidden')
        lb.classList.remove('show-flex')
      }
    })
    $('saveScoreBtn').addEventListener('click', () => {
      const name = $('playerName').value.trim() || 'Người chơi'
      addScore(name, score)
      try {
        localStorage.setItem('xinchaonui_autosave_name', name)
      } catch (e) {
        /* ignore */
      }
      const ss = $('saveScoreModal')
      if (ss) {
        ss.classList.add('hidden')
        ss.classList.remove('show-flex')
      }
      showLeaderboard()
    })
    $('cancelSave').addEventListener('click', () => {
      const ss2 = $('saveScoreModal')
      if (ss2) {
        ss2.classList.add('hidden')
        ss2.classList.remove('show-flex')
      }
    })
    // modal outside click
    setupModalClose('leaderboardModal')
    setupModalClose('saveScoreModal')
    setupModalClose('helpModal')
    // level-7 modal actions: keep / delete / cancel
    try {
      const keepBtn = $('keepLevel7')
      const delBtn = $('deleteLevel7')
      const canBtn = $('cancelLevel7')
      if (keepBtn) {
        keepBtn.addEventListener('click', () => {
          try {
            hideLevel7Modal()
          } catch (e) {
            /* ignore */
          }
        })
      }
      if (canBtn) {
        canBtn.addEventListener('click', () => {
          try {
            hideLevel7Modal()
          } catch (e) {
            /* ignore */
          }
        })
      }
      if (delBtn) {
        delBtn.addEventListener('click', () => {
          try {
            if (
              _level7SelectedIdx != null &&
              grid[_level7SelectedIdx] &&
              grid[_level7SelectedIdx].level === MAX_LEVEL
            ) {
              grid[_level7SelectedIdx] = null
              scheduleRender()
              updateScore()
              try {
                saveGame()
              } catch (e) {
                /* ignore */
              }
            }
          } catch (e) {
            /* ignore */
          }
          try {
            hideLevel7Modal()
          } catch (e) {
            /* ignore */
          }
        })
      }
      setupModalClose('level7Modal')
    } catch (e) {
      /* ignore */
    }
    setupModalClose('noScoreModal');
    // reset leaderboard
    (async function () {
      const btn = $('resetLeaderboard')
      if (btn) {
        btn.addEventListener('click', () => {
          if (!confirm('Xóa toàn bộ bảng xếp hạng?')) return
          saveLeaderboard([])
          showLeaderboard()
        })
      }
    })()
    // wire new-game confirm modal close behavior
    try {
      setupModalClose('newGameConfirmModal')
      // wire no-score modal close button
      try {
        $('noScoreClose')?.addEventListener('click', () => {
          try {
            const nm = $('noScoreModal')
            if (nm) {
              nm.classList.add('hidden')
              nm.classList.remove('show-flex')
            }
          } catch (e) {
            /* ignore */
          }
        })
      } catch (e) {
        /* ignore */
      }
      $('newGameConfirmContinueBtn')?.addEventListener('click', () => {
        try {
          localStorage.removeItem(tenOLuu)
        } catch (e) {
          /* ignore */
        }
        try {
          const ngc2 = $('newGameConfirmModal')
          if (ngc2) {
            ngc2.classList.add('hidden')
            ngc2.classList.remove('show-flex')
          }
        } catch (e) {
          /* ignore */
        }
        try {
          newGame()
        } catch (e) {
          /* ignore */
        }
      })
      $('newGameConfirmCancelBtn')?.addEventListener('click', () => {
        try {
          const ngc3 = $('newGameConfirmModal')
          if (ngc3) {
            ngc3.classList.add('hidden')
            ngc3.classList.remove('show-flex')
          }
        } catch (e) {
          /* ignore */
        }
      })
    } catch (e) {
      /* ignore */
    }
    // autosave current score when unloading (use stored name if available)
    window.addEventListener('beforeunload', () => {
      try {
        const storedName = localStorage.getItem('xinchaonui_autosave_name') || 'Người chơi'
        if (score > 0) addScore(storedName, score)
        // also save game state
        saveGame()
      } catch (e) {
        /* ignore */
      }
    })
    // make grid interactive cells clickable: clicking any cell drops the next piece into that column
    gridEl.addEventListener('click', (ev) => {
      // focus cell for keyboard navigation and drop into its column
      const children = Array.from(gridEl.children)
      const cellEl = ev.target && ev.target.closest ? ev.target.closest('.cell') : null
      const idxClicked = children.indexOf(cellEl)
      if (idxClicked < 0) return
      const x = idxClicked % GRID_SIZE
      const _y = Math.floor(idxClicked / GRID_SIZE)
      // If the click target was a tile (or inside a tile) and the tile is level-7,
      // show the level7 action modal instead of dropping into the column.
      try {
        const tileEl = ev.target && ev.target.closest ? ev.target.closest('.tile') : null
        if (tileEl) {
          const t = grid[idxClicked]
          if (t && t.level === MAX_LEVEL) {
            try {
              showLevel7Modal(idxClicked)
            } catch (e) {
              /* ignore */
            }
            return
          }
        }
      } catch (e) {
        /* ignore */
      }
      children.forEach((c, i) => c.classList.toggle('focused', i === idxClicked))
      // trigger drop into this column (honors controlsEnabled internally)
      try {
        dropIntoColumn(x)
      } catch (e) {
        /* ignore */
      }
    })
    // mobile menu toggle (hamburger)
    try {
      const menuToggle = $('menuToggle')
      const controlsEl = document.querySelector('.controls')
      if (menuToggle && controlsEl) {
        // Toggle handler (keeps existing behaviour)
        const toggleMenu = async (_ev) => {
          try {
            controlsEl.classList.toggle('open')
            const expanded = controlsEl.classList.contains('open')
            menuToggle.setAttribute('aria-expanded', expanded ? 'true' : 'false')
          } catch (e) {
            /* ignore */
          }
        }
        // also listen for pointer events for improved mobile responsiveness
        try {
          menuToggle.addEventListener(
            'pointerdown',
            (ev) => {
              ev.preventDefault && ev.preventDefault()
              toggleMenu(ev)
            },
            { passive: false }
          )
        } catch (e) {
          /* ignore */
        }
        menuToggle.addEventListener('click', toggleMenu)

        // Close helper used by multiple listeners
        const closeMenu = async () => {
          try {
            if (!controlsEl.classList.contains('open')) return
            controlsEl.classList.remove('open')
            menuToggle.setAttribute('aria-expanded', 'false')
          } catch (e) {
            /* ignore */
          }
        }

        // Close when clicking outside the controls/menu (use capture to catch early)
        document.addEventListener(
          'click',
          (ev) => {
            try {
              if (!controlsEl.classList.contains('open')) return
              const t = ev.target
              if (!t) return
              // if click is inside the controls or on the toggle, keep open
              if (
                t.closest &&
                (t.closest('.controls') || t.closest('#menuToggle') || t.closest('.menu-toggle'))
              ) {
                return
              }
              closeMenu()
            } catch (e) {
              /* ignore */
            }
          },
          true
        )

        // Close on Escape key
        document.addEventListener('keydown', (ev) => {
          try {
            if (
              (ev.key === 'Escape' || ev.key === 'Esc') &&
              controlsEl.classList.contains('open')
            ) {
              closeMenu()
            }
          } catch (e) {
            /* ignore */
          }
        })

        // Close when focus moves outside the controls (keyboard accessibility)
        document.addEventListener('focusin', (ev) => {
          try {
            if (!controlsEl.classList.contains('open')) return
            const t = ev.target
            if (!t) return
            if (
              t.closest &&
              (t.closest('.controls') || t.closest('#menuToggle') || t.closest('.menu-toggle'))
            ) {
              return
            }
            closeMenu()
          } catch (e) {
            /* ignore */
          }
        })
      }
    } catch (e) {
      /* ignore */
    }
    // help button
    $('helpBtn')?.addEventListener('click', () => {
      const hm = $('helpModal')
      if (hm) {
        try {
          if (hm.parentNode !== document.body) document.body.appendChild(hm)
        } catch (e) {
          /* ignore */
        }
        try {
          hm.classList.remove('hidden')
          hm.classList.add('show-flex')
        } catch (e) {
          /* ignore */
        }
        try {
          hm.removeAttribute && hm.removeAttribute('style')
        } catch (e) {
          /* ignore */
        }
        try {
          console.debug &&
            console.debug(
              '[debug] helpModal after show',
              hm && hm.classList && hm.classList.contains('hidden') ? 'hidden' : 'visible'
            )
        } catch (e) {
          /* ignore */
        }
        try {
          setTimeout(() => {
            if (hm && hm.classList && hm.classList.contains('hidden')) {
              hm.classList.remove('hidden')
              hm.classList.add('show-flex')
              console.debug && console.debug('[debug] helpModal forced re-show')
            }
          }, 0)
        } catch (e) {
          /* ignore */
        }
      }
    })
    $('closeHelp')?.addEventListener('click', () => {
      const hm2 = $('helpModal')
      if (hm2) {
        hm2.classList.add('hidden')
        hm2.classList.remove('show-flex')
      }
    });
    // build help gallery with level images and interactive demo
    (async function setupHelpGallery () {
      const g = $('helpGallery')
      if (!g) return
      const DROP_MS = 300
      const SHOW_MS = 2000

      const handleHelpImageClick = async function handleHelpImageClick (el) {
        if (!el || el.dataset.busy) return
        const lvl = Number(el.getAttribute('data-level') || 0)
        if (!lvl) return
        const rect = el.getBoundingClientRect()
        const centerX = rect.left + rect.width / 2
        const centerY = rect.top + rect.height / 2

        // If final level (7), show fireworks/confetti above the help modal
        if (lvl >= MAX_LEVEL) {
          try {
            showFinalEffectAboveModalAt(centerX, centerY, 6000)
          } catch (e) {
            /* ignore */
          }
          el.classList.add('cannot-merge')
          setTimeout(() => el.classList.remove('cannot-merge'), 360)
          return
        }

        // For pre-final (level 6) show the drop demo then trigger final effect above modal
        const isPreFinal = lvl === MAX_LEVEL - 1

        el.dataset.busy = '1'
        const orig = el.getAttribute('src')
        const next = assetForLevel(lvl + 1)
        // Use a canvas-based drop animation (avoids writing inline style vars)
        try {
          showHelpFlyerOnCanvas(rect, next, DROP_MS, SHOW_MS, () => {
            try {
              el.setAttribute('src', next)
            } catch (e) {
              /* ignore */
            }
            try {
              el.classList.add('help-scale')
              setTimeout(() => {
                try {
                  el.classList.remove('help-scale')
                } catch (e) {
                  /* ignore */
                }
              }, 140)
            } catch (e) {
              /* ignore */
            }
            if (isPreFinal) {
              try {
                showFinalEffectAboveModalAt(centerX, centerY, 6000)
              } catch (e) {
                /* ignore */
              }
            }
          })
        } catch (e) {
          try {
            el.setAttribute('src', next)
          } catch (e) {
            /* ignore */
          }
          try {
            el.classList.add('help-scale')
            setTimeout(() => {
              try {
                el.classList.remove('help-scale')
              } catch (e) {
                /* ignore */
              }
            }, 140)
          } catch (e) {
            /* ignore */
          }
          if (isPreFinal) {
            try {
              showFinalEffectAboveModalAt(centerX, centerY, 6000)
            } catch (e) {
              /* ignore */
            }
          }
        }

        // revert after show duration and cleanup
        setTimeout(() => {
          try {
            el.setAttribute('src', orig)
          } catch (e) {
            /* ignore */
          }
          try {
            delete el.dataset.busy
          } catch (e) {
            /* ignore */
          }
        }, DROP_MS + SHOW_MS + 40)
      }

      // Canvas-based help flyer renderer (draws into overlay and animates)
      const showHelpFlyerOnCanvas = async function showHelpFlyerOnCanvas (
        rect,
        imgSrc,
        dropMs,
        showMs,
        onFinish
      ) {
        try {
          const ov = overlay || document.getElementById('overlay')
          if (!ov) return
          const c = document.createElement('canvas')
          c.classList.add('effect-canvas-absolute')
          c.width = ov.clientWidth
          c.height = ov.clientHeight
          ov.appendChild(c)
          const ctx = c.getContext('2d')
          const img = new Image()
          img.src = imgSrc
          img.onload = () => {
            const ovRect = ov.getBoundingClientRect()
            const startX = rect.left - ovRect.left
            const startY = rect.top - ovRect.top - rect.height - 20
            const endY = startY + rect.height + 20
            const startTime = performance.now()
            const dropDuration = Math.max(40, dropMs || 300)

            const step = async function step (now) {
              const t = now - startTime
              ctx.clearRect(0, 0, c.width, c.height)
              const p = Math.min(1, t / dropDuration)
              const eased = p // simple linear easing
              const _y = startY + eased * (endY - startY)
              try {
                ctx.drawImage(img, startX, y, rect.width, rect.height)
              } catch (e) {
                /* ignore */
              }
              if (p < 1) requestAnimationFrame(step)
              else {
                try {
                  if (typeof onFinish === 'function') onFinish()
                } catch (e) {
                  /* ignore */
                }
                // keep on screen for showMs then fade out
                setTimeout(() => {
                  const fadeStart = performance.now()
                  const fadeDur = dropDuration

                  const fadeStep = async function fadeStep (now2) {
                    const ft = now2 - fadeStart
                    const fp = Math.min(1, ft / fadeDur)
                    ctx.clearRect(0, 0, c.width, c.height)
                    ctx.globalAlpha = 1 - fp
                    try {
                      ctx.drawImage(img, startX, endY, rect.width, rect.height)
                    } catch (e) {
                      /* ignore */
                    }
                    ctx.globalAlpha = 1
                    if (fp < 1) requestAnimationFrame(fadeStep)
                    else {
                      try {
                        c.parentNode && c.parentNode.removeChild(c)
                      } catch (e) {
                        /* ignore */
                      }
                    }
                  }

                  requestAnimationFrame(fadeStep)
                }, showMs || 2000)
              }
            }

            requestAnimationFrame(step)
          }
          img.onerror = () => {
            try {
              c.parentNode && c.parentNode.removeChild(c)
            } catch (e) {
              /* ignore */
            }
          }
        } catch (e) {
          /* ignore */
        }
      }

      const buildHelpGallery = async function buildHelpGallery () {
        try {
          g.replaceChildren()
          // helpful titles and short descriptions for each level
          const helpMeta = [
            {
              title: 'Lúa Núi Cấm',
              desc: 'Nguyên liệu nền tảng, bắt nguồn từ lúa đặc sản địa phương.'
            },
            { title: 'Rượu Cà Na', desc: 'Sản phẩm OCOP, xuất hiện khi hợp nhất 2 vật phẩm Lúa.' },
            {
              title: 'Măng Mạnh Tông',
              desc: 'Đặc sản địa phương, OCOP biểu trưng cho ẩm thực vùng.'
            },
            {
              title: 'Hồ Thanh Long',
              desc: 'Địa danh nổi tiếng, đại diện cho vẻ đẹp thiên nhiên.'
            },
            { title: 'Hồ Thuỷ Liêm', desc: 'Cảnh quan vùng, tượng trưng cho cảnh quan.' },
            { title: 'Chùa Phật Lớn', desc: 'Văn hoá tôn giáo, biểu trưng tín ngưỡng địa phương.' },
            {
              title: 'Tượng Di Lặc',
              desc: 'Kỷ lục Guinness; khi đạt được sẽ có hiệu ứng "chúc mừng".'
            }
          ]

          for (let i = 1; i <= MAX_LEVEL; i++) {
            const wrapper = document.createElement('div')
            wrapper.className = 'help-item'
            wrapper.tabIndex = 0

            const img = document.createElement('img')
            img.className = 'help-level-img'
            try {
              img.decoding = 'async'
            } catch (e) {
              /* ignore */
            }
            img.setAttribute('src', assetForLevel(i))
            try {
              const dpr = Math.max(1, window.devicePixelRatio || 1)
              img.width = Math.round(84 * dpr)
              img.height = Math.round(84 * dpr)
            } catch (e) {
              /* ignore */
            }
            img.setAttribute('data-level', String(i))
            img.setAttribute('alt', names[i - 1] || `Level ${i}`)

            const meta = document.createElement('div')
            meta.className = 'help-meta'
            const title = document.createElement('div')
            title.className = 'help-title'
            title.textContent = (helpMeta[i - 1] && helpMeta[i - 1].title) || names[i - 1] || ''
            const desc = document.createElement('div')
            desc.className = 'help-desc'
            desc.textContent = (helpMeta[i - 1] && helpMeta[i - 1].desc) || ''

            meta.appendChild(title)
            meta.appendChild(desc)
            wrapper.appendChild(img)
            wrapper.appendChild(meta)

            // keep keyboard accessibility and click demo behavior
            wrapper.addEventListener('click', () => handleHelpImageClick(img))
            wrapper.addEventListener('keydown', (ev) => {
              if (ev.key === 'Enter' || ev.key === ' ') {
                ev.preventDefault()
                handleHelpImageClick(img)
              }
            })

            g.appendChild(wrapper)
          }
        } catch (e) {
          /* ignore */
        }
      }

      buildHelpGallery()
    })()
    // touch support: tap a cell to drop into its column (touchend to allow taps)
    gridEl.addEventListener(
      'touchend',
      (ev) => {
        try {
          const touch = ev.changedTouches && ev.changedTouches[0]
          if (!touch) return
          const elem = document.elementFromPoint(touch.clientX, touch.clientY)
          const cellEl = elem && elem.closest && elem.closest('.cell')
          if (!cellEl) return
          const children = Array.from(gridEl.children)
          const idxClicked = children.indexOf(cellEl)
          if (idxClicked < 0) return
          // If touched a tile that is level-7, show level7 modal instead
          try {
            const tileEl = elem && elem.closest ? elem.closest('.tile') : null
            if (tileEl) {
              const t = grid[idxClicked]
              if (t && t.level === MAX_LEVEL) {
                try {
                  showLevel7Modal(idxClicked)
                } catch (e) {
                  /* ignore */
                }
                ev.preventDefault()
                return
              }
            }
          } catch (e) {
            /* ignore */
          }
          children.forEach((c, i) => c.classList.toggle('focused', i === idxClicked))
          try {
            dropIntoColumn(idxClicked % GRID_SIZE)
          } catch (e) {
            /* ignore */
          }
          ev.preventDefault()
        } catch (e) {
          /* ignore */
        }
      },
      { passive: false }
    )
    // keyboard accessibility: navigate and place with Enter
    let focusIndex = 0
    gridEl.setAttribute('tabindex', 0)
    gridEl.addEventListener('keydown', (ev) => {
      const cols = GRID_SIZE
      if (ev.key === 'ArrowRight') {
        focusIndex = Math.min(focusIndex + 1, GRID_SIZE * GRID_SIZE - 1)
        ev.preventDefault()
      }
      if (ev.key === 'ArrowLeft') {
        focusIndex = Math.max(focusIndex - 1, 0)
        ev.preventDefault()
      }
      if (ev.key === 'ArrowDown') {
        focusIndex = Math.min(focusIndex + cols, GRID_SIZE * GRID_SIZE - 1)
        ev.preventDefault()
      }
      if (ev.key === 'ArrowUp') {
        focusIndex = Math.max(focusIndex - cols, 0)
        ev.preventDefault()
      }
      if (
        ev.key === 'Enter' ||
        ev.key === ' ' ||
        ev.key === 'Spacebar' ||
        ev.key === 'Space' ||
        ev.code === 'Space'
      ) {
        const x = focusIndex % GRID_SIZE
        dropIntoColumn(x)
        ev.preventDefault()
        try {
          ev.stopPropagation && ev.stopPropagation()
        } catch (e) {
          /* ignore */
        }
      }
      // visual focus update
      const children = Array.from(gridEl.children)
      children.forEach((c, i) => c.classList.toggle('focused', i === focusIndex))
    })

    // global key bindings: numbers 1..GRID_SIZE to drop into columns
    window.addEventListener('keydown', (ev) => {
      if (document.activeElement && document.activeElement.tagName === 'INPUT') return
      const k = ev.key
      if (/^[1-9]$/.test(k)) {
        const n = Number(k)
        if (n >= 1 && n <= GRID_SIZE) {
          dropIntoColumn(n - 1)
          ev.preventDefault()
        }
      }
      // also allow space to drop into center column
      if (k === ' ') {
        const c = Math.floor(GRID_SIZE / 2)
        dropIntoColumn(c)
        ev.preventDefault()
      }
      // hold with H
      if (k.toLowerCase() === 'h') {
        doHold()
        ev.preventDefault()
      }
    })
    // wire splash play button if present and make handlers robust
    const splashBtn = $('splashPlay')
    const _splashRoot = $('splash')
    const _splashVideo = $('splashVideo')

    const hideSplashAndStart = async function hideSplashAndStart () {
      const sp = $('splash')
      try {
        if (sp) {
          // hide then remove from DOM to avoid lingering overlays
          sp.classList.add('hidden')
          sp.classList.remove('show-flex')
          // give layout a tick then remove to avoid focus jank
          setTimeout(() => {
            try {
              sp.parentNode && sp.parentNode.removeChild(sp)
            } catch (e) {
              /* ignore */
            }
          }, 40)
        }
      } catch (e) {
        /* ignore */
      }
      try {
        // ensure any existing game state is reset and start a fresh game
        if (typeof window.startGame === 'function') {
          window.startGame()
        } else {
          newGame()
        }
      } catch (e) {
        /* ignore */
      }
      try {
        // move focus to the grid for keyboard accessibility
        gridEl && gridEl.focus && gridEl.focus()
      } catch (e) {
        /* ignore */
      }
    }

    // video pointer-events handled by CSS
    if (splashBtn) {
      // support many input events for broad device compatibility
      const handler = async (ev) => {
        try {
          ev && ev.preventDefault && ev.preventDefault()
        } catch (e) {
          /* ignore */
        }
        try {
          ev && ev.stopPropagation && ev.stopPropagation()
        } catch (e) {
          /* ignore */
        }
        try {
          splashBtn.classList.remove('pulse')
        } catch (e) {
          /* ignore */
        }
        hideSplashAndStart()
      }
      // pointerdown/pointerup covers mouse and touch/pointer devices
      splashBtn.addEventListener('pointerdown', handler)
      splashBtn.addEventListener('pointerup', handler)
      // include mousedown for older browsers
      splashBtn.addEventListener('mousedown', handler)
      // touch events (passive disabled to allow preventDefault)
      splashBtn.addEventListener('touchstart', handler, { passive: false })
      splashBtn.addEventListener('touchend', handler, { passive: false })
      // fallback click
      splashBtn.addEventListener('click', handler)
      // make button keyboard-focusable and respond to Enter/Space
      try {
        splashBtn.setAttribute('tabindex', '0')
        splashBtn.addEventListener('keydown', (ev) => {
          if (ev.key === 'Enter' || ev.key === ' ') {
            ev.preventDefault()
            handler(ev)
          }
        })
      } catch (e) {
        /* ignore */
      }
    }
    // Extra robust handler: if any pointerdown inside the splash area falls
    // within the visible button bounds, start the game. This helps if
    // some stacking/context prevents the button itself from receiving events.
    try {
      const splashElem = $('splash')
      const splashPlayBtn = $('splashPlay')
      if (splashElem && splashPlayBtn) {
        const checkAndStart = async (ev) => {
          try {
            const rect = splashPlayBtn.getBoundingClientRect()
            const x = ev.clientX
            const _y = ev.clientY
            if (x >= rect.left && x <= rect.right && y >= rect.top && y <= rect.bottom) {
              try {
                ev.preventDefault && ev.preventDefault()
              } catch (e) {
                /* ignore */
              }
              try {
                ev.stopPropagation && ev.stopPropagation()
              } catch (e) {
                /* ignore */
              }
              hideSplashAndStart()
            }
          } catch (e) {
            /* ignore */
          }
        }
        splashElem.addEventListener('pointerdown', checkAndStart, { capture: true })
        splashElem.addEventListener('click', checkAndStart, { capture: true })
      }
    } catch (e) {
      /* ignore */
    }
    // Clicking the splash backdrop no longer starts the game; only the
    // 'Chơi game' button will start the game to avoid accidental closes.

    // auto-start when requested via query/hash (menu links use ?autoplay=1)
    try {
      const qs = window.location.search || ''
      const hash = window.location.hash || ''
      if (qs.indexOf('autoplay=1') >= 0 || hash === '#play') {
        // give DOM a tick then start
        setTimeout(() => {
          try {
            window.startGame && window.startGame()
          } catch (e) {
            /* ignore */
          }
        }, 60)
      }
    } catch (e) {
      /* ignore */
    }
  })

  // expose startGame for external calls (also used by splash)
  try {
    window.startGame = async function () {
      const sp = document.getElementById('splash')
      if (sp) {
        sp.classList.add('hidden')
        sp.classList.remove('show-flex')
      }
      try {
        newGame()
      } catch (e) {
        /* ignore */
      }
    }
  } catch (e) {
    /* ignore */
  }

  // debug accessor for automated tests
  try {
    window.__debug_getGrid = async function () {
      try {
        return { grid: JSON.parse(JSON.stringify(grid)), GRID_SIZE }
      } catch (e) {
        return null
      }
    }
  } catch (e) {
    /* ignore */
  }
  // auto-open debug panel if requested via query
  try {
    const qs = window.location.search || ''
    if (qs.indexOf('debug=1') >= 0) {
      setTimeout(() => {
        try {
          createDebugPanel()
        } catch (e) {
          /* ignore */
        }
      }, 120)
    }
  } catch (e) {
    /* ignore */
  }

  // ensure next-preview is relocated if needed on initial load
  try {
    relocateNextPreviewForMobile()
  } catch (e) {
    /* ignore */
  }
  try {
    adjustForDevicePerformance()
  } catch (e) {
    /* ignore */
  }
  try {
    computeTileSize()
  } catch (e) {
    /* ignore */
  }
  try {
    scheduleRender()
  } catch (e) {
    /* ignore */
  }
  // and update on resize/orientation changes
  try {
    window.addEventListener('resize', relocateNextPreviewForMobile)
    window.addEventListener('orientationchange', relocateNextPreviewForMobile)
    if (window.matchMedia) {
      const mq = window.matchMedia('(max-width:720px)')
      if (mq && typeof mq.addEventListener === 'function') {
        mq.addEventListener('change', relocateNextPreviewForMobile)
      } else if (mq && typeof mq.addListener === 'function') {
        mq.addListener(relocateNextPreviewForMobile)
      }
    }
  } catch (e) {
    /* ignore */
  }
})()

// Fallback bindings: ensure header menu buttons still work even if load handlers fail.
try {
  // lightweight toast helper for user-friendly notifications
  const showToast = async function showToast (msg, duration) {
    try {
      duration = Number.isFinite(Number(duration)) ? Number(duration) : 3000
      let container = document.getElementById('toastContainer')
      if (!container) {
        container = document.createElement('div')
        container.id = 'toastContainer'
        container.setAttribute('aria-live', 'polite')
        container.setAttribute('aria-atomic', 'true')
        document.body.appendChild(container)
      }
      const t = document.createElement('div')
      t.className = 'game-toast'
      t.textContent = String(msg || '')
      container.appendChild(t)
      requestAnimationFrame(() => t.classList.add('visible'))
      setTimeout(() => {
        try {
          t.classList.remove('visible')
          setTimeout(() => {
            try {
              t.remove()
            } catch (e) {
              /* ignore */
            }
          }, 260)
        } catch (e) {
          /* ignore */
        }
      }, duration)
      return t
    } catch (e) {
      /* ignore */
    }
  }

  const ensureBound = async (id, handler) => {
    try {
      const el = document.getElementById(id)
      if (!el) return
      if (el.dataset.fallbackBound) return
      el.addEventListener('click', handler)
      el.dataset.fallbackBound = '1'
    } catch (e) {
      /* ignore */
    }
  }

  ensureBound('settingsBtn', () => {
    try {
      console.debug('[fallback] settingsBtn click')
    } catch (e) {
      /* ignore */
    }
    const sm = document.getElementById('settingsModal')
    if (sm) {
      try {
        if (sm.parentNode !== document.body) document.body.appendChild(sm)
      } catch (e) {
        /* ignore */
      }
      try {
        sm.classList.remove('hidden')
        sm.classList.add('show-flex')
      } catch (e) {
        /* ignore */
      }
      try {
        sm.removeAttribute && sm.removeAttribute('style')
      } catch (e) {
        /* ignore */
      }
      try {
        console.debug(
          '[debug-fallback] settingsModal after show',
          sm && sm.classList && sm.classList.contains('hidden') ? 'hidden' : 'visible'
        )
      } catch (e) {
        /* ignore */
      }
      try {
        setupModalClose('settingsModal')
      } catch (e) {
        /* ignore */
      }
      try {
        setTimeout(() => {
          try {
            if (sm && sm.classList && sm.classList.contains('hidden')) {
              sm.classList.remove('hidden')
              sm.classList.add('show-flex')
              console.debug('[debug-fallback] forced re-show')
            }
          } catch (e) {
            /* ignore */
          }
        }, 0)
      } catch (e) {
        /* ignore */
      }
    }
  })
  ensureBound('leaderboardBtn', () => {
    try {
      showLeaderboard()
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('newGameBtn', () => {
    try {
      newGame()
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('undoBtn', () => {
    try {
      if (!undo()) showToast('Không có vật phẩm để thu hồi')
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('stopBtn', () => {
    try {
      openSaveModal()
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('saveGameBtn', () => {
    try {
      saveGame()
      if (hasProgress()) showToast('Đã lưu trò chơi tạm thành công')
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('loadGameBtn', () => {
    try {
      if (loadGame()) showToast('Đã khôi phục dữ liệu lưu')
      else showToast('Không có dữ liệu lưu')
    } catch (e) {
      /* ignore */
    }
  })
  // Ensure help and menu toggle also have fallback bindings
  ensureBound('helpBtn', () => {
    try {
      const hm = document.getElementById('helpModal')
      if (hm) {
        if (hm.parentNode !== document.body) document.body.appendChild(hm)
        hm.classList.remove('hidden')
        hm.classList.add('show-flex')
        try {
          hm.removeAttribute && hm.removeAttribute('style')
        } catch (e) {
          /* ignore */
        }
      }
    } catch (e) {
      /* ignore */
    }
  })
  ensureBound('menuToggle', () => {
    try {
      const menuToggle = document.getElementById('menuToggle')
      const controlsEl = document.querySelector('.controls')
      if (menuToggle && controlsEl) {
        controlsEl.classList.toggle('open')
        const expanded = controlsEl.classList.contains('open')
        menuToggle.setAttribute('aria-expanded', expanded ? 'true' : 'false')
      }
    } catch (e) {
      /* ignore */
    }
  })
} catch (e) {
  /* ignore */
}

// Capture-phase fallback: ensure header/menu buttons respond even if
// other layers or event handler ordering prevent normal handlers from running.
try {
  document.addEventListener(
    'click',
    async function (ev) {
      try {
        const btn = ev.target && ev.target.closest ? ev.target.closest('button') : null
        if (!btn || !btn.id) return
        const id = btn.id
        const handled = [
          'settingsBtn',
          'leaderboardBtn',
          'newGameBtn',
          'undoBtn',
          'stopBtn',
          'saveGameBtn',
          'loadGameBtn',
          'helpBtn'
        ]
        if (handled.indexOf(id) === -1) return
        try {
          console.debug && console.debug('[capture-fallback] button click', id)
        } catch (e) {
          /* ignore */
        }
        // guard against double-handling
        if (btn.dataset.__captureHandled) return
        btn.dataset.__captureHandled = '1'
        // prevent other handlers from swallowing the event
        try {
          ev.preventDefault && ev.preventDefault()
        } catch (e) {
          /* ignore */
        }
        try {
          ev.stopPropagation && ev.stopPropagation()
        } catch (e) {
          /* ignore */
        }

        if (id === 'settingsBtn') {
          const sm = document.getElementById('settingsModal')
          if (sm) {
            try {
              if (sm.parentNode !== document.body) document.body.appendChild(sm)
            } catch (e) {
              /* ignore */
            }
            try {
              sm.classList.remove('hidden')
              sm.classList.add('show-flex')
            } catch (e) {
              /* ignore */
            }
            try {
              sm.removeAttribute && sm.removeAttribute('style')
            } catch (e) {
              /* ignore */
            }
            try {
              if (typeof setupModalClose === 'function') setupModalClose('settingsModal')
            } catch (e) {
              /* ignore */
            }
            try {
              console.debug(
                '[debug-capture] settingsModal after show',
                sm && sm.classList && sm.classList.contains('hidden') ? 'hidden' : 'visible'
              )
            } catch (e) {
              /* ignore */
            }
            try {
              setTimeout(() => {
                try {
                  if (sm && sm.classList && sm.classList.contains('hidden')) {
                    sm.classList.remove('hidden')
                    sm.classList.add('show-flex')
                    console.debug('[debug-capture] forced re-show')
                  }
                } catch (e) {
                  /* ignore */
                }
              }, 0)
            } catch (e) {
              /* ignore */
            }
          }
          return
        }
        if (id === 'leaderboardBtn') {
          try {
            showLeaderboard()
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'newGameBtn') {
          try {
            newGame()
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'undoBtn') {
          try {
            if (!undo()) showToast('Không có vật phẩm để thu hồi')
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'stopBtn') {
          try {
            openSaveModal()
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'saveGameBtn') {
          try {
            saveGame()
            if (hasProgress()) showToast('Đã tạm lưu trò chơi thành công')
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'loadGameBtn') {
          try {
            if (loadGame()) showToast('Đã khôi phục dữ liệu tạm lưu')
            else showToast('Không có dữ liệu tạm lưu')
          } catch (e) {
            /* ignore */
          }
          return
        }
        if (id === 'helpBtn') {
          const hm = document.getElementById('helpModal')
          if (hm) {
            hm.classList.remove('hidden')
            hm.classList.add('show-flex')
          }
        }
      } catch (e) {
        /* ignore */
      }
    },
    true
  )
} catch (e) {
  /* ignore */
}
