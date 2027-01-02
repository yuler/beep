# Theme

> Beep 页面映射：`/`（介绍首页）、`/sign`（邮箱魔法链接与验证码登录）、`/privacy` / `/terms` / `/support`（隐私、条款、支持）、`/device/*`（CLI / Channel / Runner 设备授权）、`/$account_slug`（控制台概览）、`/$account_slug/beeps`（任务监控）、`/$account_slug/beepers`（探测探针）、`/$account_slug/runners`（执行器）、`/$account_slug/settings`（通用 / 通知渠道），以及 Rails 服务端视图（`/session/*`、`/join/:code`、`/my/accounts` 等）。顶栏左边 SVG 铃铛 Logo（`LogoMark`）+ `Beep`，右边按登录态与当前区域组织。

界面采用移动端优先（Mobile First），遵循 **Vercel + Linear 现代克制风格**：微分层表面、低对比细描边、柔和圆角梯度、无直角硬边框、网页端**不使用** iOS Liquid Glass 毛玻璃效果。支持中英双语（保留 `LocaleSwitcher`）。颜色、字号和组件的名字用英文。

**圆角规范**：采用清晰的柔和圆角梯度，不再使用 0px/2px/4px 硬直角：
- **容器与浮层（`12px` / `rounded-xl`）**：卡片（`Card`）、面板（`Panel`）、数据表格外框（`DataTable`）、弹窗（`Dialog` / `AlertDialog`）、下拉菜单与浮层（`DropdownMenu` / `SelectContent` / `Popover`）；手机端底部抽屉（`Drawer`）顶部采用 `16px` 圆角（`rounded-t-2xl`）。
- **基础控件（`8px` / `rounded-lg`）**：按钮（`Button`）、输入框（`Input` / `TextField`）、选择器触发器（`SelectTrigger`）、OTP 验证码格（`OtpField`）、代码块（`CodeBox`）、提示条（`Notice`）与图标按钮。复选框（`Checkbox`）为 `4px`（`rounded`）。
- **分段控制器（`Segmented`）**：外槽 `10px`（`rounded-[10px]`），内浮起滑块 `7px`（`rounded-[7px]`）配极轻阴影。
- **胶囊与正圆（`999px` / `rounded-full`）**：状态胶囊（`StatusPill` / `Badge`）、筛选 Chip、头像（`Avatar`）、开关（`Switch`）、状态指示点（`StatusDot`）与进度条。

**色彩哲学**：界面骨架保持克制的黑白灰单色；不设独立品牌强调色（主操作、导航激活、焦点描边仍使用 `ink` / `solid`）。通过三级表面色阶（画布 `ground` → 一级卡片 `surface` → 次级块 `wash`）与低对比细描边（`line` / `line-strong`）建立层次。彩色**仅用于表达结果与健康状态**：绿色 `success`（成功 / 在线 / 健康）、黄色 `warning`（警告 / 降级）、红色 `danger`（失败 / 告警 / 危险操作）及对应 10%–12% 透明 `*-soft` 底色。生命周期状态（`active`、`paused`、`completed`）保持单色，`firing`（执行中）使用单色脉冲圆点表达。

## Color

### Surface & Monochrome Skeleton

| Token         | 黑 (默认)                   | 白                                                   | 用在                                   |
| ------------- | --------------------------- | ---------------------------------------------------- | -------------------------------------- |
| `ground`      | `#09090b`                   | `#fafafa`                                            | 页面画布底色                           |
| `surface`     | `#111113`                   | `#ffffff`                                            | 一级卡片、顶栏、输入框、弹窗、浮层底色 |
| `wash`        | `#18181b`                   | `#f4f4f5`                                            | 次级块、代码块、Segmented 外槽、表头底 |
| `hover`       | `rgba(255, 255, 255, 0.05)` | `rgba(0, 0, 0, 0.04)`                                | 菜单项、列表行、幽灵控件悬停底色       |
| `ink`         | `#fafafa`                   | `#09090b`                                            | 主文字、激活导航、焦点描边             |
| `gray`        | `#a1a1aa`                   | `#52525b`                                            | 次要文字、Meta 说明、标签文字          |
| `gray-subtle` | `#71717a`                   | `#a1a1aa`                                            | 占位符、Kicker、离线圆点、弱化辅助信息 |
| `line`        | `rgba(255, 255, 255, 0.08)` | `rgba(0, 0, 0, 0.07)`                                | 卡片描边、顶栏底线、表格横向分隔线     |
| `line-strong` | `rgba(255, 255, 255, 0.14)` | `rgba(0, 0, 0, 0.13)`                                | 输入框、幽灵按钮、OTP 格、强分隔描边   |
| `solid`       | `#fafafa`                   | `#09090b`                                            | 主按钮底色、激活筛选 Chip、选中开关底  |
| `solid-ink`   | `#09090b`                   | `#ffffff`                                            | 主按钮文字、反色文字                   |
| `card-shadow` | `0 1px 2px rgba(0,0,0,.35)` | `0 1px 2px rgba(0,0,0,.04), 0 1px 1px rgba(0,0,0,.02)` | 卡片与幽灵按钮的极轻物理浮起阴影     |

