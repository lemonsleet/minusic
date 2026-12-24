---
id: DOC-HANDOFF
title: 项目跨会话交接
status: current
owner: 项目维护者
version: 11.0.0
updated: 2026-12-24
supersedes: 10.x
tags: [handoff, flutter, task-5, independent-review, task-6-next]
---

# 项目跨会话交接

## 1. 当前状态

- **Task 5 独立代码/设计复核及修复已完成**：两个独立只读复核均无 Critical，合并后 13 组 Important 均已修复并补回归。
- 分支 `feat/task-5-browse-collections`；复核修复 `91ce131` 已推送。
- CI run `51588560588`：Flutter 生成/格式/analyze/205 测试通过，Gradle 下载 Kotlin 依赖遇 Maven Central HTTP 429，原生单测与 APK 步骤未在远端执行；本地对应步骤已成功。
- 下一动作：维护者授权后重跑该 CI；确认结果后进入 **Task 6 精简设置与本地备份恢复**。

## 2. 复核修复摘要

- 播放：playlist itemId 区分同曲多次出现；自然完成不再把 seek 区间计入历史；单曲循环/重播开启新历史会话。
- 来源：仅权威完整成功扫描可 finalize pending；失败/取消恢复可用状态；SAF 按 sourceId/URI 独立刷新，不碰 MediaStore。
- 分类/撤销：撤销恢复真实 override 状态，raw tag 只读；push/clear 均使进行中旧撤销失效；排序后清除旧撤销。
- 列表/无障碍：搜索与集合可加载到 61/501 条；参数化 Provider autoDispose；itemId 邻居排序与上下移；菜单进入多选，Android Back 先退出多选。
- 批量分类：成功/未变/失败分别反馈，全失败留面板重试，加载失败可恢复。

详见 `docs/qa/reports/2026-12-24-flutter-task5-independent-review.md` 与 `docs/qa/BUGS.md` BUG-007 至 BUG-016。

## 3. 本次验证

- `dart format --output=none --set-exit-if-changed .`：116 文件，0 changed。
- `flutter gen-l10n`：0；`flutter analyze`：No issues found（0）。
- `flutter test`：**205/205 passed**（0）。
- `./gradlew.bat testDebugUnitTest`：BUILD SUCCESSFUL（0）。
- `flutter build apk --debug`：成功（0）；189,808,550 bytes，SHA-256 `182AA966D6C4FE1FA9B977979F98DFD15CCB28D9D9721FA73A7F03E9F233A0E0`。
- 测试日志有 Drift 测试装置多实例警告；未全局屏蔽。构建仍提示 integration_test/sqflite_android 建议 compileSdk 36，项目保持 35。

## 4. 未完成与注意

- 本次未重跑 Android 集成：ADB 不在 PATH，工作区及常见 SDK 路径未找到 adb。此前 Android 15 collections 集成 1/1 只作旧基线证据。
- 两版 APK 覆盖升级、真实 UI、TalkBack、系统键盘、生命周期、2× 真机与长曲库性能留 Task 7，未验收。
- 暂缓 Minor 已列入复核报告：歌单名并发唯一约束、收藏 addedAt 撤销、歌手 LIKE 转义、排序 radio、重复提示 live region、未分类说明展示范围。
- Task 6 必须遵循已批准 BackupService/RestorePreview 契约：恢复前安全备份成功才可替换，整包事务失败回滚，不包含音源/缓存/播放队列。

## 5. 唯一后续任务

先决定是否授权重跑 CI run `51588560588`（Maven 429）。随后进入 Task 6：先为无效备份、差异预览、安全备份失败、替换失败回滚与迁移保留写失败测试，再实现设置→备份→关于及 SAF 导出/恢复；两版覆盖升级与完整真机矩阵留 Task 7。
