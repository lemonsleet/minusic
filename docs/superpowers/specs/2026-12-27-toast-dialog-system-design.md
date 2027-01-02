---
id: DOC-OVERLAY-TOAST-DIALOG-SPEC
title: Toast 与 Dialog 弹窗系统设计（v1.12.0）
status: approved
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [design, toast, dialog, overlay, feedback, accessibility, android]
---

# Toast 与 Dialog 弹窗系统设计（v1.12.0）

> 状态：`approved`（2026-12-27 维护者最终确认「可以了，就这样定下来」）。本文只批准**视觉与交互设计契约**，不授权 Flutter 编码。自包含文档：另一个实施者无需读聊天记录即可据此实施与验收。

## 1. 背景、决策链与范围边界

- 基线分支：`design/toast-dialog-system`，从本地 `main`（`ecb949d`，与 `origin/main` 一致）切出，位于独立 worktree `E:/deepseek-harness/work-workspace/lmp-toast-dialog`，避免打断主工作副本上的 `design/circular-home-v2`。
- 历史冲突：2026-12-23 与 2026-12-25 维护者曾确认「全应用不使用 Toast/Snackbar、改内嵌反馈」，2026-12-26 又确认移除带撤销提示条（撤销功能整体取消）。2026-12-27 维护者逐轮提出并确认新方案，明确取代「零 Toast」和「文档流内嵌错误横幅」两项旧约定。
- 本轮维护者关键原话：
  - 「dialog没问题，但是你需要补充暗色主题设计，toast的话，亮色主题，toast就用白色，暗色主题，toast就用暗色」
  - 「还有那种错误型弹窗不要占用布局空间」
  - 「重要 toast 在顶部悬浮，消息 toast 在底部悬浮」（原输入「总要taost在顶部悬浮，消息toast在底部悬浮」，结合上下文为「重要 toast」）
  - 「可以了，就这样定下来」