### Semantic Status

| Token          | 黑 (默认)                  | 白                         | 用在                                                |
| -------------- | -------------------------- | -------------------------- | --------------------------------------------------- |
| `success`      | `#3dd68c`                  | `#16a34a`                  | 成功状态文字、在线/健康圆点、趋势图成功柱/曲线      |
| `warning`      | `#f5c542`                  | `#b7791f`                  | 警告状态文字、即将到期提示、警告 Notice             |
| `danger`       | `#ff5f57`                  | `#dc2626`                  | 失败/告警文字、表单校验错误、危险操作按钮、失败柱段 |
| `danger-ink`   | `#09090b`                  | `#ffffff`                  | 实心危险确认按钮上的文字                            |
| `success-soft` | `rgba(61, 214, 140, 0.12)` | `rgba(22, 163, 74, 0.10)`  | 成功 `StatusPill` / `Notice` 的浅底色               |
| `warning-soft` | `rgba(245, 197, 66, 0.12)` | `rgba(183, 121, 31, 0.12)` | 警告 `StatusPill` / `Notice` 的浅底色               |
| `danger-soft`  | `rgba(255, 95, 87, 0.12)`  | `rgba(220, 38, 38, 0.10)`  | 失败/告警 `StatusPill` / 柔和危险按钮浅底色         |

默认是深色（`dark`）。顶栏右上挂 `ThemeToggle` 按钮：每点一次在 **深色 (`dark`) / 浅色 (`light`) / 跟随系统 (`system`)** 三档间循环，图标跟着当前档走，解析主题变化时从按钮圆心做圆形擦除。选择保存在 `localStorage`（键名 `theme`）。

## Type

全站使用本地/系统无衬线优先字体栈，零外部字体依赖：`"Inter", -apple-system, BlinkMacSystemFont, "Noto Sans CJK SC", "Source Han Sans SC", "Noto Sans SC", sans-serif`。等宽字体用于时间、Slug、设备码、命令与 OTP。

字重覆盖正文 400、中等 500 与标题/KPI 600（semibold），标题配紧凑负字距（`-0.02em` / `-0.03em`）。

| Role          | Size               | Weight | Line height | Tracking  | 用在                               |
| ------------- | ------------------ | ------ | ----------- | --------- | ---------------------------------- |
| `Kicker`      | 11px–12px          | 500    | 1.4         | `0.04em`  | 卡片顶标签、表头、分组抬头（大写） |
| `Title`       | 22px–24px          | 600    | 1.25        | `-0.02em` | 页面主标题（Hero 桌面端可达 32px+） |
| `AppTitle`    | 15px–16px          | 600    | 1.3         | `-0.01em` | 分区与卡片标题                     |
| `Meta`        | 13px–14px          | 400    | 1.45        | `0`       | 说明文字、表格次要信息             |
| `ButtonLabel` | 13px–14px          | 500    | 1.2         | `0`       | 按钮文字                           |

## Components

### `Button`

- `Primary`（`default`）：底 `solid`，字 `solid-ink`，8px 圆角（`rounded-lg`），主操作按钮。
- `Outline`（`ghost` 线框）：底 `surface`，字 `ink`，1px `line-strong` 边框，8px 圆角，带 `card-shadow`。悬停底变 `hover` 或边框微提亮。
- `Subtle`（`secondary`）：底 `wash`，字 `ink`，无重边框，8px 圆角。
- `Danger`（`destructive`）：页面内柔和危险操作采用 `danger-soft` 底 + `danger` 字；弹窗内不可逆最终确认可用实心 `danger` 底 + `danger-ink` 字。

