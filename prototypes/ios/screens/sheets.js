// Sheet screens for Beep Up iOS.
// Rows: 06a (me normal), 06b (me abnormal), 06c (settings), 06d (logout confirm).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, backdrop, BE } = IOS

  // Health check rows for "Me" sheet.
  const checks = abn => [
    ['通知权限', abn ? ['bad', '已关闭', '去开启'] : ['ok', '已允许']],
    ['APNs 令牌', ['ok', '已注册 · production']],
    ['渠道', ['ok', '在线 · 刚刚']],
    ['时效性通知', abn ? ['warn', '未开启', '去开启'] : ['ok', '已开启']],
  ].map(([k, [s, v, go]]) => `<div class="hi"><span class="dot ${s}"></span>${k}<span class="sub">${v}</span>${go ? `<span class="go">${go}</span>` : ''}</div>`).join('')

  // Compact icon segmented control (inline key-value row).
  const iconSeg = (icons, on) => `<div class="seg icon-seg">${icons.map((ic, i) => `<span class="${i === on ? 'on' : ''}">${ic}</span>`).join('')}</div>`

  // 06a: Me sheet (healthy).
  IOS.SCREENS['sheets-me-ok'] = () => phone(`${backdrop}
    <div class="sheet tall">
      <div class="grab"></div>
      <div class="sheet-hd"><span class="ttl-s">我的</span><span class="gbtn plain">${I.xmark}</span></div>
      <div class="profile"><div class="avatar-lg">J</div><div class="rel"><div class="ttl-s">john@example.com</div><div class="sub">工作区 john${pin(1, '1 台设备绑定 1 个工作区（网页批准时选择），切换需退出重配', ' pin-r')}</div></div></div>
      <div class="health"><div class="hd ok"><span class="dot ok"></span>通知通道正常${pin(2, '四项通道健康检查，全绿即可收通知')}</div>${checks(false)}</div>
      <div class="group">
        <div><span>本设备</span><span class="v">John 的 iPhone</span></div>
        <div><span>发送测试通知</span><span class="v">›</span></div>
        <div><span class="l">${I.gear}设置${pin(3, '头像 → 我的 → 设置，可 push 进入设置页；⋯ 菜单也可直达')}</span><span class="v">›</span></div>
      </div>
      <div class="group"><div><span class="t-bad">退出登录${pin(4, '退出即删除本机渠道')}</span></div></div>
    </div>
  `)

  // 06b: Me sheet (issues).
  IOS.SCREENS['sheets-me-warn'] = () => phone(`${backdrop}
    <div class="sheet tall">
      <div class="grab"></div>
      <div class="sheet-hd"><span class="ttl-s">我的</span><span class="gbtn plain">${I.xmark}</span></div>
      <div class="profile"><div class="avatar-lg">J</div><div><div class="ttl-s">john@example.com</div><div class="sub">工作区 john</div></div></div>
      <div class="health"><div class="hd"><span class="dot warn"></span>2 项需要处理，通知可能漏收${pin(1, '异常项会顶到首页提示条')}</div>${checks(true)}</div>
      <div class="group">
        <div><span>本设备</span><span class="v">John 的 iPhone</span></div>
        <div><span>发送测试通知</span><span class="v">›</span></div>
        <div><span class="l">${I.gear}设置</span><span class="v">›</span></div>
      </div>
      <div class="group"><div><span class="t-bad">退出登录</span></div></div>
    </div>
  `)

  // 06c: Settings sheet (compact key-value rows).
  IOS.SCREENS['sheets-settings'] = () => phone(`${backdrop}
    <div class="sheet tall">
      <div class="grab"></div>
      <div class="sheet-hd"><span class="ttl-s">设置</span><span class="gbtn plain">${I.xmark}</span></div>
      <div class="lab">通用</div>
      <div class="group">
        <div><span>外观</span>${iconSeg([I.themeAuto, I.sun, I.moon], 0)}${pin(1, '跟随系统 / 浅色 / 深色，图标分段选中即生效', ' pin-r')}</div>
        <div><span>语言</span><span class="picker-v">跟随系统 ${I.chevUD}${pin(2, 'iOS 原生菜单选择器：跟随系统 / 中文 / English', ' pin-r')}</span></div>
      </div>
      <div class="lab">通知</div>
      <div class="group"><div><span>系统通知设置${pin(3, '跳出 App 到 iOS 设置；App 桌面角标随已读自动同步清零')}</span><span class="v">↗</span></div></div>
      <div class="lab">服务器</div>
      <div class="group"><div><span>地址</span><span class="v code">beep.yuler.cc</span></div></div>
      <div class="sub" style="text-align:center;margin-top:16px">Beep Up · 版本号读自 VERSION</div>
    </div>
  `)

  // 06d: Logout confirmation.
  IOS.SCREENS['sheets-logout'] = () => phone(`${backdrop}
    <div class="sheet tall" style="filter:brightness(.92)"><div class="grab"></div><div class="sheet-hd"><span class="ttl-s">我的</span></div></div>
    <div class="dim-bg"></div>
    <div class="sysalert glass"><div class="ttl-s">退出登录？</div><div class="meta" style="margin-top:6px">退出后这台手机将不再收到通知，并从渠道列表移除。</div><div class="sysacts"><span>取消</span><span class="rel t-bad"><b>退出${pin(1, '确认后调用 DELETE /ios/connection')}</b></span></div></div>
  `)
})()