- **本轮改动范围**：`docs/design/**` 权威设计文档与 `prototype.html`、`tokens.json`、`tokens.css`，`docs/product/{PRD.md,REQUIREMENTS.yaml,CHANGES.md}` 反馈相关条目，`docs/INDEX.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`CHANGELOG.md`，以及 `scripts/validate_design.py` 校验契约同步。候选评审大图归档于 `design/toast-dialog-candidates/`。
- **明确不改范围**：Flutter 代码 `app/lib`、Flutter 测试 `app/test`、根 `AGENTS.md`、`docs/arch/ARCHITECTURE.md` 与旧手动脚本 `scripts/prototype_behavior_check.js` 本轮均未改；它们仍保留旧零 Toast/内嵌反馈描述，必须在后续 Flutter 模块实施授权时同步。不合并 `main`、不打 tag、不发 Release。
- **与 `design/circular-home-v2` 的关系**：该分支未合入 `main`，删除了 `undo_controller.dart` 与 `UndoFeedback`。本设计同样**默认无撤销**，方向一致；因为本分支不改 Dart 代码，两个分支 Git 层面无代码冲突。后续 Flutter 实施时直接基于「不保留撤销控制器」的契约实现新 Overlay 模块即可，若 `circular-home-v2` 先合入 main 反而省去了删除旧撤销代码的一步。

## 2. 目标、非目标与反目标

- **目标**：建立视觉统一、支持明暗主题、不占页面布局空间、错误分级清晰、TalkBack 可感知且不重复播报的弹窗反馈系统（Toast 与 Dialog 为主）。
- **非目标**：不改底部面板（BottomSheet）的列表/多步选择职能；不改底部小唱片、Tab 底座几何与播放页三态；不在本轮落地 Dart 代码。
- **反目标**：不重新引入「成功 + 撤销」横幅或 Snackbar；不让普通成功提示满天飞（收藏、模式切换仍原地反馈）；不把所有错误都做成打断式居中弹窗；不让提示条把歌曲列表往下推（零布局偏移）。

## 3. 信息层级总览（四个通道各管一段）

| 通道 | 典型场景 | 是否模态 | 寿命 | 是否占文档流 | 是否带撤销 |
| --- | --- | --- | --- | --- | --- |
| L0 原地状态反馈 | 收藏心形实填、菜单项勾选/「已设为下一首」、切循环模式图标变化 | 否 | 状态本身常驻，再点取消 | 不变（原地） | 否（再点即取消） |
| L1 消息 Toast（底部） | 批量加入歌单/队列完成、备份导出/恢复完成、跨页轻量结果 | 否 | 3s；带「查看」4.5s，按住/悬停暂停 | 否 | 否 |
| L2 重要 Toast（顶部，重要提示卡） | 文件/来源读取失败、播放解码失败、存储或权限异常等需处理或重要异常 | 否 | 不自动消失；×、横滑或错误解除收起 | 否 | 否 |
| L3 Dialog（居中模态） | 删除/清空确认、新建/重命名单字段输入、恢复摘要确认、阻断式回滚告知 | 是 | 用户处理或关闭才结束 | 否 | 否 |

底部抽屉（BottomSheet）继续负责「加入歌单选择列表、手动分类多选、歌曲菜单」等列表与多步任务，不在本轮改结构；Dialog 严禁塞长列表选择器。

## 4. L1 消息 Toast（底部）详细契约

### 4.1 位置与避让
- 挂载于应用 root Overlay 最上层（在普通页面、底部面板遮罩之上），跨路由切换不消失，也不随页面列表滚动。
- 常规有底部小唱片的页面（含首页/我的、详情页、播放页）：Toast 底边距屏幕底 **124dp**。几何依据：208×62dp 底座底距屏底 12dp，小唱片圆心在底座顶边，56dp 唱片含进度环（r=30.5dp）顶部约在屏底上方 **104.5dp**，因此净空约 **19.5dp**，不压唱片也不遮进度环。
- 设置页 `/settings`（底栏与小唱片均隐藏）：Toast 底边距屏幕底 **32dp**（页面底部留白同为 32dp，位置协调）。
- 键盘弹出：底边位置上移到 `viewInsets.bottom + 8dp`（键盘顶上方 8dp），通过 180ms 平滑位移动画跟随键盘 `viewInsets`；键盘收起后回到默认底边。
- 水平：水平居中，最大宽度 `min(屏宽 - 32dp, 360dp)`，最小左右边距 16dp。

### 4.2 视觉与明暗 Tokens
- 形状：**24dp 全圆角胶囊**，最小高度 48dp，内边距左右 18dp、上下 11dp；图标 20dp，与文字间距 10dp；文字 14sp/20px、字重 600，最多 2 行，超出不省略号隐藏唯一原因（优先精简文案，2.0× 大字体下允许自然换行增高）。
- 带「查看」动作时：动作文字与正文用 1px 竖线分隔，动作可点热区 ≥48×48dp（不单独加多余文字按钮框）。

| 语义 Token（建议名） | 浅色值 | 暗色值 | 说明与实测对比 |
| --- | --- | --- | --- |
| `toastMessageBg` | `#FFFFFF`（surface） | `#24323B`（抬升一级面） | 暗色不用纯黑或 `#12181C`，防止陷进暗色页面底 |
| `toastMessageText` | `#172027` | `#ECF2F5` | 浅色对比 16.51:1；暗色对比 11.66:1 |
| `toastMessageIcon` | `#477585`（accent） | `#8CCBDC`（accentFg） | 浅色对比 5.06:1；暗色对比 7.33:1 |
| `toastMessageAction` | `#477585` | `#8CCBDC` | 同上，均 ≥4.5:1 |
| `toastMessageBorder` | `#E4E9EC` | `#3A4C58` | 浅色 1dp 细边；暗色 1dp 亮边 |
| `toastMessageShadow` | `0 10 28 rgba(23,32,39,.18)` | `0 12 28 rgba(0,0,0,.48)` | 浮起层级感；不用 `BackdropFilter` 毛玻璃 |

