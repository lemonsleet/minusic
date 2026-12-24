# Task 2 权限、MediaStore 扫描与 Drift 曲库验证

日期：2026-12-24；分支：`feat/task-2-library-scanning`；BASE：`89abf59195f0b716f56d04686dfca458f08a864c`。**Task 2 已完成并推送；HEAD `244caa9`。**

## 实现范围

- API 33+ audio / API 26–32 storage 权限四态、启动门控、generation 防乱序、撤权取消与来源保留。
- Kotlin MediaStore/SAF、持久 URI 授权、ContentObserver 去抖、串行扫描与终态、内容 SHA-256 跨来源身份。
- 内嵌优先元数据、ID3/Vorbis 多值、extended header、大 APIC、跨页 Ogg、封面与 MediaStore 降级。
- Drift v3 与迁移、rawTag occurrence、availability/primaryFile 回退、keyset 分页、增量列表、失败摘要与专用 retryFailures。

## 自动验证

- `flutter analyze`：No issues found。
- `flutter test`：**44/44 通过**，含权限、DAO/迁移、Notifier、Widget、keyset、取消/dispose、SAF resume 回归。
- `./gradlew.bat testDebugUnitTest`：BUILD SUCCESSFUL，**10/10 原生测试通过**。
- `./gradlew.bat lintDebug`：BUILD SUCCESSFUL。
- `python scripts/validate_design.py`：DESIGN VALIDATION PASSED。
- 独立复核发现 2 Critical + 10 Important，全部修复；所有 Minor 已补齐。

## Android 15 真机证据

设备：Xiaomi 2201122C，Android 15/API 35。

- `02-app-start.png`：启动即弹系统音频权限。
- `07-library-granted.png`：授权后真实 MediaStore 曲库。
- `25-app-onboarding.png`：拒绝后的首次使用与手动 SAF 入口。
- `34-actual-result.png`：真实 SAF 导入 `S-TAG-MULTI / M0 Probe`。
- 全量扫描后数据库：37 个 tracks；`S-TAG-MULTI` 仅 1 个 track，MediaStore 与 SAF 两个 files 均 available；最近 scan job `completed`、processedCount=38、无失败摘要。
- `36-restart-library.png`：冷启动后曲库仍在；数据库复核仍 37 tracks、同一曲仅 1 条、两个来源在线。

真机发现并修复 BUG-004：从 SAF 返回时持续 denied 被误判为刚撤权并取消导入。Widget 回归后，真实 SAF 导入、跨来源去重与冷启动均通过。

## 产物

- `app/build/app/outputs/flutter-apk/app-debug.apk`
- 大小：189,803,945 bytes
- SHA-256：`E3BC3750E18520EFB401D1176CDE0F076A4BE20D2C059F88B2383AE61B4268A4`

## 未覆盖/说明

- API 32 与永久拒绝未做真机验证；四态由自动化测试覆盖，不宣称这些真机项通过。
- 真实大曲库性能未验证。`integration_test` 提示 compileSdk36，但当前批准的 compileSdk35 下构建与设备运行均已实测。GitHub Actions run `51502051884` 全部通过。

## 下一步

Task 3：播放引擎、后台与恢复；按新任务授权开始，不在本报告内提前实现。
