# 紧凑浮动导航与原位播放控制 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 将底部导航改为紧凑三项目结构，并让中央按钮在播放页原位承担播放/暂停，更新一致的设计契约与可交互原型。

**Architecture:** DESIGN/PAGES/UX 负责导航和播放控制事实，MOTION/A11Y 负责过渡和语义，原型用同一个固定中央按钮表达两种页面状态。自动检查锁定关键尺寸与状态，浏览器截图和逐帧操作验证实际视觉与打断行为。

**Tech Stack:** Markdown、原生 HTML/CSS/JavaScript、Python 3 标准库、现有浏览器验证工具；不新增依赖。

**Spec:** `docs/superpowers/specs/2026-12-23-compact-persistent-player-nav-design.md`

## Global Constraints

- 导航 208×62dp，左右 Tab 各 72dp，中间区域 64dp；中央按钮 56dp、向上凸出 8dp，底部 `12dp + 系统手势安全区`。
- 中央按钮中心、尺寸和安全距离跨页不变；进入播放页不改变播放状态。
- 播放页只保留一个主播放/暂停按钮，即底部中央固定按钮。
- 保留现有浅色 Tokens、P0 页面范围和返回行为，不开始 Flutter 编码。
- 当前目录不是 Git 仓库；不执行 commit、push 或其他 Git 写操作。

## Review Focus

- 快速双击中央按钮：第一次只进播放页，第二次按真实状态切换播放，不重复压入 PLAYER。
- 过渡中途系统返回：最终恢复来源页与唱片，不残留隐藏 Tab 或播放页重复按钮。
- 暂停、加载、不可播与无封面：按钮图标、禁用状态和语义标签与真实状态一致。
- 360dp 与 2.0× 字体：紧凑导航不溢出，固定按钮不遮播放页关键操作。
- reduced-motion：无位移和旋转，页面与按钮状态仍完整可理解。

---

### Task 1: 更新权威设计契约与回归检查

**Files:**
- Modify: `docs/design/DESIGN.md`
- Modify: `docs/design/PAGES.md`
- Modify: `docs/design/UX.md`
- Modify: `docs/design/MOTION.md`
- Modify: `docs/design/A11Y.md`
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`
- Modify: `docs/design/approved.md`
- Modify: `docs/adr/0003-floating-nav.md`
- Modify: `docs/INDEX.md`
- Modify: `scripts/validate_design.py`

**Interfaces:**
- Produces: 紧凑导航尺寸、固定中央按钮状态机、动效与无障碍契约，供 Task 2 原型逐项实现。

- [x] **Step 1: 先添加会失败的结构断言**

在 `validate_design.py` 中断言 DESIGN 含 `208dp`、`72dp`、`64dp`、`56dp`、`8dp`，PAGES 含播放页仅保留中央主按钮，MOTION 含 `140ms`、`160ms`、`260ms`、`16dp` 和 reduced-motion 的 `100ms`，且不再出现“当前封面共享元素扩展”。

- [x] **Step 2: 运行检查并确认旧文档不满足新契约**

Run: `python scripts/validate_design.py`

Expected: FAIL，指出缺少紧凑尺寸或仍含旧共享元素表述。

- [x] **Step 3: 更新设计、页面、交互、动效和交接文档**

按 Spec 的精确尺寸和时序改写旧全宽导航、共享元素封面、播放页重复主按钮及“所有页面完整浮动导航”表述；登记本次已批准调整和新 Spec，不改变其他 P0 内容。

- [x] **Step 4: 重跑文档检查**

Run: `python scripts/validate_design.py`

Expected: PASS，输出 `DESIGN VALIDATION PASSED`。

### Task 2: 实现原型并验证视觉与中断行为

**Files:**
- Modify: `docs/design/prototype.html`
- Modify: `docs/design/previews/library.jpg`
- Modify: `docs/design/previews/player.jpg`
- Create: `docs/qa/reports/2026-12-23-compact-persistent-player-nav.md`
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`

**Interfaces:**
- Consumes: Task 1 的尺寸、状态、动效和语义契约。
- Produces: 可点击验证的紧凑导航、固定播放控制和更新后的评审证据。

- [x] **Step 1: 为原型补充可检查的状态标记**

让导航、左右 Tab、中央按钮和播放页控制行具有稳定 class/data 属性；中央按钮在 PLAYER 使用 `data-action="play"`，其他页面使用 `data-go="player"`，并标记播放页模式。

- [x] **Step 2: 实现固定中央按钮和页面过渡**

普通页使用 208×62px 居中胶囊、56px 按钮和 8px 上凸；PLAYER 只隐藏底座与左右 Tab，不重挂或移动中央按钮。播放页内容使用 260ms 淡入/16px 上移，图标 140ms、底座 160ms；reduced-motion 仅 100ms 淡化。

- [x] **Step 3: 运行自动检查并核对 DOM 状态**

Run: `python scripts/validate_design.py`

Expected: PASS。浏览器中确认普通页有三个导航项，PLAYER 无可见左右 Tab、仅一个 `data-action="play"`，且进入前后中央按钮 bounding box 相同。

- [x] **Step 4: 验证关键交互和适配**

在浏览器检查首次点击进入不改变 `playing`、第二次点击才切换；过渡中返回、快速重复操作、360px、390px、2.0× 字体和 reduced-motion。所有场景最终状态一致，无重复 PLAYER、溢出或遮挡。

- [x] **Step 5: 更新预览和验证记录**

从最终原型重新截取 library/player，记录实际执行的检查、截图和未执行的真机验证；交接文档保留“完整视觉定稿与 Flutter 开工仍待审批”。
