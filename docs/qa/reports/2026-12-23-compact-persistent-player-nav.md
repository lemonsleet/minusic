---
id: QA-COMPACT-PERSISTENT-NAV
title: 紧凑浮动导航与原位播放控制验证
date: 2026-12-23
scope: design-prototype
---

# 紧凑浮动导航与原位播放控制验证

> 范围：文档契约、HTML 原型、DOM 行为与静态截图。未执行 Flutter / Android 真机验证。

## 1. 自动检查

- RED：`python scripts/validate_design.py` 在旧契约上失败，7 项（缺 208dp/72dp/64dp、缺播放页仅中央主按钮、缺 260ms/16dp、残留共享元素扩展表述）。
- GREEN：更新 DESIGN/PAGES/MOTION 与原型后，同一命令通过：`DESIGN VALIDATION PASSED`（exit 0）。

## 2. DOM 与交互（agent-browser，独立会话）

| 检查 | 实测结果 | 判定 |
| --- | --- | --- |
| 普通页导航尺寸 | nav 208×62px，左右各一项 + 中央按钮 | 通过 |
| 中央按钮凸出 | disc `top:-8px`，直径 56px，水平居中 | 通过 |
| 首次点击进播放 | screen=player，playing 保持 true，disc 变 `data-action=play` | 通过 |
| 再次点击 | playing true→false，图标 pause→play，aria=播放七里香 | 通过 |
| 锚点不动 | 音乐页/播放页 disc 相对 phone：cx=195、bottomGap=27px 完全一致（12px 底部 + 8px 上凸 + 边框） | 通过 |
| 播放页侧 Tab | nav-shell opacity=0、inert=true、aria-hidden=true、两侧 tabIndex=-1，键盘与读屏隔离 | 通过 |
| 主按钮唯一 | 播放页 `[data-action=play]` 仅 1 个（disc）；控制行 shuffle/previous/next/repeat | 通过 |
| 暂停图标 | `.disc-icon` path === PATHS.pause | 通过 |
| 返回恢复 | 音乐库 shell opacity=1、disc 图标隐藏、aria 恢复导航语义、playing 保留 | 通过 |
| 中断（进入后 60ms 连切 library→mine） | 最终 screen=mine、shell=1、disc=导航态、无残留动画类 | 通过 |
| reduced-motion | reduced=true，页面只执行 pageFadeIn 100ms；按钮状态与 100ms 交叉淡化保留，aria-pressed 同步 | 通过 |
| 360dp 窄屏 | nav 208 居中、无横向溢出 | 通过 |
| 2.0× 字体 | 两侧标签 scrollWidth==clientWidth、图标让位，无溢出 | 通过 |
| 大字体播放页 | 控制行四项、无重复主按钮、disc cx=180（半屏）、gap=27 | 通过 |
| 加载/不可播 | disc disabled=true，aria 分别“正在加载七里香”/“七里香暂不可播放”，点击不改变 playing | 通过 |
| 无封面 | 移除 img src，vinyl 占位，无封面状态不破坏按钮功能 | 通过 |

## 2.1 独立复核与修复

- 独立子代理复核未发现 Critical；4 项 Important（键盘/读屏隔离、App 内 reduced-motion 淡化、加载/不可播/无封面状态、原型回归检查）均完成一轮修复。
- 修复前新增原型断言出现 4 项预期失败，修复后完整 `validate_design.py` 通过；浏览器复测全部通过。
- 底部间距从 16px 校正为契约的 12px；页面地图说明段移出表格；交接入口已链接本报告。

## 3. 预览证据

- `docs/design/previews/library.jpg`：紧凑三项目导航 + 上凸唱片（整页取景）。
- `docs/design/previews/player.jpg`：播放页仅保留原位中央暂停按钮（整页取景）。
- 手机特写留档：`.superpowers/sdd/2026-12-23-compact-persistent-player-nav/crop-library.png`、`crop-player.png`。

## 4. 边界与结论

- 取消中央唱片扩展为大封面的共享元素；大封面随页面容器做一次淡入上移，中央按钮跨路由不重挂。
- 进入播放页不改变播放状态，与 A11Y/MOTION 一致；图标/语义立即更新，不等动画。
- 原型为设计演示，不构成真实音频、文件、备份或 Android 真机通过证据。
- 完整视觉定稿与 Flutter 开工仍待维护者审批。