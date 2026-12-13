// Workspace Console screens for apps/web: Overview, Beeps (list + detail), Beepers.
;(function () {
  const { ic, pin, consoleShell } = window.W

  window.SCREENS['overview'] = v => {
    const isMob = v === 'mob'
    const bars = [
      [62, 0, 'Mon'], [74, 4, 'Tue'], [68, 0, 'Wed'], [82, 0, 'Thu'],
      [78, 8, 'Fri'], [70, 0, 'Sat'], [86, 0, 'Sun'],
    ]
    const content = `
      <div class="w-page-hd">
        <div>
          <h1 class="w-h1">yuler 工作区</h1>
          <div class="w-sub">系统稳定性概览、活跃监控与最近触发记录</div>
        </div>
        <span class="w-btn primary${isMob ? ' block' : ''} rel">${ic.plus} 快速新建 Beep${pin(1, '主操作保持单色 solid 按钮（8px 圆角），移动端通栏展示', 'pin-r')}</span>
      </div>

      <div class="w-kpi-grid rel">
        ${pin(2, '4 列 KPI 卡片（移动 2×2），12px 圆角 + 低对比描边，仅状态点带语义色', 'pin-in-r')}
        <div class="w-card w-kpi"><span class="w-kicker">活跃 Beeps</span><span class="w-kpi-v">18</span><span class="w-kpi-d"><i class="w-dot ok"></i> 全部正常</span></div>
        <div class="w-card w-kpi"><span class="w-kicker">7 日送达率</span><span class="w-kpi-v">99.6%</span><span class="w-kpi-d" style="color:var(--w-ok)">+0.4% 较上周</span></div>
        <div class="w-card w-kpi"><span class="w-kicker">在线 Runners</span><span class="w-kpi-v">3 / 3</span><span class="w-kpi-d"><i class="w-dot ok"></i> 心跳正常</span></div>
        <div class="w-card w-kpi"><span class="w-kicker">近 24h 告警</span><span class="w-kpi-v">1</span><span class="w-kpi-d" style="color:var(--w-warn)">已自动恢复</span></div>
      </div>

      <div class="w-card w-card-pad">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px">
          <div><div class="w-h2">触发趋势</div><div class="w-row-sub">成功送达与异常次数分布</div></div>
          <div class="w-seg"><span>24h</span><span class="on">7d</span></div>
        </div>
        <div class="w-chart-bars">
          ${bars.map(([ok, bad, d]) => `<div class="w-bar-col">${bad ? `<div class="w-bar-bad" style="height:${bad}px"></div>` : ''}<div class="w-bar-ok" style="height:${Math.round(ok * 0.72)}px"></div><span class="w-bar-lbl">${d}</span></div>`).join('')}
        </div>
      </div>

      ${isMob ? '' : `
      <div class="w-card">
        <div class="w-card-hd"><span class="w-h2">最近动态</span><span class="w-row-sub">查看全部 →</span></div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot ok"></i><div><div class="w-row-title">beep.yuler.cc 恢复正常</div><div class="w-row-sub">site-uptime · APNs 已送达</div></div></div>
          <span class="w-row-sub mono">02:17</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot bad"></i><div><div class="w-row-title">beep.yuler.cc HTTP 502</div><div class="w-row-sub">site-uptime · 触发告警</div></div></div>
          <span class="w-row-sub mono">02:14</span>
        </div>
      </div>`}`

    return consoleShell(v, 'overview', 'https://beep.yuler.cc/yuler', content, {
      barPin: pin(3, '保留 Vercel 风格顶栏 + 横向 Subnav，去掉硬朗 1px 重色底线，改为 7% 低对比细线', 'pin-in'),
      notes: [
        '主操作保持单色 solid 8px 圆角；移动端自动切换通栏按钮与 2×2 KPI 网格。',
        'KPI 与趋势图用微分层卡片承载，语义色克制地只出现在状态点与失败柱段。',
        '顶栏 + 横向 Subnav 结构与现有信息架构一致，过渡成本最低。',
      ],
    })
  }

  window.SCREENS['beeps-list'] = v => {
    const isMob = v === 'mob'
    const rows = [
      { name: '主站可用性监控', sub: '每 1 分钟 · site-uptime', pill: 'ok', st: '正常', next: '02:46', ch: 'APNs · Email' },
      { name: '数据库每日备份检查', sub: '每天 03:00 · runner-hk', pill: 'live', st: '执行中', next: '正在运行', ch: 'APNs' },
      { name: 'SSL 证书到期提醒', sub: 'yuler.dev · 剩余 12 天', pill: 'warn', st: '即将到期', next: '明天 09:00', ch: 'Email' },
      { name: '周五晚发版提醒', sub: '单次提醒 · 自然语言', pill: 'muted', st: '已完成', next: '昨日 18:00', ch: 'APNs' },
    ]
    const listHtml = isMob
      ? `<div class="w-card">${rows.map(r => `
          <div class="w-list-row">
            <div style="min-width:0">
              <div class="w-row-title">${r.name}</div>
              <div class="w-row-sub">${r.sub}</div>
            </div>
            <div style="display:flex;flex-direction:column;align-items:flex-end;gap:4px">
              <span class="w-pill ${r.pill}">${r.st}</span>
              <span class="w-row-sub mono">${r.next}</span>
            </div>
          </div>`).join('')}</div>`
      : `<div class="w-card rel" style="overflow:hidden">
          ${pin(2, '桌面端数据表包在 12px 圆角卡片内，无竖向网格线，仅保留柔和横向分隔', 'pin-in-r')}
          <table class="w-table">
            <thead><tr><th>名称与规则</th><th>状态</th><th>通知渠道</th><th>下次触发</th></tr></thead>
            <tbody>
              ${rows.map(r => `<tr>
                <td><div class="w-row-title">${r.name}</div><div class="w-row-sub">${r.sub}</div></td>
                <td><span class="w-pill ${r.pill}">${r.pill === 'live' ? '<i class="w-dot ink"></i>' : ''}${r.st}</span></td>
                <td class="w-row-sub">${r.ch}</td>
                <td class="w-row-sub mono">${r.next}</td>
              </tr>`).join('')}
            </tbody>
          </table>
        </div>`

    const content = `
      <div class="w-page-hd">
        <div><h1 class="w-h1">Beeps</h1><div class="w-sub">管理定时提醒、探针规则与执行记录</div></div>
        <span class="w-btn primary${isMob ? ' block' : ''}">${ic.plus} 新建 Beep</span>
      </div>
      <div style="display:flex;justify-content:space-between;align-items:center;gap:10px;${isMob ? 'flex-direction:column;align-items:stretch' : ''}">
        <div class="w-chips rel">
          ${pin(1, '状态筛选改为 Linear 风格胶囊 Chip，选中态高对比反色')}
          <span class="w-chip on">活跃 18</span>
          <span class="w-chip">执行中 1</span>
          <span class="w-chip">循环 12</span>
          <span class="w-chip">已完成</span>
          <span class="w-chip">全部</span>
        </div>
        <div class="w-input" style="${isMob ? 'width:100%' : 'width:220px;height:32px'}">${ic.search}<span class="ph">搜索 Beep…</span></div>
      </div>
      ${listHtml}`

    return consoleShell(v, 'beeps', 'https://beep.yuler.cc/yuler/beeps', content, {
      notes: [
        '筛选标签采用 999px 胶囊，搭配紧凑搜索框。',
        '桌面端采用去竖线的圆角数据表；移动端自动折叠为多行卡片列表。',
      ],
    })
  }

  window.SCREENS['beeps-detail'] = v => {
    const isMob = v === 'mob'
    const content = `
      <div class="w-page-hd">
        <div>
          <div style="display:flex;align-items:center;gap:8px;margin-bottom:4px">
            <span class="w-row-sub">← Beeps</span>
            <span class="w-pill ok"><i class="w-dot ok"></i> 活跃</span>
          </div>
          <h1 class="w-h1">主站可用性监控</h1>
          <div class="w-sub">https://beep.yuler.cc · 每 1 分钟探测</div>
        </div>
        <div style="display:flex;gap:6px;${isMob ? 'width:100%' : ''}">
          <span class="w-btn ghost${isMob ? ' block' : ''}">${ic.play} 立即测试</span>
          <span class="w-btn ghost${isMob ? ' block' : ''}">${ic.pause} 暂停</span>
          ${isMob ? '' : '<span class="w-btn danger">删除</span>'}
        </div>
      </div>

      <div class="w-card w-card-pad rel">
        ${pin(1, '元数据网格采用清晰 2×2 键值布局，重要字段使用等宽字体', 'pin-in-r')}
        <div style="display:grid;grid-template-columns:${isMob ? '1fr 1fr' : 'repeat(4,1fr)'};gap:12px">
          <div><div class="w-kicker">下次触发</div><div class="w-row-title mono" style="margin-top:4px">02:46:00</div></div>
          <div><div class="w-kicker">平均耗时</div><div class="w-row-title mono" style="margin-top:4px">142 ms</div></div>
          <div><div class="w-kicker">通知渠道</div><div class="w-row-title" style="margin-top:4px">APNs · Email</div></div>
          <div><div class="w-kicker">执行器</div><div class="w-row-title" style="margin-top:4px">hk-edge-01</div></div>
        </div>
      </div>

      <div class="w-card">
        <div class="w-card-hd"><span class="w-h2">最近执行历史</span><span class="w-row-sub">共 1,420 次</span></div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><span class="w-pill ok">200 OK</span><span class="w-row-title">探测通过 · 138ms</span></div>
          <span class="w-row-sub mono">02:45</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><span class="w-pill ok">200 OK</span><span class="w-row-title">服务已恢复 · 142ms</span></div>
          <span class="w-row-sub mono">02:17</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><span class="w-pill bad">502 Bad</span><span class="w-row-title">连接上游超时 · 已告警</span></div>
          <span class="w-row-sub mono">02:14</span>
        </div>
      </div>`

    return consoleShell(v, 'beeps', 'https://beep.yuler.cc/yuler/beeps/bp_01', content, {
      notes: [
        '详情页顶部直接给出状态胶囊与常用动作（立即测试 / 暂停 / 删除）。',
        '元数据卡与执行历史卡分离，语义色仅在状态胶囊上强调。',
      ],
    })
  }

  window.SCREENS['beepers'] = v => {
    const isMob = v === 'mob'
    const templates = [
      { ic: ic.globe, name: 'Site Uptime', tag: '可用性', desc: '定时 HTTP/HTTPS 探测，状态码异常或超时即告警。' },
      { ic: ic.shield, name: 'SSL Expiry', tag: '安全', desc: '提前 14/7/3 天提醒 TLS 证书过期，避免线上事故。' },
      { ic: ic.radio, name: 'Heartbeat', tag: '心跳', desc: '监听 Cron 与后台任务汇报，失联立即通知。' },
    ]
    const content = `
      <div class="w-page-hd">
        <div><h1 class="w-h1">Beepers 探针</h1><div class="w-sub">从预设模板一键创建探针，或管理已有探测任务</div></div>
      </div>
      <div class="w-feat-grid rel">
        ${pin(1, '探针模板卡片保留柔和 12px 圆角与悬浮图标容器，底部轻 CTA 进入创建弹层', 'pin-in-r')}
        ${(isMob ? templates.slice(0, 2) : templates).map(t => `
          <div class="w-card w-card-pad" style="display:flex;flex-direction:column;gap:10px">
            <div style="display:flex;justify-content:space-between;align-items:center">
              <span class="w-icon-btn bordered">${t.ic}</span>
              <span class="w-pill muted">${t.tag}</span>
            </div>
            <div><div class="w-h2">${t.name}</div><div class="w-row-sub" style="margin-top:3px">${t.desc}</div></div>
            <span class="w-btn ghost sm" style="align-self:flex-start">配置探针 ${ic.arrowR}</span>
          </div>`).join('')}
      </div>
      <div class="w-card">
        <div class="w-card-hd"><span class="w-h2">已启用探针 (2)</span></div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot ok"></i><div><div class="w-row-title">beep.yuler.cc</div><div class="w-row-sub">site-uptime · 每 1 分钟</div></div></div>
          <span class="w-pill ok">健康 · 99.9%</span>
        </div>
        <div class="w-list-row">
          <div style="display:flex;align-items:center;gap:10px"><i class="w-dot warn"></i><div><div class="w-row-title">yuler.dev TLS</div><div class="w-row-sub">ssl-expiry · 每天检查</div></div></div>
          <span class="w-pill warn">剩 12 天</span>
        </div>
      </div>`

    return consoleShell(v, 'beepers', 'https://beep.yuler.cc/yuler/beepers', content, {
      notes: [
        '上方为探针模板卡片（桌面 3 列 / 移动单列），下方为已启用探针状态列表。',
      ],
    })
  }
})()
