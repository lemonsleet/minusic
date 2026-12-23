# 播放区下沉、统一播放模式与启动设置精简 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 完成纯图标播放三键、下沉进度控制、单播放模式、启动即授权与精简设置页，并保持后台和恢复能力。

**Architecture:** 设计文档统一布局与产品边界，原型用同一播放控制 DOM 和显式 permissionState/playbackMode 演示状态。设置只精简入口，PAGE-SOURCES 改由失败摘要进入。

**Tech Stack:** Markdown、原生 HTML/CSS/JavaScript、Python 标准库、agent-browser；不新增依赖。

**Spec:** `docs/superpowers/specs/2026-12-23-player-density-startup-settings-design.md`

## Global Constraints

- 左右切歌 48dp 纯图标，与 56dp 中央按钮水平排列、垂直对齐。
- 进度时间底部至中央按钮顶部约 56dp；左侧单模式按钮按顺序/随机/列表循环/单曲循环循环。
- 启动先系统授权，拒绝才显示介绍页；全部音频入库，无 30 秒设置。
- 设置只留外观、备份、关于；扫描、后台与断连能力不删。
- 非 Git 目录，不写 Flutter，不执行 Git 写操作。

## Review Focus

- 三键中心线、无文字、约 56dp 间距在 2× 下仍可读可达。
- 模式切换不仅换文案，图标与完整模式语义需一致；四态按钮不用布尔 aria-pressed 冒充完整状态。
- 拒绝/永久拒绝/已授权路径不重复弹权限或错误扫描。
- 设置入口移除后来源异常仍有可达恢复路径。
- 上一轮撤销只回退最后操作、不可撤销操作无按钮，不能回归。

---

### Task 1: 更新设计产品契约与回归检查

**Files:**
- Modify: `docs/design/{DESIGN,PAGES,UX,MOTION,A11Y,FLOWS,IMPLEMENTATION-HANDOFF,approved}.md`
- Modify: `docs/product/{PRD,REQUIREMENTS.yaml,M0-DECISIONS,CHANGES}.md`
- Modify: `docs/INDEX.md`
- Modify: `scripts/validate_design.py`

- [x] **Step 1: 添加会失败的布局、权限和设置断言，运行确认 RED。**
- [x] **Step 2: 更新文档并重跑 `python scripts/validate_design.py`，预期 PASS。**

### Task 2: 实现原型、行为验证与交付

**Files:**
- Modify: `docs/design/prototype.html`
- Modify: `docs/design/previews/player.jpg`
- Modify: `docs/design/previews/settings.jpg`
- Modify: `scripts/prototype_behavior_check.js`
- Create: `docs/qa/reports/2026-12-23-player-density-startup-settings.md`
- Modify: `docs/design/IMPLEMENTATION-HANDOFF.md`

- [x] **Step 1: 实现纯图标三键、下沉进度和统一播放模式。**
- [x] **Step 2: 实现启动权限分支和精简设置，保留异常恢复入口。**
- [x] **Step 3: 运行自动检查和浏览器行为断言，更新截图与报告，独立复核并修复阻断问题。**
