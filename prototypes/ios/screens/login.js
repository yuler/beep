// Login screen states for Beep Up iOS.
// Each state is its own row: 01a (idle), 01b (waiting), 01c (copied), 01d (approved), 01e (removed).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin } = IOS

  // Shared login shell: logo + gradient background + panel.
  const shell = panel => phone(`
    <div class="body" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="brand">${I.logo}<div class="ttl" style="margin-top:10px">Beep Up</div><div class="meta">不错过任何一次 beep</div></div>
      <div class="panel glass">${panel}</div>
    </div>`)

  // 01a: initial login prompt.
  IOS.SCREENS['login-idle'] = () => shell(`
    <div class="meta" style="margin-bottom:14px">登录后这台 iPhone 会成为你的一个通知渠道。</div>
    <div class="btn round">登录 / 配对此 iPhone${pin(1, '点这个开始配对：生成一次性设备码', ' pin-r')}</div>
    <div class="sub" style="margin-top:12px;text-align:center">高级 · 服务器 beep.yuler.cc</div>
  `)

  // 01b: waiting for approval (code displayed).
  IOS.SCREENS['login-waiting'] = () => shell(`
    <div class="meta">在手机或已登录的电脑上批准</div>
    <div class="code-big code" style="margin:6px 0 2px">KQ7M-4TZP${pin(1, '六位配对码，同时也在链接里')}</div>
    <div class="sub mono code">beep.yuler.cc/device</div>
    <div class="acts2" style="margin-top:14px">
      <div class="btn round sm">${I.globe}打开网页${pin(2, '点登录即自动打开带 code 的网页')}</div>
      <div class="btn round sm ghost">${I.copy}复制链接${pin(3, '去已登录的电脑浏览器粘贴', ' pin-r')}</div>
    </div>
    <div class="meta waitline"><span class="spin"></span>等待批准… <span class="sub">9:42 后过期</span>${pin(4, '回前台自动轮询；批准后经 Universal Link 跳回', ' pin-r')}</div>
    <div class="sub" style="text-align:center;margin-top:10px">取消</div>
  `)

  // 01c: link copied feedback.
  IOS.SCREENS['login-copied'] = () => shell(`
    <div class="meta">在手机或已登录的电脑上批准</div>
    <div class="code-big code" style="margin:6px 0 2px">KQ7M-4TZP</div>
    <div class="sub mono code">beep.yuler.cc/device</div>
    <div class="acts2" style="margin-top:14px">
      <div class="btn round sm">${I.globe}打开网页</div>
      <div class="btn round sm ghost done">${I.check}已复制${pin(1, '按钮短暂变为"已复制"，约 2 秒后恢复', ' pin-r')}</div>
    </div>
    <div class="meta waitline"><span class="spin"></span>等待批准… <span class="sub">9:42 后过期</span></div>
    <div class="sub" style="text-align:center;margin-top:10px">取消</div>
  `)

  // 01d: approved, requesting notification permission.
  IOS.SCREENS['login-approved'] = () => phone(`
    <div class="body" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="brand">${I.logo}<div class="ttl" style="margin-top:10px">已配对${pin(1, '渠道已建立，接下来注册 APNs 令牌')}</div><div class="meta">John 的 iPhone · john</div></div>
    </div>
    <div class="dim-bg"></div>
    <div class="sysalert glass"><div class="ttl-s">"Beep Up"想给你发送通知</div><div class="meta" style="margin-top:6px">通知可能包括提醒、声音和图标标记。</div><div class="sysacts"><span>不允许</span><span class="rel"><b>允许</b>${pin(2, '立即请求通知权限；拒绝也能进首页，但会漏收')}</span></div></div>
  `)

  // 01e: device removed (401 / channel disabled).
  IOS.SCREENS['login-removed'] = () => shell(`
    <div class="notice bad"><span class="dot bad"></span>此设备已被移除，请重新登录${pin(1, '渠道在网页上被删或令牌失效 → 回到登录页并说明原因')}</div>
    <div class="meta" style="margin:10px 0 14px">重新登录会生成新的配对码。</div>
    <div class="btn round">重新登录</div>
  `)
})()