### 4.3 队列、计时与手势
- 底部槽位同屏最多 1 条：新消息 Toast 到达时直接替换旧消息并重置计时，不排队连弹、不叠罗汉。
- 纯文本寿命 **3s**；带「查看」动作寿命 **4.5s**。按住（pointer down）或鼠标悬停（hover）时暂停倒计时，松手/移开后按剩余时间继续（Flutter 实现保存 `remainingMs` 或 `Stopwatch` 差值）。
- 支持横向滑动关闭（建议阈值 ≥56dp 且横向位移大于纵向位移）；「查看」动作点击后先收起 Toast，再跳转/展开对应结果上下文。
- 默认**无撤销按钮**。收藏、模式切换等已有原地状态变化的轻操作不发消息 Toast。
- 读屏：`Semantics(liveRegion: true)`（原型 `role="status"`）礼貌播报完整文案，不抢焦点。

## 5. L2 重要 Toast（顶部重要提示卡）详细契约

### 5.1 触发与位置
- 触发场景：批量读取失败聚合提示、本地来源断开/撤权、播放曲目解码失败且已安全暂停、存储空间或权限异常等**需要用户处理或必须知晓的异常**。普通非关键确认不走这里。
- 位置：固定贴在系统状态栏下方，即 `top = MediaQuery.padding.top + 8dp`（Android 常见状态栏 24dp 时为 **32dp**），左右各 16dp 边距（360dp 屏宽时卡宽 328dp，390dp 屏宽时卡宽 358dp）。
- **非模态、不占文档流、不拦截系统返回**：Overlay 浮层临时覆盖页面顶部标题/吸顶搜索框的一部分；关闭或错误解除后立即露出原控件，搜索词与滚动位置不丢。系统返回键照常执行「收键盘 → 关模态 → 退页内搜索/多选 → 页面返回」逻辑，**不被提示卡吞掉返回手势**。

### 5.2 视觉与结构
- 形状：**20dp 圆角**，左侧 **4dp 实心红条**（用 `BoxDecoration` 左侧 border 或内嵌圆角竖条，保证圆角处干净），外框 1dp 描边 + 柔和外阴影。
- 内边距约 11–12dp（左 16–18dp）；上排为 20dp 错误图标 + 14sp/20px 字重 700 标题 + 右上关闭「×」（**实际触控热区 ≥48×48dp**）；下排缩进对齐标题，左侧 12sp/18px 原因说明（次色，最多 2 行），右侧一个动作按钮（「查看」或「重试」，视觉胶囊高约 34dp、有效热区 ≥48dp）。整卡视觉高度约 76–88dp（含 48dp 热区扩展）。

| 语义 Token（建议名） | 浅色值 | 暗色值 | 说明与实测对比 |
| --- | --- | --- | --- |
| `alertSurface` | `#FFFFFF` | `#24323B` | 抬升表面 |
| `alertBar` | `#B4483C` | `#D97568` | 左红条，暗色下更醒目 |
| `alertText` | `#172027` | `#ECF2F5` | 标题字对比 16.51 / 11.66 |
| `alertMuted` | `#66727A` | `#A5B2BA` | 原因字对比 4.94 / 6.8+（`#A5B2BA` on `#24323B` 亦 >6） |
| `alertIcon` | `#B4483C` | `#F3B7B0` | 错误图标与暗色高对比浅红（暗底对比 7.66:1） |
| `alertActionBg` / `alertActionText` | `#EDF3F5` / `#477585` | `#2F4350` / `#8CCBDC` | 动作胶囊；暗色字面对比充足 |

