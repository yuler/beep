// Shared chrome, icons, and helpers for Beep Web & Rails layout board.
window.SCREENS = window.SCREENS || {}

window.W = (function () {
  const esc = s => String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;')

  const logo = `<svg class="w-logo" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>`

  const ic = {
    plus: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></svg>`,
    search: `<svg class="w-ic-sm" viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>`,
    chevDown: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="m6 9 6 6 6-6"/></svg>`,
    sun: `<svg class="w-ic-sm" viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2"/></svg>`,
    globe: `<svg class="w-ic-sm" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 0 1 0 18M12 3a14 14 0 0 0 0 18"/></svg>`,
    shield: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="M12 3 5 6v6c0 5 3.5 8 7 9 3.5-1 7-4 7-9V6z"/></svg>`,
    radio: `<svg class="w-ic-sm" viewBox="0 0 24 24"><circle cx="12" cy="12" r="2"/><path d="M16.2 7.8a6 6 0 0 1 0 8.4M7.8 16.2a6 6 0 0 1 0-8.4"/></svg>`,
    term: `<svg class="w-ic-sm" viewBox="0 0 24 24"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>`,
    copy: `<svg class="w-ic-sm" viewBox="0 0 24 24"><rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>`,
    arrowR: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="M5 12h14M13 6l6 6-6 6"/></svg>`,
    arrowL: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="M19 12H5M11 6l-6 6 6 6"/></svg>`,
    mail: `<svg class="w-ic-sm" viewBox="0 0 24 24"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>`,
    bell: `<svg class="w-ic-sm" viewBox="0 0 24 24"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>`,
    play: `<svg class="w-ic-sm" viewBox="0 0 24 24"><polygon points="6 4 20 12 6 20 6 4"/></svg>`,
    pause: `<svg class="w-ic-sm" viewBox="0 0 24 24"><rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/></svg>`,
  }

  function pin(n, text, cls) {
    return `<span class="pin${cls ? ' ' + cls : ''}" data-note="${esc(text)}">${n}</span>`
  }

  function notes(items) {
    if (!items || !items.length) return ''
    return `<ul class="note note-list">${items.map((t, i) => `<li><span class="note-num">${i + 1}</span><span>${t}</span></li>`).join('')}</ul>`
  }

  function frame(v, url, inner, noteItems) {
    const preset = v === 'mob' ? 'phone' : 'browser'
    const opts = v === 'mob' ? {} : { url }
    return BOARD.frame(preset, `<div class="w-app${v === 'mob' ? ' w-mob' : ''}">${inner}</div>`, opts) + notes(noteItems)
  }

  function topbar(v, opts) {
    const o = opts || {}
    const ws = o.ws
      ? `<span class="w-slash">/</span><span class="w-ws-pill"><span class="w-ws-dot">Y</span><span>yuler</span>${ic.chevDown}${o.wsPin || ''}</span>`
      : ''
    const right = o.public
      ? `<span class="w-icon-btn bordered">${ic.globe}</span><span class="w-icon-btn bordered">${ic.sun}</span>${v === 'mob' ? '' : '<span class="w-btn ghost sm">登录</span>'}<span class="w-btn primary sm">开始使用</span>`
      : o.minimal
        ? `<span class="w-icon-btn bordered">${ic.globe}</span><span class="w-icon-btn bordered">${ic.sun}</span>`
        : `<span class="w-icon-btn">${ic.globe}</span><span class="w-icon-btn">${ic.sun}</span><span class="w-avatar">YL</span>`

    const left = o.back
      ? `<span class="w-brand" style="color:var(--w-muted);font-weight:500">${ic.arrowL}<span>返回首页</span></span>`
      : `<div class="w-brand">${logo}<span>Beep</span>${ws}</div>`

    return `<header class="w-topbar rel">${o.barPin || ''}<div class="w-topbar-in">${left}<div class="w-top-r">${right}</div></div></header>`
  }

  function subnav(active, extraPin) {
    const items = [
      ['overview', '概览'],
      ['beeps', 'Beeps'],
      ['beepers', 'Beepers'],
      ['runners', 'Runners'],
      ['settings', '设置'],
    ]
    return `<nav class="w-subnav rel">${extraPin || ''}<div class="w-subnav-in">${items.map(([k, lbl]) => `<span class="w-tab${active === k ? ' on' : ''}">${lbl}</span>`).join('')}</div></nav>`
  }

  function consoleShell(v, active, url, content, opts) {
    const o = opts || {}
    return frame(
      v,
      url,
      topbar(v, { ws: true, barPin: o.barPin, wsPin: o.wsPin }) +
        subnav(active, o.navPin) +
        `<div class="w-main"><div class="w-wrap">${content}</div></div>`,
      o.notes,
    )
  }

  return { logo, ic, pin, notes, frame, topbar, subnav, consoleShell }
})()
