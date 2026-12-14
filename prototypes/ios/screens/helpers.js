// Shared helpers for Beep Up iOS prototype.
// Registers icons, phone chrome, and reusable components onto window.

(function () {
  // Registry for screen renderers: each screen file registers IOS.SCREENS[id] = () => html.
  const svg = (d, cls = 'ic') => `<svg class="${cls}" viewBox="0 0 24 24">${d}</svg>`
  window.IOS = {
    BE: '<span class="be">需后端</span>',
    I: {
      search: svg('<circle cx="11" cy="11" r="6"/><path d="M20 20l-4-4"/>'),
      more: svg('<circle cx="5" cy="12" r="1.2"/><circle cx="12" cy="12" r="1.2"/><circle cx="19" cy="12" r="1.2"/>'),
      check: svg('<path d="M5 12l5 5 9-10"/>'),
      checkS: svg('<path d="M5 12l5 5 9-10"/>', 'ic-s'),
      select: svg('<circle cx="12" cy="12" r="8"/><path d="M8.5 12l2.5 2.5 4.5-5"/>'),
      read: svg('<path d="M3 12l4 4 8-9"/><path d="M11 15l1 1 8-9"/>'),
      gear: svg('<circle cx="12" cy="12" r="3"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1M5.6 18.4l2.1-2.1M16.3 7.7l2.1-2.1"/>'),
      trash: svg('<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>'),
      xmark: svg('<path d="M6 6l12 12M18 6L6 18"/>'),
      copy: svg('<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V5a1 1 0 0 0-1-1H5a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h3"/>'),
      globe: svg('<circle cx="12" cy="12" r="8"/><path d="M4 12h16M12 4c2.5 2.5 2.5 13.5 0 16M12 4c-2.5 2.5-2.5 13.5 0 16"/>'),
      qr: svg('<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><path d="M14 14h3v3h-3zM19 14h2v2M14 19h2v2M19 19h2v2"/>'),
      bell: svg('<path d="M6 17V11a6 6 0 0 1 12 0v6l1.5 2h-15z"/><path d="M10 21h4"/>'),
      themeAuto: svg('<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16z" fill="currentColor" stroke="none"/>'),
      sun: svg('<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>'),
      moon: svg('<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>'),
      chevUD: svg('<path d="M8 9l4-4 4 4M8 15l4 4 4-4"/>', 'ic-s'),
      logo: '<svg class="logo" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M6 17V11a6 6 0 0 1 12 0v6l1.5 2h-15z"/><path d="M10 21h4"/></svg>',
    },
    chrome: '<div class="isl"></div><div class="sb"><span>9:41</span><i></i></div><div class="hm"></div>',
  }

  // Phone frame wrapper. inner = screen content, cls = optional extra class on .scr.
  IOS.phone = (inner, cls = '') => `<div class="phone"><div class="scr ${cls}">${inner}${IOS.chrome}</div></div>`

  // Escape HTML for data-note attribute.
  IOS.attr = html => html.replace(/&/g, '&amp;').replace(/"/g, '&quot;')

  // Registry for screen renderers.
  IOS.SCREENS = {}

  // Numbered pin anchored directly on/beside the UI element it explains.
  // Use .pin-r near the right edge so the note unfolds inward.
  // Note: caller must place this inside a `position: relative` element.
  IOS.pin = (n, note, cls = '') => `<span class="pin${cls}" data-note="${IOS.attr(note)}">${n}</span>`

  // Sample data for notification cards.
  IOS.D = {
    up: { beep: 'Timeway 可用性', t: '站点已恢复', b: 'timeway.app 已恢复访问，本次停机 4 分 12 秒。', time: '刚刚', unread: true },
    down: { beep: 'Timeway 可用性', t: '站点不可达', b: 'timeway.app 连续 3 次探测失败。', time: '18:17', unread: true },
    off: { beep: '下班提醒', t: '该下班了', b: '今天已工作 9 小时，记得打卡离开。', time: '18:02', unread: true },
    lamgo: { beep: 'Lamgo 用量', t: '本月额度已用 82%', b: '剩余 1.8M tokens，按当前速度约 6 天后用完。', time: '12:30' },
    lunch: { beep: '午休', t: '午休时间', b: '已到 12:00，去吃饭吧。', time: '12:00' },
    up2: { beep: 'Timeway 可用性', t: '站点已恢复', b: 'timeway.app 已恢复访问，本次停机 1 分 03 秒。', time: '周一' },
    down2: { beep: 'Timeway 可用性', t: '站点不可达', b: 'timeway.app 连续 3 次探测失败。', time: '周一', fail: true },
  }

  // Compact notification row: title + top-right [beep tag + time], single-line body.
  IOS.row = (it, o = {}) => `
    <div class="row ${it.unread ? '' : 'read'} ${o.cls || ''}">
      <div class="lead">${it.unread ? '<span class="dot unread"></span>' : ''}</div>
      <div class="main">
        <div class="top">
          <div class="t">${o.hl ? it.t.replace(o.hl, `<mark>${o.hl}</mark>`) : it.t}</div>
          <div class="top-r">${it.fail ? '<span class="fail-tag">失败</span>' : ''}${o.beep ? `<span class="beep-tag">${it.beep}</span>` : ''}<span class="sub">${it.time}</span></div>
        </div>
        <div class="b">${o.hl ? it.b.replace(o.hl, `<mark>${o.hl}</mark>`) : it.b}</div>
      </div>
    </div>`

  // Notification card group (time section or filtered list).
  IOS.card = (name, meta, items, more, o = {}) => `
    <div class="cardhead"><span>${name}</span><span class="sub">${meta}</span></div>
    <div class="card">${items.map(i => IOS.row(i, { beep: o.beep })).join('')}${more ? `<div class="more">还有 ${more} 条 ›${o.morePin || ''}</div>` : ''}</div>`

  // Top bar with solid monochrome avatar and glass menu button.
  // Each control carries its own pin so the note sits right on the element it explains.
  IOS.topbar = (st = '', opts = {}) => {
    const { right = IOS.I.more, rightPin = '', avatarPin = '' } = opts
    const avatar = `<div class="gbtn avatar">J${st ? `<span class="badge ${st}"></span>` : ''}${avatarPin}</div>`
    const menu = `<div class="gbtn glass">${right}${rightPin}</div>`
    return `<div class="topbar">${avatar}${menu}</div>`
  }

  // Page title + subtitle.
  IOS.head = (title, sub) => `<div class="pad hd-title"><div class="ttl">${title}</div><div class="sub">${sub}</div></div>`

  // Filter chips.
  IOS.chips = (on, unread = 3) => {
    const all = [['全部'], [`未读 ${unread}`], ['Timeway 可用性'], ['下班提醒'], ['Lamgo 用量'], ['午休']]
    return `<div class="chips">${all.map(([c], i) => `<span class="chip ${i === on ? 'on' : ''}">${c}</span>`).join('')}</div>`
  }

  // Glass search bar at bottom.
  IOS.searchbar = (pinHtml = '') => `<div class="fade-b"></div><div class="searchbar glass">${IOS.I.search}<span>搜索通知</span>${pinHtml}</div>`

  // Home cards: chronological feed grouped by time (今天 / 更早), each row tagged with its beep.
  IOS.homeCards = (pinHtml = '') => `
    <div class="cardhead"><span>今天</span><span class="sub">4 条 · 3 未读</span></div>
    <div class="card">
      ${IOS.row(IOS.D.up, { beep: true })}
      ${IOS.row(IOS.D.down, { beep: true })}
      ${IOS.row(IOS.D.off, { beep: true })}
      ${IOS.row(IOS.D.lamgo, { beep: true })}
      ${pinHtml}
    </div>
    ${IOS.card('更早', '2 条', [IOS.D.up2, IOS.D.down2], 0, { beep: true })}`

  // Backdrop for sheets (blurred home).
  IOS.backdrop = `<div class="body blur">${IOS.head('通知', '3 条未读')}${IOS.chips(0)}<div class="list">${IOS.homeCards()}</div></div>${IOS.topbar()}<div class="dim-bg"></div>`
})()