### 5.3 寿命与并发
- **不自动消失**：错误未处理前不会自己不见。三种收起途径：① 点「×」或横滑；② 点「重试」且重试成功；③ 同一根因恢复（如外接存储重新挂载、来源重新上线）。手动点「×」只是收起本次提示，不篡改底层数据状态，也不在下一次无关重绘中立刻重弹（同一错误 episode 只自动展示一次）。
- 顶部槽位同屏最多 1 条：新的重要提示替换旧的；同类批量失败（如 50 首中 12 首读不出）**合并成 1 条**（「12 首歌曲暂时无法读取」），绝不按文件连弹 12 条。
- 与底部消息 Toast **相互独立、可同时存在**：一上一下不重叠（见第 7 节）。
- 读屏：原型 `role="alert"`，Flutter 用 `Semantics(liveRegion: true, label: 标题+原因+动作名)` 播报完整信息，但不自动把焦点移到提示卡上。

## 6. L3 Dialog（明暗双主题、四类模板）详细契约

### 6.1 统一外壳
- 宽度：外层槽位宽 `min(屏宽 - 48dp, 320dp)`，左右内边距各 **24dp**（360dp 屏宽下两侧留白 ≥24dp，卡片外框宽上限 **312dp**；HTML 原型手机容器自带 1px 外框时实测卡片 border-box 为 **310dp**，390dp 屏宽实测 **320dp**）。
- 圆角 **24dp**，内边距 **24dp**；浅色框体 `surface #FFFFFF`，暗色框体 `surface #1C252B` 加 1px `line #2D3A43` 描边，外阴影 `0 24 48 rgba(0,0,0,.24/.55)`。
- 遮罩 `barrierColor`：浅色 **`rgba(23,32,39,.32)`**，暗色 **`rgba(0,0,0,.55)`**（暗色页面本身深，必须用更深遮罩压住背景）。
- 按钮区：顶部与正文间距 24dp，横向 `Row` 内两个 `Expanded` 按钮等宽、高 **48dp**、间距 **12dp**：
  - 左「取消」：浅色白底 `#FFFFFF` + 1px `#CFD9DD` 描边；暗色抬升底 `#24323B` + `#33444F` 描边；文字 `--text`。
  - 右主按钮：普通确认用 `accent #477585` 实底白字（对比 5.06:1）；危险操作用 `danger #B4483C` 实底白字（对比 5.34:1）。按钮文案写具体后果（「删除歌单」「备份并恢复」），不写含糊的「确定」。
  - 焦点环：浅色 `#477585`、暗色提亮 `#8CCBDC`（2px outline + offset 2px），2.0× 大字体下按钮区允许折行成上下两个全宽 48dp 按钮且弹窗内部可滚动（`maxHeight` 不超过可用高度 82%）。

### 6.2 四类模板与状态机
1. **D1 破坏性确认**：标题点名对象（如「删除歌单「通勤与夜晚」？」），正文写清影响（保留 24 首歌曲、不删手机音频文件）。`role="alertdialog"`；**默认焦点落在「取消」**（autofocus），点确认后返回 `true`、取消/返回/点遮罩返回 `false`（遵循现有 `showConfirmDialog` 契约便于替换）。
2. **D2 单字段输入**：用于新建/重命名歌单。`label` 文字 + 输入框（高 48dp、圆角 14dp、浅色白底 / 暗色 `#141C21` 内凹面）。**校验状态机**：
   - 空值：不显示错误，「创建」禁用；
   - 非空但与 `PLAYLISTS` 重名：输入框描边变错误色，下方显示 `role="alert"` 错误文案（「已存在同名歌单，请更换名称」，浅色 `#B4483C` 对比 5.34:1，暗色 `#F3B7B0` 对比 9.05:1），「创建」禁用；
   - 用户继续输入时**只更新错误提示 DOM/局部 state，不重建输入框**，光标与 IME 组合输入不丢；改为合法名立即清除错误并恢复「创建」可用；
   - 键盘弹出：Dialog 内容整体平滑避让到键盘上方 **16dp**（`AnimatedPadding`/`AnimatedPositioned` 响应 `MediaQuery.viewInsetsOf(context).bottom`，动画可打断），输入框与按钮完整可见。
