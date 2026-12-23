# 上下文底部控制与无 Toast 播放页 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 实现固定三槽位底部控制、重排播放页常用操作，并把所有 Toast/Snackbar 改为页面内嵌反馈。

**Architecture:** DESIGN/PAGES/UX 和 PRD/CHANGES 统一新交互；原型复用同一 nav/disc DOM，根据三类页面更新槽位。通知只写 `feedback` 状态并渲染在操作所属页面/面板，不生成全局弹层。

**Tech Stack:** Markdown、原生 HTML/CSS/JavaScript、Python 标准库、agent-browser；不新增依赖。

**Spec:** `docs/superpowers/specs/2026-12-23-contextual-player-controls-design.md`

## Global Constraints

- 底座与中央按钮跨页面保留且不重挂；左右槽位图标在上文字在下。
- 详情页左侧首页、中央播放暂停；播放页左右切歌；首页/我的保持原导航。
- 中央唱片 24 秒一圈，减少动态和不可见停止；播放/暂停图标保持正向。
- 播放页更多菜单只有加入歌单、歌曲信息；移除 ±10 秒及全部 Toast/Snackbar。
- 当前目录不是 Git 仓库，不执行 Git 写操作，不开始 Flutter 编码。

## Review Focus

- 详情页中央按钮不得误进 PLAYER；播放页进入动作仍不改变 playing。
- 空槽、隐藏槽、切换后旧控件不得残留焦点或读屏入口。
- 通知只存在当前页面/面板，不遮挡固定控制区；撤销应可逆且可见。
- 360dp、2× 字体下模式/收藏/更多与进度条不重叠、不溢出。
- 减少动态下旋转停止，页面过渡仍可理解；快速切换不回归旧槽位。

---

### Task 1: 更新契约并锁定新行为

**Files:**
- Modify: `docs/design/DESIGN.md`
- Modify: `docs/design/PAGES.md`
- Modify: `docs/design/UX.md`
- Modify: `docs/design/MOTION.md`
- Modify: `docs/design/A11Y.md`
- Modify: `docs/design/FLOWS.md`
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`
- Modify: `docs/design/approved.md`
- Modify: `docs/adr/0003-floating-nav.md`
- Modify: `docs/product/PRD.md`
- Modify: `docs/product/REQUIREMENTS.yaml`
- Modify: `docs/product/CHANGES.md`
- Modify: `docs/INDEX.md`
- Modify: `scripts/validate_design.py`

**Interfaces:**
- Produces: 三槽状态、播放页布局、更多菜单和内嵌反馈契约，供 Task 2 实现。

- [x] **Step 1: 添加新契约与原型的失败断言**

检查三槽语义、24s 旋转、无 Snackbar/±10 秒、更多菜单、进度位置和原型三槽 DOM；先运行确认旧内容失败。

- [x] **Step 2: 更新文档并重跑检查**

用新规则替换旧侧 Tab 消失、播放时旋转、±10 秒和 Snackbar 规则；运行 `python scripts/validate_design.py`，预期 PASS。

### Task 2: 实现原型并验证

**Files:**
- Modify: `docs/design/prototype.html`
- Modify: `docs/design/previews/library.jpg`
- Modify: `docs/design/previews/player.jpg`
- Create: `docs/qa/reports/2026-12-23-contextual-player-controls.md`
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`

**Interfaces:**
- Consumes: Task 1 的固定槽位、反馈与无障碍契约。
- Produces: 可交互原型和最终验证证据。

- [x] **Step 1: 实现固定三槽与播放页布局**

用 navLeft/navRight/disc 三槽替换两侧功能；保持按钮 DOM 与锚点。重排模式、收藏、更多和进度，移除 ±10 秒与旧控制行。

- [x] **Step 2: 用内嵌反馈替代 Toast**

notify 只更新 `feedback` 字符串；在操作页面/面板显示，支持撤销，不生成 snackbar/Toast DOM。

- [x] **Step 3: 验证并保存证据**

运行设计检查；浏览器断言三页槽位、中央按钮语义、菜单、无 Toast、旋转、键盘/读屏、360/390/480、2×、减少动态及中断。更新截图和验证报告，独立复核后修复阻断问题。
