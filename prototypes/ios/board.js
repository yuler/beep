// Canvas shell, from prototype-layout-board v1. Project code lives in screens.js / screens.css.
// Renders window.ROWS × window.VARIANTS as a grid on one infinite canvas.
// Mouse: drag to pan (Space + drag anywhere) · wheel to scroll · ⌘/Ctrl + wheel or pinch to zoom.
// Touch: one finger pans, two fingers pinch-zoom and pan, tap a pin for its note.
// Keys: ↑↓←→ / 1–9 jump to page · + / − zoom · F fit · 0 100% · N inline notes · T light/dark · ? help · Esc close help.
// Selectable text: column heads, row labels, `.code` and `.note` blocks; everything else pans.
// Any element with `data-note` is a focusable annotation pin: click or Tab to it to unfold its note beside it.
(function () {
  const MIN_ZOOM = 0.1
  const MAX_ZOOM = 3
  const TEXT_AREAS = '.col-head, .row-label, .code, .note, [data-note]'
  const IS_MAC = /Mac|iPhone|iPad/.test(navigator.userAgentData?.platform || navigator.platform)
  const MODE_KEY = `layout-board-mode:${location.pathname}`
  const VIEW_KEY = `layout-board-view:${location.pathname}`
  const INLINE_KEY = `layout-board-inline:${location.pathname}`

  const canvasEl = document.getElementById('canvas')
  const boardEl = document.getElementById('board')
  const toolbarEl = document.getElementById('toolbar')
  const zoomLabelEl = document.getElementById('zoom-label')
  const modeBtnEl = document.getElementById('mode-btn')
  const helpEl = document.getElementById('help')
  const view = { x: 0, y: 0, z: 1 }

  let notePin = null

  // ---------- board ----------
  // ROWS: [{ id, no, title, notes: [] }]
  // VARIANTS: [{ name, concept, traits: [], cls?, screens: { [row.id]: () => html } }]
  // `cls` is added to the variant's column head and cells, so screens.css can theme a whole column.
  function renderBoard() {
    const variants = window.VARIANTS
    boardEl.style.gridTemplateColumns = `240px repeat(${variants.length}, max-content)`

    const head = `<div></div>${variants.map(v => `
      <div class="col-head ${v.cls || ''}">
        <strong>${v.name}</strong>
        <p>${v.concept}</p>
        <ul>${(v.traits || []).map(t => `<li>${t}</li>`).join('')}</ul>
      </div>`).join('')}`

    const rows = window.ROWS.map(r => `
      <div class="row-label">
        <span class="row-no">${r.no}</span>
        <strong>${r.title}</strong>
        <ul>${(r.notes || []).map(n => `<li>${n}</li>`).join('')}</ul>
      </div>
      ${variants.map(v => `<div class="cell ${v.cls || ''}">${v.screens[r.id]?.() ?? ''}</div>`).join('')}`).join('')

    boardEl.innerHTML = head + rows
    boardEl.querySelectorAll('[data-note]').forEach((el) => {
      el.tabIndex = 0
      el.setAttribute('role', 'button')
      el.setAttribute('aria-label', `${el.textContent.trim()} ${el.dataset.note}`)
    })
  }

  // ---------- annotation pins ----------
  function showNote(pin) {
    if (notePin === pin)
      return
    notePin?.classList.remove('on')
    notePin = pin
    pin.classList.add('on')
    updateNavUI()
  }

  function hideNote() {
    notePin?.classList.remove('on')
    notePin = null
    updateNavUI()
  }

  async function copyNote(text) {
    try {
      await navigator.clipboard.writeText(text)
    }
    catch {
      const ta = document.createElement('textarea')
      ta.value = text
      ta.style.cssText = 'position:fixed;opacity:0'
      document.body.appendChild(ta)
      ta.select()
      document.execCommand('copy')
      ta.remove()
    }
    toast('Copied')
  }

  // Cycle pins within the current page only, with a closed state after the last pin (1 -> 2 -> closed -> 1).
  let pinScope = null

  function stepPin(dir) {
    const scope = (page && cellAt(page.r, page.c))
      || notePin?.closest('.cell')
      || pinScope
      || boardEl.querySelector('.cell:has([data-note])')
    if (!scope)
      return
    pinScope = scope
    const pins = [...scope.querySelectorAll('[data-note]')]
    if (!pins.length)
      return
    const cur = notePin ? pins.indexOf(notePin) : -1
    const next = cur === -1 ? (dir > 0 ? 0 : pins.length - 1) : cur + dir
    if (next < 0 || next >= pins.length) {
      notePin?.blur()
      return hideNote()
    }
    const pin = pins[next]
    showNote(pin)
    pin.focus({ preventScroll: true })
    const r = pin.getBoundingClientRect()
    const inView = r.left >= 64 && r.right <= canvasEl.clientWidth - 64
      && r.top >= 64 && r.bottom <= canvasEl.clientHeight - 88
    if (!inView) {
      const br = boardEl.getBoundingClientRect()
      const px = (r.left + r.width / 2 - br.left) / view.z
      const py = (r.top + r.height / 2 - br.top) / view.z
      view.x = canvasEl.clientWidth / 2 - px * view.z
      view.y = canvasEl.clientHeight / 2 - py * view.z
      boardEl.classList.add('animating')
      clearTimeout(animTimer)
      animTimer = setTimeout(() => boardEl.classList.remove('animating'), 360)
      apply()
    }
  }

  function isPinBadge(pin, e) {
    if (pin.firstElementChild)
      return pin.firstElementChild.contains(e.target)
    const r = pin.getBoundingClientRect()
    const rev = getComputedStyle(pin).flexDirection === 'row-reverse'
    return rev ? e.clientX >= r.right - r.height : e.clientX <= r.left + r.height
  }

  // Collapsed pin: click unfolds it.
  // Unfolded pin: click the number badge to collapse it; click the note text (or any pin in inline mode) to copy.
  let pinDown = null
  boardEl.addEventListener('pointerdown', (e) => {
    const pin = e.target.closest?.('[data-note]')
    pinDown = pin ? { pin, open: pin.classList.contains('on') } : null
  })
  boardEl.addEventListener('focusin', (e) => {
    const pin = e.target.closest?.('[data-note]')
    if (pin && !document.body.classList.contains('inline-notes'))
      showNote(pin)
  })
  boardEl.addEventListener('click', (e) => {
    const pin = e.target.closest?.('[data-note]')
    const down = pinDown
    pinDown = null
    if (!pin)
      return
    if (document.body.classList.contains('inline-notes'))
      return copyNote(pin.dataset.note)
    if (down?.pin === pin && down.open) {
      if (isPinBadge(pin, e)) {
        pin.blur()
        return hideNote()
      }
      return copyNote(pin.dataset.note)
    }
    showNote(pin)
  })
  // Close when focus or a press lands outside any pin.
  document.addEventListener('focusout', (e) => {
    const next = e.relatedTarget
    if (notePin && !next?.closest?.('[data-note]'))
      hideNote()
  })
  document.addEventListener('pointerdown', (e) => {
    if (notePin && !e.target.closest?.('[data-note]'))
      hideNote()
  })

  // ---------- view ----------
  // Zoom, pan and the current page survive a reload (per board, in localStorage).
  let saveTimer = 0

  function flushView() {
    clearTimeout(saveTimer)
    localStorage.setItem(VIEW_KEY, JSON.stringify({ x: view.x, y: view.y, z: view.z, page }))
  }

  function saveView() {
    clearTimeout(saveTimer)
    saveTimer = setTimeout(flushView, 150)
  }
  window.addEventListener('pagehide', flushView)

  function restoreView() {
    try {
      const v = JSON.parse(localStorage.getItem(VIEW_KEY))
      if (![v?.x, v?.y, v?.z].every(Number.isFinite))
        return false
      Object.assign(view, { x: v.x, y: v.y, z: Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, v.z)) })
      page = v.page && cellAt(v.page.r, v.page.c) ? v.page : null
      markPage(page && cellAt(page.r, page.c))
      showPageLabel()
      apply()
      return true
    }
    catch {
      return false
    }
  }

  function apply() {
    boardEl.style.transform = `translate(${view.x}px, ${view.y}px) scale(${view.z})`
    zoomLabelEl.textContent = `${Math.round(view.z * 100)}%`
    saveView()
  }

  function fit() {
    const pad = 40
    const w = boardEl.offsetWidth
    const h = boardEl.offsetHeight
    const z = Math.min((canvasEl.clientWidth - pad * 2) / w, (canvasEl.clientHeight - pad * 2) / h)
    view.z = Math.max(MIN_ZOOM, Math.min(1, z))
    view.x = (canvasEl.clientWidth - w * view.z) / 2
    view.y = (canvasEl.clientHeight - h * view.z) / 2
    page = null
    markPage(null)
    showPageLabel()
    boardEl.classList.add('animating')
    clearTimeout(animTimer)
    animTimer = setTimeout(() => boardEl.classList.remove('animating'), 360)
    apply()
  }

  // ---------- page navigation ----------
  // Arrow keys jump between pages: ↑/↓ rows, ←/→ variant columns. The target cell is fitted and animated.
  let page = null
  const pageLabelEl = document.getElementById('page-label')
  let animTimer = 0

  function cellAt(r, c) {
    return boardEl.querySelectorAll('.cell')[r * window.VARIANTS.length + c]
  }

  // Target the page frame inside a cell, excluding any sibling `.note` list below it.
  function pageTarget(cell) {
    if (!cell)
      return null
    const wrap = cell.children.length === 1 && cell.firstElementChild.querySelector(':scope > .note')
      ? cell.firstElementChild
      : cell
    return wrap.querySelector(':scope > :not(.note)') || cell
  }

  function gotoPage(r, c) {
    const rows = window.ROWS.length
    const cols = window.VARIANTS.length
    page = { r: Math.max(0, Math.min(rows - 1, r)), c: Math.max(0, Math.min(cols - 1, c)) }
    const cell = cellAt(page.r, page.c)
    const target = pageTarget(cell)
    if (!target)
      return
    markPage(cell)
    // Pan to center the page frame without changing the current zoom level.
    const br = boardEl.getBoundingClientRect()
    const tr = target.getBoundingClientRect()
    const tx = (tr.left - br.left) / view.z
    const ty = (tr.top - br.top) / view.z
    const tw = tr.width / view.z
    const th = tr.height / view.z
    view.x = (canvasEl.clientWidth - tw * view.z) / 2 - tx * view.z
    view.y = (canvasEl.clientHeight - th * view.z) / 2 - ty * view.z
    boardEl.classList.add('animating')
    clearTimeout(animTimer)
    animTimer = setTimeout(() => boardEl.classList.remove('animating'), 360)
    apply()
    showPageLabel()
  }

  // Highlight the current page frame with a border (excluding notes below); Esc or fit() clears it.
  function markPage(cell) {
    boardEl.querySelector('.page-on')?.classList.remove('page-on')
    pageTarget(cell)?.classList.add('page-on')
  }

  // Digit chord jump: 1-9 jumps to that page number; waits briefly only when a longer multi-digit page exists (e.g. 10, 20).
  let pageBuf = ''
  let pageBufTimer = 0

  function pageNumbers() {
    return window.ROWS.map((r, i) => {
      const n = Number.parseInt(r.no, 10)
      return Number.isFinite(n) ? n : i + 1
    })
  }

  function clearPageBuf() {
    clearTimeout(pageBufTimer)
    pageBuf = ''
  }

  function commitPageBuf() {
    const buf = pageBuf
    clearPageBuf()
    if (!buf)
      return
    const n = Number.parseInt(buf, 10)
    const idx = pageNumbers().indexOf(n)
    if (idx !== -1) {
      toastEl.hidden = true
      gotoPage(idx, page?.c ?? 0)
    }
    else {
      toast(`No page ${n}`)
    }
  }

  function pushPageDigit(d) {
    pageBuf += d
    clearTimeout(pageBufTimer)
    const hasLonger = pageNumbers().some((n) => {
      const s = String(n)
      return s.startsWith(pageBuf) && s.length > pageBuf.length
    })
    if (!hasLonger) {
      commitPageBuf()
    }
    else {
      toast(`Go to page ${pageBuf}…`)
      pageBufTimer = setTimeout(commitPageBuf, 400)
    }
  }

  function showPageLabel() {
    pageLabelEl.hidden = !page
    if (!page) {
      updateNavUI()
      return
    }
    const row = window.ROWS[page.r]
    const cols = window.VARIANTS.length
    pageLabelEl.textContent = `${row.no} / ${String(window.ROWS.length).padStart(2, '0')}${cols > 1 ? ` · ${page.c + 1}/${cols}` : ''}`
    pageLabelEl.title = row.title
    updateNavUI()
  }

  function step(dr, dc) {
    if (!page)
      return gotoPage(0, 0)
    gotoPage(page.r + dr, page.c + dc)
  }

  function zoomAt(clientX, clientY, factor) {
    const rect = canvasEl.getBoundingClientRect()
    const px = clientX - rect.left
    const py = clientY - rect.top
    const z = Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, view.z * factor))
    view.x = px - ((px - view.x) * z) / view.z
    view.y = py - ((py - view.y) * z) / view.z
    view.z = z
    apply()
  }

  function zoomCenter(factor) {
    const rect = canvasEl.getBoundingClientRect()
    zoomAt(rect.left + rect.width / 2, rect.top + rect.height / 2, factor)
  }

  canvasEl.addEventListener('wheel', (e) => {
    e.preventDefault()
    if (e.ctrlKey || e.metaKey) {
      // Trackpad pinch arrives as ctrl + wheel with small deltas; clamp each event to ±8%.
      const step = Math.max(-0.08, Math.min(0.08, -e.deltaY * 0.002))
      zoomAt(e.clientX, e.clientY, 1 + step)
    }
    else {
      view.x -= e.deltaX
      view.y -= e.deltaY
      apply()
    }
  }, { passive: false })

  // ---------- pan + pinch ----------
  // Mouse: pans unless the press starts on selectable text (Space or middle button pans anywhere).
  // Touch / pen: one finger pans anywhere, two fingers pinch-zoom around their midpoint and pan.
  // A touch only starts panning after it moves a few px, so taps still reach pins and text.
  const TAP_SLOP = 6
  const pointers = new Map()
  let gesture = null
  let spaceHeld = false

  const pointerList = () => [...pointers.values()]

  function startGesture() {
    const list = pointerList()
    if (list.length >= 2) {
      const [a, b] = list
      const rect = canvasEl.getBoundingClientRect()
      gesture = {
        type: 'pinch',
        dist: Math.hypot(a.x - b.x, a.y - b.y) || 1,
        cx: (a.x + b.x) / 2 - rect.left,
        cy: (a.y + b.y) / 2 - rect.top,
        v: { ...view },
      }
      list.forEach(p => capture(p.id))
    }
    else if (list.length === 1) {
      const p = list[0]
      gesture = { type: 'pan', x: p.x, y: p.y, v: { ...view }, started: p.mouse }
      if (p.mouse)
        capture(p.id)
    }
    else {
      gesture = null
    }
  }

  function capture(id) {
    try {
      canvasEl.setPointerCapture(id)
    }
    catch {}
    canvasEl.classList.add('dragging')
  }

  canvasEl.addEventListener('pointerdown', (e) => {
    const mouse = e.pointerType === 'mouse'
    if (mouse) {
      const pan = e.button === 1 || (e.button === 0 && (spaceHeld || !e.target.closest?.(TEXT_AREAS)))
      if (!pan)
        return
      e.preventDefault()
      window.getSelection()?.removeAllRanges()
    }
    else if (pointers.size >= 2) {
      return
    }
    pointers.set(e.pointerId, { id: e.pointerId, x: e.clientX, y: e.clientY, mouse })
    startGesture()
  })

  canvasEl.addEventListener('pointermove', (e) => {
    const p = pointers.get(e.pointerId)
    if (!p || !gesture)
      return
    p.x = e.clientX
    p.y = e.clientY
    if (gesture.type === 'pan') {
      const dx = p.x - gesture.x
      const dy = p.y - gesture.y
      if (!gesture.started) {
        if (Math.hypot(dx, dy) < TAP_SLOP)
          return
        gesture.started = true
        window.getSelection()?.removeAllRanges()
        capture(p.id)
      }
      view.x = gesture.v.x + dx
      view.y = gesture.v.y + dy
    }
    else {
      const [a, b] = pointerList()
      const rect = canvasEl.getBoundingClientRect()
      const z = Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, gesture.v.z * (Math.hypot(a.x - b.x, a.y - b.y) / gesture.dist)))
      const cx = (a.x + b.x) / 2 - rect.left
      const cy = (a.y + b.y) / 2 - rect.top
      // Keep the canvas point that started under the fingers' midpoint under the midpoint now.
      view.x = cx - ((gesture.cx - gesture.v.x) * z) / gesture.v.z
      view.y = cy - ((gesture.cy - gesture.v.y) * z) / gesture.v.z
      view.z = z
    }
    apply()
  })

  const endDrag = (e) => {
    if (!pointers.delete(e.pointerId))
      return
    if (!pointers.size)
      canvasEl.classList.remove('dragging')
    startGesture()
  }
  canvasEl.addEventListener('pointerup', endDrag)
  canvasEl.addEventListener('pointercancel', endDrag)

  // Rotating the phone or resizing the window changes the canvas size: re-fit.
  let lastSize = `${innerWidth}x${innerHeight}`
  window.addEventListener('resize', () => {
    const size = `${innerWidth}x${innerHeight}`
    // Ignore height-only changes (mobile URL bar showing / hiding) so the view does not jump.
    if (size === lastSize || innerWidth === Number(lastSize.split('x')[0]))
      return
    lastSize = size
    fit()
  })

  // ---------- light / dark ----------
  // `?mode=` wins, then the last choice for this board, then light.
  let mode = 'light'

  function setMode(next) {
    mode = next === 'dark' ? 'dark' : 'light'
    document.body.classList.toggle('light', mode === 'light')
    modeBtnEl.dataset.mode = mode
    modeBtnEl.title = `Switch to ${mode === 'light' ? 'dark' : 'light'} (T)`
    modeBtnEl.setAttribute('aria-label', modeBtnEl.title)
    localStorage.setItem(MODE_KEY, mode)
    const url = new URL(location.href)
    url.searchParams.set('mode', mode)
    history.replaceState(null, '', url)
  }

  const toggleMode = () => setMode(mode === 'dark' ? 'light' : 'dark')

  // ---------- toast ----------
  const toastEl = document.getElementById('toast')
  let toastTimer = 0

  function toast(text) {
    toastEl.textContent = text
    toastEl.hidden = false
    clearTimeout(toastTimer)
    toastTimer = setTimeout(() => { toastEl.hidden = true }, 1500)
  }

  // ---------- inline notes ----------
  // Pins either show only their number (click for the note) or the note text inline (body.inline-notes).
  // Projects style the inline look in screens.css; board.css only supplies the text via ::after.
  const inlineBtnEl = document.getElementById('inline-btn')

  function setInline(on, announce = false) {
    document.body.classList.toggle('inline-notes', on)
    inlineBtnEl.setAttribute('aria-pressed', String(on))
    inlineBtnEl.title = `Notes: ${on ? 'inline' : 'pins'} · click to switch to ${on ? 'pins' : 'inline'} (N)`
    localStorage.setItem(INLINE_KEY, on ? '1' : '0')
    const url = new URL(location.href)
    url.searchParams.set('notes', on ? 'inline' : 'pins')
    history.replaceState(null, '', url)
    hideNote()
    if (announce)
      toast(`Notes: ${on ? 'inline' : 'pins'}`)
  }

  // ---------- mobile nav bar ----------
  const navBtnEl = document.getElementById('nav-btn')
  const navBarEl = document.getElementById('nav-bar')
  const navPagesEl = document.getElementById('nav-pages')
  const navVariantsEl = document.getElementById('nav-variants')
  const navPageBtnEl = document.getElementById('nav-page-btn')
  const navPinLabelEl = document.getElementById('nav-pin-label')

  function renderNavLists() {
    navPagesEl.innerHTML = window.ROWS.map((r, i) => `
      <button data-goto-row="${i}">
        <span class="nav-no">${r.no}</span>
        <span class="nav-title">${r.title}</span>
      </button>`).join('')
    if (window.VARIANTS.length > 1) {
      navVariantsEl.hidden = false
      navVariantsEl.innerHTML = window.VARIANTS.map((v, i) => `
        <button data-goto-col="${i}">${v.name.split('·')[0].trim()}</button>`).join('')
    }
    updateNavUI()
  }

  function updateNavUI() {
    if (!navPageBtnEl)
      return
    const total = String(window.ROWS.length).padStart(2, '0')
    navPageBtnEl.textContent = page ? `${window.ROWS[page.r].no} / ${total} ▾` : `00 / ${total} ▾`
    navPagesEl.querySelectorAll('[data-goto-row]').forEach((b, i) => {
      b.classList.toggle('on', page?.r === i)
    })
    navVariantsEl.querySelectorAll('[data-goto-col]').forEach((b, i) => {
      b.classList.toggle('on', (page?.c ?? 0) === i)
    })
    const scope = (page && cellAt(page.r, page.c))
      || notePin?.closest('.cell')
      || pinScope
      || boardEl.querySelector('.cell:has([data-note])')
    const pins = scope ? [...scope.querySelectorAll('[data-note]')] : []
    const cur = notePin ? pins.indexOf(notePin) : -1
    navPinLabelEl.textContent = cur >= 0 ? `# ${cur + 1}/${pins.length}` : (pins.length ? `# 0/${pins.length}` : '# —')
    navPinLabelEl.classList.toggle('on', cur >= 0)
  }

  function setNav(open) {
    navBarEl.hidden = !open
    navBtnEl.classList.toggle('on', open)
    navBtnEl.setAttribute('aria-expanded', String(open))
    document.body.classList.toggle('nav-open', open)
    if (!open)
      setNavPages(false)
    else
      setHelp(false)
  }

  function setNavPages(open) {
    navPagesEl.hidden = !open
    navPageBtnEl.setAttribute('aria-expanded', String(open))
  }

  navBarEl.addEventListener('pointerdown', e => e.stopPropagation())
  navPagesEl.addEventListener('pointerdown', e => e.stopPropagation())
  navBarEl.addEventListener('click', (e) => {
    const act = e.target.closest?.('[data-nav]')?.dataset.nav
    const col = e.target.closest?.('[data-goto-col]')?.dataset.gotoCol
    if (col !== undefined) {
      gotoPage(page?.r ?? 0, Number(col))
      return
    }
    if (act === 'prev-page') {
      setNavPages(false)
      step(-1, 0)
    }
    else if (act === 'next-page') {
      setNavPages(false)
      step(1, 0)
    }
    else if (act === 'pages') {
      setNavPages(navPagesEl.hidden)
    }
    else if (act === 'prev-pin') {
      setNavPages(false)
      stepPin(-1)
    }
    else if (act === 'next-pin') {
      setNavPages(false)
      stepPin(1)
    }
  })
  navPagesEl.addEventListener('click', (e) => {
    const row = e.target.closest?.('[data-goto-row]')?.dataset.gotoRow
    if (row === undefined)
      return
    gotoPage(Number(row), page?.c ?? 0)
    setNavPages(false)
  })
  document.addEventListener('pointerdown', (e) => {
    if (!navPagesEl.hidden && !e.target.closest?.('#nav-pages, #nav-page-btn'))
      setNavPages(false)
  })

  // ---------- help ----------
  function setHelp(open) {
    helpEl.hidden = !open
    toolbarEl.querySelector('[data-act=help]').classList.toggle('on', open)
    if (open)
      setNav(false)
  }

  helpEl.querySelectorAll('[data-mod]').forEach((el) => {
    el.textContent = IS_MAC ? '⌘' : 'Ctrl'
  })
  helpEl.addEventListener('pointerdown', e => e.stopPropagation())
  document.addEventListener('pointerdown', (e) => {
    if (!helpEl.hidden && !e.target.closest?.('#help, [data-act=help]'))
      setHelp(false)
  })

  // ---------- toolbar ----------
  // Tab cycles through the numbered pins only; the toolbar is for mouse, touch and shortcuts.
  toolbarEl.querySelectorAll('button').forEach(b => b.tabIndex = -1)
  navBarEl.querySelectorAll('button').forEach(b => b.tabIndex = -1)
  toolbarEl.addEventListener('pointerdown', e => e.stopPropagation())
  toolbarEl.addEventListener('click', (e) => {
    const act = e.target.closest?.('[data-act]')?.dataset.act
    if (act === 'out')
      zoomCenter(1 / 1.2)
    else if (act === 'in')
      zoomCenter(1.2)
    else if (act === 'fit')
      fit()
    else if (act === 'actual')
      zoomCenter(1 / view.z)
    else if (act === 'nav')
      setNav(navBarEl.hidden)
    else if (act === 'inline')
      setInline(!document.body.classList.contains('inline-notes'), true)
    else if (act === 'mode')
      toggleMode()
    else if (act === 'help')
      setHelp(helpEl.hidden)
  })

  // ---------- keys ----------
  window.addEventListener('keydown', (e) => {
    if (e.target.closest?.('input, textarea, [contenteditable]'))
      return
    if (e.code === 'Space') {
      if (!e.repeat) {
        spaceHeld = true
        canvasEl.classList.add('pan-ready')
      }
      e.preventDefault()
      return
    }
    if (e.key === 'Escape') {
      if (pageBuf) {
        clearPageBuf()
        toastEl.hidden = true
        return
      }
      if (notePin) {
        notePin.blur()
        return hideNote()
      }
      if (!helpEl.hidden)
        return setHelp(false)
      if (page) {
        page = null
        markPage(null)
        showPageLabel()
        saveView()
      }
      return
    }
    if (e.metaKey || e.ctrlKey || e.altKey)
      return
    if (e.key === 'Enter' && pageBuf) {
      e.preventDefault()
      return commitPageBuf()
    }
    if (/^[0-9]$/.test(e.key)) {
      if (!pageBuf && e.key === '0')
        return zoomCenter(1 / view.z)
      return pushPageDigit(e.key)
    }
    if (e.key === 'Tab') {
      e.preventDefault()
      return stepPin(e.shiftKey ? -1 : 1)
    }
    if (e.key === ']') {
      e.preventDefault()
      return stepPin(1)
    }
    if (e.key === '[') {
      e.preventDefault()
      return stepPin(-1)
    }
    const arrows = { ArrowUp: [-1, 0], ArrowDown: [1, 0], ArrowLeft: [0, -1], ArrowRight: [0, 1] }
    if (arrows[e.key]) {
      e.preventDefault()
      return step(...arrows[e.key])
    }
    if (e.key === '?')
      setHelp(helpEl.hidden)
    else if (e.key === '+' || e.key === '=')
      zoomCenter(1.2)
    else if (e.key === '-' || e.key === '_')
      zoomCenter(1 / 1.2)
    else if (e.key === 'f' || e.key === 'F')
      fit()
    else if (e.key === 'n' || e.key === 'N')
      setInline(!document.body.classList.contains('inline-notes'), true)
    else if (e.key === 't' || e.key === 'T')
      toggleMode()
  })

  window.addEventListener('keyup', (e) => {
    if (e.code === 'Space') {
      spaceHeld = false
      canvasEl.classList.remove('pan-ready')
    }
  })

  setMode(new URLSearchParams(location.search).get('mode') || localStorage.getItem(MODE_KEY) || 'light')
  renderBoard()
  renderNavLists()
  const notesParam = new URLSearchParams(location.search).get('notes')
  setInline(notesParam ? notesParam === 'inline' : localStorage.getItem(INLINE_KEY) === '1')
  if (!restoreView())
    fit()
})()
