// Beep Up iOS prototype manifest.
// Screen code lives in screens/*.js (loaded via <script src> before this file).
// Each screen file registers window.SCREENS[id] = (variantId) => html.
// "需后端" marks anything the current /api/v1/ios endpoints cannot supply yet.

(function () {
  // Each state is its own row, so each gets its own cell, page jump, and pin scope.
  // Multi-state screens use sub-numbers: 01a, 01b, etc.
  window.ROWS = [
    { id: 'login-idle', no: '01a', title: 'Login · Idle', notes: ['设备授权：手机或电脑浏览器批准', '单一主按钮，服务器收进"高级"'] },
    { id: 'login-waiting', no: '01b', title: 'Login · Waiting', notes: ['点登录即自动打开带 code 的网页', '复制链接：去已登录的电脑浏览器粘贴', '回前台自动轮询；批准后经 Universal Link 跳回'] },
    { id: 'login-copied', no: '01c', title: 'Login · Copied', notes: ['按钮短暂变为"已复制"，约 2 秒后恢复'] },
    { id: 'login-approved', no: '01d', title: 'Login · Approved', notes: ['立即请求通知权限，随后注册 APNs 令牌'] },
    { id: 'login-removed', no: '01e', title: 'Login · Removed', notes: ['回到登录页并说明原因', '渠道在网页上被删除或令牌失效'] },
    { id: 'home-default', no: '02a', title: 'Home · Default', notes: ['无 tab bar：左上头像、右上 ⋯、底部搜索', '筛选标签：全部 / 未读 / 按 beep', '每张卡片最多 3 条，其余"还有 N 条"'] },
    { id: 'home-filter', no: '02b', title: 'Home · Beep selected', notes: ['标签选中后标题变为 beep 名', '去掉卡片分组，直接列出全部'] },
    { id: 'home-warn', no: '02c', title: 'Home · Warning', notes: ['头像带状态点', '首页顶部提示条，点"去修复"打开我的'] },
    { id: 'actions-menu', no: '03a', title: 'Actions · Menu', notes: ['⋯ 菜单：选择、全部已读、设置', '玻璃弹出菜单'] },
    { id: 'actions-multi', no: '03b', title: 'Actions · Multi-select', notes: ['长按进多选', '勾选圆圈替换未读点', '底部工具栏取代搜索框（需后端）'] },
    { id: 'actions-swipe', no: '03c', title: 'Actions · Swipe delete', notes: ['左滑露出删除，滑到底直接删除'] },
    { id: 'actions-undo', no: '03d', title: 'Actions · Undo toast', notes: ['不弹确认，提示条几秒后消失', '删除只影响本设备收件箱，可撤销'] },
    { id: 'search-typing', no: '04', title: 'Search', notes: ['底部搜索框随键盘上移', '匹配标题、正文、beep 名称（需后端）'] },
    { id: 'detail-open', no: '05', title: 'Detail', notes: ['玻璃 sheet，下拉关闭', '打开链接、复制正文、删除', 'beep 名可点：切到该 beep 的筛选'] },
    { id: 'sheets-me-ok', no: '06a', title: 'Sheets · Me (OK)', notes: ['头像 → 我的', '四项通道健康检查', '退出登录'] },
    { id: 'sheets-me-warn', no: '06b', title: 'Sheets · Me (Issues)', notes: ['异常项带"去开启"，跳系统设置', '退出登录'] },
    { id: 'sheets-settings', no: '06c', title: 'Sheets · Settings', notes: ['⋯ → 设置', '分段控件，选中即生效', '系统设置 ↗ 跳出 App'] },
    { id: 'sheets-logout', no: '06d', title: 'Sheets · Logout', notes: ['确认后调用 DELETE /ios/connection'] },
    { id: 'lock-screen', no: '07', title: 'Lock screen', notes: ['按 beep 折叠（thread-id，需后端）', '时效性级别在专注模式可见', '点击直接打开通知 url'] },
  ]

  // Only one variant for this prototype.
  window.VARIANTS = [
    {
      name: 'Beep Up · 分组卡片流',
      concept: '单页首页按 beep 分组；头像、⋯、搜索用 Liquid Glass 浮在内容上，其余弹窗承载。',
      traits: ['内容区单色，系统层玻璃（DESIGN.md + iOS 26）', '没有 tab bar，一切从首页出发', '"需后端"标出现有接口不够的地方'],
      screens: Object.fromEntries(
        ROWS.map(r => [r.id, () => IOS.SCREENS[r.id]?.() || `<div class="frame"><div class="slot">${r.id}</div></div>`])
      ),
    },
  ]
})()
