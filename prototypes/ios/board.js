// Canvas shell, from prototype-layout-board v1. Project code lives in screens.js / screens.css.
// Renders window.ROWS × window.VARIANTS as a grid on one infinite canvas.
// Mouse: drag to pan (Space + drag anywhere) · wheel to scroll · ⌘/Ctrl + wheel or pinch to zoom.
// Keys: F fit · 0 100% · T light/dark · ? help · Esc close help.
// Selectable text: column heads, row labels, `.code` and `.note` blocks; everything else pans.
// Any element with `data-note` is a focusable annotation pin: click or Tab to it to show its note in a popup.
(function () {
  const MIN_ZOOM = 0.1
  const MAX_ZOOM = 3
  const TEXT_AREAS = '.col-head, .row-label, .code, .note, [data-note], #note-pop'
  const IS_MAC = /Mac|iPhone|iPad/.test(navigator.userAgentData?.platform || navigator.platform)
  const MODE_KEY = `layout-board-mode:${location.pathname}`

  const canvasEl = document.getElementById('canvas')
  const boardEl = document.getElementById('board')
  const toolbarEl = document.getElementById('toolbar')
  const zoomLabelEl = document.getElementById('zoom-label')
  const modeBtnEl = document.getElementById('mode-btn')
  const helpEl = document.getElementById('help')
  const view = { x: 0, y: 0, z: 1 }

  const notePopEl = document.createElement('div')
  notePopEl.id = 'note-pop'
  notePopEl.className = 'note-pop'
  notePopEl.hidden = true
  notePopEl.tabIndex = -1
  notePopEl.setAttribute('role', 'tooltip')
  document.body.appendChild(notePopEl)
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

  // ---------- annotation popup ----------
  function placeNote() {
    if (!notePin)
      return
    const r = notePin.getBoundingClientRect()
    const w = notePopEl.offsetWidth
    const h = notePopEl.offsetHeight
    const left = Math.max(8, Math.min(innerWidth - w - 8, r.left + r.width / 2 - w / 2))
    const below = r.bottom + 8 + h <= innerHeight - 8
    notePopEl.style.left = `${left}px`
    notePopEl.style.top = `${below ? r.bottom + 8 : r.top - h - 8}px`
  }

  function showNote(pin) {
    notePin?.classList.remove('on')
    notePin = pin
    pin.classList.add('on')
    notePopEl.innerHTML = `<span class="note-no">${pin.textContent.trim()}</span><span>${pin.dataset.note}</span>`
    notePopEl.hidden = false
    placeNote()
  }

  function hideNote() {
    notePin?.classList.remove('on')
    notePin = null
    notePopEl.hidden = true
  }

  const onPin = (e) => {
    const pin = e.target.closest('[data-note]')
    if (pin)
      showNote(pin)
  }
  boardEl.addEventListener('focusin', onPin)
  boardEl.addEventListener('click', onPin)
  // Keep the popup open while its text is being selected; close when focus leaves both.
  document.addEventListener('focusout', (e) => {
    const next = e.relatedTarget
    if (notePin && !next?.closest?.('[data-note], #note-pop'))
      hideNote()
  })
  document.addEventListener('pointerdown', (e) => {
    if (notePin && !e.target.closest('[data-note], #note-pop'))
      hideNote()
  })

  // ---------- view ----------
  function apply() {
    boardEl.style.transform = `translate(${view.x}px, ${view.y}px) scale(${view.z})`
    zoomLabelEl.textContent = `${Math.round(view.z * 100)}%`
    placeNote()
  }

  function fit() {
    const pad = 40
    const w = boardEl.offsetWidth
    const h = boardEl.offsetHeight
    const z = Math.min((canvasEl.clientWidth - pad * 2) / w, (canvasEl.clientHeight - pad * 2) / h)
    view.z = Math.max(MIN_ZOOM, Math.min(1, z))
    view.x = (canvasEl.clientWidth - w * view.z) / 2
    view.y = (canvasEl.clientHeight - h * view.z) / 2
    apply()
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

  // ---------- pan ----------
  let drag = null
  let spaceHeld = false

  canvasEl.addEventListener('pointerdown', (e) => {
    const pan = e.button === 1 || (e.button === 0 && (spaceHeld || !e.target.closest(TEXT_AREAS)))
    if (!pan)
      return
    e.preventDefault()
    window.getSelection()?.removeAllRanges()
    drag = { x: e.clientX, y: e.clientY, vx: view.x, vy: view.y, id: e.pointerId }
    canvasEl.setPointerCapture(e.pointerId)
    canvasEl.classList.add('dragging')
  })

  canvasEl.addEventListener('pointermove', (e) => {
    if (!drag || e.pointerId !== drag.id)
      return
    view.x = drag.vx + e.clientX - drag.x
    view.y = drag.vy + e.clientY - drag.y
    apply()
  })

  const endDrag = (e) => {
    if (!drag || e.pointerId !== drag.id)
      return
    drag = null
    canvasEl.classList.remove('dragging')
  }
  canvasEl.addEventListener('pointerup', endDrag)
  canvasEl.addEventListener('pointercancel', endDrag)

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

  // ---------- help ----------
  function setHelp(open) {
    helpEl.hidden = !open
    toolbarEl.querySelector('[data-act=help]').classList.toggle('on', open)
  }

  helpEl.querySelectorAll('[data-mod]').forEach((el) => {
    el.textContent = IS_MAC ? '⌘' : 'Ctrl'
  })
  helpEl.addEventListener('pointerdown', e => e.stopPropagation())
  document.addEventListener('pointerdown', (e) => {
    if (!helpEl.hidden && !e.target.closest('#help, [data-act=help]'))
      setHelp(false)
  })

  // ---------- toolbar ----------
  toolbarEl.addEventListener('pointerdown', e => e.stopPropagation())
  toolbarEl.addEventListener('click', (e) => {
    const act = e.target.closest('[data-act]')?.dataset.act
    if (act === 'out')
      zoomCenter(1 / 1.2)
    else if (act === 'in')
      zoomCenter(1.2)
    else if (act === 'fit')
      fit()
    else if (act === 'actual')
      zoomCenter(1 / view.z)
    else if (act === 'mode')
      toggleMode()
    else if (act === 'help')
      setHelp(helpEl.hidden)
  })

  // ---------- keys ----------
  window.addEventListener('keydown', (e) => {
    if (e.target.closest('input, textarea, [contenteditable]'))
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
      if (notePin) {
        notePin.blur()
        return hideNote()
      }
      return setHelp(false)
    }
    if (e.metaKey || e.ctrlKey || e.altKey)
      return
    if (e.key === '?')
      setHelp(helpEl.hidden)
    else if (e.key === 'f' || e.key === 'F')
      fit()
    else if (e.key === '0')
      zoomCenter(1 / view.z)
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
  fit()
})()