### `TextField` / `Input`

底 `surface`，四边 1px `line-strong` 边框，8px 圆角（`rounded-lg`），左右内边距 12px。聚焦时边框变 `ink` 并带柔和 `3px` 半透明外光晕（`0 0 0 3px color-mix(in srgb, var(--ink) 10%, transparent)`）。校验出错（`aria-invalid="true"`）时边框与光晕变为 `danger`，下方错误文案使用 `danger`。

### `StatusPill` & `StatusDot`

- **胶囊形状**：统一 `999px`（`rounded-full`），无生硬方框。
- **结果与健康状态**：使用 `success` / `warning` / `danger` 三档，样式为 `*-soft` 浅底 + 同色文字。
- **生命周期状态**：`muted` 用 `wash` 浅底 + `gray` 字；`live`（执行中）用 `wash` 底 + `1px line-strong` 边框 + `ink` 字 + 脉冲圆点 `StatusDot`。
- **在线指示点 (`StatusDot`)**：正圆 `6px`，在线为 `success` 绿点，警告为 `warning` 黄点，异常为 `danger` 红点，离线为 `gray-subtle` 灰点。

### `AppBar`

顶栏底色 `surface`，底部 `1px line` 低对比细线，内容与主内容区对齐（`max-w-[1080px]`）。
- 公开页首页：左侧 `LogoMark` + `Beep`；右侧 `LocaleSwitcher` + `ThemeToggle` + 登录 / 开始使用。
- 登录/授权页：左侧返回首页（或 `LogoMark` + `Beep`）；右侧 `LocaleSwitcher` + `ThemeToggle`。
- 控制台内：左侧 `LogoMark` + `Beep` + `/` 分隔符 + `AccountSwitcher` 胶囊；右侧 `LocaleSwitcher` + `ThemeToggle` + 圆形头像用户菜单。

### `Subnav`

紧贴 `AppBar` 下方，底色 `surface`，底部 `1px line` 低对比细线。
- 账号工作区：`概览`、`Beeps`、`Beepers`、`Runners`、`设置`。
- 管理后台：`← 工作区`、`任务`、`统计`。
- 个人中心：`← 工作区`、`偏好`、`Tokens`。
手机端支持横向滑动（`overflow-x-auto`），吸顶展示。当前激活项文字为 `ink`（font-medium）并配底部 2px 顶部圆角 `ink` 指示条。

### `Timeline` & `ListRow`

紧凑列表与时间线：包在 `12px` 圆角 `Card` 内，行间仅使用 `1px line` 柔和横向分隔，最后一行无底边。悬停采用 `hover` 底色。

### `Notice`

柔和圆角提示条（`8px` 圆角）：
- `default`：`wash` 底 + `1px line` 边框。
- `success` / `warning` / `danger`（或 `error`）：对应 `*-soft` 底 + 25% 语义色透明边框 + 语义色圆点与标题。

### `Panel` & `Card`

分区容器：底色 `surface`，四边 `1px line` 低对比细描边，`12px` 圆角（`rounded-xl`），配 `card-shadow` 极轻物理浮起感。内嵌次级块或代码块使用 `wash` 底 + `8px` 圆角。

### `OtpField`

6 个独立等宽 `8px` 圆角方格（高 `44px`），`1px line-strong` 边框，底色 `surface`。已填格微灰底（`wash`）+ `gray` 边框，当前聚焦格 `1px ink` 边框 + `3px` 柔和外光晕。底层为透明真实输入框覆盖，自动填充、粘贴、退格走原生行为，填满 6 位自动提交；出错时边框与光晕变 `danger`。`apps/web` 与 `core` Rails 视图保持 1:1 一致。

### `Segmented`

Linear 风格分段控制器：外槽 `wash` 底 + `1px line` 边框 + `10px` 圆角 + `3px` 内边距；激活滑块 `surface` 底 + `ink` 字 + `7px` 圆角 + 极轻阴影（`0 1px 2px rgba(0,0,0,0.08)`）。

### `FilterChips`

