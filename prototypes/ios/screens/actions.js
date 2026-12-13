// Actions screen states for Beep Up iOS.
// Rows: 03a (menu), 03b (multi-select), 03c (swipe read), 03d (swipe delete), 03e (undo toast).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, head, chips, topbar, searchbar, homeCards, D, row, card } = IOS

  // 03a: ⋯ menu overlay.
  IOS.SCREENS['actions-menu'] = () => phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}<div class="list">${homeCards()}</div></div>
    ${topbar('', { rightPin: pin(1, '点这个弹出菜单') })}
    ${searchbar()}
    <div class="dim-bg light"></div>
    <div class="menu glass">
      <div>${I.select}选择${pin(2, '进入多选')}</div>
      <div>${I.read}全部标为已读${pin(3, '一次清掉所有红点（需后端）')}</div>
      <div class="sep"></div>
      <div>${I.gear}设置${pin(4, '外观、语言、通知与服务器地址')}</div>
    </div>
  `)

  // 03b: multi-select mode.
  IOS.SCREENS['actions-multi'] = () => phone(`
    <div class="body">${head('已选 2 条', '长按任意通知或从 ⋯ 进入')}${chips(0)}<div class="list">${homeCards()}</div></div>
    <div class="topbar"><div class="gbtn glass wide">取消</div><div class="gbtn glass wide">全选${pin(1, '全选当前列表')}</div></div>
    <div class="fade-b"></div>
    <div class="btoolbar glass"><span>${I.read}标为已读${pin(2, '底部工具栏取代搜索框（需后端）')}</span><span class="t-bad">${I.trash}删除</span></div>
  `)

  // 03c: swipe-right to mark read/unread.
  IOS.SCREENS['actions-swipe-read'] = () => phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}
      <div class="list">
        <div class="cardhead"><span>今天</span><span class="sub">4 条 · 3 未读</span></div>
        <div class="card">
          <div class="swipe"><div class="act-l">${I.read}标为已读${pin(1, '右滑切换已读/未读，滑到底直接触发并同步桌面角标')}</div>${row(D.up, { cls: 'moved-r', beep: true })}</div>
          ${row(D.down, { beep: true })}
          ${row(D.off, { beep: true })}
          ${row(D.lamgo, { beep: true })}
        </div>
        ${card('更早', '2 条', [D.up2, D.down2], 0, { beep: true })}
      </div>
    </div>
    ${topbar('')}
    ${searchbar()}
  `)

  // 03d: swipe-to-delete reveal.
  IOS.SCREENS['actions-swipe'] = () => phone(`
    <div class="body">${head('通知', '3 条未读')}${chips(0)}
      <div class="list">
        <div class="cardhead"><span>今天</span><span class="sub">4 条 · 3 未读</span></div>
        <div class="card">
          <div class="swipe"><div class="act">${I.trash}删除${pin(1, '左滑露出删除，滑到底直接删除')}</div>${row(D.up, { cls: 'moved', beep: true })}</div>
          ${row(D.down, { beep: true })}
          ${row(D.off, { beep: true })}
          ${row(D.lamgo, { beep: true })}
        </div>
        ${card('更早', '2 条', [D.up2, D.down2], 0, { beep: true })}
      </div>
    </div>
    ${topbar('')}
    ${searchbar()}
  `)

  // 03d: after delete with undo toast.
  IOS.SCREENS['actions-undo'] = () => phone(`
    <div class="body">${head('通知', '2 条未读')}${chips(0, 2)}
      <div class="list">
        ${card('今天', '3 条 · 2 未读', [D.down, D.off, D.lamgo], 0, { beep: true })}
        ${card('更早', '2 条', [D.up2, D.down2], 0, { beep: true })}
      </div>
    </div>
    ${topbar('')}
    <div class="fade-b"></div>
    <div class="undo-bar glass"><span>已删除 1 条${pin(1, '顶部灵动岛下方弹出胶囊，不遮挡搜索框，几秒后自动消失')}</span><b>撤销${pin(2, '删除只影响本设备收件箱，可撤销', ' pin-r')}</b></div>
    <div class="searchbar glass">${I.search}<span>搜索通知</span></div>
  `)
})()
