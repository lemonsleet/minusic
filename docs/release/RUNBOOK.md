---
id: DOC-RUNBOOK
title: 发布与回滚 Runbook（minusic）
status: current
owner: 项目维护者
version: 2.0.0
updated: 2026-12-25
supersedes: 1.x
tags: [release, signing, rollback, versioncode, runbook]
---

# 发布与回滚 Runbook（minusic）

> 适用版本：M1 发布候选 `0.2.0+3`（包名 `com.lemonsleet.minusic`，`minSdk = 26`，`targetSdk = 35`，`compileSdk = 35`）。
> 当前状态：发布候选已在 Xiaomi 2201122C（Android 15 / API 35，adb `ae7b51b1`）完成真机升级、降级拒绝与数据保留验证；**正式发布、打 tag、合并 `main` 仍需维护者批准**。

## 1. 签名基础设施与凭据安全

- 独立 release keystore 存放于**仓库之外**：`E:\deepseek-harness\work-workspace\.tools\minusic-signing\`（不入 Git）。
- 本地配置：`app/android/key.properties`（已被 `app/android/.gitignore` 与根 `.gitignore` 忽略），包含四个必填键：`storeFile`、`storePassword`、`keyAlias`、`keyPassword`。
- 口令严禁提交到仓库、日志或文档；口令文件仅放在仓库外（如 `.tools/minusic-signing/`）并离线备份 keystore 与口令。丢失 keystore 后将无法生成与已分发包同签名的覆盖升级包，必须离线备份。
- 发布证书公开指纹（用于核验安装包未被替换，非机密）：
  - DN：`CN=minusic, OU=Mobile, O=lemonsleet, L=Shanghai, ST=Shanghai, C=CN`
  - 证书 SHA-256：`8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`

### 1.1 Fail-closed 签名门禁

`app/android/app/build.gradle.kts` 配置：
- 当 `key.properties` 不存在、四个键任一为空/空白、或 `storeFile` 指向的 keystore 文件不存在（`!isFile`）时，`buildTypes.release` **不设置任何 `signingConfig`**（保持 `null`，绝不回退到 `debug` 签名）。
- 相对路径解析：`storeFile` 与 `-Pminusic.keyProperties` 覆盖路径均按 `rootProject.file(...)`（即 `app/android/`）解析。
- 打包前阻断：`packageRelease`、`packageReleaseBundle`、`signReleaseBundle`、`bundleRelease`、`validateSigningRelease`（若已注册）的 `doFirst` 检查 `releaseSigningError`，非空即抛 `GradleException("... Refusing debug-signed release.")`（报错只含文件路径/缺失键名，不含口令）。
- 非 release 任务不受影响：即便 `key.properties` 存在但缺字段，`testDebugUnitTest` / `lintDebug` 仍正常执行（已实测 `exit 0`）。
- GitHub Actions CI 仅构建 `debug` APK，不依赖也不持有 release keystore。

## 2. 构建与发布门禁（Windows 实测命令）

本机直接调用 `flutter.bat` 曾出现 PowerShell 卡锁，统一使用 Flutter SDK snapshot 入口：
- `DART = E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\dart-sdk\bin\dart.exe`
- `PKGS = E:\deepseek-harness\work-workspace\.tools\flutter\packages\flutter_tools\.dart_tool\package_config.json`
- `SNAP = E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\flutter_tools.snapshot`
- 调用形式：`& $DART --packages=$PKGS $SNAP <args>`（在 `app/` 目录执行）。

按顺序执行：
1. `dart format .`（落盘）再 `dart format --output=none --set-exit-if-changed .`（校验）
2. `... flutter_tools.snapshot gen-l10n`
3. `... flutter_tools.snapshot analyze`（须 `No issues found!`）
4. `... flutter_tools.snapshot test`（本任务 269/269 通过）
5. 原生单测与 Lint（在 `app/android/`）：
   `./gradlew.bat testDebugUnitTest :app:lintDebug :app:lintRelease --rerun-tasks`（共 33 项 XML 单测 0 失败 0 错误 0 跳过，Lint 通过）
6. 设计校验（仓库根）：`python scripts/validate_design.py` 与 `git diff --check`
7. 构建签名 release APK（`app/`）：
   `... flutter_tools.snapshot build apk --release`（使用 `pubspec.yaml` 版本）
   或显式指定双版本测试包：`... flutter_tools.snapshot build apk --release --build-name=0.2.0 --build-number=<N>`
   产物：`app/build/app/outputs/flutter-apk/app-release.apk`
8. 签名核验（build-tools `apksigner`）：
   `apksigner.bat verify --print-certs <apk>`，确认证书 SHA-256 为 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。

## 3. 版本规则与当前发布候选产物

- 版本格式：`versionName` 遵循 SemVer（如 `0.2.0`），`versionCode` 严格单调递增（`pubspec.yaml` 的 `+3` 即 `versionCode`）。
- **同一签名的两个包做覆盖升级验证时，`versionCode` 必须递增**；Android 不允许普通覆盖安装降低 `versionCode`。
- 发布候选 `0.2.0+3` 发布包（本地已构建产物位于 `.tools/`，不入 Git）：

| 版本 | 文件 | 大小（bytes） | SHA-256 |
|---|---|---|---|
| `0.2.0+2`（升级验证基线） | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+2.apk` | 63,483,431 | `A52BA97966BD6EC616D8ACCA5EE831E6AEB745D2667AE32A458F02B4CFA23796` |
| `0.2.0+3`（当前发布候选） | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+3.apk` | 63,483,435 | `ABE43B7BF456088512719518769102CD89C09056C129FD538D13D65E667BF5B8` |

两包证书 SHA-256 均为 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`；`0.2.0+3` 连续两次同参数构建 SHA-256 完全一致（可复现）。

