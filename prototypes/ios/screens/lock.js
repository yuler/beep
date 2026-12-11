// Lock screen notifications for Beep Up iOS.
// Row: 07 (lock screen).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { phone, pin } = IOS

  // Notification card on lock screen.
  const ntf = (t, b, time, extra = '', pinHtml = '') => `<div class="ntf"><div class="h"><span><i class="a"></i>BEEP UP · Timeway 可用性</span><span>${time}</span></div><div class="t">${t}</div><div class="b">${b}</div>${extra}${pinHtml}</div>`

  IOS.SCREENS['lock-screen'] = () => phone(`
    <div class="time"><b>9:41</b><span>12月9日 星期三</span></div>
    <div class="nlist">
      ${ntf('站点已恢复', 'timeway.app 已恢复访问，本次停机 4 分 12 秒。', '现在', '<span class="ts">时效性 · 专注模式下也会显示</span>', pin(1, '按 beep 折叠（thread-id，需后端）'))}
      <div class="ntf under"></div>
      <div class="ntf under" style="margin:0 24px;opacity:.45"></div>
      ${ntf('该下班了', '今天已工作 9 小时，记得打卡离开。', '18:02', '', pin(2, '点通知直接打开它的 url'))}
    </div>
  `, 'lock')
})()
