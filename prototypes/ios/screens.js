// Beep Up (iOS) layout board. One design (grouped cards); each row lays out the states of one screen.
// "需后端" marks anything the current /api/v1/ios endpoints cannot supply yet.
(function () {
  const BE = '<span class="be">需后端</span>'
  const svg = (d, cls = 'ic') => `<svg class="${cls}" viewBox="0 0 24 24">${d}</svg>`
  const I = {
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
    logo: '<svg class="logo" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M6 17V11a6 6 0 0 1 12 0v6l1.5 2h-15z"/><path d="M10 21h4"/></svg>',
  }
  const chrome = '<div class="isl"></div><div class="sb"><span>9:41</span><i></i></div><div class="hm"></div>'
  const phone = (inner, cls = '') => `<div class="phone"><div class="scr ${cls}">${inner}${chrome}</div></div>`
  // Pins inside a phone carry the matching legend line as `data-note`; board.js unfolds it beside the pin.
  const attr = html => html.replace(/&/g, '&amp;').replace(/"/g, '&quot;')
  const stack = (cap, ph, legend = []) => {
    const withNotes = ph.replace(/<span class="pin([^"]*)" style="([^"]*)">(\d+)<\/span>/g, (m, extra, style, n) =>
      legend[n - 1] ? `<span class="pin${extra}" style="${style}" data-note="${attr(legend[n - 1])}">${n}</span>` : m)
    return `<div class="stack">${withNotes}<div class="cap note">${cap}</div>${legend.length ? `<ol class="legend note">${legend.map((l, i) => `<li><span class="pill">${i + 1}</span><span>${l}</span></li>`).join('')}</ol>` : ''}</div>`
  }
  const set = (...stacks) => `<div class="set">${stacks.join('')}</div>`
  const pin = (n, style) => `<span class="pin${style.includes('right:') ? ' pin-r' : ''}" style="${style}">${n}</span>`

  // ---------- data ----------
  const D = {
    up: { beep: 'Timeway 可用性', t: '站点已恢复', b: 'timeway.app 已恢复访问，本次停机 4 分 12 秒。', time: '刚刚', unread: true },
    down: { beep: 'Timeway 可用性', t: '站点不可达', b: 'timeway.app 连续 3 次探测失败。', time: '18:17', unread: true },
    off: { beep: '下班提醒', t: '该下班了', b: '今天已工作 9 小时，记得打卡离开。', time: '18:02', unread: true },
    lamgo: { beep: 'Lamgo 用量', t: '本月额度已用 82%', b: '剩余 1.8M tokens，按当前速度约 6 天后用完。', time: '12:30' },
    lunch: { beep: '午休', t: '午休时间', b: '已到 12:00，去吃饭吧。', time: '12:00' },
    up2: { beep: 'Timeway 可用性', t: '站点已恢复', b: 'timeway.app 已恢复访问，本次停机 1 分 03 秒。', time: '周一' },
    down2: { beep: 'Timeway 可用性', t: '站点不可达', b: 'timeway.app 连续 3 次探测失败。', time: '周一', fail: true },
  }

  // ---------- parts ----------
  const lead = (it, sel) => sel === undefined
    ? `<div class="lead">${it.unread ? '<span class="dot unread"></span>' : ''}</div>`
    : `<div class="lead sel"><span class="check ${sel ? 'on' : ''}">${sel ? I.checkS : ''}</span></div>`
  const row = (it, o = {}) => `
    <div class="row ${it.unread ? '' : 'read'} ${o.cls || ''}">
      ${lead(it, o.sel)}
      <div class="main">
        <div class="top"><div class="t">${o.hl ? it.t.replace(o.hl, `<mark>${o.hl}</mark>`) : it.t}</div><div class="sub">${it.time}</div></div>
        <div class="b">${o.hl ? it.b.replace(o.hl, `<mark>${o.hl}</mark>`) : it.b}</div>
        ${o.beep ? `<div class="s">${it.beep}</div>` : ''}${it.fail ? '<div class="s t-bad">发送失败</div>' : ''}
      </div>
    </div>`
  const card = (name, meta, items, more, o = {}) => `
    <div class="cardhead"><span>${name}</span><span class="sub">${meta}</span></div>
    <div class="card">${items.map(i => row(i, { sel: o.sel ? o.sel.shift() : undefined })).join('')}${more ? `<div class="more">还有 ${more} 条 ›</div>` : ''}</div>`
  const avatar = (st = '') => `<div class="gbtn glass avatar">J${st ? `<span class="badge ${st}"></span>` : ''}</div>`
  const topbar = (st = '', right = `<div class="gbtn glass">${I.more}</div>`) => `<div class="topbar">${avatar(st)}${right}</div>`
  const head = (title, sub) => `<div class="pad hd-title"><div class="ttl">${title}</div><div class="sub">${sub}</div></div>`
  const chips = (on, unread = 3) => {
    const all = [['全部'], [`未读 ${unread}`], ['Timeway 可用性'], ['下班提醒'], ['Lamgo 用量'], ['午休']]
    return `<div class="chips">${all.map(([c], i) => `<span class="chip ${i === on ? 'on' : ''}">${c}</span>`).join('')}</div>`
  }
  const searchbar = `<div class="fade-b"></div><div class="searchbar glass">${I.search}<span>搜索通知</span></div>`
  const homeCards = (o = {}) => `
    ${card('Timeway 可用性', '4 条 · 2 未读', [D.up, D.down, D.up2], 1, o)}
    ${card('下班提醒', '1 条 · 1 未读', [D.off], 0, o)}
    ${card('Lamgo 用量', '1 条', [D.lamgo], 0, o)}`

  // ---------- 01 login ----------
  const loginShell = panel => phone(`
    <div class="body" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="brand">${I.logo}<div class="ttl" style="margin-top:10px">Beep Up</div><div class="meta">不错过任何一次 beep</div></div>
      <div class="panel glass">${panel}</div>
    </div>`)
  const loginIdle = loginShell(`
    <div class="meta" style="margin-bottom:14px">登录后这台 iPhone 会成为你的一个通知渠道。</div>
    <div class="btn round">登录 / 配对此 iPhone</div>
    <div class="sub" style="margin-top:12px;text-align:center">高级 · 服务器 beep.yuler.cc</div>`)
  const waiting = copied => loginShell(`
    <div class="meta">在手机或已登录的电脑上批准</div>
    <div class="code-big code" style="margin:6px 0 2px">KQ7M-4TZP</div>
    <div class="sub mono code">beep.yuler.cc/device</div>
    <div class="acts2" style="margin-top:14px">
      <div class="btn round sm">${I.globe}打开网页</div>
      <div class="btn round sm ghost ${copied ? 'done' : ''}">${copied ? `${I.check}已复制` : `${I.copy}复制链接`}</div>
    </div>
    <div class="meta waitline"><span class="spin"></span>等待批准… <span class="sub">9:42 后过期</span></div>
    <div class="sub" style="text-align:center;margin-top:10px">取消</div>`)
  const permit = phone(`
    <div class="body" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="brand">${I.logo}<div class="ttl" style="margin-top:10px">已配对</div><div class="meta">John 的 iPhone · john</div></div>
    </div>
    <div class="dim-bg"></div>
    <div class="sysalert glass"><div class="ttl-s">“Beep Up”想给你发送通知</div><div class="meta" style="margin-top:6px">通知可能包括提醒、声音和图标标记。</div><div class="sysacts"><span>不允许</span><span><b>允许</b></span></div></div>`)
  const removed = loginShell(`
    <div class="notice bad"><span class="dot bad"></span>此设备已被移除，请重新登录</div>
    <div class="meta" style="margin:10px 0 14px">渠道在网页上被删除或令牌失效后会回到这里。</div>
    <div class="btn round">重新登录</div>`)

  // ---------- 02 home ----------
  const home = phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}<div class="list">${homeCards()}</div></div>
    ${topbar()}${searchbar}
    ${pin(1, 'left:10px;top:50px')}${pin(2, 'right:10px;top:50px')}${pin(3, 'left:12px;top:148px')}${pin(4, 'right:20px;top:410px')}${pin(5, 'left:20px;bottom:56px')}`)
  const homeFilter = phone(`
    <div class="body">${head('Timeway 可用性', '4 条 · 2 未读')}${chips(2)}
      <div class="list"><div class="card flat">${[D.up, D.down, D.up2, D.down2].map(i => row(i)).join('')}</div></div></div>
    ${topbar()}${searchbar}${pin(1, 'left:126px;top:148px')}${pin(2, 'left:10px;bottom:150px')}`)
  const homeWarn = phone(`
    <div class="body">${head('通知', '3 条未读')}
      <div class="warnbar glass"><span class="dot warn"></span><span>通知权限已关闭，可能漏收</span><b>去修复</b></div>
      ${chips(0)}<div class="list">${homeCards()}</div></div>
    ${topbar('warn')}${searchbar}${pin(1, 'left:10px;top:50px')}${pin(2, 'right:8px;top:136px')}`)

  // ---------- 03 actions ----------
  const menu = phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}<div class="list">${homeCards()}</div></div>
    ${topbar()}${searchbar}<div class="dim-bg light"></div>
    <div class="menu glass">
      <div>${I.select}选择</div><div>${I.read}全部标为已读</div><div class="sep"></div><div>${I.gear}设置</div>
    </div>${pin(1, 'right:14px;top:92px')}`)
  const multi = phone(`
    <div class="body">${head('已选 2 条', '长按任意通知或从 ⋯ 进入')}${chips(0)}<div class="list">${homeCards({ sel: [true, true, false, false, false] })}</div></div>
    <div class="topbar"><div class="gbtn glass wide">取消</div><div class="gbtn glass wide">全选</div></div>
    <div class="fade-b"></div><div class="btoolbar glass"><span>${I.read}标为已读</span><span class="t-bad">${I.trash}删除</span></div>
    ${pin(1, 'left:12px;top:212px')}${pin(2, 'left:20px;bottom:56px')}`)
  const swipe = phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}
      <div class="list">
        <div class="cardhead"><span>Timeway 可用性</span><span class="sub">4 条 · 2 未读</span></div>
        <div class="card"><div class="swipe"><div class="act">${I.trash}删除</div>${row(D.up, { cls: 'moved' })}</div>${row(D.down)}${row(D.up2)}<div class="more">还有 1 条 ›</div></div>
        ${card('下班提醒', '1 条 · 1 未读', [D.off])}
      </div></div>
    ${topbar()}${searchbar}${pin(1, 'right:10px;top:200px')}`)
  const undo = phone(`
    <div class="body">${head('通知', '2 条未读')}${chips(0, 2)}
      <div class="list">${card('Timeway 可用性', '3 条 · 1 未读', [D.down, D.up2, D.down2])}${card('下班提醒', '1 条 · 1 未读', [D.off])}${card('Lamgo 用量', '1 条', [D.lamgo])}</div></div>
    ${topbar()}<div class="fade-b"></div>
    <div class="undo-bar glass"><span>已删除 1 条</span><b>撤销</b></div>
    <div class="searchbar glass">${I.search}<span>搜索通知</span></div>${pin(1, 'left:10px;bottom:92px')}`)

  // ---------- 04 search ----------
  const search = phone(`
    <div class="body" style="padding-top:60px">
      <div class="pad sub" style="margin-bottom:6px">2 条结果 · 搜索标题、正文和 beep 名称</div>
      <div class="card flat">${row(D.up, { hl: '恢复', beep: true })}${row(D.up2, { hl: '恢复', beep: true })}</div>
    </div>
    <div class="searchbar glass active">${I.search}<span class="typed">恢复</span><span class="x">${I.xmark}</span></div>
    <div class="kbd"><div class="keys">${'<i></i>'.repeat(30)}</div></div>
    ${pin(1, 'left:20px;bottom:238px')}${pin(2, 'left:10px;top:94px')}`)

  // ---------- 05 detail ----------
  const backdrop = `<div class="body blur">${head('通知', '3 条未读')}${chips(0)}<div class="list">${homeCards()}</div></div>${topbar()}<div class="dim-bg"></div>`
  const detail = phone(`${backdrop}
    <div class="sheet glass">
      <div class="grab"></div>
      <div class="chip-link">Timeway 可用性 ›</div>
      <div class="ttl" style="margin-top:10px;font-size:22px">站点已恢复</div>
      <div class="sub" style="margin-top:4px">今天 18:21 · <span class="t-warn">时效性</span> ${BE}</div>
      <div class="body-text">timeway.app 已恢复访问，本次停机 4 分 12 秒。</div>
      <div class="kv" style="margin-top:14px"><span>链接</span><span class="code">https://timeway.app</span></div>
      <div class="sheet-foot">
        <div class="btn round">打开 timeway.app</div>
        <div class="acts2" style="margin-top:10px"><div class="btn round sm ghost">${I.copy}复制正文</div><div class="btn round sm ghost t-bad">${I.trash}删除</div></div>
      </div>
    </div>${pin(1, 'left:20px;top:150px')}${pin(2, 'right:24px;bottom:110px')}`)

  // ---------- 06 sheets ----------
  const checks = abn => [
    ['通知权限', abn ? ['bad', '已关闭', '去开启'] : ['ok', '已允许']],
    ['APNs 令牌', ['ok', '已注册 · production']],
    ['渠道', ['ok', '在线 · 刚刚']],
    ['时效性通知', abn ? ['warn', '未开启', '去开启'] : ['ok', '已开启']],
  ].map(([k, [s, v, go]]) => `<div class="hi"><span class="dot ${s}"></span>${k}<span class="sub">${v}</span>${go ? `<span class="go">${go}</span>` : ''}</div>`).join('')
  const me = abn => phone(`${backdrop}
    <div class="sheet glass tall">
      <div class="grab"></div>
      <div class="sheet-hd"><span class="ttl-s">我的</span><span class="gbtn plain">${I.xmark}</span></div>
      <div class="profile"><div class="avatar-lg">J</div><div><div class="ttl-s">john@example.com</div><div class="sub">工作区 john</div></div></div>
      <div class="health"><div class="hd ${abn ? '' : 'ok'}"><span class="dot ${abn ? 'warn' : 'ok'}"></span>${abn ? '2 项需要处理，通知可能漏收' : '通知通道正常'}</div>${checks(abn)}</div>
      <div class="group"><div><span>本设备</span><span class="v">John 的 iPhone</span></div><div><span>发送测试通知 ${BE}</span><span class="v">›</span></div></div>
      <div class="group"><div><span class="t-bad">退出登录</span></div></div>
    </div>${pin(1, 'left:14px;top:208px')}${pin(2, 'left:14px;bottom:102px')}`)
  const seg = (opts, on) => `<div class="seg">${opts.map((o, i) => `<span class="${i === on ? 'on' : ''}">${o}</span>`).join('')}</div>`
  const settings = phone(`${backdrop}
    <div class="sheet glass tall">
      <div class="grab"></div>
      <div class="sheet-hd"><span class="ttl-s">设置</span><span class="gbtn plain">${I.xmark}</span></div>
      <div class="lab">外观</div>${seg(['跟随系统', '浅色', '深色'], 0)}
      <div class="lab">语言</div>${seg(['跟随系统', '中文', 'English'], 0)}
      <div class="lab">通知</div>
      <div class="group"><div><span>系统通知设置</span><span class="v">↗</span></div></div>
      <div class="lab">服务器</div>
      <div class="group"><div><span>地址</span><span class="v code">beep.yuler.cc</span></div></div>
      <div class="sub" style="text-align:center;margin-top:16px">Beep Up · 版本号读自 VERSION</div>
    </div>${pin(1, 'right:12px;top:150px')}${pin(2, 'right:12px;top:282px')}`)
  const logout = phone(`${backdrop}
    <div class="sheet glass tall" style="filter:brightness(.92)"><div class="grab"></div><div class="sheet-hd"><span class="ttl-s">我的</span></div></div>
    <div class="dim-bg"></div>
    <div class="sysalert glass"><div class="ttl-s">退出登录？</div><div class="meta" style="margin-top:6px">退出后这台手机将不再收到通知，并从渠道列表移除。</div><div class="sysacts"><span>取消</span><span class="t-bad"><b>退出</b></span></div></div>`)

  // ---------- 07 lock ----------
  const ntf = (t, b, time, extra = '') => `<div class="ntf"><div class="h"><span><i class="a"></i>BEEP UP · Timeway 可用性</span><span>${time}</span></div><div class="t">${t}</div><div class="b">${b}</div>${extra}</div>`
  const lock = phone(`<div class="time"><b>9:41</b><span>12月9日 星期三</span></div><div class="nlist">
    ${ntf('站点已恢复', 'timeway.app 已恢复访问，本次停机 4 分 12 秒。', '现在', '<span class="ts">时效性 · 专注模式下也会显示</span>')}
    <div class="ntf under"></div><div class="ntf under" style="margin:0 24px;opacity:.45"></div>
    <div class="ntf"><div class="h"><span><i class="a"></i>BEEP UP · 下班提醒</span><span>18:02</span></div><div class="t">该下班了</div><div class="b">今天已工作 9 小时，记得打卡离开。</div></div>
  </div>${pin(1, 'left:4px;top:214px')}${pin(2, 'left:4px;top:318px')}`, 'lock')

  window.ROWS = [
    { id: 'login', no: '01', title: '登录 / 配对', notes: ['设备授权：手机或电脑浏览器批准', '复制链接给已在电脑上登录的场景', '批准后自动返回并请求通知权限'] },
    { id: 'home', no: '02', title: '通知首页', notes: ['无 tab bar：左上头像、右上 ⋯、底部搜索', '筛选标签：全部 / 未读 / 按 beep', '通道异常时首页顶部提示'] },
    { id: 'actions', no: '03', title: '整理通知', notes: ['⋯ 菜单：选择、全部已读、设置', '长按进多选；左滑删除单条', '删除只影响本设备收件箱，可撤销'] },
    { id: 'search', no: '04', title: '搜索', notes: ['底部搜索框随键盘上移', '匹配标题、正文、beep 名称'] },
    { id: 'detail', no: '05', title: '通知详情', notes: ['玻璃 sheet，下拉关闭', '打开链接、复制正文、删除'] },
    { id: 'sheets', no: '06', title: '我的 / 设置', notes: ['头像 → 我的：账号、通道健康、本设备、退出', '⋯ → 设置：外观、语言、通知、服务器', '退出同时注销渠道'] },
    { id: 'lock', no: '07', title: '锁屏到达', notes: ['按 beep 折叠（thread-id）', '时效性级别在专注模式可见', '点击直接打开通知 url'] },
  ]

  window.VARIANTS = [
    {
      name: 'Beep Up · 分组卡片流',
      concept: '单页首页按 beep 分组；头像、⋯、搜索用 Liquid Glass 浮在内容上，其余弹窗承载。',
      traits: ['内容区单色，系统层玻璃（DESIGN.md + iOS 26）', '没有 tab bar，一切从首页出发', '“需后端”标出现有接口不够的地方'],
      screens: {
        login: () => set(
          stack('未登录', loginIdle, ['单一主按钮，服务器收进“高级”']),
          stack('等待批准', waiting(false), ['点登录即自动打开带 code 的网页', '复制链接：去已登录的电脑浏览器粘贴', '回前台自动轮询；批准后经 Universal Link 跳回']),
          stack('点了复制链接', waiting(true), ['按钮短暂变为“已复制”，约 2 秒后恢复']),
          stack('批准后', permit, ['立即请求通知权限，随后注册 APNs 令牌']),
          stack('被移除（401 / 渠道禁用）', removed, ['回到登录页并说明原因'])),
        home: () => set(
          stack('默认', home, ['头像 → 我的', '⋯ → 操作菜单', '筛选标签，横向滑动', '每张卡片最多 3 条，其余“还有 N 条”', '底部玻璃搜索框']),
          stack('选中某个 beep', homeFilter, ['标签选中后标题变为 beep 名', '去掉卡片分组，直接列出全部']),
          stack('通道异常', homeWarn, ['头像带状态点', '首页顶部提示条，点“去修复”打开我的'])),
        actions: () => set(
          stack('⋯ 菜单', menu, ['玻璃弹出菜单；全部标为已读' + BE]),
          stack('多选', multi, ['勾选圆圈替换未读点', '底部工具栏取代搜索框' + BE]),
          stack('左滑删除', swipe, ['左滑露出删除，滑到底直接删除']),
          stack('删除后', undo, ['不弹确认，提示条几秒后消失'])),
        search: () => set(stack('输入中', search, ['搜索框贴在键盘上方，× 清空', '结果显示所属 beep，命中词高亮' + BE])),
        detail: () => set(stack('点开一条', detail, ['beep 名可点：切到该 beep 的筛选', '删除同左滑删除'])),
        sheets: () => set(
          stack('我的（正常）', me(false), ['四项通道健康检查', '退出登录']),
          stack('我的（异常）', me(true), ['异常项带“去开启”，跳系统设置', '退出登录']),
          stack('设置', settings, ['分段控件，选中即生效', '系统设置 ↗ 跳出 App']),
          stack('退出确认', logout, ['确认后调用 DELETE /ios/connection'])),
        lock: () => set(stack('锁屏', lock, ['level=timeSensitive' + BE, '同一 beep 折叠' + BE])),
      },
    },
  ]
})()