## 4. 升级（覆盖安装）

1. 确认新包与已装包 `applicationId` 相同、签名证书一致、`versionCode` 更大。
2. 执行：`adb install -r <new-apk>`（保留用户数据，不清库）。
   - 小米 MIUI USB 安装可能弹出倒计时确认框导致 `INSTALL_FAILED_USER_RESTRICTED`：如规则允许自动点击，可定位「继续安装」点击一次（最多两次间隔确认）；做不到或仍失败立即停止请用户手动确认，不无限重试。
3. 升级后核验：`dumpsys package com.lemonsleet.minusic` 中 `versionCode/versionName` 为新版本；进入 `我的 → 设置 → 关于` 确认显示真实 `versionName+versionCode`；抽查收藏、歌单（含重复条目与失联引用）、最近播放与外观设置仍在。
4. 注意：升级后首次冷启动可能自动执行库扫描；`scanAll` 会在扫描开始时短暂将 MediaStore 来源标记 offline，尚未重扫到的曲目短暂显示「来源已离线」，扫描完成后恢复可用。备份恢复界面显示「部分来源需要重新授权」仅针对 `sources.status = 'revoked'` 的来源。

## 5. 回滚（重要：低 versionCode 不能直接覆盖旧 APK）

旧草稿写「回滚 = 旧 APK 覆盖」在 Android 上不成立，已在真机证实：
`adb install -r minusic-release-0.2.0+2.apk`（在已装 `0.2.0+3` 时）返回退出码 `1`：
`Failure [INSTALL_FAILED_VERSION_DOWNGRADE: Downgrade detected: Update version code 2 is older than current 3]`，已装版本仍为 `versionCode=3`。

**需要保留收藏/歌单/分类/最近/设置的正确回滚流程：**
1. 在当前新版 App 内进入 `我的 → 设置 → 本地备份与恢复 → 本地备份`，点「导出备份」，通过系统 SAF 保存备份 JSON（如 `minusic-YYYYMMDD-HHmmss.json`）到安全位置。确认提示「已导出备份」。
2. 卸载当前新版（卸载会删除本地数据库，所以必须先完成第 1 步并确认备份文件存在）。
3. 安装目标旧版 APK（`adb install <old-apk>`，包名与签名必须与导出备份时一致）。
4. 打开旧版，授予音频权限并完成一次 MediaStore 扫描（备份按 `trackId` 引用曲目，曲库未扫描时缺失引用会被恢复预览拦截，需先扫描或重连来源）。
5. 进入 `我的 → 设置 → 本地备份与恢复 → 恢复备份`，点「选择备份文件」选中第 1 步导出的 JSON，核对「恢复预览」。
6. 点击「先备份当前数据并继续」，先写出 `.safety.json` 安全备份后再整包替换；取消安全备份不会修改任何数据。恢复完成后设置页一次性显示内嵌成功横幅（含安全备份 URI 与待授权来源）。
7. 回滚边界：备份包含收藏、歌单（含重复项与顺序）、手动分类、最近播放、用户设置、手动标题/歌手/专辑与歌词；**不包含**音频文件本身、音源授权、`tracks/files/sources` 索引、封面/数据库缓存、播放队列与播放快照，也不迁移系统权限弹窗请求标记。注意旧版 App 的备份解码只接受其当时的 `appSchemaVersion`，新版导出的备份可能被旧版拒收；跨大版本回滚前先确认旧版可读该备份。

**数据库防降级（schema v9 起）：**新版打开旧库自动迁移；旧版（已含防降级守卫的构建）打开更新的数据库时不会崩溃或写坏数据，而是停在「曲库数据版本较新」提示页，重新安装更新版本即可恢复，**不要卸载**（卸载删库）。已发布且不含守卫的更旧包无法回溯修复：系统拦截 versionCode 降级直装；若用 `adb install -d` 强装旧包且其打开新库报错，立即重装新版，数据仍在。

若用户不需要保留本地数据，直接卸载新版后安装旧版即可（会清空所有收藏/歌单/最近记录）。

## 6. 发布前最终核对清单

- [ ] 全部自动门禁退出码为 0，最新提交远端 CI 全绿（CI 链接与 run ID 见 `HANDOFF.md` 与 Task 7 报告）。
- [ ] `apksigner verify --print-certs` 证书指纹与第 1 节一致，非 debug 证书。
- [ ] 真机覆盖升级数据保留与降级拒绝验证通过。
- [ ] 隐私政策、第三方许可、版本说明与证据清单（`docs/qa/evidence/MANIFEST.md`）已更新。
- [ ] 维护者明确批准合并 `main` / 打 tag / 分发 APK。