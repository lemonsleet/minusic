---
id: QA-PLAYER-DENSITY-STARTUP-SETTINGS
title: 播放区下沉、启动权限与设置精简验证
date: 2026-12-23
scope: design-prototype
---

# 播放区下沉、启动权限与设置精简验证

> 仅验证设计文档与 HTML 原型；未执行 Flutter、Android 权限或音频真机验证。

## 自动与行为检查

- `python scripts/validate_design.py`：最终 `DESIGN VALIDATION PASSED`。
- `scripts/prototype_behavior_check.js` 在独立 agent-browser 会话连续执行两次，每次 24 项断言全部 true，覆盖冷启动、布局、撤销与恢复路径。

| 检查 | 实测结果 |
| --- | --- |
| 启动权限 | 初始 undecided 且显示系统权限弹层；拒绝进首次使用页；重试并允许后 granted + library |
| 详情页中央按钮 | 直接播放/暂停，不进入 PLAYER；空槽 disabled、tabIndex=-1 |
| 进入播放页 | 不改变 playing；左右切歌均为无文字纯图标按钮 |
| 三键几何 | 左右实际 48×48px，中央 56×56px，中心线误差 ≤1px；默认进度间距 59px（目标约 56px） |
| 播放模式 | sequence → shuffle → list → one → sequence，图标与语义同步 |
| 撤销 | 队列操作只撤销最后一项；收藏真实回退；不可撤销反馈无撤销按钮 |
| 全局反馈 | 无 Snackbar DOM，反馈位于操作页面或菜单 |
| 旋转与减少动态 | 唱片 24s；系统/评审减少动态下停止 |
| 设置 | 无来源、30 秒、后台、减少动态入口；备份位于关于上方 |
| 来源恢复 | 可从失败摘要进入 PAGE-SOURCES，返回真实来源页 |
| 360dp + 2× | 无横向溢出 |
| 360/390/480dp + 2× 播放页 | 滚至底部后的进度间距分别 55/56/57px，操作可达且无遮挡 |
| 永久拒绝/已授权启动 | 永久拒绝显示系统设置入口；granted 启动不重复弹权限 |

## 独立复核与修复

- 独立复核无 Critical；6 项 Important 已修复：旧双模式文案、歌曲信息恢复入口、48dp 实际尺寸、大字体遮挡、永久拒绝/已授权覆盖、证据链缺口。
- 模式按钮使用完整四态语义，顺序与列表循环图标不同，不以布尔 pressed 冒充四态。
- 行为脚本具有完整状态重置，可重复执行；自适应间距以统一顶部基准计算，避免旧滚动位置影响。
- 时长过滤后置残留已清理，覆盖更新与探针契约不再要求首发时长设置。

## 预览

- `docs/design/previews/player.jpg`：纯图标三键、单模式按钮、下沉控制区。
- `docs/design/previews/settings.jpg`：外观→本地备份与恢复→关于。
- 手机特写位于 `.superpowers/sdd/2026-12-23-player-density-startup-settings/`。

## 边界

- 底层扫描、后台播放和断连恢复保留；设置仅精简入口。时长过滤及对应首发门禁后置。
- 原型系统权限弹层是设计状态模拟，不是 Android 权限行为证据。完整视觉定稿与 Flutter 开工仍待审批。