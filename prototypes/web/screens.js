// Beep Web & Rails Layout Board manifest.
// All screen renderers live under ./screens/*.js and register onto window.SCREENS[id].
;(function () {
  window.ROWS = [
    {
      id: 'landing',
      no: '01',
      group: 'Public & Auth · apps/web',
      title: 'Landing 首页 (/)',
      notes: [
        '公开介绍页：保留极简顶栏 + 双叙事卡片（site-uptime 异常恢复 + 自然语言提醒）与特性三列卡。',
        '彻底去掉旧版 2px/4px 硬朗线框，改用 12px 圆角 + 微分层表面。',
      ],
    },
    {
      id: 'sign',
      no: '02',
      group: 'Public & Auth · apps/web',
      title: 'Sign In 登录 (/sign)',
      notes: [
        '无密码邮箱登录流：左为邮箱输入，右为 6 位 OTP 验证码校验。',
        '380px 居中圆角卡片，聚焦态使用柔和外光晕替代直角外框。',
      ],
      states: [
        { id: 'sign-email', label: '邮箱输入' },
        { id: 'sign-otp', label: '6 位验证码' },
      ],
    },
    {
      id: 'device-auth',
      no: '03',
      group: 'Public & Auth · apps/web',
      title: 'Device Auth 设备授权 (/device/cli)',
      notes: [
        'CLI / Channel / Runner 共用的设备码核对与授权确认页。',
      ],
    },
    {
      id: 'overview',
      no: '04',
      group: 'Workspace Console · apps/web',
      title: 'Overview 概览 (/$account_slug)',
      notes: [
        '保留 Vercel 风格顶栏 + 横向 Subnav，居中内容区（1080px）。',
        '4 张 KPI 指标卡 + 24h/7d 趋势图 + 最近动态流。',
      ],
    },
    {
      id: 'beeps',
      no: '05',
      group: 'Workspace Console · apps/web',
      title: 'Beeps 任务监控 (/$account_slug/beeps)',
      notes: [
        '桌面端采用无竖线圆角表格；移动端自动折叠为多行卡片列表。',
        '详情页突出状态胶囊、快捷测试/暂停操作与执行历史时间线。',
      ],
      states: [
        { id: 'beeps-list', label: '任务列表' },
        { id: 'beeps-detail', label: '任务详情' },
      ],
    },
    {
      id: 'beepers',
      no: '06',
      group: 'Workspace Console · apps/web',
      title: 'Beepers 探测探针 (/$account_slug/beepers)',
      notes: [
        '上方为探针模板市场（Site Uptime / SSL Expiry / Heartbeat），下方为已启用探针状态。',
      ],
    },
    {
      id: 'runners',
      no: '07',
      group: 'Workspace Console · apps/web',
      title: 'Runners 执行器 (/$account_slug/runners)',
      notes: [
        '顶部提供可一键复制的 CLI 安装命令卡，下方展示在线/离线执行器心跳与版本。',
      ],
    },
    {
      id: 'settings',
      no: '08',
      group: 'Workspace Console · apps/web',
      title: 'Settings 设置 (/$account_slug/settings)',
      notes: [
        'Linear 风格柔和 Segmented 切换通用设置与通知渠道。',
        '通用表单限宽 560px，危险操作区视觉隔离；渠道支持独立开关与一键测试。',
      ],
      states: [
        { id: 'settings-general', label: '通用设置' },
        { id: 'settings-channels', label: '通知渠道' },
      ],
    },
    {
      id: 'rails-auth',
      no: '09',
      group: 'Server-Rendered · core Rails',
      title: 'Rails 登录与魔法链接 (/session/*)',
      notes: [
        '改造 core/app/assets/stylesheets/theme.css：去掉 0px 直角与纯黑白无语义色限制。',
        '桌面保留双栏叙事登录，移动端自然收拢为单卡，与 apps/web 视觉同源。',
      ],
      states: [
        { id: 'rails-sign', label: '登录页' },
        { id: 'rails-otp', label: '魔法链接校验' },
      ],
    },
    {
      id: 'rails-join',
      no: '10',
      group: 'Server-Rendered · core Rails',
      title: 'Rails 邀请与加入 (/join/:code)',
      notes: [
        '团队邀请确认卡，居中展示团队图标、说明与当前登录账号。',
      ],
    },
    {
      id: 'rails-accounts',
      no: '11',
      group: 'Server-Rendered · core Rails',
      title: 'Rails 账号选择 (/my/accounts)',
      notes: [
        '多工作区切换入口，标记上次使用工作区并提供创建账号主操作。',
      ],
    },
  ]

  function wireScreens(variantKey) {
    const map = {}
    for (const row of window.ROWS) {
      if (row.states && row.states.length) {
        for (const st of row.states) {
          map[st.id] = () => window.SCREENS[st.id](variantKey)
        }
      } else {
        map[row.id] = () => window.SCREENS[row.id](variantKey)
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: 'A · Desktop Web',
      concept: 'Vercel + Linear 现代克制桌面端：顶部 AppBar + 横向 Subnav，居中内容区，微分层圆角卡片。',
      traits: [
        '表面层次：深色 #09090b 底 + #111113 卡片；浅色 #fafafa 底 + #ffffff 卡片 + 极轻阴影',
        '圆角梯度：卡片 12px / 控件 8px / 胶囊 999px，无直角硬框、无毛玻璃',
        '导航骨架：保留顶部栏 + 横向 Subnav，桌面端用去竖线圆角表格',
        '语义色克制：主操作保持单色 ink，绿/黄/红仅用于健康与结果状态',
      ],
      cls: 'v-desk',
      meta: 'Desktop · 1280px',
      screens: wireScreens('desk'),
    },
    {
      name: 'B · Mobile Web',
      concept: '同源 Vercel + Linear 设计语言向移动端自然折叠：精简顶栏、横滑 Subnav、堆叠卡片与通栏主按钮。',
      traits: [
        '页边距 14–16px，点击区 ≥ 44px，表单与主 CTA 通栏展示',
        '桌面数据表格自动折叠为多行卡片列表，零横向滚动',
        'Rails 服务端登录/邀请/账号页同步响应式适配',
      ],
      cls: 'v-mob',
      meta: 'Mobile · 390px',
      screens: wireScreens('mob'),
    },
  ]
})()
