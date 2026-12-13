// Server-rendered Rails (core/) views: Sign In, Magic Link OTP, Team Join, Account Picker.
;(function () {
  const { logo, ic, pin, frame, topbar } = window.W

  window.SCREENS['rails-sign'] = v => {
    const isMob = v === 'mob'
    const inner = isMob
      ? `<div class="w-card w-auth-card rel">
          ${pin(1, 'Rails 登录页彻底告别 0px 直角与黑底白框，与 apps/web 共用同一套 Token', 'pin-in-r')}
          <div style="display:flex;align-items:center;gap:8px">${logo}<span style="font-weight:600">beep · core</span></div>
          <div><h1 class="w-h1">登录到工作区</h1><p class="w-sub">输入邮箱获取一次性验证码。</p></div>
          <div class="w-field"><label class="w-label">Email address</label><div class="w-input focus">${ic.mail}<span>you@example.com</span></div></div>
          <span class="w-btn primary lg block">Continue ${ic.arrowR}</span>
          <div class="w-row-sub" style="text-align:center">继续即表示同意服务条款</div>
        </div>`
      : `<div class="w-rails-split">
          <div class="w-rails-story rel">
            ${pin(1, '桌面端保留 Rails 现有左右双栏叙事结构，但用 12px 柔和次级表面替代生硬直角分栏', 'pin-in-r')}
            <div style="display:flex;align-items:center;gap:8px">${logo}<span style="font-weight:600;font-size:14px">beep</span><span class="w-pill muted">core</span></div>
            <div>
              <div class="w-kicker" style="margin-bottom:6px">Passwordless access</div>
              <h1 class="w-h1" style="font-size:24px;margin-bottom:8px">Sign in to your workspace.</h1>
              <p class="w-sub">输入与你账号关联的邮箱，我们将发送 6 位一次性验证码，无需记忆密码。</p>
            </div>
            <div style="display:flex;flex-direction:column;gap:8px">
              <div class="w-card" style="padding:10px 12px;display:flex;align-items:center;justify-content:space-between"><span style="display:flex;align-items:center;gap:8px"><i class="w-dot ok"></i><span style="font-weight:500">site-uptime · beep.yuler.cc</span></span><span class="w-pill ok">200 OK</span></div>
              <div class="w-card" style="padding:10px 12px;display:flex;align-items:center;justify-content:space-between"><span style="display:flex;align-items:center;gap:8px"><i class="w-dot warn"></i><span style="font-weight:500">ssl-expiry · yuler.dev</span></span><span class="w-pill warn">12d left</span></div>
            </div>
          </div>
          <div class="w-card w-auth-card" style="max-width:none;justify-content:center">
            <div><h2 class="w-h1" style="font-size:19px">Welcome back</h2><p class="w-sub">Use the email connected to your account.</p></div>
            <div class="w-field">
              <label class="w-label">Email address</label>
              <div class="w-input focus">${ic.mail}<span>john@example.com</span></div>
            </div>
            <span class="w-btn primary lg block">Continue ${ic.arrowR}</span>
            <div class="w-row-sub">By continuing, you agree to our Terms of Service.</div>
          </div>
        </div>`

    return frame(v, 'https://core.beep.yuler.cc/session/new', topbar(v, { minimal: true }) + `<div class="w-auth-stage">${inner}</div>`, [
      'core/app/assets/stylesheets/theme.css 同步升级为 12px/8px 圆角 + 语义色 Token，消除与 apps/web 的割裂感。',
    ])
  }

  window.SCREENS['rails-otp'] = v => {
    const body = `
      ${topbar(v, { minimal: true })}
      <div class="w-auth-stage">
        <div class="w-card w-auth-card rel">
          ${pin(1, 'Rails 魔法链接验证码页与 apps/web /sign/verify 视觉完全一致', 'pin-in-r')}
          <div>
            <h1 class="w-h1">Verification Code</h1>
            <p class="w-sub">Enter the 6-digit code sent to your email.</p>
          </div>
          <div class="w-field">
            <label class="w-label">Code</label>
            <div class="w-otp-row">
              <span class="w-otp-cell filled">7</span>
              <span class="w-otp-cell filled">3</span>
              <span class="w-otp-cell active">1</span>
              <span class="w-otp-cell"></span>
              <span class="w-otp-cell"></span>
              <span class="w-otp-cell"></span>
            </div>
            <span class="w-row-sub">Check your inbox and spam folder</span>
          </div>
          <span class="w-btn primary lg block">Verify</span>
          <div class="w-notice warn">
            <i class="w-dot warn" style="margin-top:5px"></i>
            <div><strong>Development Mode</strong><div class="mono" style="font-weight:600;margin-top:2px">731904</div></div>
          </div>
        </div>
      </div>`
    return frame(v, 'https://core.beep.yuler.cc/session/magic_link', body, [
      '保留开发环境魔法链接验证码提示条，改用柔和圆角 Notice 卡片。',
    ])
  }

  window.SCREENS['rails-join'] = v => {
    const body = `
      ${topbar(v, { minimal: true })}
      <div class="w-auth-stage">
        <div class="w-card w-auth-card rel" style="text-align:center;align-items:center">
          ${pin(1, '团队邀请加入卡：清晰展示账号名、简介、当前登录态与主按钮', 'pin-in-r')}
          <span class="w-ws-dot" style="width:44px;height:44px;border-radius:12px;font-size:18px">A</span>
          <div>
            <h1 class="w-h1">Join Acme Ops</h1>
            <p class="w-sub">生产环境告警与值班监控工作区</p>
          </div>
          <span class="w-pill muted">Signed in as john@example.com</span>
          <span class="w-btn primary lg block">Join account</span>
          <span class="w-row-sub">不是你的账号？切换登录</span>
        </div>
      </div>`
    return frame(v, 'https://core.beep.yuler.cc/join/ACME-2026', body, [
      '居中单卡展示团队标识与当前登录身份，未登录态则将主按钮切换为 Login。',
    ])
  }

  window.SCREENS['rails-accounts'] = v => {
    const isMob = v === 'mob'
    const accounts = [
      { name: 'yuler', slug: '/yuler', desc: '个人监控与提醒工作区', last: true, role: 'Admin' },
      { name: 'Acme Ops', slug: '/acme-ops', desc: '生产环境探针与值班通知', last: false, role: 'Admin' },
      { name: 'Staging Lab', slug: '/staging', desc: '测试环境心跳检查', last: false, role: 'Member' },
    ]
    const listHtml = isMob
      ? `<div class="w-card">${accounts.map(a => `
          <div class="w-list-row">
            <div>
              <div class="w-row-title">${a.name} ${a.last ? '<span class="w-pill ok" style="margin-left:4px">上次使用</span>' : ''}</div>
              <div class="w-row-sub mono">${a.slug}</div>
            </div>
            <span class="w-btn ghost sm">进入</span>
          </div>`).join('')}</div>`
      : `<div class="w-card rel" style="overflow:hidden">
          ${pin(1, 'Rails 账号列表页改用与 apps/web 一致的圆角无竖线表格 + 胶囊徽标', 'pin-in-r')}
          <table class="w-table">
            <thead><tr><th>名称</th><th>Slug</th><th>说明</th><th>管理</th></tr></thead>
            <tbody>
              ${accounts.map(a => `<tr>
                <td><span class="w-row-title">${a.name}</span> ${a.last ? '<span class="w-pill ok" style="margin-left:6px">上次使用</span>' : ''}</td>
                <td class="w-row-sub mono">${a.slug}</td>
                <td class="w-row-sub">${a.desc}</td>
                <td class="w-row-sub">${a.role === 'Admin' ? 'Settings · Invitations' : 'Member'}</td>
              </tr>`).join('')}
            </tbody>
          </table>
        </div>`

    const body = `
      ${topbar(v, { minimal: true })}
      <div class="w-main">
        <div class="w-wrap">
          <div class="w-page-hd">
            <div>
              <h1 class="w-h1">Choose Your Account</h1>
              <div class="w-sub">上次使用：yuler — 选择工作区继续，或创建新账号</div>
            </div>
            <span class="w-btn primary${isMob ? ' block' : ''}">${ic.plus} Create Account</span>
          </div>
          ${listHtml}
        </div>
      </div>`
    return frame(v, 'https://core.beep.yuler.cc/my/accounts', body, [
      'Rails 账号选择器与 apps/web 列表页视觉同源，支持一键进入与快速跳转设置/邀请。',
    ])
  }
})()
