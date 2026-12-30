---
id: DOC-SPEC-2026-12-27-MOTION-HAPTICS-SPRING
title: 弹簧滚动与触感反馈契约草案（待确认后合入 docs/design/MOTION.md）
status: superseded（§2 触感合入 MOTION.md v1.13.0；§1 弹簧滚动合入 MOTION.md v1.14.0）
owner: 项目维护者
version: 0.2.0
updated: 2026-12-30
supersedes: null
tags: [motion, haptics, scroll, draft]
---

# 弹簧滚动与触感反馈契约草案

> 2026-12-30：维护者已确认触感反馈与弹簧滚动条款：§2 已合入 `docs/design/MOTION.md` v1.13.0（含 `AppHaptics`、触发表、默认继承与禁止裸调），§1 滚动物理与弹簧已合入 `MOTION.md` v1.14.0。本文仅保留草案历史，实施以 `MOTION.md` 为准。
>
> 本文是待维护者确认的新增交互契约草案，当前**不是**已批准设计；确认后合入 `docs/design/MOTION.md` 并同步 `docs/design/A11Y.md`、对应实施计划。未批准前不得据此改 `app/lib`。
> 现状事实：`docs/design/MOTION.md` v1.12.0 已覆盖页面/面板/弹窗/Toast/按压/唱片等 20 条动效契约，但未规定滚动物理与触感反馈；`app/lib` 中 `ScrollPhysics`、`HapticFeedback`、`Vibration` 均为 0 处，现有 40+ 处列表走 Android 默认 `ClampingScrollPhysics` + 发光边缘。

## 1. 滚动物理：弹簧过滚动

- 目标：消除 Android 默认「撞底硬停 + 发光边缘」的原生观感，全应用纵向列表默认使用带惯性与回弹的弹簧滚动。
- 全局默认：在 `MaterialApp.router` 设置 `scrollBehavior: const AppScrollBehavior()`，覆写 `getScrollPhysics` 为 `BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())`，覆写 `buildOverscrollIndicator` 使用 `StretchingOverscrollIndicator` 替代 Android 默认 `GlowingOverscrollIndicator`。
- 必须豁免（显式 `physics: const ClampingScrollPhysics()`，避免手势冲突或视觉抖动）：
  1. `playlist_detail_page.dart` 的 `ReorderableListView.builder`：拖拽排序与回弹抢手势；
  2. `album_detail_page.dart`、`albums_page.dart` 等 `CustomScrollView` + `SliverAppBar` 沉浸头：逐页验证吸顶与回弹不打架；
  3. 所有 BottomSheet 内部列表：防止弹窗整体随列表回弹抖动；
  4. 水平 Chips / 范围条：横向手势不与纵向弹簧耦合。
- 减少动态：`MediaQuery.disableAnimationsOf(context)` 为 true 时退回 `ClampingScrollPhysics`，不做拉伸回弹。
- 注意：`BouncingScrollPhysics` 是 iOS 橡皮筋手感，与 Android 12+ 欠阻尼拉伸不完全等价；本契约选择它作为统一实现，不承诺逐像素复刻某一厂商 ROM。

## 2. 触感反馈：状态确认，不做滚动 tick

- 入口：`flutter/services.dart` 的 `HapticFeedback`，无需新增依赖；不申请 `VIBRATE` 权限。若后续要自定义强度改用 `VibrationV2`，须单列 Android 13+ 权限与小米 ROM 实测结论。
- 封装 `AppHaptics`，提供统一开关（跟随系统触感设置，并留 App 内关闭项的可选扩展位）。

| 触发 | 反馈 | 理由 |
| --- | --- | --- |
| 播放/暂停、上一首/下一首 | `mediumImpact()` | 明确状态切换，物理按键质感 |
| 收藏切换、模式循环切换、加入歌单成功 | `lightImpact()` | 原地状态确认，轻而不吵 |
| 长按进入多选/选择入口、拖拽排序开始与落位 | `mediumImpact()` | 手势交接点 |
| 删除确认等破坏性操作 | `heavyImpact()`（慎用，每流程至多一次） | 不可逆前的一次强调 |
| Tab 切换、单选器 | `selectionClick()` | 部分 Android 机型静默，不作唯一反馈 |

- 明确不做：列表滚动逐项 tick 触感。Flutter 无官方滚动 tick haptic API，需 MethodChannel 调 Android 振动器（API 30+ 才较可靠），高频调用会拖慢 UI 线程、耗电并被系统限流；若日后作为可选设置提供，须默认关闭 + ≥40ms 节流 + 真机验证。
- 与动效契约一致：语义状态先更新，不等待触感或动画完成；快速连续点击只保留最新状态，不堆积触发。

## 3. 让 AI 自动落地的门禁（确认后同步实施）

1. 源码级静态检查（扩展 `scripts/validate_design.py` 或新增 CI 步骤）：扫描 `app/lib/**/*.dart`，出现裸 `showModalBottomSheet(`、`showDialog(`、`SnackBar(`、`GoRoute(... builder:)` 等禁用原语，或 `AppTheme.build` 缺 `textTheme` / `pageTransitionsTheme` 即失败。
2. Widget 测试断言：根 Tab 分支切换与播放页过渡存在且时长/曲线符合 `MOTION.md`；`disableAnimations: true` 时零位移；`AppScrollBehavior` 在豁免列表上仍为 `ClampingScrollPhysics`。
3. 真机验收证据：按根 `AGENTS.md` 报验收门禁，记录设备型号、Android/App 版本、慢放录屏或手感观察；触感须在目标小米真机确认系统触感开启时可感知，未测标「未测」。

## 4. 风险与例外

- 弹簧滚动与 `MOTION.md` 现有「一级页切换 180ms 淡出/入、不横向滑整页」不冲突，前者作用于列表过滚动，后者作用于路由过渡；但「逐行弹簧入场」与 `MOTION.md:32`「受影响行淡入/出，不逐行入场」冲突，不在本契约内。
- 小米系统限制安装需维护者手动点同意，因此真机验证不可由 Agent 自行绕过；未真机验证的改动只能报「待真机验收」。
- 若维护者判定全局弹簧手感过软，可退化为「仅纵向主列表启用 + 设置页/弹窗内保持 Clamping」，但需在本节记录例外清单。
