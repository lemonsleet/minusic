---
id: DOC-PLAN-TASK7
title: Task 7 实施方案：全量验收与发布候选
status: review
owner: 项目维护者
version: 1.0.0
updated: 2026-12-25
supersedes: null
tags: [flutter, task-7, release-candidate, device-qa, signing]
---

# Task 7 全量验收与发布候选 Implementation Plan

> 范围来源：已批准的 `2026-12-23-flutter-technical-implementation.md` Task 7、`docs/eng/TEST-PLAN.md` 与维护者 2026-12-25 指令“继续”。正式发布与合并 `main` 仍需维护者最终批准。

**Goal:** 在 Android 真机与本地/CI 自动门禁完成 M1 P0 全量验收，产出独立 release 密钥签名、同证书版本递增的两版 APK（覆盖升级与回滚约束验证），并形成可追溯证据与发布文档。

**Branch / BASE:** `feat/task-7-release-candidate`（从 `4af1e93` 切出）。

**设备与工具:** Xiaomi 2201122C (zeus)，Android 15 / API 35，adb `ae7b51b1`（`C:\Users\cried\AppData\Local\Android\Sdk\platform-tools\adb.exe`）；JDK 17 keytool、build-tools 35 apksigner/zipalign、ffmpeg。

## 步骤

- [ ] **Task 1 发布前小修（TDD）**：
  - 关于页版本号改为 MethodChannel 读取真实 `PackageInfo`（versionName+versionCode），不再写死 `0.1.0+1`。
  - 清理 Task 5 遗留 6 项 Minor：歌单创建查重放入事务、收藏撤销恢复原 `addedAt`、歌手搜索 LIKE 通配符转义、排序面板 `RadioGroup`+`RadioListTile` 单选语义、歌单重复提示 `liveRegion`、未分类说明仅在未分类视图显示。
- [ ] **Task 2 独立 release 签名与版本基建**：
  - 独立 keystore 存于仓库外（`E:\deepseek-harness\work-workspace\.tools\minusic-signing\`），`app/android/key.properties`（已 gitignore）引用，口令不进仓库。
  - `app/android/app/build.gradle.kts` 配置 `release` signingConfig；缺有效 release 配置时 release 构建失败，**禁止退回 debug 签名**（CI 仅构建 debug 不受影响）。
  - 版本升级为发布候选版本并同步 `RUNBOOK.md`（说明 Android 低 versionCode 不能直接覆盖回滚，须先导出备份再卸载安装旧版）。
- [ ] **Task 3 本地全量门禁与双版本构建**：format、gen-l10n、analyze、全量 `flutter test`、强制原生单测、`lintRelease`/`assembleRelease` 两版同证书 APK、设计校验，提交推送并确认 CI 绿。
- [ ] **Task 4 真机全量矩阵（`ae7b51b1`）**：
  - 全新安装、权限未决定/允许/拒绝/撤权重授、MediaStore 扫描（坏样本不阻断、多值流派、raw tag）。
  - 播放/切歌/暂停/恢复、Home/锁屏后台与媒体会话控制、通知权限拒绝内嵌提示、输出断连防外放与恢复。
  - 格式矩阵：MP3、FLAC、WAV、AAC/M4A、ALAC、OGG/Opus 及损坏样本原因提示。
  - 真实 SAF（DocumentsUI）导出备份、恢复备份、取消安全备份不改数据、损坏备份拒绝、幽灵 trackId 拦截、恢复后设置页一次性内嵌横幅。
  - 同签名低 versionCode → 高 versionCode 覆盖升级数据保留验证；降级直装被拒验证。
  - 360/390/480dp 宽度（`wm size`/`wm density` 覆盖后恢复）、2.0× 字体、系统减少动态、TalkBack 开启后的语义树与焦点遍历冒烟（测后恢复原设置）。
  - 长曲库性能：ffmpeg 合成带唯一标签的测试音频放入专用测试目录，验证千级曲库扫描/冷启动/搜索/备份恢复耗时；测完删除测试音频与 MediaStore 记录，不触碰主人原有音乐。
- [ ] **Task 5 终审与发布文档**：独立只读复核（无未修复 Critical/Important）、验证报告与 `docs/qa/evidence/MANIFEST.md` 证据登记、更新 `RUNBOOK.md`/`PRIVACY.md`/`LICENSES.md`/版本说明/`STATUS.md`/`HANDOFF.md`/`INDEX.md`/`CHANGELOG.md`/`BUGS.md`，推送确认 CI。

## 硬约束

- MIUI USB 安装若出现倒计时确认框导致失败，先 `uiautomator dump` 定位“继续安装”并点击一次；做不到或仍失败则立即停止并告知维护者，不无限重试。
- 不修改/删除主人原有音乐文件；测试音频全部放专用目录并记录路径，测试后清理。
- 所有通过声明附实际命令、退出码与设备/版本信息；无法自动完成的项如实标未测/需主人协助。
- 临时调试文件测后删除并列出绝对路径与回退限制；有效证据按 `docs/qa/evidence/README.md` 登记。
