# AGENTS.md — 本地音乐播放器项目协作规范

> 本文件只放常驻指挥规则、授权红线与文档指针；产品、视觉、技术与验收明细以指向的权威文档为准，不在本文件缓存。

## 入口与权威指针
- 开工前先读 `docs/INDEX.md`、`docs/STATUS.md`、`docs/HANDOFF.md`、`CONTRIBUTING.md`。
- 产品与范围：`docs/product/PRD.md`、`REQUIREMENTS.yaml`、`CHANGES.md`、`FUTURE-PAGES.md`。
- 视觉与动效：`docs/design/IMPLEMENTATION-HANDOFF.md`、`DESIGN.md`、`PAGES.md`、`MOTION.md`、`A11Y.md`。
- 技术与架构：`docs/arch/ARCHITECTURE.md`、`DATA.md`、`API.yaml`。
- 任务与验收：`docs/eng/PLAN.md`、`TEST-PLAN.md`、`CONVENTIONS.md`；会话流程见 `docs/eng/AGENT-WORKFLOW.md`。
- 历史探索稿、旧桌面基线、旧编号路径与早期候选方案不得覆盖当前权威文档；发现冲突先指出影响并等待维护者裁决，不挑方便的一份执行。

## 常驻指挥规则
- 先方案、后编码：产品、视觉、技术与范围变更先形成自包含文档并经维护者确认；用户明确要求优先，已确认范围优先于推测，更好的方案可提出但不得擅自替换。
- 按任务阶段自主选择已安装 skills 并遵循其最佳实践；不无关调用，不照搬 Web 或其他框架方案。
- 所有可见 UI 优先使用项目内自建 UI 库 `app/lib/ui/`（`UiButton`/`UiIconButton`/`UiSwitch`/`UiSlider`/`UiSegmentedCapsule`/`UiTextField`/`UiCard`/`UiListRow`/`UiDialog`/`UiSheet`/`UiToastHost` 与 `MinusicIcons` 自绘矢量图标，规范见 `docs/eng/UI-LIBRARY.md`）或按语义 tokens 定制的实现；禁止裸用 Material 默认视觉（`ListTile`、`AlertDialog`、`showModalBottomSheet`、`SnackBar`、`Icons.*` 等）及默认过渡。`MaterialApp`、`Scaffold`、`Theme`、`ListView.builder` 等平台底座照常使用。存量页面增量迁移，不要求一次性全量替换。
- 动效、滚动物理与触感反馈按 `docs/design/MOTION.md` 执行，禁止裸用默认过渡；新增或改动手感先补设计契约并确认，再改代码。**新功能默认继承动效与触感**：新页面/新路由必须经统一转场工厂自动获得所属层级的转场（一级 Tab 横向滑动、二级/三级页层叠），新交互必须按 `MOTION.md` 触感表接入统一 `AppHaptics` 或由所用 UI 库组件自动触发，不需要每次重新征询；只有引入全新的转场形态、动效类型或触感语义时才先补契约。功能报验收时必须同时确认所属转场层级、触感触发点与 reduced-motion 行为，缺项不得报可验收。
- 允许引入第三方依赖，不预设「自造轮子优先」：引入前说明必要性与自研成本对比，验证与 Flutter 3.50.4 / Dart 3.14.4 / AGP 9.3.1 / compileSdk 37 的兼容（`pub get` + `analyze` + 全量 `test` + release 构建），更新 `docs/release/LICENSES.md`；已实测构建不兼容的包（如 `on_audio_query`）不得再引入。`pubspec.yaml` 串行修改。
- 不删除已确认功能，不为简化开发牺牲已确认体验，不用静态演示、mock 数据或未执行的检查冒充实现。

## 报验收门禁
- 向维护者报告「已完成 / 可验收」前：`dart format`、`flutter analyze`、全量 `flutter test` 与相关原生测试必须实际执行且退出码 0；不得删除、弱化、注释或降级既有存量测试，不写无实质断言的假测试。
- 涉及 UI、播放、权限、后台或触感的改动，必须 Android 真机验证并附设备型号、Android/App 版本、截图或录屏证据；未执行标「未测」，只能报「待真机验收」，不得报已完成。
- 发布前另需 release 构建与独立代码/设计复核；分层矩阵与证据元数据见 `docs/eng/TEST-PLAN.md §6–§7`。

## 授权与接续
- Git：Agent 自判 commit，提交即 push；合并 `main`、打 tag、正式发布与改写历史需维护者当次批准。
- 对外发送、删除不可逆文件、写 `~/.dsh/` 等按宿主授权边界逐次确认；破坏性操作先核对绝对路径并说明回退方式。
- 新文档登记 `docs/INDEX.md`；状态同步 `docs/STATUS.md`；跨会话接续更新 `docs/HANDOFF.md`；需求变化写 `docs/product/CHANGES.md`，缺陷写 `docs/qa/BUGS.md`。
