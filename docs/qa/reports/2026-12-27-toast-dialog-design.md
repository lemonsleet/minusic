---
id: DOC-QA-TOAST-DIALOG-DESIGN-20261227
title: v1.12.0 Toast 与 Dialog 弹窗系统设计验证报告
status: current
owner: 项目维护者
version: 1.0.0
updated: 2026-12-27
supersedes: null
tags: [qa, design-verification, toast, dialog, prototype]
---

# v1.12.0 Toast 与 Dialog 弹窗系统设计验证报告

> 证据边界声明：本轮只改了设计文档、HTML 原型与 `scripts/validate_design.py`，**未修改 Flutter 代码 `app/lib`**。以下通过结论均属于 HTML 设计原型与静态契约校验，**不代表 Flutter Widget 测试、Android 真机或 TalkBack 真机已通过**。

## 1. 证据元数据

- **关联功能/问题**：音乐播放器弹窗系统重设计 v1.12.0——重要 Toast 顶部悬浮、消息 Toast 底部悬浮（亮白暗深自适应、零文档流占位），明暗 Dialog 三模板 + 阻断式错误告知，废止 2026-12-23「全应用零 Toast / 文档流内嵌错误横幅」旧条款。
- **生成时间**：2026-12-27 10:12（Asia/Shanghai，UTC+8）。
- **关联文档编号**：
  - 设计规格：`DOC-OVERLAY-TOAST-DIALOG-SPEC`（`docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md`）
  - 设计文档：`docs/design/DESIGN.md` v1.12.0、`PAGES.md`、`MOTION.md`、`A11Y.md`、`UX.md`、`FLOWS.md`、`IMPLEMENTATION-HANDOFF.md`
  - 审批记录：`docs/design/approved.md`（v1.12.0 条目）、`docs/product/CHANGES.md`（2026-12-27 行）
  - Git 分支：`design/toast-dialog-system`（基线 `main` `ecb949d`），worktree `E:/deepseek-harness/work-workspace/lmp-toast-dialog`
- **测试环境版本**：Windows x64 桌面；Python **3.12.10**（含 PyYAML）；无头 Google Chrome **`Chrome/159.0.8154.113`**（通过 CDP `Runtime.evaluate` / `Page.captureScreenshot` 直连，无第三方自动化框架）；浏览器视口 `1440×1450`，截图按手机外框 `scale:2` 裁剪。访问方式：`file:///.../docs/design/prototype.html#library` 直接加载。
- **来源命令/脚本**：
  - `python scripts/validate_design.py` → 退出码 **0**，输出 `DESIGN VALIDATION PASSED: tokens, pages, flows, prototype and links are consistent`。
  - `python -c` 调用 `yaml.safe_load` 解析 `docs/product/REQUIREMENTS.yaml` → 退出码 **0**，共 **17** 条需求且 `id` 无重复。
  - 内联 `<script>` 通过 Node `vm.Script` 语法编译检查（0 SyntaxError）。
  - CDP 自动化脚本（临时进程使用写死的绝对 `--user-data-dir` 与 `--noerrdialogs`，`try/finally` 中用 `taskkill /PID <pid> /T /F` 清理测试进程并删除临时 profile，结束时「无法创建数据目录」弹窗计数为 **0**）。

## 2. 自动断言结果（17 项主断言全部通过 + 视觉修正后 5 项关键回归通过）

| 维度 | 断言内容 | 实测值 | 结果 |
| --- | --- | --- | --- |
| 顶部重要 Toast 位置 | 贴系统状态栏下（`top:32px`）、左右 16dp | `offsetTop=32`、`offsetLeft=16` | 通过 |
| 顶部重要 Toast 关闭热区 | 关闭「×」实际可点区域 ≥48×48dp | 实测 `48×48` | 通过 |
| 零布局占位（CLS） | 提示出现前后歌曲列表首行 `getBoundingClientRect().top` 变化 | `deltaY = 0` | 通过 |
| 底部消息 Toast 位置与并存 | 底边距屏底 124dp、与顶部重要卡同框不重叠、带动作寿命 4500ms | `bottomGap=124`、无重叠、`data-duration="4500"` | 通过 |
| 双通道子容器隔离 | 点关闭顶部「×」后顶部消失、底部消息仍在且不被重建打断 | `topGone=true, msgKept=true` | 通过 |
| 设置页与键盘避让 | 设置页（无小唱片）底边距屏底 32dp；模拟键盘时位于键盘上方 8dp（296+8=304） | `sBottom=32`、`kBottom=304` | 通过 |
| 暗色 Toast 配色 | 消息与顶部重要卡均为抬升面 `#24323B`、文字 `#ECF2F5`（非纯黑） | 计算样式 `rgb(36,50,59)` 与 `rgb(236,242,245)` | 通过 |
| D1 Dialog 几何与遮罩 | 390dp 下宽 320、圆角 24、浅色遮罩 `.32`、双按钮各 48dp 且等宽 | `w=320`、`24px`、`rgba(23,32,39,0.32)`、按钮高 `[48,48]` 宽 `[129,129]` | 通过 |
| D1 焦点与 ESC | 默认焦点在「取消」；ESC 关闭并把焦点还给触发按钮 | `activeText="取消"`、关闭后 `activeElement === opener` | 通过 |
| 窄屏 360dp 适配 | 外层左右内边距各 ≥24dp，卡宽在槽位内收缩不超宽 | 卡外宽 `310px`（含手机外框 1px 描边 360-2-48），左右留白 `24px` | 通过 |
| D2 输入与报错边界 | 打开默认聚焦输入框、空值禁用创建；输入「通勤与夜晚」触发框内重名报错且「创建」禁用，**不弹顶部重要 Toast**；改字为「睡前民谣」错误清空、按钮恢复；焦点一直在输入框 | 全部符合，焦点未丢 | 通过 |
| D3 异步 busy 锁定 | 点击「备份并恢复」后双按钮禁用、按 ESC 不关框；500ms 模拟完成自动关框并发底部消息 Toast | 完成文案含「已从备份恢复 15 个歌单」 | 通过 |
| 2.0× 大字体 + 360dp 窄屏 | 顶部重要卡、底部消息 Toast、D1 Dialog 均不超出手机左右内边界 | 三者 `left/right` 均在手机内容盒内 | 通过 |
| 减少动态 | 三类弹层动画均为 `tFade` 纯淡入淡出、时长 0.1s、无位移 | `[tFade:0.1s, tFade:0.1s, tFade:0.1s]` | 通过 |
| 错误视图状态迁移 | 切到「错误/部分失败」状态时弹出顶部重要提示卡，页面内不再渲染 `.callout.error` 内嵌横幅 | `topShown=true, inlineCallout=false` | 通过 |
| 全页面回归 | 原型 21 个 `data-screen` 页面逐一切换渲染无空页 | `count=21, bad=[]` | 通过 |
| 运行期异常 | 整个 CDP 会话 `Runtime.exceptionThrown` 捕获数 | **0** | 通过 |

