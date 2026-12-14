// Home screen states for Beep Up iOS.
// Rows: 02a (default), 02b (beep selected), 02c (channel warning), 02d (empty inbox).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, head, chips, topbar, searchbar, homeCards, D, row } = IOS

  // 02a: default home with chronological time-grouped feed.
  IOS.SCREENS['home-default'] = () => phone(`
    <div class="body">
      ${head('通知', '3 条未读')}
      ${chips(0)}
      <div class="list">${homeCards(pin(2, '按「今天 / 更早」时间倒序分组，每条标明所属 Beep；支持下拉刷新，离线时顶部提示', ' pin-r'))}</div>
    </div>
    ${topbar('', { avatarPin: pin(1, '实心单色头像 → 我的（通道健康检查与设置）') })}
    ${searchbar(pin(3, '搜索标题、正文和 beep 名称（需后端）'))}
  `)

  // 02b: single beep selected (beep pill hidden since title already names the beep).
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
      <div class="warnbar"><span class="dot warn"></span><span>通知权限已关闭，可能漏收</span><b>去修复${pin(1, '点"去修复"直接打开我的', ' pin-r')}</b></div>
      ${chips(0)}
      <div class="list">${homeCards()}</div>
    </div>
    ${topbar('warn', { avatarPin: pin(2, '头像带状态点：一眼看出通道有问题') })}
    ${searchbar()}
  `)

  // 02d: empty inbox after first pairing.
  IOS.SCREENS['home-empty'] = () => phone(`
    <div class="body">
      ${head('通知', '暂无未读')}
      <div class="empty-box">
        <div class="empty-ic">${I.bell}</div>
        <div class="ttl-s">还没有收到通知</div>
        <div class="meta">这台 iPhone 已成为通知渠道，发一条测试通知验证推送是否畅通。</div>
        <div class="btn round sm">发送测试通知${pin(1, '调用 POST /api/v1/channels/ios/test，秒验 APNs 推送链路', ' pin-r')}</div>
      </div>
    </div>
    ${topbar('')}
    ${searchbar()}
  `)
})()
