---
id: QA-2026-12-24-TASK5
title: Task 5 浏览、收藏、最近、歌单与来源恢复验证报告
status: automatic-verified-device-integration-passed-review-pending
owner: 项目维护者
version: 1.0.0
updated: 2026-12-24
tags: [task-5, flutter, drift, android, verification]
---

# Task 5 验证报告

## 1. 范围与环境

- 任务：`docs/superpowers/plans/2026-12-24-flutter-task5-browse-collections.md`。
- 实现：歌手/分类/搜索、收藏/最近/歌单、多值与手动分类、来源状态与对账恢复、队列基本操作与 scoped undo。
- 本机：Flutter 3.35.7、Dart 3.9.2；命令通过本工作区 `.tools/flutter` 的快照入口执行，与 CI 使用版本一致。
- 设备：`2201122C`、Android 15、API 35、设备 id `ae7b51b1`。
- 设备集成测试使用 `NativeDatabase.memory()`，不读写设备上的真实曲库。

## 2. 已执行验证

| 验证 | 实际结果 | 退出码 |
| --- | --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | 成功，生成 v7 代码 | 0 |
| `dart run drift_dev make-migrations` | 成功，生成 `drift_schema_v7.json` 与 `schema_v7.dart` | 0 |
| `flutter gen-l10n` | 成功 | 0 |
| `dart format --output=none --set-exit-if-changed .` | 最终无格式差异 | 0 |
| `flutter analyze` | No issues found | 0 |
| `flutter test` | **180/180 passed** | 0 |
| `./gradlew.bat testDebugUnitTest` | BUILD SUCCESSFUL | 0 |
| `flutter build apk --debug` | 构建成功 | 0 |
| 设备 `flutter test integration_test/collections_test.dart -d ae7b51b1` | **1/1 passed** | 0 |

其中数据、DAO、迁移专项一次执行为 64/64；浏览页面 Widget 5/5、collections 页面 Widget 5/5，均包含在全量 180 项内。

关键覆盖：v1→v7 组合迁移与 v6→v7 收藏/重复歌单项保留；预置映射与未分类计数；手动覆盖与恢复自动；重复歌单项独立 itemId、移动、移出与撤销；最近 30 秒/过半且拖动不计；来源对账失联但引用保留；搜索/空态/失联/2.0× 字体；无 Toast/Snackbar。

- GitHub Actions run `51576181351`：首次 Gradle 依赖下载遇 Maven Central HTTP 429；维护者允许重跑后，生成、格式、分析、测试、原生单测与 APK 构建全部通过。

## 3. 设备证据

- `integration_test/collections_test.dart` 在真实 Android 15 设备上验证：重扫保留手动分类与原始标签；对账后消失文件标为 offline；收藏、重复歌单项与最近记录保留；移出后撤销恢复顺序。
- 首次 USB 安装出现 `INSTALL_FAILED_USER_RESTRICTED`；检查系统“USB安装提示”后，按维护者既有授权点击“继续安装”，手动安装 `Success`，随后设备集成测试通过。未勾选“拒绝后下次安装不再提示”。
- 后续为真实 UI 冒烟进行的第二次安装被系统取消。按维护者规则停止重试，**不宣称真实 UI、TalkBack、系统键盘或生命周期通过**。

## 4. 构建产物

- 路径：`app/build/app/outputs/flutter-apk/app-debug.apk`。
- 大小：152,320,683 bytes。
- SHA-256：`155B9BCE4ABC5CB82F5AE846A36399FED35E639C89A563B14179A6F0FD0E1FFB`。
- 既有提示：`integration_test`、`sqflite_android` 建议 compileSdk 36；项目仍为 35，构建成功，未在本任务擅自升级。

## 5. 已修复问题

- BUG-006：普通扫描先把 pending 改为 offline，破坏来源对账；拆分 `scanAllForReconcile`，对账结束只将未重新出现的 pending 文件标 offline。
- 修复未分类漏掉仅有未映射标签的歌曲、同日最近记录排序、keyset SQL 拼接、Drift Provider 测试拆卸、收藏重复设置保留 addedAt 等问题；相应回归测试已纳入全量测试。

## 6. 未完成与门禁说明

- 三个实现子代理均因配额中断，未能完成独立复核；本任务进行了主会话代码/架构自查，但**不冒充独立复核**。
- 两版 APK 覆盖升级真机验证未做；Drift 迁移与设备集成不能替代该门禁。
- 360/390/480 与 2.0× 已有 Widget 覆盖；真实设备 UI、TalkBack、系统键盘、真实生命周期与长曲库性能未在本任务验收。
- 下一动作：独立代码/设计复核并处理 Critical/Important；复核后再进入 Task 6，覆盖升级与完整真机矩阵并入 Task 7 验收。