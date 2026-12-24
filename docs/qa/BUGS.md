# 缺陷日志（与需求变更分离）
| ID | 描述 | 复现 | 严重度 | 状态 |
| BUG-001 | v3 误读三栏布局 | 见 HANDOFF | 设计 | closed(用户纠正) |
| BUG-002 | v4 中文文件名正则压同名的 | 复现:正则[^\w] | 工程 | closed(改ASCII) |
| BUG-003 | C 导航文字重复 | 截图 | 视觉 | closed |
| BUG-004 | 从 SAF 选择器返回时，持续拒绝被误判为刚撤权，导致导入被取消 | 真机 scan_jobs 两次 cancelled、tracks/sources 为空；Widget 回归复现 | 高 | closed（仅 granted→denied 取消，SAF 恢复不取消；真机导入通过） |
