# 状态板
| 项 | 状态 | 下一步 |
|---|---|---|
| M0 决策 | 已批准 | - |
| M0 真机验证 | 部分(扫描/播放/后台/更新通过) | 补格式/断连/升级数据 |
| 设计深化 | 当前视觉与交互基线已确认 | 随实现校准细节 |
| Flutter 技术方案 | 已批准 | 按 M1 计划逐任务验收 |
| Flutter 开发 | **Task 5 实现与验证**：浏览/收藏/最近/歌单/分类/来源恢复，Drift v7；180 Flutter 测试、analyze、debug APK、原生单测通过；Android 15 collections 集成 1/1 通过 | 独立代码/设计复核，处理 Critical/Important 后进入 Task 6 |
| GitHub | https://github.com/lemonsleet/minusic（PUBLIC，MIT） | Task 5 已推送 cc667c1；CI 51576181351 通过 |
Task 5 自动验证与 Android 15 collections 集成通过；独立复核尚未完成，两版 APK 覆盖升级、真实 UI/TalkBack/系统键盘/生命周期/2× 真机未验收。后续：Task 6 精简设置与备份恢复；Task 7 全量验收与发布候选。