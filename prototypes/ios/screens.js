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
      notes: ['未登录/重新登录居中呈现；主推授权码 Sheet（App 内 Safari Sheet 授权），辅以扫码配对'],
      states: [
        { id: 'login-idle', label: 'Idle', notes: ['居中布局：主按钮网页授权 + 次要按钮扫码配对；服务器收进"高级"'] },
        { id: 'login-waiting', label: 'Waiting (Sheet)', notes: ['授权码在 Sheet 中展示，禁止点空白或下滑误关，仅右上角 × 主动关闭', '打开网页采用 App 内 Safari Sheet（ASWebAuthenticationSession，类似 X），批准时选工作区并自动回调', '回前台自动轮询；批准后经 Universal Link 跳回'] },
        { id: 'login-copied', label: 'Copied (Sheet)', notes: ['按钮短暂变为"已复制"，约 2 秒后恢复'] },
        { id: 'login-scan', label: 'Scan QR (Sheet)', notes: ['Sheet 内嵌相机扫码，对准网页端「添加 iOS 渠道」二维码，复用 Channel::Authorization 预批准码'] },
        { id: 'login-approved', label: 'Approved', notes: ['立即请求通知权限，随后注册 APNs 令牌'] },
        { id: 'login-removed', label: 'Removed', notes: ['回到居中登录页并说明原因；同样支持网页授权或扫码配对'] },
      ],
    },
    {
      no: '02',
      title: 'Home',
      notes: ['无 tab bar：左上实心头像、右上 ⋯、底部搜索', '按「今天 / 更早」时间倒序分组，顶部胶囊芯片按 Beep 筛选'],
      states: [
        { id: 'home-default', label: 'Default', notes: ['时间倒序统一列表，每条显示 Beep 来源标签；支持下拉刷新'] },
        { id: 'home-filter', label: 'Beep selected', notes: ['标签选中后标题变为 beep 名', '隐藏单行 Beep 标签，直接列出全部'] },
        { id: 'home-warn', label: 'Warning', notes: ['头像带状态点', '首页顶部提示条，点"去修复"打开我的'] },
        { id: 'home-empty', label: 'Empty', notes: ['首次配对无通知时的空收件箱，提供「发送测试通知」一键验证推送链路'] },
      ],
    },
    {
      no: '03',
      title: 'Actions',
      notes: ['收件箱批量与快捷操作'],
      states: [
        { id: 'actions-menu', label: 'Menu', notes: ['⋯ 菜单：选择、全部已读、设置', '玻璃弹出菜单'] },
        { id: 'actions-multi', label: 'Multi-select', notes: ['长按进多选', '勾选圆圈替换未读点', '底部工具栏取代搜索框（需后端）'] },
        { id: 'actions-swipe-read', label: 'Swipe read', notes: ['右滑切换已读/未读，滑到底直接触发并同步桌面角标'] },
        { id: 'actions-swipe', label: 'Swipe delete', notes: ['左滑露出删除，滑到底直接删除'] },
        { id: 'actions-undo', label: 'Undo toast', notes: ['顶部灵动岛下方弹出胶囊，几秒后消失，不遮挡底部搜索框', '删除只影响本设备收件箱，可撤销'] },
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
      title: 'Me & Settings',
      notes: ['从头像或 ⋯ 菜单唤起的个人中心与设置页'],
      states: [
        { id: 'sheets-me-ok', label: 'Me (OK)', notes: ['头像 → 我的（iOS 圆角分组卡片）', '四项通道健康检查 + 设置入口 + 退出登录'] },
        { id: 'sheets-me-warn', label: 'Me (Issues)', notes: ['异常项带"去开启"，跳系统设置', '含设置入口与退出登录'] },
        { id: 'sheets-settings', label: 'Settings', notes: ['我的 → 设置 或 ⋯ → 设置', '单行 key-value：外观（3 图标分段）与语言（原生下拉）合并在「通用」分组'] },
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
      name: 'Beep Up · iOS 圆角单色流',
      meta: 'iPhone · 393×852 pt · iOS 26',
      concept: '单页首页按时间倒序分组，每条标明所属 Beep；左上实心单色头像直达「我的」（含设置入口），整体采用 iOS Inset Grouped 大圆角卡片。',
      traits: ['单色黑白主题 + iOS Inset Grouped 圆角层级', '登录页居中呈现，授权码用不可误关 Sheet 承接', '没有 tab bar，一切从首页出发'],
      screens: Object.fromEntries(
        allIds.map(id => [id, () => IOS.SCREENS[id]?.() || `<div class="frame"><div class="slot">${id}</div></div>`])
      ),
    },
  ]
})()