3. **D3 摘要安全确认**（如恢复备份）：标题 + 备份时间/大小一行说明 + 紧凑差异摘要盒（`#F4F6F7` / 暗色 `#1A2329` seg-bg 底，行高紧凑：歌单 12→15、收藏 48→52，增量数字用 accentFg）+ 安全保证说明（shield 图标 + 「覆盖前自动导出当前数据安全备份」）。不塞逐项勾选，复杂勾选去底部面板或独立页。
4. **E3 阻断式错误告知**：用于「必须用户明确知晓、否则继续操作有风险」的失败（如恢复写入失败已自动回滚）。正文写明已回滚的数据量、用户数据未丢失，并用项目现有暗色/浅色错误信息块（暗色 `#2B1E20` 底 / `#5A3535` 边 / `#F3B7B0` 字）说明安全备份去向。双按钮「查看详情」+「知道了」（默认焦点可在「知道了」）。

**异步执行与失败状态机（所有会提交数据的 Dialog 共用）**：
- `idle` → 用户点主按钮 → `submitting`（busy）：双按钮立即 `disabled` 并防重复提交，主按钮文案可显示简短进行态或 16dp 转菊花；此状态下 **`barrierDismissible: false`、`PopScope(canPop: false)` 拦截系统返回/ESC、禁止点遮罩关闭**。
- `submitting` → 成功：先关闭 Dialog 并完成数据状态更新，再通过底部消息 Toast 发结果确认（例如「已删除歌单」「已从备份恢复 15 个歌单」），必要时刷新受影响 Provider。
- `submitting` → 失败：回到 `idle` 并将 `errorMessage` 显示在 **Dialog 内部**（输入错误用输入框下错误行，通用事务错误用正文下方错误说明块），**不直接关闭 Dialog 让用户丢失上下文，也不再额外弹顶部重要 Toast 重复报错**。恢复失败若已触发回滚，按业务结果进入 E3 阻断式告知或留在框内说明回滚结果。

### 6.3 模态与焦点契约
- 统一 `useRootNavigator: true`，挂在 root Navigator 之上，避免被内层 `ShellRoute` 裁剪或层级错乱。
- 打开时焦点移入框内（确认类默认在取消按钮），`Tab`/`Shift+Tab` 圈定在框内可交互控件间循环；关闭后焦点归还给原触发按钮（若触发按钮已随列表销毁，则回到同区域最近逻辑控件）。
- 非 busy 的普通确认允许点遮罩关闭与系统返回/ESC 关闭；busy 与 `barrierDismissible:false` 的模态禁止这两种关闭。

## 7. 通道协同、z 层级与防打扰规则

1. **z 层级（从高到低）**：系统权限弹窗（原生）＞ 顶部重要 Toast / 底部消息 Toast（root Overlay 顶层）＞ 模态 Dialog 遮罩与框体 ＞ BottomSheet 遮罩与面板 ＞ 页面路由与底部小唱片。
2. **顶部重要 Toast 与底部消息 Toast 可同时显示**：两者槽位独立（上槽位 max=1、下槽位 max=1），互不挤占、互不替换，也不把对方挤出屏幕。
3. **模态 Dialog 打开期间**：
   - 属于 Dialog 自身的输入/提交错误 → 只显示在 Dialog 内；
   - 普通底部消息 Toast → **抑制且不补发**（避免 Dialog 关闭后突然弹出一条几页之前过期的「已加入歌单」）；
   - 来自全局后台任务的关键异常（非 Dialog 任务本身）→ 可显示顶部重要 Toast（位于 Dialog 遮罩之上、屏幕顶部；顶部卡底约 120dp，居中 Dialog 顶约 260dp 以上，几何不重叠，且不遮 Dialog 主按钮）。
4. **底部面板 BottomSheet 打开期间**：消息 Toast 若由面板内操作产生（例如加入歌单面板点「新建歌单」成功后），显示在面板遮罩之上（root Overlay z 序更高），不关闭原面板以支持连续操作。

## 8. 动效与减少动态（并入 MOTION.md）

