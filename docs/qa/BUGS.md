# 缺陷日志（与需求变更分离）
| ID | 描述 | 复现 | 严重度 | 状态 |
| BUG-001 | v3 误读三栏布局 | 见 HANDOFF | 设计 | closed(用户纠正) |
| BUG-002 | v4 中文文件名正则压同名的 | 复现:正则[^\w] | 工程 | closed(改ASCII) |
| BUG-003 | C 导航文字重复 | 截图 | 视觉 | closed |
| BUG-004 | 从 SAF 选择器返回时，持续拒绝被误判为刚撤权，导致导入被取消 | 真机 scan_jobs 两次 cancelled、tracks/sources 为空；Widget 回归复现 | 高 | closed（仅 granted→denied 取消，SAF 恢复不取消；真机导入通过） |
| BUG-005 | 播放适配器用两个 AudioPlayer 做候选交换，但 just_audio_background 只允许一个播放器实例；正式应用第二首起加载失败，系统媒体会话无状态、媒体键无效 | 真机 Android 15：首曲出声，但 media_session 为 NONE；插件源码 init 抛 single player instance；集成测试未初始化后台插件，未暴露 | 严重 | closed（382ba06：单播放器常驻，加载失败恢复旧曲与位置并保持播放/暂停；恢复事件带当前 requestId；集成测试共用后台初始化。真机切歌、Home 后台、媒体暂停/播放均通过） |
| BUG-006 | Task 5 来源对账复用普通 scanAll，会把 pending 文件提前改写为 offline，导致真正消失的文件无法识别 | DAO/Repository 回归：对账后应仅标记未重新出现的文件，并保留收藏、歌单、最近引用 | 高 | closed（新增 scanAllForReconcile 保留对账前 pending 标记，结束后 finalizePendingFiles；browse_repository_test 覆盖失联保留） |
