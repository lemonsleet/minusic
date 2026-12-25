---
id: DOC-PLAN-TASK7
title: Task 7 实施方案：全量验收与发布候选
status: completed
owner: 项目维护者
version: 1.1.0
updated: 2026-12-25
supersedes: 1.0.0
tags: [flutter, task-7, release-candidate, device-qa, signing]
---

# Task 7 全量验收与发布候选 Implementation Plan

> 范围来源：已批准的 `2026-12-23-flutter-technical-implementation.md` Task 7、`docs/eng/TEST-PLAN.md` 与维护者 2026-12-25 指令“继续”。**正式发布与合并 `main` 仍需维护者最终批准**；截至 `d0a76bf` 代码与发布候选验收已完成，权威结论与未覆盖项见验证报告 `docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md`。

**Goal:** 在 Android 真机与本地/CI 自动门禁完成 M1 P0 全量验收，产出独立 release 密钥签名、同证书版本递增的两版 APK（覆盖升级与回滚约束验证），并形成可追溯证据与发布文档。

**Branch / BASE:** `feat/task-7-release-candidate`（从 `4af1e93` 切出）。

**设备与工具:** Xiaomi 2201122C (zeus)，Android 15 / API 35，adb `ae7b51b1`（`C:\Users\cried\AppData\Local\Android\Sdk\platform-tools\adb.exe`）；JDK 17 keytool、build-tools apksigner、ffmpeg（仅宿主机测试样本生成，不打包进 APK）。

## 步骤

- [x] **Task 1 发布前小修（TDD）**：已完成（`d224c0d` 及 `d0a76bf`）。
  - 关于页版本号改为 MethodChannel 读取真实 `PackageInfo`（versionName+versionCode），并按 AGENTS 分层下沉到 `AppVersionRepository`（UI 不直连 MethodChannel）；原生兼容 API 26–27 与 API 33 flags。
  - 清理 Task 5 遗留 6 项 Minor：歌单创建查重放入事务、收藏撤销恢复原 `addedAt`、歌手搜索 LIKE 通配符转义、排序面板 `RadioGroup`+`RadioListTile` 单选语义、歌单重复提示 `liveRegion`、未分类说明仅在未分类视图显示。
  - 终审追加修复：`TrackTile` 菜单按钮 48×48dp、`trailingText` 宽度/省略约束、`undo()` `_favoritePending` 互斥与 `addToPlaylist` 清理 `_undoAddedAt`、LIKE 反斜杠断言。
- [x] **Task 2 独立 release 签名与版本基建**：已完成。
  - 独立 keystore 存于仓库外（`E:\deepseek-harness\work-workspace\.tools\minusic-signing\`），`app/android/key.properties`（已 gitignore）引用，口令不进仓库；证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。
  - `app/android/app/build.gradle.kts` 配置 release signingConfig，并补齐四键非空 + keystore `isFile` 校验与打包任务 `doFirst` fail-closed 门禁（缺有效 release 配置时 release 构建失败，禁止退回 debug 签名；CI 仅构建 debug 不受影响）。
  - 版本升级为 `0.2.0+3`，`RUNBOOK.md` 已同步纠正回滚说明（Android 低 `versionCode` 直接覆盖会报 `INSTALL_FAILED_VERSION_DOWNGRADE`，正确流程为先导出备份再卸载装旧版后恢复）。
- [x] **Task 3 本地全量门禁与双版本构建**：已完成。format、gen-l10n、analyze、全量 `flutter test`（269/269）、强制原生单测（33 项 XML 0 失败）、`lintDebug`/`lintRelease`、`assembleRelease` 两版同证书 APK（可复现）、设计校验均通过；分支已推送。
- [x] **Task 4 真机全量矩阵（`ae7b51b1`）**：核心 P0 矩阵已完成（未覆盖项如实记录于验证报告第 7 节）：
  - 全新安装、权限允许/撤销后 MIUI 权限框（`com.lbe.security.miui`）/重授后曲库与用户数据保留；MediaStore 扫描与标签流派解析。
  - 播放/最近播放计时、Home 后台与媒体暂停/播放键（集成测试通过）、坏源恢复原曲、8 种格式播放矩阵通过；断连防外放因 `AUDIO_BECOMING_NOISY` 为受保护广播未能用 shell 模拟，沿用 Task 3 同设备真实 A2DP 断连通过证据，RC 包未重插蓝牙（已标未复测）。
  - 真实 SAF（DocumentsUI）导出备份、恢复备份、取消安全备份不改数据、损坏备份拒绝、幽灵 trackId 拦截、恢复后设置页一次性内嵌横幅。
  - 同签名 `0.2.0+2` → `0.2.0+3` 覆盖升级数据保留验证；降级直装被拒验证（`INSTALL_FAILED_VERSION_DOWNGRADE`）。
  - 360/390/480dp 宽度 × 1.0/2.0 字体排版（溢出 0、可见行菜单 48×48dp）已测并恢复系统设置；减少动态（animator scale 0）冒烟通过；TalkBack 开启后服务绑定与语义/焦点冒烟通过（非全程听读）。
  - 千级曲库性能：ffmpeg 合成 1000 个唯一标签 MP3（连同设备原有共 1042 首），实测首帧冷启动约 414–463ms、PSS 约 155.9MB、全量扫描约 42s、搜索命中正确；测后已清理全部合成测试音频与 MediaStore 记录，未触碰主人原有音乐。
- [x] **Task 5 终审与发布文档**：独立只读复核两轮，最终 `Ready to release: Yes`（无未修复 Critical/Important）；`MANIFEST.md` 已登记证据；`RUNBOOK.md`/`RELEASE.md`/`PRIVACY.md`/`LICENSES.md`/`notes/0.2.0.md`/`STATUS.md`/`HANDOFF.md`/`INDEX.md`/`CHANGELOG.md`/`BUGS.md` 已同步。

## 硬约束执行记录

- MIUI USB 安装：初次遇到 `INSTALL_FAILED_USER_RESTRICTED`，脚本按「先自动点一次继续安装、做不到再停」规则实现单飞行点击器（最多点击 2 次且间隔 >6s，绝不无限重试），后续安装均成功；中途遇阻时曾停止并向维护者说明，经维护者回复「继续」后完成。
- 不修改/删除主人原有音乐：全程验证通过（主人 `/sdcard/Download` 11 首音乐与 M0 既有 `m0-samples` 完整未动）。
- 所有通过声明附实际命令、退出码与设备/版本信息；无法自动完成或口径受限项均如实标未测/估算，不把 uiautomator 轮询开销算作搜索 P95。
- 临时调试文件测后删除并列出绝对路径与回退限制（见验证报告第 6 节）；有效证据已按 `docs/qa/evidence/README.md` 登记 `MANIFEST.md`。