| 表面 | 正常动效 | 曲线/时长 | 打断 | reduced-motion（仅系统开关） |
| --- | --- | --- | --- | --- |
| 消息 Toast | 上移 8dp + 淡入；退出下移 4dp 淡出 | 进 180ms `cubic-bezier(0.23,1,0.32,1)`；退 140ms ease-in | 新消息到来时旧提示立即结束进出场，不排队等动画 | 100ms 纯淡入淡出、零位移 |
| 顶部重要提示卡 | 下移 8dp + 淡入；退出上移 8dp 淡出 | 进 180ms `cubic-bezier(0.23,1,0.32,1)`；退 140ms | 关闭点击立即生效，不等退出动画结束再撤交互 | 100ms 纯淡入淡出、零位移 |
| Dialog 与遮罩 | 遮罩淡入 + 框体淡入上移 4dp（无回弹缩放） | 160ms ease-out | 确认/取消立即响应；键盘避让平滑可打断 | 100ms 纯淡入或直接出现，零位移 |

原则：语义状态先更新，绝不把点击回调或数据写入阻塞到动画结束之后；后台/不可见时停掉非必要计时动画装饰（消息 Toast 的生命周期 Timer 在应用退后台可继续或按既有设置策略，重新前台时按剩余时间或状态清理，方案采用退后台暂停计时避免用户在后台错过查看动作）。

## 9. 考虑过的方案与取舍（Approaches）

- **Toast 外观**：早期助手建议统一深色 vinyl 胶囊（跨背景对比稳但色调偏重）→ 维护者提出**亮色白 Toast、暗色暗 Toast** 主题自适应。助手认可并补齐防混淆（亮白 24dp 圆胶囊+浮影 vs 方角内嵌状态卡）和暗色抬升面 `#24323B` 细节后，经明暗及沉浸页视觉稿确认采纳。
- **错误展示位置**：① 文档流持久内嵌错误槽（会推挤列表、产生布局跳动）→ 被维护者以「不要占用布局空间」否掉；② 底部与消息 Toast 挤同一槽位互斥（会抢成功提示位置）→ 被「顶部重要 / 底部消息」双槽位取代。最终采用 **顶部浮层重要卡（不自动消失）+ 底部浮层消息 Toast（自动消失）+ 严重阻断走 Dialog**。
- **撤销策略**：候选含「部分 Toast 带撤销 4.5s」→ 与 2026-12-26 撤销功能整体取消的决定冲突，且短窗口对读屏用户不友好；最终确认**全部不带撤销**，靠「菜单原地再点取消」「重试」「安全备份」承担可逆性。
- **Dialog 风格**：原生右对齐小 TextButton `AlertDialog`（危险确认弱、重名关框丢上下文）被否；采用 42dp 视觉胶囊 + 48dp 触控热区等宽双按钮（窄槽/大字纵排，取消浅底无描边）+ 左取消默认聚焦 + 右后果文案 + 明暗双套 token，获维护者「dialog没问题」确认。

## 10. 旧机制迁移映射（Flutter 实施阶段执行）

