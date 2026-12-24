---
id: QA-2026-12-24-TASK5-REVIEW
title: Task 5 独立代码与设计复核及修复验证
status: automatic-verified-review-fixes-complete-device-matrix-pending
owner: 项目维护者
version: 1.0.0
updated: 2026-12-24
tags: [task-5, independent-review, flutter, accessibility, verification]
---

# Task 5 独立复核与修复报告

## 1. 范围与结论

- 审查范围：`1213a00..4743a1f`，随后以未提交修复复测；审查与修复分支均为 `feat/task-5-browse-collections`。
- 两个独立只读复核：代码/数据/并发，以及 Flutter 页面/交互/无障碍。复核者未修改实现。
- 两份复核均未确认 Critical；合并重叠项后为 **13 组 Important**，均已实现修复并有 RED→GREEN 或行为回归。本文只声称自动验证通过，不替代 Task 7 真机矩阵。
- 基础实现及此前 Android 15 collections 集成证据见 `2026-12-24-flutter-task5-browse-collections.md`；本次未重跑真机，未把此前集成结果写成本次修复的设备覆盖。

## 2. Important 修复清单

| 问题 | 修复与回归 |
|---|---|
| 重复歌单项无法播放 | 队列以 playlist itemId 区分每次出现，支持指定选中项；QueueEngine 与 PlaybackController 重复项测试。 |
| 对账失败/取消误置离线 | `isSuccessful` 仅表示权威完整完成；失败、取消、提前关闭恢复 pending；错误、取消及保持引用测试。 |
| SAF 刷新误扫 MediaStore | `reconcile(requestId, sourceId)` 按来源 URI 走 SAF 导入；共存来源独立刷新测试。 |
| 跳转到结尾伪造历史 | 按位置连续性与单调时间累计；seek-to-end 负例、稀疏事件自然完成正例。 |
| 同条目重播不重置历史 | `_restart` 显式开始新会话；控制器单曲循环两次记录测试。 |
| 分类撤销变手动、raw tag 被覆盖 | 快照真实 override 行；自动歌曲撤销删除覆盖，编辑集合仅预置/未分类；重扫及 raw tag 保留测试。 |
| 撤销异步竞态 | push/pushMessage/clear 均使旧 serial 失效；延迟失败覆盖新动作、清空复活回归。 |
| 参数化 Provider 常驻 | 搜索、分页、详情 family 改 autoDispose；最后监听者离开后的释放测试。 |
| 歌单排序错项及缺少非拖动操作 | 稳定 itemId/目标邻居事务；上移、下移、关闭按钮；移除并发与按钮排序测试。 |
| 多选只能长按、Back 直接离页 | 歌曲菜单增加选择；Library/Filtered/Favorites 的 PopScope 先退出多选；三种表面 Widget 测试。 |
| 搜索/收藏/最近静默截断 | 搜索 keyset 加载更多；收藏/最近用户驱动 500 条窗口与真实总数；61/501 条可达测试。 |
| 批量分类失败无反馈 | 分别统计成功/未变/失败；全失败留面板重试，加载失败可恢复；三类 Widget 测试。 |
| 后续修改未使旧撤销失效 | 排序成功清除旧撤销；所有新反馈状态统一 serial 失效。 |

## 3. 本次实际验证

环境：Flutter 3.35.7、Dart 3.9.2，工作区 SDK snapshot 入口；2026-12-24。

| 命令 | 结果 | 退出码 |
|---|---|---|
| `dart format .` 后 `dart format --output=none --set-exit-if-changed .` | 116 个文件，0 changed | 0 |
| `flutter gen-l10n` | 成功 | 0 |
| `flutter analyze` | No issues found | 0 |
| `flutter test` | **205/205 passed** | 0 |
| `./gradlew.bat testDebugUnitTest` | BUILD SUCCESSFUL | 0 |
| `flutter build apk --debug` | 成功 | 0 |
| `git diff --check` | 无空白错误 | 0 |
| GitHub Actions `51588560588` | Flutter 生成/格式/analyze/205 测试通过；Gradle 依赖下载遇 Maven Central 429，远端 Gradle/APK 未执行 | 1（基础设施） |

APK：`app/build/app/outputs/flutter-apk/app-debug.apk`；189,808,550 bytes；SHA-256 `182AA966D6C4FE1FA9B977979F98DFD15CCB28D9D9721FA73A7F03E9F233A0E0`。

测试日志仍有 Drift 多 AppDatabase 实例警告，来源于测试容器共享 QueryExecutor 的测试装置；未全局屏蔽。构建仍提示 integration_test/sqflite_android 建议 compileSdk 36；项目保持 35，构建成功，未在本任务升级。

## 4. 暂缓 Minor

- 并发新建歌单的规范化名称唯一约束。
- 收藏撤销保留原 addedAt。
- 歌手搜索的 LIKE 通配符转义。
- 单选排序面板的 radio 语义。
- 重复歌单确认动态文本的 live region。
- 分类详情只在未分类视图显示未分类说明。

以上不阻断当前数据正确性与主要流程，记录后续小修；不扩展为 Task 6 新需求。

## 5. 未执行与下一步

- 本次未重跑 Android 集成；ADB 不在 PATH，工作区及常见 SDK 路径未找到 adb。此前 Android 15 collections 集成 1/1 仅作为旧基线证据保留。
- 两版 APK 覆盖升级、真实 UI、TalkBack、系统键盘、真实生命周期、2× 真机和长曲库性能仍属 Task 7，未通过。
- 下一步：Task 6 精简设置与本地备份恢复；不在本任务提前实现设置或备份。