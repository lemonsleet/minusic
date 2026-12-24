# 状态板
| 项 | 状态 | 下一步 |
|---|---|---|
| M0 决策 | 已批准 | - |
| M0 真机验证 | 部分(扫描/播放/后台/更新通过) | 补格式/断连/升级数据 |
| 设计深化 | 当前视觉与交互基线已确认 | 随实现校准细节 |
| Flutter 技术方案 | 已批准 | 按 M1 计划逐任务验收 |
| Flutter 开发 | **Task 4 完成**：AppShell、固定三槽、播放页、收藏/歌单基础、Drift v5/v6 迁移；134 Flutter 测试、analyze、debug APK、原生单测通过；独立复核 Critical/Important 已修复 | 下一任务 Task 5：浏览、收藏、最近、歌单与来源恢复 |
| GitHub | https://github.com/lemonsleet/minusic（PUBLIC，MIT） | Task 4 分支 `feat/task-4-app-shell-player`，待提交推送 |
Task 4 自动验证与独立复核通过；未连接 Android 真机，TalkBack/系统键盘/真实生命周期/2× 真机未测。未覆盖：最近任务续播（可选项）、API 32、真实大曲库性能。