| 现有代码 / 文档位置 | 现状 | 目标行为 |
| --- | --- | --- |
| `app/lib/shared/widgets/inline_feedback.dart`（`InlineFeedbackBanner`、`UndoFeedback`） | 页面/面板文档流内嵌展示或撤销横幅 | 删除/停用文档流错误横幅与撤销横幅；错误改调 `importantAlertProvider`（顶部重要 Toast），非阻断成功改调 `messageToastProvider` |
| `app/lib/shared/feedback/undo_controller.dart` | 单条撤销控制器 | 不进入新系统（若 `circular-home-v2` 已合入则直接沿用其删除结果；否则实施时移除其 UI 消费点并评估下线） |
| `shared/widgets/confirm_dialog.dart`、`playlists_page.dart`、`library_page.dart` 的原生 `AlertDialog` | 各自为政的原生样式 | 统一替换为 `AppDialog.confirm` / `AppDialog.input` / `AppDialog.summary`（保持 `showConfirmDialog` 的 `Future<bool>` 签名或适配器，降低调用点改动面） |
| 批量加入队列/歌单后的 `detailBatchMsg` / 页面内嵌成功反馈条 | 文档流插横幅、推挤列表 | 改为关闭面板/退出多选后调用 `messageToastProvider`（底部消息 Toast） |
| 播放页解码失败 / 来源离线内嵌错误槽 | 文档流常驻错误块 | 改走顶部重要提示卡（播放失败带「重试」动作，恢复或手动关闭即收起） |
| `docs/arch/ARCHITECTURE.md` 反馈行、`scripts/prototype_behavior_check.js` | 写着「无 Toast、内嵌反馈」旧断言 | Flutter 实施授权时同步更新；本轮保持不动以避免跨层越权（根 `AGENTS.md` 已收敛为指挥规则与指针，不再承载旧反馈条款） |

## 11. Flutter 模块结构与接口契约（后续编码输入，不在本轮写代码）

- **不新增第三方依赖**：自绘 `OverlayEntry` + `AnimationController` + `Timer` + `IgnorePointer`（非交互区穿透触控）即可，不引入 `overlay_support` / `bot_toast` 等包（符合根 `AGENTS.md` 的依赖准入与禁裸用默认视觉约定）。不使用 `ScaffoldMessenger` 默认 SnackBar（避免被 Scaffold 约束、底部位置和路由生命周期牵制）。
- 建议目录（`feature-first` 约束下的共享 UI 归属 `shared/overlay/`）：
  - `app/lib/shared/overlay/overlay_models.dart`：`TopAlertData`（id、标题、说明、动作类型 `retry/view`、动作回调/目标 route、聚合 key）与 `MessageToastData`（id、文案、可选动作 label、时长、目标回调）。
  - `app/lib/shared/overlay/overlay_providers.dart`：两个顶层 `NotifierProvider` —— `importantAlertProvider`（state 为 `TopAlertData?`，方法 `show/replace/clear/succeedRetry`）和 `messageToastProvider`（state 为 `MessageToastData?`，管理单实例 Timer、剩余时间、暂停/恢复、新换旧；`ref.onDispose` 必须取消 Timer）。
  - `app/lib/shared/overlay/app_overlay_host.dart`：挂在 `MaterialApp.router` `builder` 根部的 Stack 顶层；监听两个 Provider，分别把 `Positioned(top: safeTop+8, left:16, right:16)` 与 `Positioned(bottom: bottomOffset, left/right: 自适应居中)` 渲染在非模态触摸穿透层上。注意：Dialog / BottomSheet 模态路由的 OverlayEntry 若位于 app `builder` 之上，则「位于 Dialog 遮罩之上」的置顶提示需插入 root Navigator 的 `overlay` 或通过顶层 `OverlayEntry` 管理，实施时以 Widget 测试验证实际 z 序。
  - `app/lib/shared/overlay/app_toast.dart`：`MessageToastCard` 与 `ImportantAlertCard` 纯展示 Widget（读取 `ThemeExtension` token、支持 `MediaQuery.disableAnimationsOf(context)` 减少动态分支）。
  - `app/lib/shared/overlay/app_dialog.dart`：`AppDialog` 外壳 + `showAppConfirmDialog`、`showAppInputDialog`、`showAppSummaryDialog`、`showAppErrorDialog` 函数与 `AppDialogShell`（统一宽度、圆角、按钮行、busy 锁定与焦点归还）。
- `AppColors`（或新建 `AppOverlayColors extends ThemeExtension<AppOverlayColors>`，推荐独立 `ThemeExtension` 避免改动现有所有构造 `AppColors` 的测试）：新增第 4.2 / 5.2 / 6.1 节列出的明暗两套字段，在 `AppTheme.light` 与 `AppTheme.dark` 中分别注册，跟随现有外观页主题模式与配色（暗色 accentFg 取当前 `resolvedPalette.darkFg`，默认青瓷 `#8CCBDC`；文字对比已验证）。
- 动画使用 `AnimationController`（`SingleTickerProviderStateMixin` 或 `vsync`），`dispose` 释放；所有回调不依赖动画 `status` 完成才写数据。

