# 状态板
| 项 | 状态 | 下一步 |
|---|---|---|
| M0 决策 | 已批准 | - |
| M0 真机验证 | 部分(扫描/播放/后台/更新通过) | 补格式/断连/升级数据 |
| 设计深化 | 当前视觉与交互基线已确认 | 随实现校准细节 |
| Flutter 技术方案 | 已批准 | 按 M1 计划逐任务验收 |
| Flutter 开发 | Task 3 代码、复核与自动验证完成（90 Flutter + 10 原生）；真机：播放/切歌/恢复、坏源恢复、Home 后台、媒体控制、格式矩阵通过；断连未验证 | 物理拔耳机或断蓝牙验证输出断连；通过后进入 Task 4 |
| GitHub | https://github.com/lemonsleet/minusic（PUBLIC，MIT） | Task 3 已推送至 382ba06；CI 51524882441 见 Actions |
阻塞：输出断连无法用 ADB 模拟（AUDIO_BECOMING_NOISY 为受保护广播，SecurityException），设备无可用有线/蓝牙音频输出，需人工物理断开。API 32 与真实大曲库性能仍未覆盖。
