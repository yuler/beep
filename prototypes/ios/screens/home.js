// Home screen states for Beep Up iOS.
// Rows: 02a (default), 02b (beep selected), 02c (channel warning).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, head, chips, topbar, searchbar, homeCards, D, row } = IOS

  // 02a: default home with grouped cards.
  IOS.SCREENS['home-default'] = () => phone(`
    <div class="body">
      ${head('通知', '3 条未读')}
      ${chips(0)}
      <div class="list">${homeCards(pin(2, '卡片最多 3 条，多的收进"还有 N 条"', ' pin-r'))}</div>
    </div>
    ${topbar('', { avatarPin: pin(1, '头像 → 我的（通道健康检查）') })}
    ${searchbar(pin(3, '搜索标题、正文和 beep 名称（需后端）'))}
  `)

  // 02b: single beep selected (card frame removed).
  IOS.SCREENS['home-filter'] = () => phone(`
    <div class="body">
      ${head('Timeway 可用性', '4 条 · 2 未读')}
      ${chips(2)}
      <div class="list">
        <div class="card flat">${[D.up, D.down, D.up2, D.down2].map(i => row(i)).join('')}</div>
      </div>
    </div>
    ${topbar('', { rightPin: pin(1, '⋯ 菜单：选择 / 全部已读 / 设置', ' pin-r') })}
    ${searchbar()}
  `)
  // 02c: channel warning banner.
  IOS.SCREENS['home-warn'] = () => phone(`
    <div class="body">
      ${head('通知', '3 条未读')}
      <div class="warnbar glass"><span class="dot warn"></span><span>通知权限已关闭，可能漏收</span><b>去修复${pin(1, '点"去修复"直接打开我的', ' pin-r')}</b></div>
      ${chips(0)}
      <div class="list">${homeCards()}</div>
    </div>
    ${topbar('warn', { avatarPin: pin(2, '头像带状态点：一眼看出通道有问题') })}
    ${searchbar()}
  `)
})()
