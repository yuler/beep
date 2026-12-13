// Public & Auth screens for apps/web: Landing, Sign In (email + OTP), Device Auth.
;(function () {
  const { logo, ic, pin, frame, topbar } = window.W

  window.SCREENS['landing'] = v => {
    const isMob = v === 'mob'
    const body = `
      ${topbar(v, { public: true })}
      <div class="w-main">
        <div class="w-wrap">
          <section class="w-hero rel">
            <span class="w-pill muted rel">v0.3 · 全平台即时提醒与探针监控${pin(1, '极简顶部状态徽标，用 999px 胶囊替代旧版直角方框', 'pin-r')}</span>
            <h1 class="w-hero-title">重要事件发生时，第一时间 Beep 你</h1>
            <p class="w-sub" style="max-width:460px">网站宕机、证书到期、定时任务或一句话提醒——通过 iOS 推送、邮件与 Webhook 准时送达。</p>
            <div style="display:flex;gap:8px;margin-top:4px;${isMob ? 'width:100%;flex-direction:column' : ''}">
              <span class="w-btn primary lg${isMob ? ' block' : ''}">免费开始 ${ic.arrowR}</span>
              <span class="w-btn ghost lg${isMob ? ' block' : ''}">查看文档</span>
            </div>
          </section>

          <section class="w-story-grid">
            <div class="w-card w-card-pad rel">
              ${pin(2, '卡片改为 12px 圆角 + 低对比细描边与轻阴影，去直角硬边框', 'pin-in-r')}
              <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
                <span class="w-kicker">site-uptime · 异常与恢复</span>
                <span class="w-pill ok"><i class="w-dot ok"></i> 已恢复 · 142ms</span>
              </div>
              <div style="display:flex;flex-direction:column;gap:8px">
                <div class="w-notice bad"><i class="w-dot bad" style="margin-top:5px"></i><div><strong>beep.yuler.cc 返回 502</strong><div class="w-row-sub">02:14 · 已通过 iOS APNs + Email 告警</div></div></div>
                <div class="w-notice ok"><i class="w-dot ok" style="margin-top:5px"></i><div><strong>服务恢复正常 (200 OK)</strong><div class="w-row-sub">02:17 · 停机持续 3 分钟</div></div></div>
              </div>
            </div>
            <div class="w-card w-card-pad">
              <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
                <span class="w-kicker">自然语言提醒</span>
                <span class="w-pill muted">CLI / Web</span>
              </div>
              <div class="w-code-box code" style="margin-bottom:10px"><span>beep "周五 18:00 检查证书"</span>${ic.copy}</div>
              <div class="w-row-sub">自动解析时区与重复规则，到点准时触发，无需配置复杂 Cron。</div>
            </div>
          </section>

          ${isMob ? '' : `
          <section class="w-feat-grid">
            <div class="w-card w-card-pad"><div class="w-h2">探针 Beepers</div><div class="w-sub">开箱即用的可用性、SSL 到期与心跳探测。</div></div>
            <div class="w-card w-card-pad"><div class="w-h2">自托管 Runners</div><div class="w-sub">一条命令接入内网执行器，安全无公网暴露。</div></div>
            <div class="w-card w-card-pad"><div class="w-h2">多渠道触达</div><div class="w-sub">原生 iOS Beep Up、邮件与自定义 Webhook。</div></div>
          </section>`}
        </div>
      </div>`
    return frame(v, 'https://beep.yuler.cc/', body, [
      '极简公开顶栏 + 胶囊标签，去除了旧版 2px/4px 生硬线条感。',
      '叙事卡片采用 12px 圆角与微分层背景，语义色仅点缀告警与恢复节点。',
    ])
  }

  window.SCREENS['sign-email'] = v => {
    const body = `
      ${topbar(v, { back: true, minimal: true })}
      <div class="w-auth-stage">
        <div class="w-card w-auth-card rel">
          ${pin(1, '登录卡片收口为 380px 居中圆角表面，深浅模式靠背景微分层区分', 'pin-in-r')}
          <div style="display:flex;flex-direction:column;gap:6px">
            <div style="display:flex;align-items:center;gap:8px;margin-bottom:2px">${logo}<span style="font-weight:600;font-size:15px">Beep</span></div>
            <h1 class="w-h1">登录到 Beep</h1>
            <p class="w-sub">输入邮箱，我们将发送 6 位一次性验证码与魔法链接。</p>
          </div>
          <div class="w-field">
            <label class="w-label">邮箱地址</label>
            <div class="w-input focus rel">${ic.mail}<span>john@example.com</span>${pin(2, '输入框 8px 圆角，聚焦态使用 1px ink 描边 + 柔和外光晕', 'pin-r')}</div>
          </div>
          <span class="w-btn primary lg block">继续 ${ic.arrowR}</span>
          <div class="w-row-sub" style="text-align:center">首次登录将自动为你创建个人工作区</div>
        </div>
      </div>`
    return frame(v, 'https://beep.yuler.cc/sign', body, [
      '居中单卡登录（380px），与 Rails 服务端登录页共用同一套控件与圆角规范。',
      '聚焦态由 2px 偏置直角外框改为柔和 3px 半透明光晕。',
    ])
  }

  window.SCREENS['sign-otp'] = v => {
    const body = `
      ${topbar(v, { back: true, minimal: true })}
      <div class="w-auth-stage">
        <div class="w-card w-auth-card">
          <div style="display:flex;flex-direction:column;gap:6px">
            <span class="w-kicker">验证邮箱</span>
            <h1 class="w-h1">输入 6 位验证码</h1>
            <p class="w-sub">已发送至 <strong style="color:var(--w-ink)">john@example.com</strong></p>
          </div>
          <div class="w-otp-row rel">
            <span class="w-otp-cell filled">4</span>
            <span class="w-otp-cell filled">8</span>
            <span class="w-otp-cell filled">2</span>
            <span class="w-otp-cell active">9</span>
            <span class="w-otp-cell"></span>
            <span class="w-otp-cell"></span>
            ${pin(1, '6 格独立 8px 圆角 OTP 框，已填格微灰底，当前格柔和聚焦光晕', 'pin-r')}
          </div>
          <span class="w-btn primary lg block">验证并进入</span>
          <div style="display:flex;justify-content:space-between;font-size:12px;color:var(--w-muted)">
            <span>← 更换邮箱</span>
            <span>42s 后可重发</span>
          </div>
        </div>
      </div>`
    return frame(v, 'https://beep.yuler.cc/sign/verify', body, [
      'OTP 格使用 8px 圆角与清晰三态（空 / 已填 / 当前聚焦），填满 6 位自动提交。',
    ])
  }

  window.SCREENS['device-auth'] = v => {
    const body = `
      ${topbar(v, { ws: true })}
      <div class="w-auth-stage">
        <div class="w-card w-auth-card rel">
          ${pin(1, 'CLI / iOS / Runner 设备授权统一走此卡片，清晰核对设备码与终端名称', 'pin-in-r')}
          <div style="display:flex;align-items:center;gap:10px">
            <span class="w-icon-btn bordered" style="width:36px;height:36px">${ic.term}</span>
            <div>
              <h1 class="w-h2" style="font-size:16px">授权 CLI 设备登录</h1>
              <div class="w-row-sub">核对终端显示的 8 位设备码</div>
            </div>
          </div>
          <div class="w-code-box code" style="justify-content:center;font-size:20px;letter-spacing:0.14em;padding:14px">WDJB-MJHT</div>
          <div class="w-field">
            <label class="w-label">设备备注名</label>
            <div class="w-input"><span>MacBook Pro · yuler</span></div>
          </div>
          <div style="display:flex;gap:8px">
            <span class="w-btn ghost lg" style="flex:1">拒绝</span>
            <span class="w-btn primary lg" style="flex:1.4">批准授权</span>
          </div>
        </div>
      </div>`
    return frame(v, 'https://beep.yuler.cc/device/cli?code=WDJB-MJHT', body, [
      '设备码采用等宽大字居中柔和底块，主次操作按钮（批准 / 拒绝）层次分明。',
    ])
  }
})()
