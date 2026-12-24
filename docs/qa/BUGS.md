# 缺陷日志（与需求变更分离）
| ID | 描述 | 复现 | 严重度 | 状态 |
| BUG-001 | v3 误读三栏布局 | 见 HANDOFF | 设计 | closed(用户纠正) |
| BUG-002 | v4 中文文件名正则压同名的 | 复现:正则[^\w] | 工程 | closed(改ASCII) |
| BUG-003 | C 导航文字重复 | 截图 | 视觉 | closed |
| BUG-004 | 从 SAF 选择器返回时，持续拒绝被误判为刚撤权，导致导入被取消 | 真机 scan_jobs 两次 cancelled、tracks/sources 为空；Widget 回归复现 | 高 | closed（仅 granted→denied 取消，SAF 恢复不取消；真机导入通过） |
| BUG-005 | 播放适配器用两个 AudioPlayer 做候选交换，但 just_audio_background 只允许一个播放器实例；正式应用第二首起加载失败，系统媒体会话无状态、媒体键无效 | 真机 Android 15：首曲出声，但 media_session 为 NONE；插件源码 init 抛 single player instance；集成测试未初始化后台插件，未暴露 | 严重 | closed（382ba06：单播放器常驻，加载失败恢复旧曲与位置并保持播放/暂停；恢复事件带当前 requestId；集成测试共用后台初始化。真机切歌、Home 后台、媒体暂停/播放均通过） |
| BUG-006 | Task 5 来源对账复用普通 scanAll，会把 pending 文件提前改写为 offline，导致真正消失的文件无法识别 | DAO/Repository 回归：对账后应仅标记未重新出现的文件，并保留收藏、歌单、最近引用 | 高 | closed（新增 scanAllForReconcile 保留对账前 pending 标记，结束后 finalizePendingFiles；browse_repository_test 覆盖失联保留） |
| BUG-007 | 重复歌单项让 QueueEngine 无法唯一选择来源 | 同曲两次出现后点播或播放全部报 source_offline；重复项 QueueEngine/PlaybackController 回归 | 高 | closed（playlist itemId 贯穿启动与队列，按 occurrence 播放） |
| BUG-008 | 对账异常、取消仍 finalize pending，可能整库误离线 | 注入早期 I/O 错误、取消及未完整事件流；检查 pending 恢复 | 高 | closed（仅 isSuccessful 权威完成可 finalize；失败/取消恢复可用状态） |
| BUG-009 | 跳转到结尾误记最近，单曲循环不生成新历史会话 | seek-to-end 负例、稀疏自然完成、同 entry 第二次播放控制器回归 | 高 | closed（按真实连续收听计时；重播显式新会话） |
| BUG-010 | 自动分类撤销被写成手动覆盖，未映射 raw tag 可进入覆盖表 | auto→manual→undo→重扫；未映射标签手动分类测试 | 高 | closed（快照真实 override；可编辑集合仅预置/未分类） |
| BUG-011 | 旧撤销失败后覆盖新动作或复活已清空动作 | delayed Completer 的 push/clear 竞态测试 | 高 | closed（所有状态迁移递增 serial，失败仅恢复仍当前的动作） |
| BUG-012 | SAF 来源刷新硬编码对账 MediaStore | 两来源共存，刷新 SAF 并断言只导入其 URI | 高 | closed（sourceId 贯穿 UI/Repository，按来源类型扫描） |
| BUG-013 | 参数化搜索/筛选 Provider 永久缓存订阅 | 最后一个监听者离开后的 ProviderContainer 生命周期测试 | 高 | closed（paged/artists/trackDetail family 改 autoDispose） |
| BUG-014 | 歌单排序等待后下标错项且缺少上下移，多选缺非长按入口和 Back 处理 | 移除并发稳定邻居测试；上下移、菜单选择、三表面 Android Back Widget 测试 | 高 | closed（itemId 邻居事务、上下移、PopScope） |
| BUG-015 | 搜索 60、收藏/最近 500 后内容不可达 | 61 条搜索与 501 条收藏/最近加载更多 Widget 测试 | 高 | closed（keyset/加载窗口用户驱动分页，真实总数） |
| BUG-016 | 批量分类全失败静默关闭，加载失败永久等待 | 全失败、部分失败、加载失败及重试 Widget 测试 | 高 | closed（成功/未变/失败分项反馈，全失败留面板） |
