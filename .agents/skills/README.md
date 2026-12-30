# 项目级 Skills（minusic 专用）

> 建立于 2026-12-25。本目录是本项目唯一权威的 skill 集合：22 个，全部按 Flutter 3.35.7 / Dart 3.9.2 / Riverpod 3 手写 Provider / Drift v7 的既定技术栈筛选。
> 全局目录（~/.dsh/skills 等）中的 Flutter/Dart 同类 skill 已迁出或删除（删除件归档于 E:/deepseek-harness/_archive/2026-12-25-flutter-skills-cleanup/）。

## 使用约定
- 按任务阶段加载，不无关调用（AGENTS.md §3.2）。
- riverpod：只取 ref/watch/read、生命周期、测试 overrides 规则；Provider 声明沿用项目手写 NotifierProvider 风格，禁止照抄 @riverpod codegen 示例（项目无 riverpod_generator）。
- flutter-setup-declarative-routing：跳过其 `flutter pub add material_ui` 初始化步骤（项目不引入该依赖）。
- flutter-add-integration-test：跳过 MCP 交互探索节（本环境无 Dart/Flutter MCP）；跑集成测试会卸载 release 换 debug 包，见 docs/HANDOFF.md §5。
- dart-use-path-package：只用于文件系统路径；禁止用于 content:// / SAF URI。
- run-migration：frontmatter 带 disable-model-invocation:true，仅人工 /run-migration 触发；动 schemaVersion 前必读。
- dart-use-primary-constructors 已删除：需 Dart 3.13+，本项目 Dart 3.9.2 不支持。

## 来源与许可
- 18 个自 ~/.dsh/skills 迁入（其中 flutter-*/dart-* 系列源自 github.com/flutter/agent-plugins，BSD-3-Clause；riverpod/accessibility 为 MIT）。
- flutter-improving-accessibility、flutter-animating-apps：取自 flutter/agent-plugins 历史提交 130378c^（2026-04-16 状态；上游 2026-04-21 提交 130378c 将其从 main 移除，skills.sh 索引仍保留）。刻意保留旧版：与本项目 Flutter 3.35 时代匹配。
- flutter-performance：取自同仓库 generate-skills 分支（0cbe39f，2026-03-05）。
- run-migration：github.com/zakariaf/flutter-skills（MIT，Copyright 2026 Zakaria Fatahi；skills.sh 332 安装/85 星；Snyk 标 Med-Risk，已人工通读正文确认纯教学无脚本）。
- 各下载件 SKILL.md 顶部有 provenance 注释记录来源提交与抓取日期。

## 清单（22）
架构：architecture-feature-first
状态：riverpod
数据：flutter-drift、run-migration
路由/国际化/序列化：flutter-setup-declarative-routing、flutter-setup-localization、flutter-implement-json-serialization
布局：flutter-build-responsive-layout、flutter-fix-layout-issues
动效：flutter-animating-apps
无障碍：accessibility（WCAG 检查单）、flutter-improving-accessibility（Flutter 实现）
性能：flutter-performance
测试：flutter-add-widget-test、flutter-add-integration-test、dart-add-unit-test、dart-collect-coverage
静态检查/排错：dart-run-static-analysis、dart-fix-runtime-errors
语言/依赖/路径：dart-use-pattern-matching、dart-resolve-package-conflicts、dart-use-path-package