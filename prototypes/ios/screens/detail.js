// Detail sheet for Beep Up iOS.
// Row: 05 (opened notification).
// Pins are anchored directly on the UI element they explain.

(function () {
  const { I, phone, pin, backdrop, BE } = IOS

  IOS.SCREENS['detail-open'] = () => phone(`${backdrop}
    <div class="sheet glass">
      <div class="grab"></div>
      <div class="chip-link">Timeway 可用性 ›${pin(1, 'beep 名可点：切到该 beep 的筛选')}</div>
      <div class="ttl" style="margin-top:10px;font-size:22px">站点已恢复</div>
      <div class="sub" style="margin-top:4px">今天 18:21 · <span class="t-warn rel">时效性${pin(2, '时效性级别在专注模式也会显示（需后端）')}</span> ${BE}</div>
      <div class="body-text">timeway.app 已恢复访问，本次停机 4 分 12 秒。</div>
      <div class="kv" style="margin-top:14px"><span>链接</span><span class="code">https://timeway.app</span></div>
      <div class="sheet-foot">
        <div class="btn round">打开 timeway.app${pin(3, '点通知里的 url 直接打开')}</div>
        <div class="acts2" style="margin-top:10px">
          <div class="btn round sm ghost">${I.copy}复制正文${pin(4, '复制正文，方便粘贴')}</div>
          <div class="btn round sm ghost t-bad">${I.trash}删除</div>
        </div>
      </div>
    </div>
  `)
})()