## 12. 验收矩阵与证据要求

### 12.1 本轮设计阶段验收（已执行，详见 QA 报告）
- `python scripts/validate_design.py` 退出码 0；`prototype.html` 内联 JS 语法编译通过；`REQUIREMENTS.yaml` YAML 解析通过。
- 无头 Chrome（HTML 原型，非 Flutter 真机证据）实测：顶部重要卡 `top:32px`、底部消息卡 `bottom:124px` 且不压小唱片进度环、设置页 `bottom:32px`、模拟键盘时 `bottom:304px`；列表首行纵向坐标在提示出现前后差值 **0px**；双通道同框不重叠；亮色白底 / 暗色 `#24323B` 计算样式；Dialog 320dp（窄屏槽位两侧各 24dp、卡宽 310dp）宽、24dp 圆角、42dp 视觉胶囊 / 48dp 触控热区等宽按钮、取消浅底无描边且默认焦点、ESC 关闭并归还焦点；D2 重名内联报错且不外溢顶部 Toast；2.0× 字体 + 360dp 无横向溢出；系统减少动态纯淡入淡出。报告：[2026-12-27 弹窗系统设计验证](../../qa/reports/2026-12-27-toast-dialog-design.md)。

### 12.2 后续 Flutter 实施必须补的测试（本轮未测）
- **Unit/Notifier**：消息 Toast 新换旧重置 3s/4.5s Timer、按住暂停/恢复剩余时长、dispose 无 Timer 泄漏；顶部提示手动关闭后同 episode 不误重弹、错误解除自动收起；双槽位状态互不覆盖。
- **Widget 测试**：360/390/480dp × 1.0×/2.0× 字体；`MediaQuery` 键盘 `viewInsets` 变化时底部 Toast 在键盘上 8dp、D2 Dialog 在键盘上 16dp；D1 默认焦点在取消、Tab 圈定、关闭归还触发器；busy 时按钮禁用、点遮罩与系统返回均不关框；模拟提交失败留在框内报错且无顶部重复 Toast；暗色主题下背景/文字/焦点环走 token。
- **integration_test / 真机（Android 15，Xiaomi 2201122C）**：TalkBack 下双通道播报不重复、横滑关闭有按钮等价；真实系统状态栏高度（挖孔屏 `padding.top`）下顶部重要卡不被状态栏遮挡；微信/输入法全键盘与悬浮键盘切换；连续快速加歌单/收藏 20 次无卡死、无 Overflow、列表位置不跳动。

## 13. 风险与已知权衡

- **顶部提示临时遮挡吸顶头部**：不占布局的物理代价是临时盖住顶部搜索框/标题的一部分（约 76–88dp 高）。已通过「可 × 关、可横滑关、不拦截返回」缓解；真机试用后若觉得遮挡搜索输入不便，可后续微调为单行 48dp 窄胶囊，但那属于新视觉调整需重新确认。
- **内嵌错误移除后的发现性**：播放页解码失败移到顶部重要卡后，用户视线若停留在底部进度区可能先注意到顶部卡片；TalkBack 播报与卡片停留至处理保证可发现性，真机需重点回归「单曲连续解码失败」场景不能连弹刷屏（聚合策略必须生效）。
- **玻璃/拟态外观材质**：Toast 与 Dialog 默认使用实色 `surface`/抬升面，不在毛玻璃背景上叠加 `BackdropFilter`，以保证任意壁纸/封面渐变下对比度 ≥4.5:1 并避免长列表滚动 GPU 模糊开销。拟态暗色基准面若用 `#1E282F`，抬升面 `#24323B` 依然比底亮一级，对比关系成立。