# 状态板

> 更新时间：2026-12-26。当前工作状态：`main` 合入 M1.1、Flutter 3.50.4 升级以及 v1.11.0 已确认视觉设计文档；分支 `design/mine-settings-v111` 已按 v1.11.0 落地「我的 + 设置」一组（见下表），其余页面仍为旧 UI。tag 与正式发布仍冻结。

| 项 | 状态 | 下一步 |
|---|---|---|
| 主干与分支 | `main` 已合入 M1.1、SDK 3.50.4 升级与 v1.11.0 设计分支（提交哈希以 `git rev-parse main` 为准）；本地保留 `main` 与设计分支 `design/mine-2221` | 新工作从 `main` 开分支；历史提交全部在 `main` 中，不恢复已删本地分支 |
| M0 / 设计深化 / Flutter 技术方案 | 已批准 | 无方案变更先走维护者确认 |
| Flutter M1 Task 1–7 / M1.1 | 已实现并合入 `main`；M1.1 独立复核 `m11-final-review` 结论为 0C/0I/0M、Ready for dogfood: Yes（历史结论，基于旧 SDK 3.35.7） | 维护者真机反馈"设计、体验、动效都很差"，准备按模块重做；旧 3 分钟验收清单不再作为当前依据 |
| SDK 升级 | Flutter 3.50.4 / Dart 3.14.4 / Gradle 9.5.0 / AGP 9.3.1 / KGP 2.4.20 / compileSdk 37；构建需 JDK 21（`.tools/jdk-21`），详见 `docs/eng/SDK-UPGRADE-3.50.md` | 在 Android 15 真机重跑播放/后台/断连/权限矩阵（升级后尚未做） |
| 设计文档与实现 | `docs/design` v1.11.0 已确认；分支 `design/mine-settings-v111` 已实现：我的页 2-2-2-1、流派页（原始标签聚合/未标注/详情不受手动覆盖影响）、专辑页（名称聚合/未知置后/圆图网格）、设置分组卡片、多语言（跟随系统/简/英/繁，各 273 条）、歌曲淡入淡出（起播淡入/暂停淡出包络 0.5–5.0s）、外观页（浅/深/跟随系统、默认/拟态/玻璃、5 配色 + 跟随壁纸 WallpaperColors）；设置均存 `settings_entries` 随备份迁移 | 其余页面（首页圆形改版、播放页、分类/歌手样式等）仍旧 UI；本分支未本地跑 format/analyze/test（实施环境无 Flutter SDK），以 CI 与真机验收为准 |
| 自动验证（3.50.4） | `format` 0 changed、`analyze` No issues found、Flutter **287/287**、原生 `testDebugUnitTest lintDebug lintRelease` exit 0、release APK 65,921,508 bytes 且证书与官方 keystore 一致；CI `51890863121` success（同提交 `f2d3b8d`） | `main` push 触发的 CI `51894639309` 最后查询时 `in_progress`；`go_router 18.2.1` 全量并发负载下曾出现 1 次偶发 flake，单跑与复跑均通过，已记入升级文档 |
| 项目级 Skills | 22 个收敛于 `.dsh/skills/`（18 迁入 + 4 精选下载），11 个不适用件归档于 `E:/deepseek-harness/_archive/2026-12-25-flutter-skills-cleanup/` | 按任务阶段加载，不无关调用 |
| 真机与发布 | 旧 SDK 下 `0.2.0+4` 已装机验证（见 M1.1 报告）；新 SDK 下未做真机验证 | **不打 tag、不建 GitHub Release、不正式分发**，直到维护者当次批准 |
| 多 Agent 并行开发 | `docs/eng/MULTI-AGENT-WORKFLOW.md` 与波次计划仍 `review` 待批准 | 批准前不按该规范派发实现任务；维护者自开独立会话属其主导并行 |

权威报告：`docs/qa/reports/2026-12-25-m11-ux-firefighting.md`、`docs/eng/SDK-UPGRADE-3.50.md`；交接：`docs/HANDOFF.md`；证据：`docs/qa/evidence/MANIFEST.md`。

验证边界：升级后未重跑千级曲库、SAF 全链路、TalkBack、蓝牙断连、API 26–34 实体机；不新增这些项的通过声明。49 个文件保留 `package:flutter/material.dart` 并加行级 `ignore: deprecated_member_use`（Flutter 3.50 库级弃用，未迁 `material_ui`）。