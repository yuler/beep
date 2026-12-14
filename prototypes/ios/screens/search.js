// Search screen state for Beep Up iOS.
// Row: 04 (typing).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, row, D } = IOS

  IOS.SCREENS['search-typing'] = () => phone(`
    <div class="body" style="padding-top:60px">
      <div class="pad sub" style="margin-bottom:6px">2 条结果 · 搜索标题、正文和 beep 名称</div>
      <div class="card flat">
        ${row(D.up, { hl: '恢复', beep: true })}
        ${row(D.up2, { hl: '恢复', beep: true })}
      </div>
    </div>
    <div class="searchbar glass active">${I.search}<span class="typed">恢复</span><span class="x">${I.xmark}</span>${pin(1, '搜索框随键盘上移；无匹配结果时居中显示空提示')}</div>
    <div class="kbd"><div class="keys">${'<i></i>'.repeat(30)}</div></div>
  `)
})()