### 验证过程中发现并修复的真实缺陷（已回归通过）

1. **输入框默认焦点落在禁用按钮上**：D2 初版把 `data-dlg-focus` 放在初始禁用的「创建」按钮，浏览器忽略 `disabled` 元素 focus 导致打开后焦点没进输入框；改为输入框默认聚焦并过滤 `button:not([disabled])` 回退项，已复测 `focused=true`。
2. **双通道共用 innerHTML 互相重建**：顶部提示更新会把底部消息 DOM 也重建（重启对方动画/中断手势）；拆分为 `#topToastHost` 与 `#msgToastHost` 两个独立子容器，推送/关闭各走 `renderTopToast()` / `renderMsgToast()`，已复测关闭顶部不影响底部。
3. **减少动态被全局 `animation:none!important` 覆盖**：项目原有 `.phone.reduced` 规则禁止全部动画，用高优先级选择器与 `!important` 指定 `tFade` 纯透明度淡入淡出（无位移），已复测 `tFade:0.1s`。
4. **底部消息被 `left:50%` 半屏可用宽折行、「查看」按钮视觉过高**：绝对定位 `left:50%` 下 `width:auto` 的收缩可用宽只剩半屏，短文案被挤成两行；改 `width:max-content`（保留 `max-width` 上限与 2.0× 固定宽规则）后单行胶囊高 **50dp**。顶部「查看」按钮改为视觉 **34dp** 胶囊 + `::after` 透明热区扩展到 **≥48dp**，已复测视觉高 34、热区达标，人工目检重截截图通过。

## 3. 原型实机截图（无头 Chrome 渲染，非真机）

- ![浅色双通道 Toast](../../design/previews/toast-dialog-light.png)（`docs/design/previews/toast-dialog-light.png`）：顶部白底红条重要提示卡 + 底部单行白胶囊消息 Toast（带「查看」），同时显示且不遮小唱片进度环。
- ![暗色双通道 Toast](../../design/previews/toast-dialog-dark.png)（`docs/design/previews/toast-dialog-dark.png`）：暗色下抬升面 `#24323B` 双通道提示。
- ![浅色删除确认 Dialog](../../design/previews/dialog-light-delete.png)（`docs/design/previews/dialog-light-delete.png`）：D1 模板，24dp 圆角、遮罩 .32、取消/删除歌单 48dp 等宽双按钮。
- ![暗色新建歌单重名输入 Dialog](../../design/previews/dialog-dark-input.png)（`docs/design/previews/dialog-dark-input.png`）：D2 模板暗色内凹输入面 `#141C21`、浅红错误 `#F3B7B0`、创建按钮禁用态。

## 4. 明确未测项（不得当作已通过）

- Flutter Unit/Widget/integration_test：未执行（本轮未改 Dart 代码）。
- Android 真机：挖孔状态栏真实 `padding.top`、物理返回键（`PopScope`）、全键盘/悬浮键盘 `viewInsets`、退后台计时策略、长列表滚动手势与顶部卡点击冲突：未测。
- TalkBack 真机读屏播报顺序与重复播报抑制、非拖动关闭手势实测：未测（HTML `role` 与 `aria` 仅作设计标注）。
- 旧手动脚本 `scripts/prototype_behavior_check.js`：含旧 `noToast`/旧撤销断言，本轮按设计分支惯例未运行、未修改，列入 Flutter 实施授权时的同步清单。