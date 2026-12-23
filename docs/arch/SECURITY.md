# 安全/隐私/权限
- 权限：READ_MEDIA_AUDIO(33+)/READ_EXTERNAL_STORAGE(≤32)；SAF 手动补充；不申请 MANAGE_EXTERNAL_STORAGE。
- 不读其他App私有缓存；不上传曲库/诊断；默认无遥测。
- 不改/删原文件；写回标签需独立确认(P1)。
- 备份含用户数据不含音源；恢复预览+回滚。
