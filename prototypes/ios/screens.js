// Beep Up iOS prototype manifest.
// Screen code lives in screens/*.js (loaded via <script src> before this file).
// Each screen file registers IOS.SCREENS[id] = () => html.
// "需后端" marks anything the current /api/v1/ios endpoints cannot supply yet.

(function () {
  // One row per page; multi-state pages expand horizontally via `states` (01a, 01b, ...).
  window.ROWS = [
    {
      no: '01',
      title: 'Login',
      notes: ['设备授权：手机或电脑浏览器批准', '单一主按钮，服务器收进"高级"'],
      states: [
        { id: 'login-idle', label: 'Idle', notes: ['单一主按钮，服务器收进"高级"'] },
        { id: 'login-waiting', label: 'Waiting', notes: ['点登录即自动打开带 code 的网页', '复制链接：去已登录的电脑浏览器粘贴', '回前台自动轮询；批准后经 Universal Link 跳回'] },
        { id: 'login-copied', label: 'Copied', notes: ['按钮短暂变为"已复制"，约 2 秒后恢复'] },
        { id: 'login-approved', label: 'Approved', notes: ['立即请求通知权限，随后注册 APNs 令牌'] },
        { id: 'login-removed', label: 'Removed', notes: ['回到登录页并说明原因', '渠道在网页上被删除或令牌失效'] },
      ],
    },
    {
      no: '02',
      title: 'Home',
      notes: ['无 tab bar：左上头像、右上 ⋯、底部搜索', '筛选标签：全部 / 未读 / 按 beep'],
      states: [
        { id: 'home-default', label: 'Default', notes: ['每张卡片最多 3 条，其余"还有 N 条"'] },
        { id: 'home-filter', label: 'Beep selected', notes: ['标签选中后标题变为 beep 名', '去掉卡片分组，直接列出全部'] },
        { id: 'home-warn', label: 'Warning', notes: ['头像带状态点', '首页顶部提示条，点"去修复"打开我的'] },
      ],
    },
    {
      no: '03',
      title: 'Actions',
      notes: ['收件箱批量与快捷操作'],
      states: [
        { id: 'actions-menu', label: 'Menu', notes: ['⋯ 菜单：选择、全部已读、设置', '玻璃弹出菜单'] },
        { id: 'actions-multi', label: 'Multi-select', notes: ['长按进多选', '勾选圆圈替换未读点', '底部工具栏取代搜索框（需后端）'] },
        { id: 'actions-swipe', label: 'Swipe delete', notes: ['左滑露出删除，滑到底直接删除'] },
        { id: 'actions-undo', label: 'Undo toast', notes: ['不弹确认，提示条几秒后消失', '删除只影响本设备收件箱，可撤销'] },
      ],
    },
    {
      id: 'search-typing',
      no: '04',
      title: 'Search',
      notes: ['底部搜索框随键盘上移', '匹配标题、正文、beep 名称（需后端）'],
    },
    {
      id: 'detail-open',
      no: '05',
      title: 'Detail',
      notes: ['玻璃 sheet，下拉关闭', '打开链接、复制正文、删除', 'beep 名可点：切到该 beep 的筛选'],
    },
    {
      no: '06',
      title: 'Sheets',
      notes: ['从头像或 ⋯ 菜单唤起的设置与通道检查弹窗'],
      states: [
        { id: 'sheets-me-ok', label: 'Me (OK)', notes: ['头像 → 我的', '四项通道健康检查', '退出登录'] },
        { id: 'sheets-me-warn', label: 'Me (Issues)', notes: ['异常项带"去开启"，跳系统设置', '退出登录'] },
        { id: 'sheets-settings', label: 'Settings', notes: ['⋯ → 设置', '分段控件，选中即生效', '系统设置 ↗ 跳出 App'] },
        { id: 'sheets-logout', label: 'Logout', notes: ['确认后调用 DELETE /ios/connection'] },
      ],
    },
    {
      id: 'lock-screen',
      no: '07',
      title: 'Lock screen',
      notes: ['按 beep 折叠（thread-id，需后端）', '时效性级别在专注模式可见', '点击直接打开通知 url'],
    },
  ]

  const allIds = ROWS.flatMap(r => (r.states ? r.states.map(s => s.id) : [r.id]))

  // Only one variant for this prototype.
  window.VARIANTS = [
    {
      name: 'Beep Up · 分组卡片流',
      meta: 'iPhone · 393×852 pt · iOS 26',
      concept: '单页首页按 beep 分组；头像、⋯、搜索用 Liquid Glass 浮在内容上，其余弹窗承载。',
      traits: ['内容区单色，系统层玻璃（DESIGN.md + iOS 26）', '没有 tab bar，一切从首页出发', '"需后端"标出现有接口不够的地方'],
      screens: Object.fromEntries(
        allIds.map(id => [id, () => IOS.SCREENS[id]?.() || `<div class="frame"><div class="slot">${id}</div></div>`])
      ),
    },
  ]
})()