状态筛选采用 `999px` 胶囊 Chip：未选中透明底 + `gray` 字；选中态 `solid` 底 + `solid-ink` 字。

### `Dialog / Drawer / Popover / Dropdown`

弹层与浮层操作（均无毛玻璃）：
- 手机端（`<768px`）：底部抽屉（`Drawer`），底色 `surface`，顶部 `16px` 圆角（`rounded-t-2xl`），顶部 `1px line` 边框 + 浮层阴影。
- 平板与电脑端（`≥768px`）：居中弹窗（`Dialog` / `AlertDialog`），底色 `surface`，四边 `1px line-strong`，`12px` 圆角（`rounded-xl`）+ 柔和浮层阴影。
- 下拉与气泡（`DropdownMenu` / `SelectContent` / `Popover` / `Tooltip`）：底色 `surface`，`1px line-strong` 边框，`12px` 圆角（Tooltip 为 `8px`）+ 浮层阴影。
遮罩层采用 `rgba(0, 0, 0, 0.6)` 半透明暗幕。

### `Table / List`

- 手机端（`<768px`）：自动折叠为包在 `12px` 圆角 `Card` 内的多行卡片列表，零横向滚动。
- 桌面端（`≥768px`）：数据表格包在 `12px` 圆角 `Card`（`overflow-hidden`）内，**去掉竖向网格线**，表头采用浅灰底（`wash` 混合 `surface`），行间仅保留 `1px line` 横向分隔。

### `Homepage`

首页顺序：Hero → Features → 用户评价 → FAQ → 下载区（`#download`）→ Footer。桌面端以左右两栏为主，手机端收为单栏，Footer 链接保持两列。
- **CTA**：iPhone 主按钮为 TestFlight，桌面端主按钮为网页版、次按钮弹出二维码，Android 只显示网页版。
- **Hero 演示**：网页输入一句提醒 → iPhone 锁屏通知 → App 通知列表，用代码绘制，跟随深浅主题与语言；离开视口时暂停，并提供暂停按钮。手机外框（`PhoneFrame`）圆角 `44px`，是圆角规范的例外。
- **Features 插画**：自然语言解析与探针告警两张 `1.5px` 单色线稿，仅在关键节点点缀 `danger` / `warning` / `success`；App 一栏用通知快捷操作示意。
- **二维码**：始终白底黑码，不随主题反色。

## Layout

移动优先。断点：`md` 768px、`lg` 1024px。

|                | 手机 (<768)                 | 平板 (768–1023)              | 电脑 (≥1024)                 |
| -------------- | --------------------------- | ---------------------------- | ---------------------------- |
| 页边距         | 16px                        | 24px                         | 32px                         |
| 顶栏高         | 52px                        | 56px                         | 56px                         |
| `Card`/`Panel` | `surface` + 1px `line` 12px | `surface` + 1px `line` 12px  | `surface` + 1px `line` 12px  |
| 表单主按钮     | 通栏                        | 自然宽度                     | 自然宽度                     |
| 任务与资源列表 | 多行卡片列表                | 圆角无竖线数据表格           | 圆角无竖线数据表格           |

内容最大宽：首页、控制台 `1080px`，登录居中卡片 `380px–400px`（Rails 桌面双栏 `780px`），设置表单 `560px`。顶栏通栏，内容与内容区对齐。适配 `safe-area-inset-*`。

## Interaction

- 点击区至少 `44px`（移动端表单主按钮与行点击区，桌面端按钮 `36px–40px`）。
- 悬停效果仅在 `(hover: hover)` 设备上生效；触屏用 `:active` 给按下反馈。
- 键盘焦点统一 `1px ink` 描边 + `3px` 半透明外光晕（校验错误时为 `danger`）。
- 有异步动作的按钮进入 `is-loading`：圆形转圈 + 「…中」文案，并禁用。
- 不可逆操作（断开绑定、删除探针、撤销 Token 等）采用确认弹窗，确认按钮使用 `destructive` 红色样式。
- 输入框按语义设 `inputMode` / `enterKeyHint` / `autoComplete`；手机端字号 `≥16px` 防缩放。
- 系统 `theme-color` 跟随 `ground`（深色 `#09090b`，浅色 `#fafafa`）。
- `prefers-reduced-motion` 时关掉过渡与动画。
