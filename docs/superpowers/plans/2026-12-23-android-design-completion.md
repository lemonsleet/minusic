# Android 精简首发设计包补全 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 将现有概念稿补成范围一致、页面与状态齐全、原型可演示且能直接交给 Flutter 开发的 Android P0 设计包。

**Architecture:** 以施工设计为范围基线，按“范围与 Tokens → 设计系统与页面契约 → 主流程 → 原型 → 交接与验证”顺序推进。`tokens.json` 是令牌权威源，`DESIGN.md` 负责组件与视觉，`PAGES.md` 负责页面，`FLOWS.md` 负责跨页流程，避免重复维护事实。

**Tech Stack:** Markdown、DTCG JSON、CSS、原生 HTML/CSS/JavaScript、Python 3 标准库文档检查；不引入 Flutter 或 npm 依赖。

**Spec:** `docs/superpowers/specs/2026-12-23-android-design-completion-design.md`

## Global Constraints

- P0 仅含首次扫描、歌曲/歌手/分类、基础播放、收藏、最近播放、歌单、单浅色设置及本地备份恢复。
- 专辑、文件夹、歌词、完整队列管理页、M3U、深色模式后置；歌曲菜单保留“下一首播放 / 添加到队列”。
- 取消迷你栏；中央唱片显示真实当前封面、播放时旋转、点按进入正在播放。
- 仅做 360–480dp 手机竖屏；覆盖系统大字体和 2.0× 字体压力测试。
- 多值流派允许多类归属；备份采用整包替换并自动生成恢复前安全备份；最近播放包含在备份中。
- 保留选定视觉方向，不重新探索风格，不开始 Flutter 编码。
- 当前目录不是 Git 仓库；本计划不执行 commit、push 或其他 Git 写操作。

## Review Focus

- 后置功能从导航和原型入口漏出：检查 PAGES 和原型中不存在专辑、歌词、完整队列、M3U、深色模式入口。
- 多值分类造成重复计数误解：分类页分别声明“歌曲归属数”和去重歌曲数，批量编辑不清空未参与修改的分类。
- 整包替换误删当前数据：恢复确认前必须有差异预览和当前数据安全备份，失败时保留原数据。
- 大字体与浮动导航遮挡：360dp、2.0× 字体下关键操作可滚动到达，内容底部留白不被导航覆盖。
- 原型静态按钮冒充能力：未实现真实音频、文件或备份能力的控件只展示设计状态，并在原型说明中标识演示性质。

---

### Task 1: 统一范围与浅色 Tokens

**Files:**
- Modify: `docs/design/tokens.json`
- Modify: `docs/design/tokens.css`
- Modify: `docs/product/ROADMAP.md`
- Modify: `docs/product/REQUIREMENTS.yaml`
- Modify: `docs/product/PRD.md`

**Interfaces:**
- Produces: 唯一浅色 Token 集和精简 P0 范围，供 DESIGN、PAGES、UX、FLOWS 与原型使用。

- [x] **Step 1: 将 `tokens.json` 改为当前浅色 DTCG 令牌**

使用 DESIGN 已选定的 `#F4F6F7/#FFFFFF/#172027/#66727A/#E4E9EC/#4F7F90/#B4483C/#101418`，补齐语义色、字体、间距、圆角和阴影；移除 dark mode、Righteous/Poppins 和旧紫色值。

- [x] **Step 2: 让 `tokens.css` 镜像同一组值**

CSS 只服务 HTML 原型；每个颜色值与 JSON 对应，不新增第二套语义。

- [x] **Step 3: 同步产品范围**

ROADMAP、REQUIREMENTS 和 PRD 明确本次 Android 精简 P0 与后置项；保留桌面长期规划时须明确其不是当前 Android 实现范围，不裁决最近任务续播等无关冲突。

- [x] **Step 4: 检查旧令牌与范围残留**

Run: `python -c "import json,pathlib; p=pathlib.Path('docs/design/tokens.json'); d=json.loads(p.read_text(encoding='utf-8')); s=p.read_text(encoding='utf-8'); assert 'dark mode' not in s and 'Righteous' not in s and '#1E1B4B' not in s; print('tokens ok')"`

Expected: 输出 `tokens ok`。

### Task 2: 完成设计系统与页面契约

**Files:**
- Modify: `docs/design/DESIGN.md`
- Modify: `docs/design/UX.md`
- Create: `docs/design/PAGES.md`

**Interfaces:**
- Consumes: Task 1 的浅色 Token 与 P0 范围。
- Produces: 页面 ID、路由、组件状态与返回行为，供 FLOWS 和原型逐项实现。

- [x] **Step 1: 扩充 DESIGN**

定义字体行高、图标资产命名、360–480dp 适配、安全区、组件尺寸，以及歌曲行、浮动导航、播放控件、进度条、卡片、文本输入、Chips、设置行、对话框、底部面板和 Snackbar 的状态契约。

- [x] **Step 2: 创建 PAGES 页面矩阵**

