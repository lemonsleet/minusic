---
id: QA-DESIGN-2026-12-23
title: Android P0 设计原型验证记录
status: completed
owner: 项目维护者
version: 1.0.0
updated: 2026-12-23
supersedes: null
tags: [design, prototype, verification]
---

# Android P0 设计原型验证记录

日期：2026-12-23。范围：设计文档与 HTML 原型，不是 Flutter 或 Android 真机验证。

## 自动一致性检查

- 命令：`python scripts/validate_design.py`（项目根目录）。
- 修复前：72 项失败，覆盖旧深色 Tokens、缺失 PAGES/FLOWS、原型和旧链接。
- 最终结果：退出码 0；`DESIGN VALIDATION PASSED: tokens, pages, flows, prototype and links are consistent`。

## 真实浏览器检查

- 18 个 P0 页面逐一点击，均有非空内容和全局导航。
- 5 条流程完整执行：ONBOARDING 5 步、SEARCH 5 步、ORGANIZE 6 步、RECONNECT 5 步、BACKUP 6 步；文档与原型步骤数由验证器解析比较，浏览器期望页面与实际 `current` 全部一致。BACKUP 第 5 步为恢复成功态，第 6 步返回设置。
- 歌曲菜单展示 `role=dialog`、`aria-label=歌曲操作` 和 7 个操作。
- 2.0× 字体下歌曲标题计算字号从 15px 变为 30px，次要文字从 12px 变为 24px；播放页主标题 44px、次级操作 22px、设置正文 28px。
- 360dp + 2.0× 字体组合：页面 `scrollWidth=358`、`clientWidth=358`，无横向页面溢出。
- 360dp + 2.0× 下 18/18 页面无横向溢出；进度输入高 48px，±10 秒按钮高 48px，播放页次级操作均约 117×57px，三个设置开关均 48×48px。
- 设置开关视觉轨道使用 accent、高 26px，同时按钮命中区保持 48×48px；歌曲信息文本左对齐。
- 语义 accent 统一为 `#477585`；验证器计算其在白底与页面底色的 WCAG 对比度均 ≥4.5:1。
- 恢复差异包含收藏、歌单、最近播放、手动分类、设置与时间范围。安全备份失败后 `restoreStage` 保持 0 且未开始替换；替换失败显示已回滚，`restoreStage` 保持 1，均不能直接进入成功态。
- 分类计数由 TRACKS 派生，轻音乐实际为 2 且所有入口一致；批量编辑展示混合态、添加/移除预览和未触碰项保留说明。

## 缺陷与修复证据

| 缺陷 | 失败证据 | 修复与复测 |
| --- | --- | --- |
| 多余闭合括号 | Node `--check` 报 `Unexpected token }` | 删除多余层级后语法通过 |
| 全局函数 `top` 冲突 | 页面无渲染，函数未建立 | 改为 `sectionTop`，无手动注入即渲染 |
| 大字体开关未缩放正文 | 开启后标题仍 15px、次文本 12px | 补齐 2× 计算样式，复测 30/24px |
| 窄屏大字体横向溢出 | 360dp 下 `scrollWidth=461`、`clientWidth=358` | 歌曲 Grid 使用 `minmax(0,1fr)` 并重排时长，复测 358=358 |
| 设置开关被通用按钮覆盖 | 背景 transparent、高度 44px | 排除 `.toggle`，复测 accent/26px |
| 独立评审：恢复失败与分类混合态缺失 | 验证器新增失败分支/计数/步骤解析检查，初跑 11 项失败 | 集中修复后验证器与浏览器行为检查均通过 |

## 预览与限制

- 当前预览：`library.jpg`、`player.jpg`、`settings.jpg`、`empty.jpg`。旧 `lyrics.jpg` 是历史素材，不属于当前 P0 交付。
- 未执行：Flutter 实现、Android 真机、真实音频、权限、文件、备份恢复、TalkBack 设备验证。
