// Login screen states for Beep Up iOS.
// Each state is its own row: 01a (idle), 01b (waiting), 01c (copied), 01d (scan qr), 01e (approved), 01f (removed).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, BE } = IOS

  // Centered login layout (no bottom panel box).
  const centerBody = (actions, cls = '') => `
    <div class="body ${cls}" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="login-center">
        <div class="login-brand">
          ${I.logo}
          <div class="ttl" style="margin-top:12px">Beep Up</div>
          <div class="meta" style="margin-top:4px">不错过任何一次 beep</div>
        </div>
        <div class="login-actions">${actions}</div>
      </div>
    </div>`

  // Idle actions (reused as blurred backdrop behind the auth sheet).
  const idleActions = (withPin = false) => `
    <div class="meta">登录后这台 iPhone 会成为你的一个通知渠道。</div>
    <div class="btn round">登录 / 配对此 iPhone${withPin ? pin(1, '点这个拉起授权码 Sheet，开始配对', ' pin-r') : ''}</div>
    <div class="btn round sm ghost">${I.qr}扫码配对${withPin ? pin(2, '扫电脑网页端「添加 iOS 渠道」二维码，复用 Channel::Authorization', ' pin-r') : ''}</div>
    <div class="sub">高级 · 服务器 beep.yuler.cc</div>`

  // Non-dismissible auth sheet shell (no grabber; explicit × close only).
  const authSheet = (title, closePin, content) => phone(`
    ${centerBody(idleActions(false), 'blur')}
    <div class="dim-bg"></div>
    <div class="sheet auth">
      <div class="sheet-hd">
        <span class="ttl-s">${title}</span>
        <span class="gbtn plain">${I.xmark}${closePin}</span>
      </div>
      ${content}
    </div>
  `)

  // 01a: initial login prompt (centered directly on screen).
  IOS.SCREENS['login-idle'] = () => phone(centerBody(idleActions(true)))

  // 01b: waiting for approval inside a non-dismissible sheet.
  IOS.SCREENS['login-waiting'] = () => authSheet(
    '配对此 iPhone',
    pin(1, '只能点 × 主动关闭，禁止点空白或下滑误关（interactiveDismissDisabled）', ' pin-r'),
    `
      <div class="meta">在手机或已登录的电脑浏览器上批准此设备</div>
      <div class="login-code-box">
        <div class="code-big code">KQ7M-4TZP${pin(2, '八位配对码，同时也在链接里')}</div>
        <div class="sub mono code" style="margin-top:4px">beep.yuler.cc/device</div>
      </div>
      <div class="acts2">
        <div class="btn round sm">${I.globe}打开网页${pin(3, '以 App 内 Safari Sheet（ASWebAuthenticationSession，类似 X）打开，批准时选工作区并自动回调关窗')}</div>
        <div class="btn round sm ghost">${I.copy}复制链接${pin(4, '去已登录的电脑浏览器粘贴', ' pin-r')}</div>
      </div>
      <div class="meta waitline"><span class="spin"></span>等待批准… <span class="sub">9:42 后过期</span>${pin(5, '回前台自动轮询；批准后经 Universal Link 跳回', ' pin-r')}</div>
    `
  )

  // 01c: link copied feedback inside the same auth sheet.
  IOS.SCREENS['login-copied'] = () => authSheet(
    '配对此 iPhone',
    '',
    `
      <div class="meta">在手机或已登录的电脑浏览器上批准此设备</div>
      <div class="login-code-box">
        <div class="code-big code">KQ7M-4TZP</div>
        <div class="sub mono code" style="margin-top:4px">beep.yuler.cc/device</div>
      </div>
      <div class="acts2">
        <div class="btn round sm">${I.globe}打开网页</div>
        <div class="btn round sm ghost done">${I.check}已复制${pin(1, '按钮短暂变为"已复制"，约 2 秒后恢复', ' pin-r')}</div>
      </div>
      <div class="meta waitline"><span class="spin"></span>等待批准… <span class="sub">9:42 后过期</span></div>
    `
  )

  // 01d: scan QR code from web dashboard (presented as a sheet).
  IOS.SCREENS['login-scan'] = () => phone(`
    ${centerBody(idleActions(false), 'blur')}
    <div class="dim-bg"></div>
    <div class="sheet scan">
      <div class="grab"></div>
      <div class="sheet-hd">
        <span class="ttl-s">扫码配对</span>
        <span class="gbtn plain">${I.xmark}</span>
      </div>
      <div class="scan-view">
        <div class="scan-frame">
          <div class="scan-line"></div>
        </div>
      </div>
      <div class="scan-hint">
        扫描网页端二维码完成配对 ${BE}${pin(1, 'Sheet 内嵌相机扫码，对准网页端「添加 iOS 渠道」二维码直接换取 token（复用 Channel::Authorization）', ' pin-r')}
        <div class="sub" style="margin-top:6px;color:rgba(255,255,255,0.55)">在网页端选择工作区并生成预批准码</div>
      </div>
    </div>
  `)

  // 01e: approved, requesting notification permission.
  IOS.SCREENS['login-approved'] = () => phone(`
    <div class="body" style="background:linear-gradient(165deg,var(--wash),var(--p-ground) 62%)">
      <div class="brand">${I.logo}<div class="ttl" style="margin-top:10px">已配对${pin(1, '渠道已建立，接下来注册 APNs 令牌')}</div><div class="meta">John 的 iPhone · john</div></div>
    </div>
    <div class="dim-bg"></div>
    <div class="sysalert glass"><div class="ttl-s">"Beep Up"想给你发送通知</div><div class="meta" style="margin-top:6px">通知可能包括提醒、声音和图标标记。</div><div class="sysacts"><span>不允许</span><span class="rel"><b>允许</b>${pin(2, '立即请求通知权限；拒绝也能进首页，但会漏收')}</span></div></div>
  `)

  // 01f: device removed (401 / channel disabled) — centered layout matching idle.
  IOS.SCREENS['login-removed'] = () => phone(centerBody(`
    <div class="notice bad"><span class="dot bad"></span>此设备已被移除，请重新登录${pin(1, '渠道在网页上被删或令牌失效 → 回到居中登录页并说明原因')}</div>
    <div class="meta">重新登录会生成新的配对码。</div>
    <div class="btn round">重新登录${pin(2, '同样居中，点击拉起不可误关的授权码 Sheet', ' pin-r')}</div>
    <div class="btn round sm ghost">${I.qr}扫码配对</div>
    <div class="sub">高级 · 服务器 beep.yuler.cc</div>
  `))
})()