每个 P0 页面登记页面 ID、路由、目的、内容、操作、适用状态、系统返回和联动；覆盖首次权限、扫描、歌曲/歌手/分类、搜索、我的、收藏、最近、歌单、播放、歌曲信息、设置、来源、备份恢复及多选。

- [x] **Step 3: 将 UX 收敛为跨页交互原则**

移除四 Tab、迷你栏、深色和后置页面的现行表述；保留播放状态、扫描、失联、编辑边界等跨页规则，页面细节链接 PAGES。

- [x] **Step 4: 检查页面覆盖与后置入口**

逐项核对 PAGES 包含 Task 2 所有页面；全文搜索确认没有将专辑、歌词、M3U、深色模式或完整队列页标为 P0。

### Task 3: 定义五条主流程与专项验收

**Files:**
- Create: `docs/design/FLOWS.md`
- Modify: `docs/design/MOTION.md`
- Modify: `docs/design/A11Y.md`

**Interfaces:**
- Consumes: PAGES 的页面 ID、路由和状态名。
- Produces: 原型步骤 ID、动效参数和 TalkBack/字体/替代操作验收项。

- [x] **Step 1: 编写五条 FLOWS**

覆盖首次扫描至首播、搜索与入队、收藏/歌单/多分类、来源离线与重连、备份导出与整包替换恢复；每步引用页面 ID，并列成功、失败、取消和返回分支。

- [x] **Step 2: 补全 MOTION**

为导航、中央唱片、页面、底部面板、按压、进度、列表更新和 Snackbar 给出时长、曲线、打断规则及 reduced-motion 替代。

- [x] **Step 3: 补全 A11Y**

定义 TalkBack 顺序和标签示例、48dp 触控、对比度、2.0× 字体、排序与进度非拖动替代、浮动导航遮挡检查及验收矩阵。

- [x] **Step 4: 交叉检查引用**

确认 FLOWS 引用的页面均存在于 PAGES，MOTION/A11Y 覆盖 PAGES 中全部共用交互表面。

### Task 4: 重建 P0 可交互原型

**Files:**
- Modify: `docs/design/prototype.html`
- Modify: `docs/design/previews/library.jpg`
- Modify: `docs/design/previews/settings.jpg`
- Modify: `docs/design/previews/empty.jpg`
- Create: `docs/design/previews/player.jpg`

**Interfaces:**
- Consumes: Tokens、PAGES、FLOWS、MOTION、A11Y。
- Produces: 可点击的 P0 页面与五条流程演示，以及更新后的静态预览。

- [x] **Step 1: 实现原型页面与组件**

使用原生 HTML/CSS/JavaScript 和统一浅色 Tokens；用 SVG 图标替换字符结构图标，覆盖 PAGES 中所有页面及已声明关键状态。

- [x] **Step 2: 实现流程导航和异常切换**

按 FLOWS 提供步骤导航、成功/失败/取消分支、空/加载/错误/离线和边界样本切换；明确“视觉交互演示，不执行真实音频、文件或备份操作”。

- [x] **Step 3: 检查响应式与演示控件**

在 390px 主画布、360px 窄屏和 2.0× 字体模拟下检查滚动、触控区、长文本和导航遮挡；后置功能无可点击入口。

- [x] **Step 4: 更新预览图**

新增当前 P0 播放页预览，并确保其余更新截图来自新原型；旧歌词预览作为历史素材保留但不再列为当前交付。静态截图只作评审证据，不声称真机验证。

### Task 5: 完成交接、索引与自动一致性检查

**Files:**
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`
- Modify: `docs/design/approved.md`
- Modify: `docs/INDEX.md`
- Create: `scripts/validate_design.py`

**Interfaces:**
- Consumes: Tasks 1–4 的全部最终文件。
- Produces: 唯一设计交接入口和可重复执行的一致性检查。

- [x] **Step 1: 编写最终 IMPLEMENTATION-HANDOFF**

列出权威文件、设计决定、路由与资产清单、页面完成矩阵、原型使用方式、Flutter 映射和验收清单；保留真实审批状态，不把文档完成写成用户已批准视觉定稿。

- [x] **Step 2: 更新 approved 与 INDEX**

登记 PAGES、FLOWS 和检查脚本；区分“方向已批准”“设计包已补齐”“设计定稿仍待用户审批”。

- [x] **Step 3: 编写 `validate_design.py`**

仅用 Python 标准库检查 JSON 可解析、关键浅色值一致、必需文件存在、P0 必需页面 ID 存在、后置功能未被标为 P0，以及 Markdown 相对链接目标存在。

- [x] **Step 4: 运行完整检查**

Run: `python scripts/validate_design.py`

Expected: 退出码 0，输出所有检查通过；任何失败都修正后重跑，不跳过。

- [x] **Step 5: 最终人工评审**

对照施工设计逐项检查范围、页面、流程、动效、无障碍、原型和交接；记录未执行的真机验证与仍需用户审批的视觉定稿，不将二者写成已通过。
