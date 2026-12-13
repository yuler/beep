// Ops & Settings screens for apps/web: Runners, Settings (General + Channels).
;(function () {
  const { ic, pin, consoleShell } = window.W

  window.SCREENS['runners'] = v => {
    const isMob = v === 'mob'
    const content = `
      <div class="w-page-hd">
        <div><h1 class="w-h1">Runners 执行器</h1><div class="w-sub">在任意服务器或本机运行 beep runner 执行内网探测</div></div>
        <span class="w-btn primary${isMob ? ' block' : ''}">${ic.plus} 注册 Runner</span>
      </div>

      <div class="w-card w-card-pad rel">
        ${pin(1, '安装命令卡片采用柔和次级底块（--w-surface-2），支持一键复制', 'pin-in-r')}
        <div class="w-h2" style="margin-bottom:4px">快速接入</div>
        <div class="w-row-sub" style="margin-bottom:10px">在目标主机执行以下命令，通过设备授权绑定到当前工作区：</div>
        <div class="w-code-box code"><span>curl -fsSL https://beep.yuler.cc/install.sh | sh &amp;&amp; beep runner login</span>${ic.copy}</div>
      </div>

      <div class="w-card">
        <div class="w-card-hd"><span class="w-h2">已连接执行器 (3)</span><span class="w-pill ok"><i class="w-dot ok"></i> 2 在线</span></div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot ok"></i><div><div class="w-row-title">hk-edge-01</div><div class="w-row-sub mono">v0.3.8 · linux/arm64 · 12s 前心跳</div></div></div>
          <span class="w-btn ghost sm">管理</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot ok"></i><div><div class="w-row-title">mac-studio-home</div><div class="w-row-sub mono">v0.3.8 · darwin/arm64 · 8s 前心跳</div></div></div>
          <span class="w-btn ghost sm">管理</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot"></i><div><div class="w-row-title">tokyo-backup</div><div class="w-row-sub mono">v0.3.5 · 离线 2 天</div></div></div>
          <span class="w-pill muted">离线</span>
        </div>
      </div>`

    return consoleShell(v, 'runners', 'https://beep.yuler.cc/yuler/runners', content, {
      notes: [
        '安装命令区用低对比圆角代码块替代硬线框，在线状态以 6px 绿点/灰点直观区分。',
      ],
    })
  }

  window.SCREENS['settings-general'] = v => {
    const isMob = v === 'mob'
    const content = `
      <div class="w-page-hd">
        <div><h1 class="w-h1">工作区设置</h1><div class="w-sub">管理工作区名称、默认时区与通知渠道</div></div>
      </div>
      <div class="w-seg rel" style="align-self:flex-start">
        ${pin(1, 'Segmented 控制器改用 10px 柔和外槽 + 7px 白/暗色浮起滑块（Linear 风格）', 'pin-r')}
        <span class="on">通用</span>
        <span>通知渠道</span>
      </div>

      <div class="w-card w-card-pad" style="display:flex;flex-direction:column;gap:14px;max-width:${isMob ? '100%' : '560px'}">
        <div class="w-field">
          <label class="w-label">工作区名称</label>
          <div class="w-input"><span>yuler</span></div>
        </div>
        <div class="w-field">
          <label class="w-label">Slug 地址</label>
          <div class="w-input"><span class="ph">beep.yuler.cc/</span><span>yuler</span></div>
        </div>
        <div class="w-field">
          <label class="w-label">默认时区</label>
          <div class="w-input" style="justify-content:space-between"><span>Asia/Shanghai (UTC+8)</span>${ic.chevDown}</div>
        </div>
        <div style="display:flex;justify-content:flex-end;padding-top:4px">
          <span class="w-btn primary${isMob ? ' block' : ''}">保存更改</span>
        </div>
      </div>

      ${isMob ? '' : `
      <div class="w-card w-card-pad" style="max-width:560px;border-color:color-mix(in srgb, var(--w-bad) 25%, var(--w-border));display:flex;justify-content:space-between;align-items:center;gap:12px">
        <div><div class="w-h2" style="color:var(--w-bad)">删除工作区</div><div class="w-row-sub">不可逆操作，将清除全部 Beep、探针与执行记录。</div></div>
        <span class="w-btn danger">删除工作区</span>
      </div>`}`

    return consoleShell(v, 'settings', 'https://beep.yuler.cc/yuler/settings/general', content, {
      notes: [
        '设置表单限制最大宽度 560px 提升桌面阅读舒适度；危险操作区用柔和红色描边与浅红按钮区分。',
      ],
    })
  }

  window.SCREENS['settings-channels'] = v => {
    const content = `
      <div class="w-page-hd">
        <div><h1 class="w-h1">工作区设置</h1><div class="w-sub">配置告警送达渠道并发送测试消息</div></div>
      </div>
      <div class="w-seg" style="align-self:flex-start">
        <span>通用</span>
        <span class="on">通知渠道</span>
      </div>

      <div class="w-card rel">
        ${pin(1, '渠道列表统一收进一张 12px 圆角分组卡，开关与测试按钮右对齐', 'pin-in-r')}
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px">
            <span class="w-icon-btn bordered">${ic.bell}</span>
            <div><div class="w-row-title">Beep Up · iOS APNs</div><div class="w-row-sub">iPhone 16 Pro · 已绑定</div></div>
          </div>
          <div style="display:flex;align-items:center;gap:8px"><span class="w-btn ghost sm">测试</span><span class="w-switch on"><i></i></span></div>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px">
            <span class="w-icon-btn bordered">${ic.mail}</span>
            <div><div class="w-row-title">Email 邮件通知</div><div class="w-row-sub">john@example.com</div></div>
          </div>
          <div style="display:flex;align-items:center;gap:8px"><span class="w-btn ghost sm">测试</span><span class="w-switch on"><i></i></span></div>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px">
            <span class="w-icon-btn bordered">${ic.globe}</span>
            <div><div class="w-row-title">Webhook 回调</div><div class="w-row-sub">尚未配置 Endpoint</div></div>
          </div>
          <div style="display:flex;align-items:center;gap:8px"><span class="w-btn subtle sm">添加</span><span class="w-switch"><i></i></span></div>
        </div>
      </div>`

    return consoleShell(v, 'settings', 'https://beep.yuler.cc/yuler/settings/channels', content, {
      notes: [
        '每个渠道行支持独立开关（胶囊 Switch）与一键发送测试通知。',
      ],
    })
  }
})()
