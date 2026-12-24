# 状态板
| 项 | 状态 | 下一步 |
|---|---|
| M0 决策 | 已批准 | - |
| M0 真机验证 | 部分(扫描/播放/后台/更新通过) | 补格式/断连/升级数据 |
| 设计深化 | 当前视觉与交互基线已确认 | 随实现校准细节 |
| Flutter 技术方案 | 已批准 | 按 M1 计划逐任务验收 |
| Flutter 开发 | **Task 6 精简设置与本地备份恢复完成**（实现 + 独立复核 2C/6I/2M 及后续 N1–N6 等全部闭环，最终复核 Ready to merge: Yes）：255 Flutter 测试、analyze、原生单测、debug APK 通过；本任务未跑真机 | Task 7 全量验收与发布候选（待维护者确认后进入） |
| GitHub | https://github.com/lemonsleet/minusic（PUBLIC，MIT） | 分支 `feat/task-6-settings-backup` 代码 HEAD `08cb66f` 已推送；CI `51628096774` 全部通过 |
Task 6 独立代码复核、多轮修复回归与自动验证完成（CI `51613802649`、`51624641508` 重跑、`51628096774` 均绿）；本任务未做 Android 真机/模拟器验证（无 adb）。真实 SAF 读写与授权、权限弹窗、TalkBack、系统键盘、生命周期、2× 真机、两版同签名递增 APK 覆盖升级与长曲库性能全部留 Task 7，未验收。报告：docs/qa/reports/2026-12-24-flutter-task6-settings-backup.md。
